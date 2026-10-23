import AppKit
import AVFoundation
import ImageIO
import PlayerKit

/// Loads and caches cover art (embedded picture first, then folder images), downsampled for the grid.
final class ArtworkLoader {
    static let shared = ArtworkLoader()
    private let cache = NSCache<NSString, NSImage>()
    private let colorCache = NSCache<NSString, NSColor>()

    init() { cache.countLimit = 600 }

    func image(forTrackPath path: String, maxPixel: Int) async -> NSImage? {
        let key = "\(path)#\(maxPixel)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let image = await Task.detached(priority: .userInitiated) {
            await Self.load(path: path, maxPixel: maxPixel)
        }.value
        if let image { cache.setObject(image, forKey: key) }
        return image
    }

    func accent(forTrackPath path: String) async -> NSColor? {
        if let c = colorCache.object(forKey: path as NSString) { return c }
        guard let img = await image(forTrackPath: path, maxPixel: 48),
              let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let c = Self.dominantColor(cg)
        if let c { colorCache.setObject(c, forKey: path as NSString) }
        return c
    }

    private static func load(path: String, maxPixel: Int) async -> NSImage? {
        let url = URL(fileURLWithPath: path)
        var data: Data?
        if url.pathExtension.lowercased() == "flac" {
            data = (try? FLACMetadata.parse(url: url))?.pictureData
        } else {
            data = await embeddedArtwork(url)
        }
        if data == nil { data = folderArtwork(url.deletingLastPathComponent()) }
        guard let data, let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
    }

    private static func embeddedArtwork(_ url: URL) async -> Data? {
        let asset = AVURLAsset(url: url)
        guard let items = try? await asset.load(.commonMetadata) else { return nil }
        for item in items where item.commonKey == .commonKeyArtwork {
            if let d = try? await item.load(.dataValue) { return d }
        }
        return nil
    }

    private static func folderArtwork(_ dir: URL) -> Data? {
        let names = ["cover", "folder", "front", "album", "artwork"]
        let exts = ["jpg", "jpeg", "png", "webp"]
        let files = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        for n in names {
            for f in files where f.lowercased().hasPrefix(n) && exts.contains((f as NSString).pathExtension.lowercased()) {
                return try? Data(contentsOf: dir.appendingPathComponent(f))
            }
        }
        return nil
    }

    /// Dominant saturated colour: quantise to 4 bits/channel, weight by saturation.
    private static func dominantColor(_ cg: CGImage) -> NSColor? {
        let w = 16, h = 16
        var px = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var buckets: [Int: (score: Double, r: Double, g: Double, b: Double)] = [:]
        for i in 0..<(w * h) {
            let r = Double(px[i * 4]) / 255, g = Double(px[i * 4 + 1]) / 255, b = Double(px[i * 4 + 2]) / 255
            let mx = max(r, g, b), mn = min(r, g, b)
            let sat = mx == 0 ? 0 : (mx - mn) / mx
            let weight = 0.15 + sat * mx
            let key = (Int(r * 7.99) << 6) | (Int(g * 7.99) << 3) | Int(b * 7.99)
            var e = buckets[key] ?? (0, 0, 0, 0)
            e.score += weight; e.r += r * weight; e.g += g * weight; e.b += b * weight
            buckets[key] = e
        }
        guard let best = buckets.values.max(by: { $0.score < $1.score }), best.score > 0 else { return nil }
        return NSColor(red: best.r / best.score, green: best.g / best.score, blue: best.b / best.score, alpha: 1)
    }
}
