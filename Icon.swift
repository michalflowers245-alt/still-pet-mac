import AppKit
let source = NSImage(contentsOfFile: CommandLine.arguments[1])!
let dir = URL(fileURLWithPath:CommandLine.arguments[2])
for n in [16,32,128,256,512] {
    for scale in [1,2] {
        let k = n*scale
        let ctx = CGContext(data:nil,width:k,height:k,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.interpolationQuality = .high
        let s = source.size
        let ratio = CGFloat(k)*0.93/max(s.width,s.height)
        let w = s.width*ratio, h = s.height*ratio
        ctx.draw(source.cgImage(forProposedRect:nil,context:nil,hints:nil)!,in:CGRect(x:(CGFloat(k)-w)/2,y:(CGFloat(k)-h)/2,width:w,height:h))
        let rep = NSBitmapImageRep(cgImage:ctx.makeImage()!)
        let name = "icon_\(n)x\(n)" + (scale==2 ? "@2x":"") + ".png"
        try rep.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(name))
    }
}
