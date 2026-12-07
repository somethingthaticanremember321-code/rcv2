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
                Text("Share score card")
                    .font(YuckTypography.sectionHeadline)
                    .foregroundStyle(theme.ink)
                Spacer()
                Button { dismiss() } label: {
                    ZStack {
                        Circle().fill(theme.softBand).frame(width: 34, height: 34)
                        YuckIconView(icon: .closeCross, size: 14, color: theme.ink)
                    }
                }
            }

            shareCardPreview
                .frame(maxWidth: 330)
                .shadow(color: EmeraldPalette.deepForest.opacity(0.16), radius: 18, y: 8)

            if let uiImage = renderedImage {
                let preview = Image(uiImage: uiImage)
                ShareLink(item: preview, preview: SharePreview(record.productName, image: preview)) {
                    HStack(spacing: 10) {
                        YuckIconView(icon: .shareUp, size: 18, color: .white)
                        Text("Share Score Card")
                            .font(YuckTypography.ctaLabel)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(EmeraldPalette.vibrant)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(TactilePressStyle())
            }
            Spacer()
        }
        .padding(20)
        .background(theme.canvas.ignoresSafeArea())
        .onAppear {
            renderShareImage()
        }
    }

    private var shareCardPreview: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Yuck! Score")
                        .font(YuckTypography.caption)
                        .foregroundStyle(EmeraldPalette.mintWhisper)
                    Spacer()
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(verdict.score)")
                        .font(YuckTypography.dmSans(52, weight: .black))
                        .foregroundStyle(.white)
                    Text("/ 100")
                        .font(YuckTypography.subheadline)
                        .foregroundStyle(EmeraldPalette.mintWhisper)
                }

                Text(record.productName)
                    .font(YuckTypography.subheadline)
                    .foregroundStyle(.white)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [EmeraldPalette.deepForest, Color(hex: 0x0C4536)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            VStack(alignment: .leading, spacing: 10) {
                if let roast = verdict.roast, !roast.isEmpty {
                    Text("\"\(roast)\"")
                        .font(YuckTypography.proseStrong)
                        .foregroundStyle(EmeraldPalette.lightInk)
                }
                if let swap = verdict.alternatives.first {
                    Divider()
                    Text("Cleaner swap · \(swap.score)/100")
                        .font(YuckTypography.caption)
                        .foregroundStyle(EmeraldPalette.vibrant)
                    Text("\(swap.brand) — \(swap.name)")
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(EmeraldPalette.lightInk)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @MainActor
    private func renderShareImage() {
        let renderer = ImageRenderer(content: shareCardPreview.frame(width: 390))
        renderer.scale = 2.7
        renderedImage = renderer.uiImage
    }
}
