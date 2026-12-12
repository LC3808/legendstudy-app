import Foundation
import Vision
import AppKit
let manifest=try JSONSerialization.jsonObject(with:Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[1]))) as! [[String:Any]]
let root=URL(fileURLWithPath:CommandLine.arguments[2]);let out=URL(fileURLWithPath:CommandLine.arguments[3]);try FileManager.default.createDirectory(at:out,withIntermediateDirectories:true)
for r in manifest {
 let name=r["file"] as! String;let dest=out.appendingPathComponent(name+".json");if FileManager.default.fileExists(atPath:dest.path){continue}
 let req=VNRecognizeTextRequest();req.recognitionLevel = .accurate;req.recognitionLanguages=["ko-KR","en-US"];req.usesLanguageCorrection=false
 do {try VNImageRequestHandler(url:root.appendingPathComponent(name)).perform([req]);let a=(req.results ?? []).map{v -> [String:Any] in let b=v.boundingBox;return ["text":v.topCandidates(1).first?.string ?? "","x":b.minX,"y":b.minY,"w":b.width,"h":b.height]};try JSONSerialization.data(withJSONObject:a,options:[.sortedKeys]).write(to:dest)} catch {print(name,error)}
}
print("OCR completed")
