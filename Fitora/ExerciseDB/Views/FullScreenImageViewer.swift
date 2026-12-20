import SwiftUI

struct FullScreenImageViewer: View {
    let urls: [URL]
    let initialIndex: Int
    @Environment(\.dismiss) var dismiss
    @State private var offset: CGSize = .zero
    @State private var currentIndex: Int = 0

    init(urls: [URL], initialIndex: Int = 0) {
        self.urls = urls
        self.initialIndex = initialIndex
        _currentIndex = State(initialValue: initialIndex)
    }

    // Convenience init for single URL (backwards compatibility)
    init(url: URL) {
        self.urls = [url]
        self.initialIndex = 0
        _currentIndex = State(initialValue: 0)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if urls.count > 1 {
                TabView(selection: $currentIndex) {
                    ForEach(Array(urls.enumerated()), id: \.offset) { index, url in
                        imageView(for: url)
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
                .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
            } else if let url = urls.first {
                imageView(for: url)
            }

            // Close button
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white.opacity(0.8))
                            .padding()
                            .accessibilityLabel("Close")
                    }
                }
                Spacer()
            }
        }
        .onTapGesture {
            dismiss()
        }
    }

    @ViewBuilder
    private func imageView(for url: URL) -> some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            case .failure:
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .foregroundColor(.gray)
            case .empty:
                ProgressView()
                    .tint(.white)
            @unknown default:
                EmptyView()
            }
        }
    }
}
