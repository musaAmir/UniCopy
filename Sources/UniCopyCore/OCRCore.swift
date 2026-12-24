import Foundation
import Vision
import CoreGraphics

public enum CaptureGeometry {
    public static func selection(from start: CGPoint, to end: CGPoint, bounds: CGRect) -> CGRect? {
        let rect = CGRect(x: min(start.x,end.x), y: min(start.y,end.y), width: abs(end.x-start.x), height: abs(end.y-start.y)).intersection(bounds)
        return !rect.isNull && rect.width >= 5 && rect.height >= 5 ? rect : nil
    }
    /// The display under the pointer. At the very top of a screen the pointer sits exactly on
    /// `maxY`, which `CGRect.contains` leaves out, so that edge counts as inside here.
    public static func displayIndex(at point: CGPoint, frames: [CGRect]) -> Int? {
        frames.firstIndex { point.x >= $0.minX && point.x < $0.maxX && point.y > $0.minY && point.y <= $0.maxY }
            ?? frames.firstIndex { $0.contains(point) }
    }
    public static func sourceRect(selection: CGRect, screenHeight: CGFloat) -> CGRect {
        CGRect(x: selection.minX, y: screenHeight - selection.maxY, width: selection.width, height: selection.height)
    }
    public static func pixelSize(points: CGSize, scale: CGFloat) -> CGSize {
        let ratio = min(scale, 4096 / max(1, points.width, points.height))
        return CGSize(width: max(1, (points.width * ratio).rounded()), height: max(1, (points.height * ratio).rounded()))
    }
}

public struct OCRResult: Codable {
    public let text: String
    /// Payloads of QR codes and barcodes in the capture, in Vision's order.
    public let codes: [String]?
    public let error: String?
    public init(text: String = "", codes: [String] = [], error: String? = nil) { self.text = text; self.codes = codes; self.error = error }
}

public enum OCRService {
    public static func recognize(_ image: CGImage, correctLanguage: Bool = false, automaticLanguage: Bool = false) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = automaticLanguage
        if !automaticLanguage {
            let supported = try request.supportedRecognitionLanguages()
            let languages = Self.languages(preferred: Locale.preferredLanguages, supported: supported)
            if !languages.isEmpty { request.recognitionLanguages = languages }
        }
        request.usesLanguageCorrection = correctLanguage
        try VNImageRequestHandler(cgImage: image).perform([request])
        // Vision's observation order preserves its detected reading order; avoid a naive Y sort
        // which can interleave neighbouring columns and lines with slightly different baselines.
        let text = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        return String(text.prefix(200_000)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    /// The Mac's first two supported languages, and always English. "zh-Hant-TW" must find
    /// "zh-Hant" rather than the first Chinese entry, so longer shared prefixes win.
    static func languages(preferred: [String], supported: [String]) -> [String] {
        func match(_ language: String) -> String? {
            var parts = language.split(separator: "-")
            while !parts.isEmpty {
                let prefix = parts.joined(separator: "-")
                if let found = supported.first(where: { $0 == prefix || $0.hasPrefix(prefix + "-") }) { return found }
                parts.removeLast()
            }
            return nil
        }
        var result: [String] = []
        for language in preferred.compactMap(match) where !result.contains(language) && result.count < 2 { result.append(language) }
        if let english = match("en-US"), !result.contains(where: { $0.hasPrefix("en") }) { result.append(english) }
        return result
    }
    public static func detectCodes(_ image: CGImage) throws -> [String] {
        let request = VNDetectBarcodesRequest()
        try VNImageRequestHandler(cgImage: image).perform([request])
        var codes: [String] = []
        for payload in (request.results ?? []).compactMap({ $0.payloadStringValue?.trimmingCharacters(in: .whitespacesAndNewlines) }) where !payload.isEmpty && !codes.contains(payload) {
            codes.append(String(payload.prefix(10_000)))
        }
        return Array(codes.prefix(20))
    }
}
