import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IncomingBackupPlugin") {
      IncomingBackupPlugin.register(with: registrar)
    }
  }
}

private final class IncomingBackupPlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  private static let channelName = "app.web.carteiraeducada/backup_platform"
  private static let maxJsonBytes = 10 * 1024 * 1024

  private var channel: FlutterMethodChannel?
  private var pendingIncomingFile: [String: String]?
  private var dartReady = false

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = IncomingBackupPlugin()
    let methodChannel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    instance.channel = methodChannel
    registrar.addMethodCallDelegate(instance, channel: methodChannel)
    registrar.addApplicationDelegate(instance)
    registrar.addSceneDelegate(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getInstalledAiApps":
      result([[String: String]]())
    case "shareFileToApp":
      result(false)
    case "getInitialIncomingFile":
      dartReady = true
      let payload = pendingIncomingFile
      pendingIncomingFile = nil
      result(payload)
    case "openExternalUrl":
      guard
        let args = call.arguments as? [String: Any],
        let raw = args["url"] as? String,
        let url = URL(string: raw)
      else {
        result(false)
        return
      }
      let rawAppUrls = args["iosAppUrls"] as? [String] ?? []
      let appUrls = rawAppUrls.compactMap(URL.init(string:))
      DispatchQueue.main.async {
        self.openExternalUrl(url, appUrls: appUrls, result: result)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    let urls = connectionOptions?.urlContexts.map(\.url) ?? []
    return handleIncomingURLs(urls)
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    let urls = URLContexts.map(\.url)
    return handleIncomingURLs(urls)
  }

  func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    return handleIncomingURLs([url])
  }

  private func openExternalUrl(
    _ url: URL,
    appUrls: [URL],
    result: @escaping FlutterResult
  ) {
    guard !appUrls.isEmpty else {
      UIApplication.shared.open(url, options: [:]) { opened in
        result(opened)
      }
      return
    }

    // Nível 1: tenta Universal Link diretamente no app instalado.
    UIApplication.shared.open(url, options: [.universalLinksOnly: true]) { opened in
      if opened {
        result(true)
        return
      }
      // Nível 2: tenta URL schemes do app; Nível 3: fallback web/Safari.
      self.openFirstAppUrl(appUrls, fallback: url, result: result)
    }
  }

  private func openFirstAppUrl(
    _ remaining: [URL],
    fallback: URL,
    result: @escaping FlutterResult
  ) {
    guard let candidate = remaining.first else {
      UIApplication.shared.open(fallback, options: [:]) { opened in
        result(opened)
      }
      return
    }
    let next = Array(remaining.dropFirst())
    guard UIApplication.shared.canOpenURL(candidate) else {
      openFirstAppUrl(next, fallback: fallback, result: result)
      return
    }
    UIApplication.shared.open(candidate, options: [:]) { opened in
      if opened {
        result(true)
        return
      }
      self.openFirstAppUrl(next, fallback: fallback, result: result)
    }
  }

  private func handleIncomingURLs(_ urls: [URL]) -> Bool {
    for url in urls {
      guard let payload = readJSONFile(at: url) else { continue }
      if dartReady, let channel {
        channel.invokeMethod("onIncomingFile", arguments: payload)
      } else {
        pendingIncomingFile = payload
      }
      return true
    }
    return false
  }

  private func readJSONFile(at url: URL) -> [String: String]? {
    let hasAccess = url.startAccessingSecurityScopedResource()
    defer {
      if hasAccess {
        url.stopAccessingSecurityScopedResource()
      }
    }
    guard let data = try? Data(contentsOf: url), data.count <= Self.maxJsonBytes else {
      return nil
    }
    guard let content = String(data: data, encoding: .utf8) else {
      return nil
    }
    let name = url.lastPathComponent.isEmpty ? "Relatorio.json" : url.lastPathComponent
    return ["name": name, "content": content]
  }
}
