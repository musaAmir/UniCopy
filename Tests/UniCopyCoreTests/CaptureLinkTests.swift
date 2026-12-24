import XCTest
@testable import UniCopyCore

final class CaptureLinkTests: XCTestCase {
    func testFindsTheFirstWebLink() {
        let link = CaptureLink(codes: ["B-12", "https://example.com/a?b=c", "https://other.example"])
        XCTAssertEqual(link?.url.absoluteString, "https://example.com/a?b=c")
        XCTAssertEqual(link?.menuTitle, "Open Link: example.com")
        XCTAssertEqual(CaptureLink(codes: ["HTTP://Example.com"])?.url.scheme?.lowercased(), "http")
    }
    func testIgnoresEverythingThatIsNotAPlainWebLink() {
        for code in ["", "7310865004703", "WIFI:S:Home;T:WPA;P:secret;;", "tel:+4612345", "mailto:a@example.com",
                     "file:///etc/passwd", "javascript:alert(1)", "https://", "https://bank.example@evil.example/"] {
            XCTAssertNil(CaptureLink(codes: [code]), code)
        }
        XCTAssertNil(CaptureLink(codes: []))
    }
}
