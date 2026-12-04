import SwiftUI

/// Bespoke botanical-geometric vector icon system for Yuck!
/// Every icon is drawn natively as a scalable SwiftUI Shape — zero stock icon packs.
enum YuckIcon: String, CaseIterable, Sendable {
    // Navigation & Shell (5)
    case homeLeaf
    case checklistSprout
    case scanFrame
    case pantryJar
    case dietitianSpark

    // Actions & Chrome (12)
    case searchLens
    case arrowRight
    case arrowLeft
    case chevronDown
    case checkMark
    case closeCross
    case plusAdd
    case compareScale
    case shareUp
    case heartSave
    case trashBin
    case filterSliders

    // Scanner & Camera (6)
    case barcodeBars
    case ocrDocument
    case torchBolt
    case photoLibrary
    case shieldCheck
    case crownWinner

    // Health, Nutrition & Skincare (15)
    case botanicalLeaf
    case appleWhole
    case cosmeticDrop
    case flaskToxin
    case sugarCube
    case seedOilDrop
    case saltCrystal
    case fatDroplet
    case fiberWheat
    case proteinBolt
    case flameEnergy
    case factoryNova
    case hormoneRing
    case poreDot
    case fragranceMist

    // Status, Settings & Legal (6)
    case sunLight
    case moonDark
    case globeLang
    case bellDigest
    case lockPrivate
    case banBlacklist
}

struct YuckIconShape: Shape {
    let icon: YuckIcon

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let m = min(w, h)
        let ox = rect.midX - m / 2
        let oy = rect.midY - m / 2
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: ox + x * m, y: oy + y * m)
        }

        var path = Path()
        switch icon {
        case .homeLeaf:
            path.move(to: p(0.14, 0.48))
            path.addLine(to: p(0.50, 0.16))
            path.addLine(to: p(0.86, 0.48))
            path.move(to: p(0.24, 0.44))
            path.addLine(to: p(0.24, 0.84))
            path.addLine(to: p(0.76, 0.84))
            path.addLine(to: p(0.76, 0.44))
            path.move(to: p(0.50, 0.72))
            path.addQuadCurve(to: p(0.62, 0.50), control: p(0.64, 0.68))
            path.addQuadCurve(to: p(0.50, 0.72), control: p(0.38, 0.54))

        case .checklistSprout:
            path.move(to: p(0.16, 0.28))
            path.addLine(to: p(0.25, 0.37))
            path.addLine(to: p(0.38, 0.20))
            path.move(to: p(0.48, 0.29))
            path.addLine(to: p(0.84, 0.29))
            path.move(to: p(0.16, 0.56))
            path.addLine(to: p(0.25, 0.65))
            path.addLine(to: p(0.38, 0.48))
            path.move(to: p(0.48, 0.57))
            path.addLine(to: p(0.84, 0.57))
            path.move(to: p(0.16, 0.81))
            path.addLine(to: p(0.84, 0.81))

        case .scanFrame:
            // Corner brackets + center laser
            path.move(to: p(0.16, 0.34)); path.addLine(to: p(0.16, 0.18)); path.addLine(to: p(0.34, 0.18))
            path.move(to: p(0.66, 0.18)); path.addLine(to: p(0.84, 0.18)); path.addLine(to: p(0.84, 0.34))
            path.move(to: p(0.16, 0.66)); path.addLine(to: p(0.16, 0.82)); path.addLine(to: p(0.34, 0.82))
            path.move(to: p(0.66, 0.82)); path.addLine(to: p(0.84, 0.82)); path.addLine(to: p(0.84, 0.66))
            path.move(to: p(0.22, 0.50)); path.addLine(to: p(0.78, 0.50))

        case .pantryJar:
            path.move(to: p(0.32, 0.16)); path.addLine(to: p(0.68, 0.16))
            path.move(to: p(0.28, 0.26)); path.addLine(to: p(0.72, 0.26))
            path.addRoundedRect(in: CGRect(x: ox + 0.24 * m, y: oy + 0.26 * m, width: 0.52 * m, height: 0.58 * m), cornerSize: CGSize(width: 0.10 * m, height: 0.10 * m))
            path.move(to: p(0.34, 0.52)); path.addLine(to: p(0.66, 0.52))
            path.move(to: p(0.34, 0.66)); path.addLine(to: p(0.56, 0.66))

        case .dietitianSpark:
            path.move(to: p(0.50, 0.12))
            path.addQuadCurve(to: p(0.88, 0.50), control: p(0.54, 0.46))
            path.addQuadCurve(to: p(0.50, 0.88), control: p(0.54, 0.54))
            path.addQuadCurve(to: p(0.12, 0.50), control: p(0.46, 0.54))
            path.addQuadCurve(to: p(0.50, 0.12), control: p(0.46, 0.46))

        case .searchLens:
            path.addEllipse(in: CGRect(x: ox + 0.16 * m, y: oy + 0.16 * m, width: 0.50 * m, height: 0.50 * m))
            path.move(to: p(0.59, 0.59)); path.addLine(to: p(0.84, 0.84))

        case .arrowRight:
            path.move(to: p(0.16, 0.50)); path.addLine(to: p(0.82, 0.50))
            path.move(to: p(0.56, 0.24)); path.addLine(to: p(0.82, 0.50)); path.addLine(to: p(0.56, 0.76))

        case .arrowLeft:
            path.move(to: p(0.84, 0.50)); path.addLine(to: p(0.18, 0.50))
            path.move(to: p(0.44, 0.24)); path.addLine(to: p(0.18, 0.50)); path.addLine(to: p(0.44, 0.76))

        case .chevronDown:
            path.move(to: p(0.22, 0.36)); path.addLine(to: p(0.50, 0.66)); path.addLine(to: p(0.78, 0.36))

        case .checkMark:
            path.move(to: p(0.18, 0.52)); path.addLine(to: p(0.40, 0.74)); path.addLine(to: p(0.82, 0.26))

        case .closeCross:
            path.move(to: p(0.24, 0.24)); path.addLine(to: p(0.76, 0.76))
            path.move(to: p(0.76, 0.24)); path.addLine(to: p(0.24, 0.76))

        case .plusAdd:
            path.move(to: p(0.50, 0.18)); path.addLine(to: p(0.50, 0.82))
            path.move(to: p(0.18, 0.50)); path.addLine(to: p(0.82, 0.50))

        case .compareScale:
            path.move(to: p(0.50, 0.16)); path.addLine(to: p(0.50, 0.84))
            path.move(to: p(0.28, 0.84)); path.addLine(to: p(0.72, 0.84))
            path.move(to: p(0.16, 0.34)); path.addLine(to: p(0.84, 0.34))
            path.move(to: p(0.16, 0.34)); path.addLine(to: p(0.26, 0.58)); path.addLine(to: p(0.36, 0.34))
            path.move(to: p(0.64, 0.34)); path.addLine(to: p(0.74, 0.58)); path.addLine(to: p(0.84, 0.34))

        case .shareUp:
            path.move(to: p(0.50, 0.64)); path.addLine(to: p(0.50, 0.16))
            path.move(to: p(0.32, 0.34)); path.addLine(to: p(0.50, 0.16)); path.addLine(to: p(0.68, 0.34))
            path.move(to: p(0.22, 0.48)); path.addLine(to: p(0.22, 0.82)); path.addLine(to: p(0.78, 0.82)); path.addLine(to: p(0.78, 0.48))

        case .heartSave:
            path.move(to: p(0.50, 0.82))
            path.addCurve(to: p(0.16, 0.36), control1: p(0.22, 0.66), control2: p(0.14, 0.48))
            path.addCurve(to: p(0.50, 0.32), control1: p(0.18, 0.18), control2: p(0.42, 0.16))
            path.addCurve(to: p(0.84, 0.36), control1: p(0.58, 0.16), control2: p(0.82, 0.18))
            path.addCurve(to: p(0.50, 0.82), control1: p(0.86, 0.48), control2: p(0.78, 0.66))

        case .trashBin:
            path.move(to: p(0.18, 0.28)); path.addLine(to: p(0.82, 0.28))
            path.move(to: p(0.38, 0.28)); path.addLine(to: p(0.40, 0.16)); path.addLine(to: p(0.60, 0.16)); path.addLine(to: p(0.62, 0.28))
            path.move(to: p(0.28, 0.28)); path.addLine(to: p(0.32, 0.84)); path.addLine(to: p(0.68, 0.84)); path.addLine(to: p(0.72, 0.28))

        case .filterSliders:
            path.move(to: p(0.16, 0.30)); path.addLine(to: p(0.84, 0.30))
            path.addEllipse(in: CGRect(x: ox + 0.28 * m, y: oy + 0.22 * m, width: 0.16 * m, height: 0.16 * m))
            path.move(to: p(0.16, 0.70)); path.addLine(to: p(0.84, 0.70))
            path.addEllipse(in: CGRect(x: ox + 0.56 * m, y: oy + 0.62 * m, width: 0.16 * m, height: 0.16 * m))

        case .barcodeBars:
            for (x, bh) in [(0.16, 0.60), (0.30, 0.48), (0.44, 0.60), (0.60, 0.48), (0.74, 0.60), (0.84, 0.60)] {
                path.move(to: p(x, 0.20)); path.addLine(to: p(x, 0.20 + bh))
            }

        case .ocrDocument:
            path.addRoundedRect(in: CGRect(x: ox + 0.20 * m, y: oy + 0.14 * m, width: 0.60 * m, height: 0.72 * m), cornerSize: CGSize(width: 0.06 * m, height: 0.06 * m))
            path.move(to: p(0.32, 0.34)); path.addLine(to: p(0.68, 0.34))
            path.move(to: p(0.32, 0.50)); path.addLine(to: p(0.68, 0.50))
            path.move(to: p(0.32, 0.66)); path.addLine(to: p(0.54, 0.66))

        case .torchBolt:
            path.move(to: p(0.56, 0.14)); path.addLine(to: p(0.24, 0.54)); path.addLine(to: p(0.50, 0.54))
            path.addLine(to: p(0.44, 0.86)); path.addLine(to: p(0.76, 0.46)); path.addLine(to: p(0.50, 0.46)); path.closeSubpath()

        case .photoLibrary:
            path.addRoundedRect(in: CGRect(x: ox + 0.16 * m, y: oy + 0.20 * m, width: 0.68 * m, height: 0.60 * m), cornerSize: CGSize(width: 0.06 * m, height: 0.06 * m))
            path.move(to: p(0.22, 0.70)); path.addLine(to: p(0.44, 0.46)); path.addLine(to: p(0.60, 0.62)); path.addLine(to: p(0.70, 0.52)); path.addLine(to: p(0.80, 0.70))

        case .shieldCheck:
            path.move(to: p(0.50, 0.14))
            path.addLine(to: p(0.82, 0.26))
            path.addCurve(to: p(0.50, 0.86), control1: p(0.82, 0.58), control2: p(0.68, 0.78))
            path.addCurve(to: p(0.18, 0.26), control1: p(0.32, 0.78), control2: p(0.18, 0.58))
            path.closeSubpath()
            path.move(to: p(0.36, 0.50)); path.addLine(to: p(0.46, 0.62)); path.addLine(to: p(0.66, 0.38))

        case .crownWinner:
            path.move(to: p(0.16, 0.74)); path.addLine(to: p(0.16, 0.32)); path.addLine(to: p(0.36, 0.52))
            path.addLine(to: p(0.50, 0.22)); path.addLine(to: p(0.64, 0.52)); path.addLine(to: p(0.84, 0.32))
            path.addLine(to: p(0.84, 0.74)); path.closeSubpath()

        case .botanicalLeaf:
            path.move(to: p(0.20, 0.80))
            path.addCurve(to: p(0.82, 0.18), control1: p(0.16, 0.38), control2: p(0.44, 0.16))
            path.addCurve(to: p(0.20, 0.80), control1: p(0.82, 0.58), control2: p(0.56, 0.82))
            path.move(to: p(0.20, 0.80)); path.addLine(to: p(0.68, 0.32))

        case .appleWhole:
            path.move(to: p(0.50, 0.26)); path.addQuadCurve(to: p(0.64, 0.14), control: p(0.54, 0.14))
            path.move(to: p(0.50, 0.32))
            path.addCurve(to: p(0.20, 0.52), control1: p(0.32, 0.24), control2: p(0.20, 0.36))
            path.addCurve(to: p(0.46, 0.84), control1: p(0.20, 0.72), control2: p(0.34, 0.84))
            path.addLine(to: p(0.54, 0.84))
            path.addCurve(to: p(0.80, 0.52), control1: p(0.66, 0.84), control2: p(0.80, 0.72))
            path.addCurve(to: p(0.50, 0.32), control1: p(0.80, 0.36), control2: p(0.68, 0.24))

        case .cosmeticDrop:
            path.move(to: p(0.50, 0.14))
            path.addCurve(to: p(0.80, 0.60), control1: p(0.70, 0.36), control2: p(0.80, 0.48))
            path.addCurve(to: p(0.50, 0.86), control1: p(0.80, 0.76), control2: p(0.66, 0.86))
            path.addCurve(to: p(0.20, 0.60), control1: p(0.34, 0.86), control2: p(0.20, 0.76))
            path.addCurve(to: p(0.50, 0.14), control1: p(0.20, 0.48), control2: p(0.30, 0.36))

        case .flaskToxin:
            path.move(to: p(0.38, 0.16)); path.addLine(to: p(0.62, 0.16))
            path.move(to: p(0.42, 0.16)); path.addLine(to: p(0.42, 0.40)); path.addLine(to: p(0.20, 0.80))
            path.addLine(to: p(0.80, 0.80)); path.addLine(to: p(0.58, 0.40)); path.addLine(to: p(0.58, 0.16))
            path.move(to: p(0.30, 0.64)); path.addLine(to: p(0.70, 0.64))

        case .sugarCube:
            path.move(to: p(0.50, 0.16)); path.addLine(to: p(0.82, 0.32)); path.addLine(to: p(0.82, 0.68))
            path.addLine(to: p(0.50, 0.84)); path.addLine(to: p(0.18, 0.68)); path.addLine(to: p(0.18, 0.32)); path.closeSubpath()
            path.move(to: p(0.18, 0.32)); path.addLine(to: p(0.50, 0.48)); path.addLine(to: p(0.82, 0.32))
            path.move(to: p(0.50, 0.48)); path.addLine(to: p(0.50, 0.84))

        case .seedOilDrop, .fatDroplet:
            path.move(to: p(0.50, 0.16))
            path.addQuadCurve(to: p(0.78, 0.58), control: p(0.76, 0.42))
            path.addCurve(to: p(0.22, 0.58), control1: p(0.78, 0.88), control2: p(0.22, 0.88))
            path.addQuadCurve(to: p(0.50, 0.16), control: p(0.24, 0.42))

        case .saltCrystal:
            path.move(to: p(0.50, 0.14)); path.addLine(to: p(0.78, 0.50)); path.addLine(to: p(0.50, 0.86)); path.addLine(to: p(0.22, 0.50)); path.closeSubpath()

        case .fiberWheat:
            path.move(to: p(0.50, 0.86)); path.addLine(to: p(0.50, 0.16))
            for y in [0.34, 0.50, 0.66] {
                path.move(to: p(0.50, y)); path.addLine(to: p(0.30, y - 0.12))
                path.move(to: p(0.50, y)); path.addLine(to: p(0.70, y - 0.12))
            }

        case .proteinBolt:
            path.move(to: p(0.18, 0.50)); path.addLine(to: p(0.82, 0.50))
            path.move(to: p(0.24, 0.32)); path.addLine(to: p(0.24, 0.68))
            path.move(to: p(0.76, 0.32)); path.addLine(to: p(0.76, 0.68))

        case .flameEnergy:
            path.move(to: p(0.52, 0.14))
            path.addCurve(to: p(0.76, 0.58), control1: p(0.74, 0.34), control2: p(0.76, 0.46))
            path.addCurve(to: p(0.50, 0.86), control1: p(0.76, 0.76), control2: p(0.64, 0.86))
            path.addCurve(to: p(0.24, 0.56), control1: p(0.36, 0.86), control2: p(0.24, 0.74))
            path.addCurve(to: p(0.52, 0.14), control1: p(0.24, 0.36), control2: p(0.38, 0.24))

        case .factoryNova:
            path.move(to: p(0.16, 0.82)); path.addLine(to: p(0.16, 0.48)); path.addLine(to: p(0.40, 0.60))
            path.addLine(to: p(0.40, 0.48)); path.addLine(to: p(0.64, 0.60)); path.addLine(to: p(0.64, 0.26))
            path.addLine(to: p(0.82, 0.26)); path.addLine(to: p(0.82, 0.82)); path.closeSubpath()

        case .hormoneRing:
            path.addEllipse(in: CGRect(x: ox + 0.22 * m, y: oy + 0.22 * m, width: 0.56 * m, height: 0.56 * m))
            path.addEllipse(in: CGRect(x: ox + 0.38 * m, y: oy + 0.38 * m, width: 0.24 * m, height: 0.24 * m))

        case .poreDot:
            path.addEllipse(in: CGRect(x: ox + 0.24 * m, y: oy + 0.24 * m, width: 0.20 * m, height: 0.20 * m))
            path.addEllipse(in: CGRect(x: ox + 0.56 * m, y: oy + 0.24 * m, width: 0.20 * m, height: 0.20 * m))
            path.addEllipse(in: CGRect(x: ox + 0.40 * m, y: oy + 0.56 * m, width: 0.20 * m, height: 0.20 * m))

        case .fragranceMist:
            for (x, y) in [(0.26, 0.38), (0.50, 0.30), (0.74, 0.38), (0.36, 0.64), (0.64, 0.64)] {
                path.move(to: p(x, y)); path.addQuadCurve(to: p(x + 0.08, y + 0.08), control: p(x + 0.08, y))
            }

        case .sunLight:
            path.addEllipse(in: CGRect(x: ox + 0.32 * m, y: oy + 0.32 * m, width: 0.36 * m, height: 0.36 * m))
            for i in 0..<8 {
                let angle = Double(i) * .pi / 4.0
                let r1: CGFloat = 0.28, r2: CGFloat = 0.38
                path.move(to: CGPoint(x: ox + (0.5 + r1 * cos(angle)) * m, y: oy + (0.5 + r1 * sin(angle)) * m))
                path.addLine(to: CGPoint(x: ox + (0.5 + r2 * cos(angle)) * m, y: oy + (0.5 + r2 * sin(angle)) * m))
            }

        case .moonDark:
            path.move(to: p(0.64, 0.18))
            path.addCurve(to: p(0.68, 0.80), control1: p(0.24, 0.24), control2: p(0.26, 0.78))
            path.addCurve(to: p(0.64, 0.18), control1: p(0.46, 0.72), control2: p(0.46, 0.30))

        case .globeLang:
            path.addEllipse(in: CGRect(x: ox + 0.16 * m, y: oy + 0.16 * m, width: 0.68 * m, height: 0.68 * m))
            path.addEllipse(in: CGRect(x: ox + 0.34 * m, y: oy + 0.16 * m, width: 0.32 * m, height: 0.68 * m))
            path.move(to: p(0.18, 0.38)); path.addLine(to: p(0.82, 0.38))
            path.move(to: p(0.18, 0.62)); path.addLine(to: p(0.82, 0.62))

        case .bellDigest:
            path.move(to: p(0.24, 0.68))
            path.addLine(to: p(0.28, 0.38))
            path.addCurve(to: p(0.72, 0.38), control1: p(0.28, 0.18), control2: p(0.72, 0.18))
            path.addLine(to: p(0.76, 0.68)); path.closeSubpath()
            path.move(to: p(0.42, 0.78)); path.addLine(to: p(0.58, 0.78))

        case .lockPrivate:
            path.addRoundedRect(in: CGRect(x: ox + 0.22 * m, y: oy + 0.44 * m, width: 0.56 * m, height: 0.40 * m), cornerSize: CGSize(width: 0.06 * m, height: 0.06 * m))
            path.move(to: p(0.32, 0.44)); path.addLine(to: p(0.32, 0.30))
            path.addCurve(to: p(0.68, 0.30), control1: p(0.32, 0.14), control2: p(0.68, 0.14))
            path.addLine(to: p(0.68, 0.44))

        case .banBlacklist:
            path.addEllipse(in: CGRect(x: ox + 0.18 * m, y: oy + 0.18 * m, width: 0.64 * m, height: 0.64 * m))
            path.move(to: p(0.27, 0.27)); path.addLine(to: p(0.73, 0.73))
        }
        return path
    }
}

struct YuckIconView: View {
    let icon: YuckIcon
    var size: CGFloat = 20
    var color: Color = EmeraldPalette.deepForest
    var lineWidth: CGFloat = 1.9

    var body: some View {
        YuckIconShape(icon: icon)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
