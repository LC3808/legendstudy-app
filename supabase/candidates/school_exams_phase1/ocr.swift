import Foundation
import Vision
let request = VNRecognizeTextRequest()
request.recognitionLevel = .accurate
request.recognitionLanguages = ["ko-KR", "en-US"]
request.usesLanguageCorrection = false
try VNImageRequestHandler(url: URL(fileURLWithPath: CommandLine.arguments[1])).perform([request])
var lines = [[String:Any]]()
for line in request.results ?? [] {
    if let text = line.topCandidates(1).first { let r = line.boundingBox
        lines.append(["text":text.string, "bounds":[r.minX,1-r.maxY,r.maxX,1-r.minY]]) }
}

FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject:lines))
