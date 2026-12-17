#!/bin/bash
# Builds Resources/AppIcon.icns and AppIcon-1024.png: the painted background in
# Resources/icon-background.png with the real CheeksOutline, cheeks full, in white.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
background="$root/Resources/icon-background.png"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

[[ -f "$background" ]] || { echo "Missing $background." >&2; exit 1; }

cat > "$work/main.swift" <<'SWIFT'
import AppKit
import SwiftUI

// Apple's macOS icon grid: an 824 pt body on a 1024 canvas, continuous corners.
let canvas = 1024.0, body = 824.0, cornerRadius = 185.4
let faceWidth = body * 0.68

let arguments = CommandLine.arguments
guard let background = NSImage(contentsOfFile: arguments[1])?.cgImage(forProposedRect: nil, context: nil, hints: nil)
else { fatalError("Cannot read \(arguments[1])") }

func icon(pixels: Int) -> CGImage {
    let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    context.scaleBy(x: Double(pixels) / canvas, y: Double(pixels) / canvas)
    let tile = CGRect(x: (canvas - body) / 2, y: (canvas - body) / 2, width: body, height: body)

    context.saveGState()
    context.addPath(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).path(in: tile).cgPath)
    context.clip()
    context.draw(background, in: tile)
    context.restoreGState()

    // CheeksOutline counts y downward.
    context.translateBy(x: 0, y: canvas)
    context.scaleBy(x: 1, y: -1)
    let faceHeight = faceWidth * CheeksOutline.canvas.height / CheeksOutline.canvas.width
    let face = CGRect(x: (canvas - faceWidth) / 2, y: (canvas - faceHeight) / 2, width: faceWidth, height: faceHeight)
    context.addPath(CheeksOutline.path(in: face, fullness: 1))
    context.setFillColor(.white)
    context.fillPath()
    return context.makeImage()!
}

// No 16 or 32 pt: macOS 27 fails to recognise the tile shape that small and puts it
// on a grey plate. Without them it scales the 128 down, which it does recognise.
for points in [128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        let png = NSBitmapImageRep(cgImage: icon(pixels: points * scale)).representation(using: .png, properties: [:])!
        try png.write(to: URL(fileURLWithPath: arguments[2]).appending(path: name))
    }
}
SWIFT

mkdir "$work/AppIcon.iconset"
swiftc -swift-version 6 -o "$work/compose" "$work/main.swift" "$root/Sources/CheeksMark/CheeksOutline.swift"
"$work/compose" "$background" "$work/AppIcon.iconset"
iconutil -c icns -o "$root/Resources/AppIcon.icns" "$work/AppIcon.iconset"
cp "$work/AppIcon.iconset/icon_512x512@2x.png" "$root/Resources/AppIcon-1024.png"
echo "Wrote Resources/AppIcon.icns and Resources/AppIcon-1024.png"
