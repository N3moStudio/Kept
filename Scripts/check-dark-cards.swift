import Foundation
import CoreGraphics
import ImageIO

enum CaptureError: Error { case missing }
let input = URL(fileURLWithPath: CommandLine.arguments[1])
guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
      let img = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw CaptureError.missing }
let w = img.width, h = img.height
let colors: [(String, Int, Int, Int)] = [("paper",20,19,15),("cards",28,26,22),("purple",179,134,228),("mint",81,180,141),("blue",97,163,230)]
let mem = UnsafeMutablePointer<UInt8>.allocate(capacity: w*h*4)
defer { mem.deallocate() }
let ctx = CGContext(data: mem, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
print("Capture dimensions", w, h)
var firstTitle = w
for y in (h*13/100)..<(h*17/100) {
    for x in 0..<w {
        let i = (y*w+x)*4
        if mem[i] > 220 && mem[i+1] > 220 && mem[i+2] > 205 { firstTitle = min(firstTitle, x) }
    }
}
print("Left edge of title", firstTitle)
for (name,r,g,b) in colors {
    var n = 0
    var visible = 0
    var minY = h, maxY = 0
    for y in 0..<h {
        for x in 0..<w {
            let i = (y*w+x)*4
            if abs(Int(mem[i])-r) <= 1 && abs(Int(mem[i+1])-g) <= 1 && abs(Int(mem[i+2])-b) <= 1 {
                n += 1
                if y*100 < 90*h && x*4>w { visible += 1 }
                minY = min(minY,y)
                maxY = max(maxY,y)
            }
        }
    }
    print("Sample", name, "total", n, "visible right of labels and above tabs", visible, "y span", minY, maxY)
    if visible < w*h/350 { throw CaptureError.missing }
}
