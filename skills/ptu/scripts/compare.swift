import AppKit
import ImageIO

func fail(_ message:String) -> Never {
    FileHandle.standardError.write(Data((message+"\n").utf8))
    exit(1)
}
let args=CommandLine.arguments
guard args.count>=8 else {
    fail("swift compare.swift before.jpg after.jpg output.jpg 左标题 右标题 [全图标注] --detail 中心X 中心Y 边长比例 脸部 [脸部标注]")
}
let dest=URL(fileURLWithPath:args[3])
guard ["jpg","jpeg"].contains(dest.pathExtension.lowercased()),!FileManager.default.fileExists(atPath:dest.path) else {fail("请指定新的 JPG 路径")}
func read(_ path:String)->CGImage {
    guard let src=CGImageSourceCreateWithURL(URL(fileURLWithPath:path) as CFURL,nil),
          let img=CGImageSourceCreateThumbnailAtIndex(src,0,[
          kCGImageSourceCreateThumbnailFromImageAlways:true,
          kCGImageSourceCreateThumbnailWithTransform:true,
          kCGImageSourceThumbnailMaxPixelSize:4096] as CFDictionary) else {fail("无法读取 "+path)}
    return img
}
let left=read(args[1]),right=read(args[2])
guard left.width==right.width && left.height==right.height else {fail("请先对齐构图和比例")}
var details=[(CGRect,String)](),globalNotes=[String](),marks=[(Int,[Double],String)]()
var noFace=false
var k=6
while k<args.count {
    if args[k]=="--no-face" {
        guard !noFace, details.isEmpty else {fail("不能重复指定脸部状态")}
        noFace=true; k+=1; continue
    }
    if args[k]=="--global" {
        guard k+1<args.count else {fail("缺少全局说明")}
        globalNotes.append(args[k+1]); k+=2;continue
    }
    guard k+4<args.count else {fail("标注参数不完整")}
    if args[k]=="--detail" {
        guard !noFace, details.isEmpty, ["脸部","头脸"].contains(args[k+4]) else {fail("只允许一个脸部对比组")}
        let v=args[k+1...k+3].compactMap{Double($0)}
        guard v.count==3,v.allSatisfy({$0.isFinite && $0>=0 && $0<=1}),v[2]>0 else {fail("放大区域参数错误")}
        let side=(v[2]*Double(right.width)).rounded()
        let box=CGRect(x:(v[0]*Double(right.width)-side/2).rounded(),y:(v[1]*Double(right.height)-side/2).rounded(),width:side,height:side)
        guard side>=8,box.minX>=0,box.minY>=0,box.maxX<=CGFloat(right.width),box.maxY<=CGFloat(right.height) else {fail("放大区域超出原片")}
        details.append((box,args[k+4]))
    } else {
        let xy=args[k..<k+4].compactMap{Double($0)}
        guard xy.count==4,xy.allSatisfy({$0.isFinite && abs($0)<=1}) else {fail("坐标请使用小数比例")}
        marks.append((details.count,xy,args[k+4]))
    }
    k+=5
}
guard noFace || details.count==1 else {fail("请指定一组 --detail 脸部，无可见脸部才用 --no-face")}
let count=marks.count
guard count+globalNotes.count>0 else {fail("请标注实际修改")}
let w=1200,h=Int(1200.0*Double(left.height)/Double(left.width))
guard (400...3600).contains(h) else {fail("请改用常规人像构图")}
// Reserve each panel's own two-column legend before positioning the next panel.
var counts=Array(repeating:0,count:details.count+1)
var localIndices=[Int](),tops=[Int]()
for mark in marks {
    localIndices.append(counts[mark.0])
    counts[mark.0]+=1
}
var cursor=0, globalTop=0
for panel in counts.indices {
    tops.append(cursor+110)
    cursor+=110+(panel==0 ? h:w)+100*((counts[panel]+1)/2)+40
    if panel==0 {globalTop=cursor;cursor+=86*globalNotes.count}
}
let width=2460,height=cursor
let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:width,pixelsHigh:height,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.calibratedRGB,bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)!
let ctx=NSGraphicsContext.current!.cgContext
ctx.interpolationQuality = .high
let ink=NSColor(srgbRed:0.045,green:0.15,blue:0.13,alpha:1),gold=NSColor(srgbRed:1,green:0.84,blue:0.52,alpha:1)
ink.setFill()
NSRect(x:0,y:0,width:width,height:height).fill()
func label(_ str:String,_ x:Int,_ y:Int,_ size:CGFloat,_ color:NSColor = .white,_ centered:Bool=false){
    let attrs:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:size,weight:.medium),.foregroundColor:color]
    let box=(str as NSString).size(withAttributes:attrs)
    if box.width>1110 || str.contains("\n"){fail("请缩短标注文字")}
    (str as NSString).draw(at:NSPoint(x:CGFloat(x)-(centered ? box.width/2:0),y:CGFloat(height-y)-box.height/2),withAttributes:attrs)
}
for (i,img) in [left,right].enumerated(){
    let x=20+1220*i
    ctx.draw(img,in:CGRect(x:x,y:height-h-110,width:w,height:h))
    label(args[4+i],x+10,55,42)
}
func dot(_ x:Int,_ y:Int,_ n:Int){
    let o=NSBezierPath(ovalIn:NSRect(x:x-32,y:height-y-32,width:64,height:64))
    ink.setFill();o.fill();gold.setStroke();o.lineWidth=4;o.stroke()
    label(String(n),x,y,35,gold,true)
}
for (j,item) in details.enumerated(){
    let top=tops[j+1]
    for (i,img) in [left,right].enumerated(){
        guard let crop=img.cropping(to:item.0) else {fail("无法放大")}
        let x=20+1220*i
        ctx.draw(crop,in:CGRect(x:x,y:height-top-w,width:w,height:w))
        label(item.1+" · "+args[4+i],x+10,top-55,39,gold)
    }
}
for (n,mark) in marks.enumerated(){
    let panel=mark.0,xy=mark.1
    let ph=panel==0 ? h:w,top=tops[panel]
    let x=Int(xy[0]*Double(w)),y=Int(xy[1]*Double(ph)),i=x+Int(xy[2]*Double(w)),j=y+Int(xy[3]*Double(ph))
    guard (11...w-11).contains(x),(11...ph-11).contains(y),(35...w-35).contains(i),(35...ph-35).contains(j) else {fail("标注超出图片范围")}
    let p=NSBezierPath()
    p.move(to:NSPoint(x:x+1240,y:height-top-y));p.line(to:NSPoint(x:i+1240,y:height-top-j))
    ink.setStroke();p.lineWidth=8;p.stroke();gold.setStroke();p.lineWidth=4;p.stroke()
    let c=NSBezierPath(ovalIn:NSRect(x:x+1230,y:height-top-10-y,width:20,height:20))
    gold.setFill();c.fill();ink.setStroke();c.lineWidth=3;c.stroke()
    dot(i+1240,j+top,n+1)
    let local=localIndices[n]
    let a=70+(local%2)*1220,b=top+ph+70+(local/2)*100
    dot(a,b,n+1);label(mark.2,a+55,b,36)
}
for (i,note) in globalNotes.enumerated(){
    let y=globalTop+32+i*86
    label("全片",40,y,34,gold);label(note,166,y,36)
}
NSGraphicsContext.current=nil
try bitmap.representation(using:.jpeg,properties:[.compressionFactor:0.96])!.write(to:dest,options:.withoutOverwriting)
