import SwiftUI

struct EmeraldShareSheet: View {
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let record: ScanRecord
    let verdict: ProductVerdict

    @State private var renderedImage: UIImage? = nil

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("SHARE VERDICT")
                    .editorialEyebrow(EmeraldPalette.vibrant)
                Spacer()
                Button { dismiss() } label: {
                    YuckIconView(icon: .closeCross, size: 17, color: theme.ink)
                }
            }

            shareCardPreview
                .frame(maxWidth: 320)
                .clipShape(RoundedRectangle(cornerRadius: 4))

            if let uiImage = renderedImage {
                let preview = Image(uiImage: uiImage)
                ShareLink(item: preview, preview: SharePreview(record.productName, image: preview)) {
                    HStack {
                        YuckIconView(icon: .shareUp, size: 18, color: .white)
                        Text("Share Editorial Verdict Image")
                            .font(YuckTypography.ctaLabel)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(EmeraldPalette.deepForest)
                    .clipShape(Capsule())
                }
            }
            Spacer()
        }
        .padding(22)
        .background(theme.canvas.ignoresSafeArea())
        .onAppear {
            renderShareImage()
        }
    }

    private var shareCardPreview: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialBand(background: EmeraldPalette.deepForest, horizontalPadding: 20, verticalPadding: 20) {
                HStack {
                    Text("YUCK! VERDICT")
                        .editorialEyebrow(EmeraldPalette.mintWhisper)
                    Spacer()
                    EditorialSpotArt(name: "art_share_crest", size: 42, onDarkSurface: true)
                }
                Spacer().frame(height: 12)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(verdict.score)")
                        .font(YuckTypography.dmSans(56, weight: .black))
                        .foregroundStyle(.white)
                    Text("/100")
                        .font(YuckTypography.subheadline)
                        .foregroundStyle(EmeraldPalette.mintWhisper)
                }
                Text(record.productName)
                    .font(YuckTypography.subheadline)
                    .foregroundStyle(.white)
            }
            EditorialBand(background: EmeraldPalette.lightCanvas, horizontalPadding: 20, verticalPadding: 16) {
                if let roast = verdict.roast, !roast.isEmpty {
                    Text("\"\(roast)\"")
                        .font(YuckTypography.proseStrong)
                        .foregroundStyle(EmeraldPalette.lightInk)
                }
                if let swap = verdict.alternatives.first {
                    Spacer().frame(height: 10)
                    HairlineRule()
                    Spacer().frame(height: 10)
                    Text("CLEAN UPGRADE · \(swap.score)/100")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("\(swap.brand) — \(swap.name)")
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(EmeraldPalette.lightInk)
                }
            }
        }
    }

    @MainActor
    private func renderShareImage() {
        let renderer = ImageRenderer(content: shareCardPreview.frame(width: 400))
        renderer.scale = 2.7
        renderedImage = renderer.uiImage
    }
}
