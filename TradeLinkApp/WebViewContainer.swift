import SwiftUI
import WebKit
import UIKit

final class WebViewModel: ObservableObject {
    @Published var isLoading: Bool = true
    @Published var hasLoadedOnce: Bool = false
    @Published var progress: Double = 0.0
    @Published var errorMessage: String? = nil
    @Published var sharePayload: SharePayload? = nil

    weak var webView: WKWebView?

    let homeURL = URL(string: "https://tradelink-now.vercel.app/")!

    func reload() {
        errorMessage = nil
        if let webView {
            if webView.url == nil {
                webView.load(URLRequest(url: homeURL))
            } else {
                webView.reload()
            }
        }
    }
}

struct SharePayload: Identifiable {
    let id = UUID()
    let items: [Any]
}

struct WebViewContainer: UIViewRepresentable {
    @ObservedObject var model: WebViewModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        // Native JS -> iOS bridges (haptics + native Share Sheet)
        let userContentController = WKUserContentController()
        userContentController.add(context.coordinator, name: "tradelinkHaptic")
        userContentController.add(context.coordinator, name: "tradelinkShare")
        config.userContentController = userContentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground

        // Identify iOS app wrapper cleanly while keeping Safari/WebKit compatibility
        webView.customUserAgent =
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1 TradeLinkiOS/1.0"

        // Native pull-to-refresh
        let refreshControl = UIRefreshControl()
        refreshControl.tintColor = UIColor(red: 0.0, green: 0.106, blue: 0.529, alpha: 1.0)
        refreshControl.addTarget(
            context.coordinator,
            action: #selector(Coordinator.handlePullToRefresh(_:)),
            for: .valueChanged
        )
        webView.scrollView.refreshControl = refreshControl

        // Observe loading progress
        context.coordinator.progressObservation = webView.observe(
            \.estimatedProgress,
            options: [.new]
        ) { [weak model] view, _ in
            DispatchQueue.main.async {
                model?.progress = view.estimatedProgress
            }
        }

        model.webView = webView
        webView.load(URLRequest(url: model.homeURL))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let model: WebViewModel
        var progressObservation: NSKeyValueObservation?

        private let allowedInAppHosts: [String] = [
            "tradelink-now.vercel.app",
            "tradelink-smoky.vercel.app",
            "tradelink-iridesense.vercel.app",
            "wsowlybbnfizncyzaghm.supabase.co",
            "accounts.google.com",
            "appleid.apple.com",
            "checkout.stripe.com",
            "js.stripe.com",
            "connect.stripe.com",
        ]

        init(model: WebViewModel) {
            self.model = model
        }

        deinit {
            progressObservation?.invalidate()
        }

        @objc func handlePullToRefresh(_ sender: UIRefreshControl) {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            model.webView?.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                sender.endRefreshing()
            }
        }

        // MARK: - WKScriptMessageHandler (Native Haptics & Share Sheet)
        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            DispatchQueue.main.async {
                if message.name == "tradelinkHaptic" {
                    let style = (message.body as? String) ?? "light"
                    let impact: UIImpactFeedbackGenerator.FeedbackStyle =
                        style == "heavy" ? .heavy : style == "medium" ? .medium : .light
                    UIImpactFeedbackGenerator(style: impact).impactOccurred()
                } else if message.name == "tradelinkShare" {
                    if let dict = message.body as? [String: Any] {
                        var items: [Any] = []
                        if let text = dict["text"] as? String { items.append(text) }
                        if let urlStr = dict["url"] as? String, let url = URL(string: urlStr) {
                            items.append(url)
                        }
                        if !items.isEmpty {
                            self.model.sharePayload = SharePayload(items: items)
                        }
                    }
                }
            }
        }

        // MARK: - WKNavigationDelegate
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.model.isLoading = true
                self.model.errorMessage = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.model.isLoading = false
                self.model.hasLoadedOnce = true
                self.model.progress = 1.0
                webView.scrollView.refreshControl?.endRefreshing()
            }
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            DispatchQueue.main.async {
                self.model.isLoading = false
                self.model.errorMessage = error.localizedDescription
                webView.scrollView.refreshControl?.endRefreshing()
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            let scheme = url.scheme?.lowercased() ?? ""
            if scheme == "tel" || scheme == "mailto" || scheme == "sms" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }

            if scheme == "http" || scheme == "https" {
                let host = url.host?.lowercased() ?? ""
                let stayInApp = allowedInAppHosts.contains { allowed in
                    host == allowed || host.hasSuffix("." + allowed)
                }
                if !stayInApp && navigationAction.navigationType == .linkActivated {
                    UIApplication.shared.open(url)
                    decisionHandler(.cancel)
                    return
                }
            }

            decisionHandler(.allow)
        }

        // MARK: - WKUIDelegate (Allow target="_blank" & Microphone/Camera permissions)
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        @available(iOS 15.0, *)
        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            if origin.host.lowercased().contains("tradelink-now.vercel.app") {
                decisionHandler(.grant)
            } else {
                decisionHandler(.prompt)
            }
        }
    }
}
