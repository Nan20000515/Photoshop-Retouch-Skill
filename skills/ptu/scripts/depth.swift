import AppKit
func stop(_ s:String)->Never{FileHandle.standardError.write(Data((s+"\n").utf8));exit(1)}
let args=CommandLine.arguments
func load(_ p:String)->CGImage{
 guard let source=CGImageSourceCreateWithURL(URL(fileURLWithPath:p) as CFURL,nil),
 let image=CGImageSourceCreateImageAtIndex(source,0,nil) else{stop("图像读取失败")}
 let meta=CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [CFString:Any]
 guard (meta?[kCGImagePropertyOrientation] as? Int ?? 1)==1 else{stop("请先按显示方向导出正向副本")}
 return image
}
let space=CGColorSpace(name:CGColorSpace.sRGB)!
// Read-only comparison of diffuse light, transition and shadow samples.
func lightness(_ image:CGImage,_ x:Int,_ y:Int,_ radius:Int)->Double {
 let size=2*radius+1
 guard x>=radius,y>=radius,x<w-radius,y<h-radius,
 let crop=image.cropping(to:CGRect(x:x-radius,y:y-radius,width:size,height:size)),
 let c=CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:4*size,space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else{stop("采样超出范围")}
 c.draw(crop,in:CGRect(x:0,y:0,width:size,height:size))
 let p=c.data!.assumingMemoryBound(to:UInt8.self)
 func linear(_ u:UInt8)->Double{
  let t=Double(u)/255
  return t<=0.04045 ? t/12.92 : pow((t+0.055)/1.055,2.4)
 }
 var values=[Double]()
 for k in stride(from:0,to:4*size*size,by:4){
  let y=0.2126*linear(p[k])+0.7152*linear(p[k+1])+0.0722*linear(p[k+2])
  values.append(y>0.008856 ? 116*cbrt(y)-16 : 903.3*y)
 }
 return values.sorted()[values.count/2]
}
func check(_ a:[Double],_ b:[Double])->String{
 let gaps=[(0,2),(0,1),(1,2)]
 if a[0]-a[2]<8 || a[0]<=a[1] || a[1]<=a[2]{return "原片反差弱或选点不顺，目视判断"}
 for (i,j) in gaps{
  let old=a[i]-a[j],now=b[i]-b[j]
  if now<=0 || (old-now>=3 && now<old*0.85){return "明暗层次压缩或反转，复核"}
 }
 return "未触发提示，仍需目视判断"
}
if args.count==2 && args[1]=="--test"{
 let a=[78.0,51,23]
 precondition(check(a,a).hasPrefix("未"))
 precondition(check(a,[78,51,42]).hasPrefix("明暗"))
 precondition(check(a,[78,34,23]).hasPrefix("明暗"))
 precondition(check([42,41,40],a).hasPrefix("原片"))
 print("OK");exit(0)
}
guard args.count>=11,(args.count-3)%8==0 else{stop("depth before.jpg final.jpg name radius lightX lightY midX midY shadowX shadowY [...]")}
let base=load(args[1]),final=load(args[2]),w=base.width,h=base.height
guard w==final.width,h==final.height else{stop("尺寸不一致，请先对齐构图")}
for i in stride(from:3,to:args.count,by:8){
 let p=args[(i+1)...(i+7)].compactMap{Int($0)}
 guard p.count==7,(1...128).contains(p[0]) else{stop("使用整数像素，半径为 1 至 128")}
 func sample(_ im:CGImage)->[Double]{[1,3,5].map{lightness(im,p[$0],p[$0+1],p[0])}}
 let a=sample(base),b=sample(final)
 func fmt(_ v:[Double])->String{v.map{String(format:"%.1f",$0)}.joined(separator:" / ")}
 print(args[i],"L*",fmt(a),"→",fmt(b),check(a,b))
}
