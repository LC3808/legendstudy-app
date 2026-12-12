import AuthenticationServices
import Flutter
import UIKit
import Vision
import ImageIO
import Darwin
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private let kakaoWebAuth = KakaoWebAuthSession()
  private var pdfReply: FlutterResult?
  private var pdfFolder: URL?
  private var pdfBytes: Data?

  private func finishPdf(_ value: Any) {
    let reply = pdfReply
    if let folder = pdfFolder { try? FileManager.default.removeItem(at: folder) }
    pdfReply = nil; pdfFolder = nil; pdfBytes = nil
    reply?(value)
  }
  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finishPdf(false) }
  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let url = urls.first, let expected = pdfBytes else {
      finishPdf(FlutterError(code: "SAVE_FAILED", message: "Unable to verify saved PDF", details: nil)); return
    }
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    do {
      guard try Data(contentsOf: url) == expected else { throw NSError(domain: "PdfSave", code: 1) }
      finishPdf(true)
    } catch { finishPdf(FlutterError(code: "SAVE_FAILED", message: "Unable to verify saved PDF", details: nil)) }
  }

  private let processClockIdentity = "process:" + UUID().uuidString

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    configureChannels(binaryMessenger: engineBridge.applicationRegistrar.messenger())
  }

  private func configureChannels(binaryMessenger: FlutterBinaryMessenger) {
    let inviteShare = FlutterMethodChannel(name: "com.legendstudy.app/invite-share", binaryMessenger: binaryMessenger)
    inviteShare.setMethodCallHandler { call, result in
      guard call.method == "share" else { result(FlutterMethodNotImplemented); return }
      guard let url = call.arguments as? String,
        url.range(of: "^https://lab\\.legendstudy\\.com/invite/\\?t=[0-9a-f]{64}$", options: .regularExpression) != nil,
        var presenter = UIApplication.shared.connectedScenes
          .compactMap({ $0 as? UIWindowScene })
          .filter({ $0.activationState == .foregroundActive })
          .flatMap({ $0.windows })
          .first(where: { $0.isKeyWindow })?.rootViewController else {
        result(FlutterError(code: "SHARE_FAILED", message: "Sharing unavailable", details: nil)); return
      }
      while let presented = presenter.presentedViewController { presenter = presented }
      let text = "레전드스터디+ 앱에서 함께 공부해요!\n\n친구 초대: \(url)\n\niPhone 앱 설치: https://apps.apple.com/app/id6820826957\nAndroid 앱 설치: https://play.google.com/store/apps/details?id=com.legendstudy.app"
      let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
      sheet.popoverPresentationController?.sourceView = presenter.view
      sheet.popoverPresentationController?.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
      presenter.present(sheet, animated: true) { result(nil) }
    }

    let webAuth = FlutterMethodChannel(name: "com.legendstudy.app/web-auth", binaryMessenger: binaryMessenger)
    webAuth.setMethodCallHandler { [weak self] call, result in
      guard call.method == "authenticate" else { result(FlutterMethodNotImplemented); return }
      guard let self = self else {
        result(FlutterError(code: "AUTH_UNAVAILABLE", message: "Authentication unavailable", details: nil)); return
      }
      self.kakaoWebAuth.authenticate(call.arguments, result: result)
    }
    let ocr = FlutterMethodChannel(name: "com.legendstudy.app/answer-ocr", binaryMessenger: binaryMessenger)
    ocr.setMethodCallHandler { call, result in
      guard call.method == "recognize" || call.method == "recognizeTable" else { result(FlutterMethodNotImplemented); return }
      guard let args = call.arguments as? [String: Any],
            let typed = args["bytes"] as? FlutterStandardTypedData,
            !typed.data.isEmpty, typed.data.count <= 20971520 else {
        result(FlutterError(code: "INVALID_IMAGE", message: "Invalid image", details: nil)); return
      }
      let table = call.method == "recognizeTable"
      if table && !typed.data.starts(with: [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]) {
        result(FlutterError(code: "INVALID_IMAGE", message: "Upright PNG required", details: nil)); return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          guard let source = CGImageSourceCreateWithData(typed.data as CFData, nil),
                let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                let width = props[kCGImagePropertyPixelWidth] as? Int,
                let height = props[kCGImagePropertyPixelHeight] as? Int,
                width > 0, height > 0, Double(width) * Double(height) <= 20000000 else {
            throw NSError(domain: "OCR", code: 1)
          }
          let request = VNRecognizeTextRequest()
          request.recognitionLevel = .accurate
          request.usesLanguageCorrection = false
          let languages = try request.supportedRecognitionLanguages()
          guard languages.contains("ko-KR") else { throw NSError(domain: "OCR", code: 2) }
          request.recognitionLanguages = ["ko-KR", "en-US"]
          try VNImageRequestHandler(data: typed.data, options: [:]).perform([request])
          let lines: [[String: Any]] = (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            return ["text": text, "top": 1 - observation.boundingBox.maxY, "height": observation.boundingBox.height]
          }
          if table {
            var cells: [[String: Any]] = []
            let tokenPattern = try NSRegularExpression(pattern: "\\S+")
            for observation in request.results ?? [] {
              guard let candidate = observation.topCandidates(1).first else { continue }
              let text = candidate.string
              // Vision computes each actual token's box. Never divide a line box by string length.
              // Preserve punctuation in composite fields such as 85/70.2(10.5).
              for match in tokenPattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                guard let range = Range(match.range, in: text),
                      let token = try? candidate.boundingBox(for: range) else { continue }
                let word = String(text[range])
                let box = token.boundingBox
                let left = box.minX, top = 1 - box.maxY, right = box.maxX, bottom = 1 - box.minY
                guard left >= 0, top >= 0, right <= 1, bottom <= 1, left < right, top < bottom else { continue }
                cells.append(["text": word, "left": left, "top": top, "right": right, "bottom": bottom,
                              "confidence": candidate.confidence, "confidenceScope": "line"])
              }
            }
            DispatchQueue.main.async { result(["engine": "ios-vision-token-boxes-v1", "coordinateSpace": "upright-png-top-left", "width": width, "height": height, "cells": cells]) }
          } else {
            DispatchQueue.main.async { result(["engine": "ios-vision", "lines": lines]) }
          }
        } catch {
          DispatchQueue.main.async { result(FlutterError(code: "OCR_FAILED", message: "Unable to recognize image", details: nil)) }
        }
      }
    }
    let pdfChannel = FlutterMethodChannel(name: "com.legendstudy.app/pdf-download", binaryMessenger: binaryMessenger)
    pdfChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      guard call.method == "save" else { result(FlutterMethodNotImplemented); return }
      guard self.pdfReply == nil else { result(FlutterError(code: "BUSY", message: "A save is in progress", details: nil)); return }
      guard let args = call.arguments as? [String: Any], let data = (args["bytes"] as? FlutterStandardTypedData)?.data,
            let name = args["name"] as? String, name.range(of: "^[a-zA-Z0-9가-힣_() .-]{1,150}\\.pdf$", options: .regularExpression) != nil,
            data.count >= 5, data.count <= 33554432, data.prefix(5) == Data("%PDF-".utf8) else {
        result(FlutterError(code: "INVALID_PDF", message: "Invalid PDF", details: nil)); return
      }
      self.pdfReply = result; self.pdfBytes = data
      do {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("pdf-download-" + UUID().uuidString, isDirectory: true)
        self.pdfFolder = folder
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent(name)
        try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        guard var presenter = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController else { throw NSError(domain: "PdfSave", code: 2) }
        while let current = presenter.presentedViewController { presenter = current }
        let picker = UIDocumentPickerViewController(forExporting: [file], asCopy: true)
        picker.delegate = self
        presenter.present(picker, animated: true)
      } catch { self.finishPdf(FlutterError(code: "SAVE_FAILED", message: "Unable to save PDF", details: nil)) }
    }
    let export = FlutterMethodChannel(name: "com.legendstudy.app/export", binaryMessenger: binaryMessenger)
    export.setMethodCallHandler { call, result in
      guard call.method == "save" else { result(FlutterMethodNotImplemented); return }
      guard let args = call.arguments as? [String: Any], let typed = args["bytes"] as? FlutterStandardTypedData,
            let name = args["name"] as? String, name.range(of: "^[a-zA-Z0-9_-]+\\.(png|pdf)$", options: .regularExpression) != nil,
            typed.data.count > 0, typed.data.count <= 20971520 else { result(FlutterError(code: "INVALID_EXPORT", message: "Invalid file", details: nil)); return }
      do {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(name)
        try typed.data.write(to: url, options: .atomic)
        guard var presenter = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController else {
          try? FileManager.default.removeItem(at: folder)
          result(FlutterError(code: "EXPORT_FAILED", message: "No active window", details: nil)); return
        }
        while let current = presenter.presentedViewController { presenter = current }
        let text = "레전드스터디+ 앱에서 함께 공부해요!\n\n친구 초대: \(url)\n\niPhone 앱 설치: https://apps.apple.com/app/id6820826957\nAndroid 앱 설치: https://play.google.com/store/apps/details?id=com.legendstudy.app"
      let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = presenter.view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
        sheet.completionWithItemsHandler = { _, completed, _, error in
          try? FileManager.default.removeItem(at: folder)
          if error != nil { result(FlutterError(code: "EXPORT_FAILED", message: "Unable to save file", details: nil)) } else { result(completed) }
        }
        presenter.present(sheet, animated: true)
      } catch { result(FlutterError(code: "EXPORT_FAILED", message: "Unable to save file", details: nil)) }
    }
    let essayDraft = FlutterMethodChannel(name: "com.legendstudy.app/essay-draft", binaryMessenger: binaryMessenger)
    essayDraft.setMethodCallHandler { call, result in
      do {
        let root = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        var folder = root.appendingPathComponent("essay-drafts", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var backup = URLResourceValues(); backup.isExcludedFromBackup = true; try folder.setResourceValues(backup)
        if call.method == "purge" {
          guard let owner = call.arguments as? String, owner.range(of: "^[a-f0-9]{64}$", options: .regularExpression) != nil else { throw NSError(domain: "Draft", code: 1) }
          for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) where file.lastPathComponent.hasPrefix(owner + "_") { try FileManager.default.removeItem(at: file) }
          result(nil); return
        }
        let args = call.arguments as? [String: Any]
        guard let key = (call.arguments as? String) ?? (args?["key"] as? String), key.range(of: "^[a-f0-9]{64}_[a-f0-9]{64}$", options: .regularExpression) != nil else { throw NSError(domain: "Draft", code: 1) }
        if call.method == "readImage" || call.method == "writeImage" {
          let file = folder.appendingPathComponent(key + ".image")
          if call.method == "readImage" { result(FileManager.default.fileExists(atPath: file.path) ? FlutterStandardTypedData(bytes: try Data(contentsOf: file)) : nil); return }
          if let bytes = args?["value"] as? FlutterStandardTypedData {
            guard bytes.data.count <= 20971520 else { throw NSError(domain: "Draft", code: 3) }
            try bytes.data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
          } else if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
          result(nil); return
        }
        let file = folder.appendingPathComponent(key + ".json")
        let old = FileManager.default.fileExists(atPath: file.path) ? try String(contentsOf: file, encoding: .utf8) : nil
        if call.method == "read" { result(old); return }
        if call.method == "write" {
          let doc: [String: Any] = try old.map { try JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any] ?? [:] } ?? [:]
          let revision = doc["revision"] as? Int ?? 0
          guard revision == args?["expected"] as? Int, let value = args?["value"] as? String, value.utf8.count <= 250000 else { throw NSError(domain: "Draft", code: 2) }
          try Data(value.utf8).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
          result(nil); return
        }
        result(FlutterMethodNotImplemented)
      } catch { result(FlutterError(code: "ESSAY_DRAFT_IO", message: "Unable to store draft", details: nil)) }
    }
    let info = FlutterMethodChannel(name: "com.legendstudy.app/info", binaryMessenger: binaryMessenger)
    info.setMethodCallHandler { call, result in
      if call.method == "introCompleted" || call.method == "completeIntro" {
        do {
          let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
          let file = folder.appendingPathComponent("intro-v1-complete")
          if call.method == "introCompleted" {
            result(FileManager.default.fileExists(atPath: file.path) || FileManager.default.fileExists(atPath: folder.appendingPathComponent("study-state-v1.json").path))
          } else {
            try Data("complete".utf8).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            result(nil)
          }
        } catch { result(FlutterError(code: "LOCAL_IO", message: "Unable to save introduction", details: nil)) }
        return
      }
      if call.method == "googleSchemeReady" {
        guard let client = call.arguments as? String else { result(false); return }
        let expected = client.split(separator: ".").reversed().joined(separator: ".")
        let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        result(schemes.contains(expected)); return
      }
      guard call.method == "version" else { result(FlutterMethodNotImplemented); return }
      result(["version": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
              "build": Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""])
    }
    let notification = FlutterMethodChannel(name: "com.legendstudy.app/mock-notification", binaryMessenger: binaryMessenger)
    notification.setMethodCallHandler { call, result in
      let center = UNUserNotificationCenter.current()
      let identifier = "legendstudy.mock.end"
      switch call.method {
      case "request":
        center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
          DispatchQueue.main.async { result(allowed) }
        }
      case "replace":
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        guard let args = call.arguments as? [String: Any],
              let session = args["session"] as? String,
              let ms = args["remainingMs"] as? NSNumber,
              ms.doubleValue > 0 else { result(nil); return }
        let content = UNMutableNotificationContent()
        content.title = "레전드스터디+"
        content.body = "모의고사 시간이 종료됐어요."
        content.sound = .default
        content.userInfo = ["studySession": session]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, min(43200, ms.doubleValue / 1000)), repeats: false)
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)) { error in
          DispatchQueue.main.async {
            if error != nil { result(FlutterError(code: "MOCK_ALERT", message: "Reminder unavailable", details: nil)) }
            else { result(nil) }
          }
        }
      default: result(FlutterMethodNotImplemented)
      }
    }

    // iOS supports manual Focus guidance, not automatic system Focus activation.
    let focus = FlutterMethodChannel(name: "com.legendstudy.app/focus", binaryMessenger: binaryMessenger)
    focus.setMethodCallHandler { call, result in
      do {
        switch call.method {
        case "status": result(["capability": "guideOnly", "permission": false])
        case "readPreference", "writePreference":
          let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
          let folder = support.appendingPathComponent("StudyFocusLocal", isDirectory: true)
          try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
          var flags = URLResourceValues()
          flags.isExcludedFromBackup = true
          var writableFolder = folder
          try writableFolder.setResourceValues(flags)
          let file = folder.appendingPathComponent("preference.txt")
          if call.method == "readPreference" {
            result(FileManager.default.fileExists(atPath: file.path) ? try String(contentsOf: file, encoding: .utf8) : "ask")
          } else {
            guard let value = call.arguments as? String, ["ask", "always", "disabled"].contains(value), let data = value.data(using: .utf8) else {
              result(FlutterError(code: "FOCUS_INPUT", message: "Invalid focus preference", details: nil)); return
            }
            try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            result(nil)
          }
        case "activate": result("unsupported")
        case "requestPermission", "reconcile": result(nil)
        default: result(FlutterMethodNotImplemented)
        }
      } catch { result(FlutterError(code: "FOCUS_UNAVAILABLE", message: "Focus unavailable", details: nil)) }
    }

    let channel = FlutterMethodChannel(name: "com.legendstudy.app/study", binaryMessenger: binaryMessenger)
    channel.setMethodCallHandler { call, result in
      do {
        let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let file = folder.appendingPathComponent("study-state-v1.json")
        switch call.method {
        case "clock":
          var info = mach_timebase_info_data_t()
          mach_timebase_info(&info)
          let elapsed = Double(mach_continuous_time()) * Double(info.numer) / Double(info.denom) / 1_000_000
          var boot = timeval()
          var size = MemoryLayout<timeval>.size
          let valid = sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0
          result(["utcMs": Int64(Date().timeIntervalSince1970 * 1000), "elapsedMs": Int64(elapsed), "boot": valid ? "\(boot.tv_sec):\(boot.tv_usec)" : self.processClockIdentity])
        case "read":
          result(FileManager.default.fileExists(atPath: file.path) ? try String(contentsOf: file, encoding: .utf8) : nil)
        case "write":
          guard let text = call.arguments as? String, let data = text.data(using: .utf8) else {
            result(FlutterError(code: "STUDY_LOCAL_INPUT", message: "Invalid local study data", details: nil)); return
          }
          try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
          result(nil)
        default: result(FlutterMethodNotImplemented)
        }
      } catch { result(FlutterError(code: "STUDY_LOCAL_IO", message: "Local study operation failed", details: nil)) }
    }
  }
}

// Separate from SFSafariViewController: the OS dismisses the authentication
// session when it intercepts the callback, including cancellation. No Safari fallback.
private final class KakaoWebAuthSession: NSObject, ASWebAuthenticationPresentationContextProviding {
  private var session: ASWebAuthenticationSession?
  private var anchor: UIWindow?
  private var pending: FlutterResult?
  private var generation = UUID()

  func authenticate(_ arguments: Any?, result: @escaping FlutterResult) {
    guard pending == nil else {
      result(FlutterError(code: "AUTH_BUSY", message: "Authentication in progress", details: nil)); return
    }
    guard let raw = arguments as? String, let url = URL(string: raw),
          url.scheme == "https", url.host != nil, url.user == nil, url.password == nil,
          url.path == "/auth/v1/authorize",
          let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
          items.first(where: { $0.name == "provider" })?.value == "kakao",
          items.first(where: { $0.name == "redirect_to" })?.value == "com.legendstudy.app://login-callback",
          let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .filter({ $0.activationState == .foregroundActive })
            .flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) else {
      result(FlutterError(code: "AUTH_UNAVAILABLE", message: "Authentication unavailable", details: nil)); return
    }
    let request = UUID()
    generation = request
    anchor = window
    pending = result
    let auth = ASWebAuthenticationSession(url: url, callbackURLScheme: "com.legendstudy.app") { [weak self] callback, error in
      DispatchQueue.main.async {
        guard let self = self, self.generation == request, self.pending != nil else { return }
        if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin {
          self.finish(FlutterError(code: "AUTH_CANCELLED", message: "Authentication cancelled", details: nil))
        } else if error != nil || callback == nil {
          self.finish(FlutterError(code: "AUTH_FAILED", message: "Authentication failed", details: nil))
        } else {
          self.finish(callback!.absoluteString)
        }
      }
    }
    auth.presentationContextProvider = self
    session = auth // Retain until callback/cancel. Never launch an external browser on failure.
    if !auth.start() {
      finish(FlutterError(code: "AUTH_UNAVAILABLE", message: "Authentication unavailable", details: nil))
    }
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    return anchor! // Validated before start and retained until completion.
  }

  private func finish(_ value: Any?) {
    let completion = pending
    pending = nil
    session = nil
    anchor = nil
    completion?(value)
  }
}
