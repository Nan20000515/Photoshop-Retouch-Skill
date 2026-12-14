import AppKit
// Compare protected features in registered full-size exports. No retouching.
func stop(_ s:String)->Never{FileHandle.standardError.write(Data((s+"\n").utf8));exit(1)}
let args=CommandLine.arguments
guard args.count>=7,(args.count-4)%3==0 else{stop("structure.swift before.jpg final.jpg review.html name x y [name x y ...]")}
let dest=URL(fileURLWithPath:args[3])
guard dest.pathExtension=="html",!FileManager.default.fileExists(atPath:dest.path) else{stop("请使用新的 HTML 路径")}
func load(_ p:String)->CGImage{
 guard let source=CGImageSourceCreateWithURL(URL(fileURLWithPath:p) as CFURL,nil),
 let image=CGImageSourceCreateImageAtIndex(source,0,nil) else{stop("图像读取失败")}
 let meta=CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [CFString:Any]
 guard (meta?[kCGImagePropertyOrientation] as? Int ?? 1)==1 else{stop("请先按显示方向导出正向副本")}
 return image
}
let base=load(args[1]),final=load(args[2]),w=base.width,h=base.height
guard w==final.width,h==final.height else{stop("尺寸不一致，请先对齐构图")}
let space=CGColorSpace(name:CGColorSpace.sRGB)!
func patch(_ im:CGImage,_ x:Int,_ y:Int)->[Double]{
 let rect=CGRect(x:x-52,y:y-52,width:105,height:105)
 guard let part=im.cropping(to:rect),let c=CGContext(data:nil,width:105,height:105,bitsPerComponent:8,bytesPerRow:420,space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else{stop("无法读取采样区")}
 c.draw(part,in:CGRect(x:0,y:0,width:105,height:105))
 let p=c.data!.assumingMemoryBound(to:UInt8.self)
 return (0..<(105*105)).map{Double(p[4*$0+1])}
}
func measure(_ a:[Double],_ b:[Double])->String{
 var offsets=[Int]()
 for j in stride(from:16,through:88,by:2){for i in stride(from:16,through:88,by:2){offsets.append(j*105+i)}}
 let n=Double(offsets.count),mean=offsets.reduce(0.0){$0+a[$1]}/n
 let energy=offsets.reduce(0.0){$0+pow(a[$1]-mean,2)}
 if energy<9*n{return "低纹理，目视复核"}
 var best = -2.0,dx=0,dy=0,zero = -2.0
 for y in -16...16{for x in -16...16{
 var xy=0.0,sum=0.0,sq=0.0
 for k in offsets{let z=b[k+105*y+x];xy+=(a[k]-mean)*z;sum+=z;sq+=z*z}
 let corr=xy/sqrt(energy*max(0.001,sq-sum*sum/n))
 if x==0 && y==0{zero=corr}
 if corr>best{best=corr;dx=x;dy=y}
 }}
 if best<0.92 || abs(dx)==16 || abs(dy)==16{return "匹配不稳，目视复核"}
 if dx==0 && dy==0{
 var peak=0.0
 for y in 17...87{for x in 17...87{
 let k=y*105+x
 for s in [1,105]{peak=max(peak,abs((a[k+s]-a[k-s])-(b[k+s]-b[k-s])))}
 }}
 return peak>28 ? "局部边缘变化，放大复核" : "采样区未检出明显偏移"
 }
 if best-zero<0.004{return "匹配接近，目视复核"}
 return "复核偏移 (\(dx), \(dy)) px"
}
func embed(_ image:CGImage)->String{
 let rep=NSBitmapImageRep(cgImage:image)
 guard let data=rep.representation(using:.jpeg,properties:[.compressionFactor:0.98]) else{stop("预览编码失败")}
 return "data:image/jpeg;base64,"+data.base64EncodedString()
}
var marks=[[String:Any]]()
for i in stride(from:4,to:args.count,by:3){
 guard let x=Int(args[i+1]),let y=Int(args[i+2]),x>=52,y>=52,x<w-52,y<h-52 else{stop("采样点需在画面内，距边缘至少 52 像素")}
 let result=measure(patch(base,x,y),patch(final,x,y))
 print(args[i],x,y,result)
 marks.append(["name":args[i],"x":x,"y":y,"status":result])
}
let json=String(data:try JSONSerialization.data(withJSONObject:marks),encoding:.utf8)!.replacingOccurrences(of:"<",with:"\\u003c")
let page="""
<!doctype html><meta charset="utf-8"><title>人像结构检查</title>
<style>body{background:#161c1b;color:white;font:16px system-ui;margin:2%}button{padding:9px;margin:3px;background:#35463e;color:white;border:0;border-radius:4px}button:hover,button.active{background:#26755c}main{display:flex;gap:1%}section{width:49%}canvas{width:100%;display:block;margin-top:8px}p{color:#c6ddd1}</style>
<h2>人像结构检查</h2><p>左侧为基准，右侧为成片。按住空格可在右侧查看基准。采样只检查局部纹理位置和边缘变化，需另查接缝、轮廓和关节。</p>
<nav></nav><p id="statusLine"></p><main><section>基准<canvas></canvas></section><section>成片<canvas></canvas></section></main>
<script>
const pts=\(json), images=[new Image(),new Image()], canvases=document.querySelectorAll('canvas');
let selected=null,held=false;
function draw(){
 if(!images.every(im=>im.naturalWidth))return;
 canvases.forEach((c,i)=>{
 const im=images[held?0:i], w=im.naturalWidth,h=im.naturalHeight;
 const side=Math.min(620,w,h),s=Math.min(1,1400/Math.max(w,h));
 c.width=selected?side:Math.round(w*s);c.height=selected?side:Math.round(h*s);
 const ctx=c.getContext('2d');
 if(selected)ctx.drawImage(im,Math.max(0,Math.min(w-side,selected.x-side/2)),Math.max(0,Math.min(h-side,selected.y-side/2)),side,side,0,0,side,side);
 else ctx.drawImage(im,0,0,c.width,c.height)
 });
 document.querySelector('#statusLine').textContent=selected?selected.name+' · '+selected.status:'全图检查重心、头肩比例与四肢走向';
}
for(const p of [null,...pts]){const btn=document.createElement('button');btn.textContent=p?p.name:'全图';btn.onclick=()=>{selected=p;document.querySelectorAll('button').forEach(b=>b.classList.toggle('active',b===btn));btn.blur();draw()};document.querySelector('nav').append(btn)}
images.forEach(im=>im.onload=draw);images[0].src='\(embed(base))';images[1].src='\(embed(final))';
onkeydown=e=>{if(e.code==='Space'){e.preventDefault();if(!held){held=true;draw()}}};onkeyup=onblur=()=>{held=false;draw()};
</script>
"""
try Data(page.utf8).write(to:dest,options:.withoutOverwriting)
