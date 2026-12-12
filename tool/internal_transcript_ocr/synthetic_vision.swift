import AppKit
import Vision
import Foundation

// Offline synthetic fixture. No user records or network. macOS Vision evidence
// is not an iOS/Android device acceptance result.
let output=CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath:output,withIntermediateDirectories:true)
let composite=CommandLine.arguments.contains("--composite")
let width=composite ? 2200 : 1600,height=1000
let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:width,pixelsHigh:height,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
NSColor.white.setFill();NSRect(x:0,y:0,width:width,height:height).fill()
let font=NSFont(name:"AppleSDGothicNeo-Regular",size:32)!
let attributes:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:NSColor.black]
let lines:[[String]]=composite ? [
 ["합성 성적표 — 실제 학생 자료 아님"],
 ["교과","과목","학점","원점수/과목평균(표준편차)","성취도(수강자수)","석차등급"],
 ["국어","국어","3","85/70.2(10.5)","B(120)","2"],
 ["수학","수학","4","91/68.4(15.2)","A(120)","1"],
 ["영어","영어","3","78/65.7(11.1)","C(118)","3"]] : [
 ["합성 성적표 — 실제 학생 자료 아님"],
 ["교과","과목","학점","원점수","평균","표준편차","성취도","수강자수","석차등급"],
 ["국어","국어","3","85","70.2","10.5","B","120","2"],
 ["수학","수학","4","91","68.4","15.2","A","120","1"],
 ["영어","영어","3","78","65.7","11.1","C","118","3"]]
for (row,cells) in lines.enumerated(){for (column,text) in cells.enumerated(){(text as NSString).draw(at:NSPoint(x:composite ? [30,230,430,630,1430,1900][column] : 30+column*170,y:height-100-row*140),withAttributes:attributes)}}
NSGraphicsContext.restoreGraphicsState()
let png=bitmap.representation(using:.png,properties:[:])!
try png.write(to:URL(fileURLWithPath:output+"/synthetic-table.png"))
let image=NSImage(size:NSSize(width:width,height:height));image.addRepresentation(bitmap)
let view=NSImageView(frame:NSRect(x:0,y:0,width:width,height:height));view.image=image
try view.dataWithPDF(inside:view.bounds).write(to:URL(fileURLWithPath:output+"/synthetic-table.pdf"))
let request=VNRecognizeTextRequest();request.recognitionLevel = .accurate;request.usesLanguageCorrection=false;request.recognitionLanguages=["ko-KR","en-US"]
try VNImageRequestHandler(data:png,options:[:]).perform([request])
var cells:[[String:Any]]=[]
let tokenPattern=try NSRegularExpression(pattern:"\\S+")
for observation in request.results ?? []{
 guard let candidate=observation.topCandidates(1).first else{continue}
 let text=candidate.string
 for match in tokenPattern.matches(in:text,range:NSRange(text.startIndex...,in:text)){
  guard let range=Range(match.range,in:text),let token=try? candidate.boundingBox(for:range) else{continue}
  let word=String(text[range])
  let b=token.boundingBox
  cells.append(["text":word,"left":b.minX,"top":1-b.maxY,"right":b.maxX,"bottom":1-b.minY,"confidence":candidate.confidence,"confidenceScope":"line"])
 }
}
let outputValue:[String:Any]=["synthetic":true,"actual_ocr":true,"engine":"macos-vision-token-boxes-v1","coordinateSpace":"upright-png-top-left","width":width,"height":height,"cells":cells,"limitation":"Synthetic print only; real student handwriting/photo, iOS and Android OCR not tested"]
try JSONSerialization.data(withJSONObject:outputValue,options:[.prettyPrinted,.sortedKeys]).write(to:URL(fileURLWithPath:output+"/vision-observed.json"))
print("synthetic macOS OCR observed \(cells.count) actual token boxes")
