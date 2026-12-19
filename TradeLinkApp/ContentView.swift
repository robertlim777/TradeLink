import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var model = WebViewModel()

    var body: some View {
        ZStack(alignment: .top) {
            WebViewContainer(model: model)
                .ignoresSafeArea(edges: .bottom)

            // Subtle cobalt top loading bar
            if model.isLoading && model.hasLoadedOnce && model.progress < 1.0 {
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color("AccentColor"))
                        .frame(width: max(24, geo.size.width * model.progress), height: 2.5)
                        .animation(.easeOut(duration: 0.2), value: model.progress)
                }
                .frame(height: 2.5)
                .allowsHitTesting(false)
            }

            // Branded splash overlay on initial launch
            if !model.hasLoadedOnce && model.errorMessage == nil {
                VStack(spacing: 16) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 84, height: 84)
                        .background(Color.white.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    Text("TradeLink")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    ProgressView()
                        .tint(.white)
                        .scaleEffect(1.1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color("AccentColor").ignoresSafeArea())
                .transition(.opacity)
            }

            // Clean offline / error recovery view
            if let errorMessage = model.errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 42, weight: .semibold))
                        .foregroundColor(Color("AccentColor"))

                    Text("Connection interrupted")
                        .font(.system(size: 22, weight: .bold, design: .rounded))

                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)

                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        model.reload()
                    } label: {
                        Text("Try Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: 220)
                            .padding(.vertical, 13)
                            .background(Color("AccentColor"))
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemBackground).ignoresSafeArea())
            }
        }
        .sheet(item: $model.sharePayload) { payload in
            ActivityViewController(activityItems: payload.items)
        }
    }
}

struct ActivityViewController: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
