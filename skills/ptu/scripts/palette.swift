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
// Diffuse patch medians, sRGB to CIELAB (D65).
func palette(_ image:CGImage,_ x:Int,_ y:Int,_ radius:Int)->String {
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
 func f(_ t:Double)->Double{t>216.0/24389 ? cbrt(t) : (24389*t/27+16)/116}
 var rows=[[Double]](repeating:[],count:6),clip=0
 for k in stride(from:0,to:4*size*size,by:4){
  let u=linear(p[k]),v=linear(p[k+1]),b=linear(p[k+2])
  if max(p[k],p[k+1],p[k+2])>=252 || min(p[k],p[k+1],p[k+2])<=3{clip+=1}
  let X=f((0.4124564*u+0.3575761*v+0.1804375*b)/0.95047)
  let Y=f(0.2126729*u+0.7151522*v+0.072175*b)
  let Z=f((0.0193339*u+0.119192*v+0.9503041*b)/1.08883)
  let a=[Double(p[k]),Double(p[k+1]),Double(p[k+2]),116*Y-16,500*(X-Y),200*(Y-Z)]
  for i in 0..<6{rows[i].append(a[i])}
 }
 let m=rows.map{$0.sorted()[size*size/2]}
 let spread=rows[3].map{abs($0-m[3])}.sorted()[size*size/2]
 return String(format:"RGB %.0f %.0f %.0f  Lab %.1f %.1f %.1f",m[0],m[1],m[2],m[3],m[4],m[5])+(clip*10>size*size || spread>4 ? " 检查取样范围":"")
}
guard args.count>=6,(args.count-3)%3==0,let r=Int(args[2]),(1...128).contains(r) else{stop("palette.swift image.jpg radius label x y [label x y ...]")}
let im=load(args[1]),w=im.width,h=im.height
for k in stride(from:3,to:args.count,by:3){
 guard let x=Int(args[k+1]),let y=Int(args[k+2]) else{stop("需要整数像素坐标")}
 print(args[k],palette(im,x,y,r))
}
