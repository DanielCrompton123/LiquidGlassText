//
//  TextHelper.swift
//  LiquidGlassText
//
//  Created by Daniel Crompton on 9/6/25.
//

import SwiftUI
import CoreText


struct TextHelper {
    private init() { }

    static func path(for string: NSAttributedString) -> Path {
        let line = CTLineCreateWithAttributedString(string)
        let runs = CTLineGetGlyphRuns(line) as NSArray

        let outputPath = CGMutablePath()
        var ctFont: CTFont?

        for i in 0..<CFArrayGetCount(runs) {
            let run = unsafeBitCast(CFArrayGetValueAtIndex(runs, i), to: CTRun.self)
            let attributes = CTRunGetAttributes(run) as NSDictionary
            // This conditional downcast will always succeed if the key is present, as CTFont is toll-free bridged.
            // The as? avoids a crash if the attribute is missing; the warning can be ignored.
            let key = kCTFontAttributeName as NSAttributedString.Key
            guard let anyCTFont = attributes[key] else {
                print("[LiquidGlassText] Missing font attribute in run attributes: \(attributes)")
                continue
            }
            ctFont = anyCTFont as! CTFont

            let glyphCount = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: glyphCount)
            var positions = [CGPoint](repeating: .zero, count: glyphCount)

            CTRunGetGlyphs(run, CFRangeMake(0, 0), &glyphs)
            CTRunGetPositions(run, CFRangeMake(0, 0), &positions)

            for j in 0..<glyphCount {
                if let glyphPath = CTFontCreatePathForGlyph(ctFont!, glyphs[j], nil) {
                    let position = positions[j]
                    let transform = CGAffineTransform(translationX: position.x, y: position.y)
                    outputPath.addPath(glyphPath, transform: transform)
                }
            }
        }

        let swiftUIPath = Path(outputPath)
        let bounds = swiftUIPath.boundingRect

        // Get font metrics for consistent positioning
        let ascender = ctFont.map { CTFontGetAscent($0) } ?? bounds.maxY

        // Flip vertically and position relative to font ascender (not glyph bounds).
        // This ensures the baseline is at a consistent position regardless of glyph content.
        // - In CoreText: baseline is y=0, ascenders are positive, descenders are negative
        // - After flip: baseline should be at y=ascender from top of frame
        let flipped = swiftUIPath.applying(
            CGAffineTransform(scaleX: 1, y: -1)
                .translatedBy(x: -bounds.origin.x, y: -ascender)
        )
        return flipped
    }
}

// MARK: Text helper text
#Preview("TextHelper test") {
    TextHelper.path(for: NSAttributedString(string: "16:49", attributes: [.font: UXFont.boldSystemFont(ofSize: 70)]))
        .fill(.black)
}
