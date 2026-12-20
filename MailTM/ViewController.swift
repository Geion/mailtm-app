import UIKit
import WebKit

class ViewController: UIViewController, WKScriptMessageHandler {
    private var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.04, green: 0.06, blue: 0.08, alpha: 1)

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default() // localStorage 持久化
        config.userContentController.add(self, name: "api")

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        view.addSubview(webView)

        if let url = Bundle.main.url(forResource: "mailtm-app", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    // JS -> 原生网络请求（绕开 CORS），结果回调 window.__apiCallback(id, status, body)
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == "api",
              let dict = message.body as? [String: Any],
              let id = dict["id"] as? Int,
              let method = dict["method"] as? String,
              let urlString = dict["url"] as? String,
              let url = URL(string: urlString),
              url.host == "api.mail.tm" else { return }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        if let headers = dict["headers"] as? [String: String] {
            for (key, value) in headers {
                request.setValue(value, forHTTPHeaderField: key)
            }
        }
        if let body = dict["body"] as? String {
            request.httpBody = body.data(using: .utf8)
        }

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let text = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            let encoded = (try? JSONSerialization.data(withJSONObject: [text]))
                .flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
            // encoded 形如 ["..."]，取中间部分作为 JS 字符串字面量
            let jsString = String(encoded.dropFirst().dropLast())
            DispatchQueue.main.async {
                self?.webView.evaluateJavaScript(
                    "window.__apiCallback(\(id), \(status), \(jsString))",
                    completionHandler: nil
                )
            }
        }.resume()
    }
}
