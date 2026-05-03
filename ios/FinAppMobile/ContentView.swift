import SwiftUI
import WebKit

private let finAppURL = URL(string: "https://d34q2dpa1c89sh.cloudfront.net")!

struct ContentView: View {
    @State private var isLoading = true
    @State private var loadFailed = false
    @State private var reloadToken = UUID()

    var body: some View {
        ZStack(alignment: .top) {
            FinAppWebView(
                reloadToken: reloadToken,
                isLoading: $isLoading,
                loadFailed: $loadFailed
            )
            .ignoresSafeArea()

            if isLoading {
                ProgressView()
                    .progressViewStyle(.linear)
                    .tint(Color(red: 0.21, green: 0.84, blue: 0.73))
            }

            if loadFailed {
                VStack(spacing: 18) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 42, weight: .semibold))
                        .foregroundStyle(Color(red: 0.21, green: 0.84, blue: 0.73))

                    Text("Could not load FinApp")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("Check your connection and try again.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color(red: 0.71, green: 0.76, blue: 0.82))

                    Button("Retry") {
                        loadFailed = false
                        isLoading = true
                        reloadToken = UUID()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.21, green: 0.84, blue: 0.73))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(28)
                .background(Color(red: 0.03, green: 0.04, blue: 0.06))
            }
        }
        .background(Color(red: 0.03, green: 0.04, blue: 0.06))
    }
}

private struct FinAppWebView: UIViewRepresentable {
    let reloadToken: UUID
    @Binding var isLoading: Bool
    @Binding var loadFailed: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading, loadFailed: $loadFailed)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = "FinAppMobile/0.1.0 iOS"
        webView.isOpaque = false
        webView.navigationDelegate = context.coordinator
        webView.scrollView.backgroundColor = UIColor(red: 0.03, green: 0.04, blue: 0.06, alpha: 1)
        webView.load(URLRequest(url: finAppURL))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.reloadToken != reloadToken {
            context.coordinator.reloadToken = reloadToken
            webView.load(URLRequest(url: finAppURL))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var reloadToken: UUID?
        @Binding private var isLoading: Bool
        @Binding private var loadFailed: Bool

        init(isLoading: Binding<Bool>, loadFailed: Binding<Bool>) {
            _isLoading = isLoading
            _loadFailed = loadFailed
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            isLoading = true
            loadFailed = false
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading = false
            loadFailed = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            loadFailed = true
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            loadFailed = true
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let url = navigationAction.request.url else {
                return .allow
            }

            if url.scheme == "http" || url.scheme == "https" {
                return .allow
            }

            await UIApplication.shared.open(url)
            return .cancel
        }
    }
}
