import SwiftUI
import WebKit

struct ScoreBrowserView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var webViewRef: WKWebView? = nil
    @State private var isReading = false

    private var initialUrl: URL? {
        if let ctxUrl = store.scoreContext?.viewScoreUrl, let u = URL(string: ctxUrl) {
            return u
        }
        if let src = store.activeResult?.payload.sourceUrl, let u = URL(string: src),
           GoogleFormsUrlValidator.isValidGoogleFormUrl(src) {
            return u
        }
        return URL(string: "https://docs.google.com/forms/")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Check your score")
                        .font(RecallType.titleMedium)
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                    Text("Open your View Score page, then tap below")
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.muted)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            RecallWebViewRepresentable(
                initialUrl: initialUrl,
                initialHtml: store.scoreContext?.confirmationHtml,
                baseUrl: store.scoreContext?.formResponseUrl.flatMap(URL.init(string:)),
                webViewRef: $webViewRef
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 8) {
                Button {
                    readCurrentPage()
                } label: {
                    HStack(spacing: 8) {
                        if isReading { SwiftUI.ProgressView().tint(.white) }
                        Image(systemName: "wand.and.stars")
                        Text(isReading ? "Reading answers…" : "Read answers from this page")
                    }
                }
                .buttonStyle(RecallPrimaryButtonStyle())
                .disabled(isReading)
            }
            .padding(16)
            .background(palette.surface)
            .overlay(Divider(), alignment: .top)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func readCurrentPage() {
        guard let webView = webViewRef else { return }
        isReading = true
        let script = "JSON.stringify({html: document.documentElement.outerHTML || '', text: document.body ? (document.body.innerText || '') : ''})"
        webView.evaluateJavaScript(script) { value, _ in
            DispatchQueue.main.async {
                isReading = false
                guard let jsonStr = value as? String,
                      let data = jsonStr.data(using: .utf8),
                      let obj = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
                    store.showToast("Could not read this page")
                    return
                }
                store.applyScoreBrowserPage(
                    html: obj["html"] ?? "",
                    plainText: obj["text"] ?? ""
                )
            }
        }
    }
}

private struct RecallWebViewRepresentable: UIViewRepresentable {
    let initialUrl: URL?
    let initialHtml: String?
    let baseUrl: URL?
    @Binding var webViewRef: WKWebView?

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true

        // Sync cookies captured by URLSession during auto-learn submission
        let cookieStore = config.websiteDataStore.httpCookieStore
        let sharedCookies = HTTPCookieStorage.shared.cookies ?? []
        for cookie in sharedCookies {
            cookieStore.setCookie(cookie)
        }

        if let url = initialUrl {
            webView.load(URLRequest(url: url))
        } else if let html = initialHtml {
            webView.loadHTMLString(html, baseURL: baseUrl)
        }

        DispatchQueue.main.async {
            webViewRef = webView
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
