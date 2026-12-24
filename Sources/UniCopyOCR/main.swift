import Foundation
import ImageIO
import UniCopyCore

// Vision and Core ML sometimes print notes to standard output, which made the answer
// unreadable. Keep the real output for the answer and send everything else to stderr.
let answer = FileHandle(fileDescriptor: dup(STDOUT_FILENO), closeOnDealloc: true)
dup2(STDERR_FILENO, STDOUT_FILENO)

// One image per process. Exit to release the recognition engine's allocations.
let result: OCRResult = autoreleasepool {
    let data = FileHandle.standardInput.readDataToEndOfFile()
    guard data.count <= 80_000_000,
          let source = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
          image.width <= 4096, image.height <= 4096 else {
        return OCRResult(error: "This capture is too large or could not be read.")
    }
    do { return OCRResult(text: try OCRService.recognize(image,
        correctLanguage: CommandLine.arguments.contains("--correct-language"),
        automaticLanguage: CommandLine.arguments.contains("--auto-language")),
        // Codes are a bonus: if that pass fails, still return the text.
        codes: (try? OCRService.detectCodes(image)) ?? []) }
    catch { return OCRResult(error: error.localizedDescription) }
}
answer.write(try JSONEncoder().encode(result))
