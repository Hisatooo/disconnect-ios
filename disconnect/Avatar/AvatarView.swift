import SwiftUI

struct AvatarView: View {
    let config: AvatarConfig
    let size: CGFloat
    private var s: CGFloat { size / 200 }
    private var cx: CGFloat { size * 0.5 }
    private var cy: CGFloat { size * 0.52 }

    var body: some View {
        ZStack {
            Circle().fill(Color(hex: config.bgColor))
            hairBack
            neck
            ears
            face
            hairFront
            eyes
            brows
            nose
            mouth
            if config.hasGlasses { glasses }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    var face: some View {
        Ellipse()
            .fill(LinearGradient(colors: [Color(hex: config.skinColor), Color(hex: config.skinColor).opacity(0.88)], startPoint: .top, endPoint: .bottom))
            .frame(width: 108*s, height: 124*s)
            .position(x: cx, y: cy)
    }

    var neck: some View {
        RoundedRectangle(cornerRadius: 8*s)
            .fill(Color(hex: config.skinColor))
            .frame(width: 36*s, height: 28*s)
            .position(x: cx, y: cy + 68*s)
    }

    var ears: some View {
        ZStack {
            Circle().fill(Color(hex: config.skinColor)).frame(width: 22*s, height: 22*s).position(x: cx - 54*s, y: cy)
            Circle().fill(Color(hex: config.skinColor)).frame(width: 22*s, height: 22*s).position(x: cx + 54*s, y: cy)
        }
    }

    var eyes: some View {
        ZStack {
            eyeView(isLeft: true)
            eyeView(isLeft: false)
        }
    }

    func eyeView(isLeft: Bool) -> some View {
        let x = cx + (isLeft ? -28*s : 28*s)
        let y = cy - 18*s
        return Group {
            switch config.eyeStyle {
            case "almond":
                ZStack {
                    Ellipse().fill(.white).frame(width: 26*s, height: 16*s)
                    Circle().fill(.black).frame(width: 10*s, height: 10*s)
                    Circle().fill(.white).frame(width: 4*s, height: 4*s).offset(x: 3*s, y: -2*s)
                }
            case "wide":
                ZStack {
                    Circle().fill(.white).frame(width: 26*s, height: 26*s)
                    Circle().fill(.black).frame(width: 14*s, height: 14*s)
                    Circle().fill(.white).frame(width: 5*s, height: 5*s).offset(x: 4*s, y: -4*s)
                }
            case "happy":
                Path { p in
                    p.move(to: CGPoint(x: -11*s, y: 2*s))
                    p.addQuadCurve(to: CGPoint(x: 11*s, y: 2*s), control: CGPoint(x: 0, y: -10*s))
                }
                .stroke(.black, style: StrokeStyle(lineWidth: 3*s, lineCap: .round))
                .frame(width: 22*s, height: 14*s)
            default:
                ZStack {
                    Circle().fill(.white).frame(width: 22*s, height: 22*s)
                    Circle().fill(.black).frame(width: 12*s, height: 12*s)
                    Circle().fill(.white).frame(width: 5*s, height: 5*s).offset(x: 3*s, y: -3*s)
                }
            }
        }
        .position(x: x, y: y)
    }

    var brows: some View {
        ZStack {
            browView(isLeft: true)
            browView(isLeft: false)
        }
    }

    func browView(isLeft: Bool) -> some View {
        let x = cx + (isLeft ? -28*s : 28*s)
        let y = cy - 36*s
        let hc = Color(hex: config.hairColor)
        return Group {
            switch config.browStyle {
            case "raised":
                RoundedRectangle(cornerRadius: 3*s).fill(hc).frame(width: 24*s, height: 5*s)
                    .rotationEffect(.degrees(isLeft ? -14 : 14)).offset(y: -4*s)
            case "thin":
                RoundedRectangle(cornerRadius: 2*s).fill(hc).frame(width: 22*s, height: 3*s)
                    .rotationEffect(.degrees(isLeft ? -4 : 4))
            default:
                RoundedRectangle(cornerRadius: 3*s).fill(hc).frame(width: 24*s, height: 6*s)
                    .rotationEffect(.degrees(isLeft ? -5 : 5))
            }
        }
        .position(x: x, y: y)
    }

    var nose: some View {
        HStack(spacing: 7*s) {
            Circle().fill(Color(hex: config.skinColor).opacity(0.55)).overlay(Circle().stroke(Color.black.opacity(0.12), lineWidth: 1*s)).frame(width: 7*s, height: 7*s)
            Circle().fill(Color(hex: config.skinColor).opacity(0.55)).overlay(Circle().stroke(Color.black.opacity(0.12), lineWidth: 1*s)).frame(width: 7*s, height: 7*s)
        }
        .position(x: cx, y: cy + 10*s)
    }

    var mouth: some View {
        Group {
            switch config.mouthStyle {
            case "grin":
                ZStack {
                    Capsule().fill(.white).frame(width: 34*s, height: 14*s)
                    Path { p in p.move(to: CGPoint(x: -18*s, y: -2*s)); p.addQuadCurve(to: CGPoint(x: 18*s, y: -2*s), control: CGPoint(x: 0, y: 14*s)) }
                        .stroke(.black, style: StrokeStyle(lineWidth: 3*s, lineCap: .round)).frame(width: 36*s, height: 16*s)
                }
            case "neutral":
                RoundedRectangle(cornerRadius: 2*s).fill(.black).frame(width: 28*s, height: 4*s)
            case "smirk":
                Path { p in p.move(to: CGPoint(x: -14*s, y: 4*s)); p.addQuadCurve(to: CGPoint(x: 14*s, y: -2*s), control: CGPoint(x: 4*s, y: 14*s)) }
                    .stroke(.black, style: StrokeStyle(lineWidth: 3*s, lineCap: .round)).frame(width: 28*s, height: 16*s)
            default:
                Path { p in p.move(to: CGPoint(x: -18*s, y: 0)); p.addQuadCurve(to: CGPoint(x: 18*s, y: 0), control: CGPoint(x: 0, y: 16*s)) }
                    .stroke(.black, style: StrokeStyle(lineWidth: 3*s, lineCap: .round)).frame(width: 36*s, height: 16*s)
            }
        }
        .position(x: cx, y: cy + 34*s)
    }

    var hairBack: some View {
        Group {
            if config.hairStyle == "long" {
                Capsule().fill(Color(hex: config.hairColor)).frame(width: 116*s, height: 170*s).position(x: cx, y: cy + 24*s)
            }
        }
    }

    var hairFront: some View {
        Group {
            switch config.hairStyle {
            case "none": EmptyView()
            case "buzz":
                Ellipse().fill(Color(hex: config.hairColor)).frame(width: 114*s, height: 56*s).position(x: cx, y: cy - 68*s)
            case "bun":
                ZStack {
                    Ellipse().fill(Color(hex: config.hairColor)).frame(width: 110*s, height: 52*s).position(x: cx, y: cy - 64*s)
                    Circle().fill(Color(hex: config.hairColor)).frame(width: 44*s, height: 44*s).position(x: cx, y: cy - 92*s)
                }
            case "curly":
                ZStack {
                    Ellipse().fill(Color(hex: config.hairColor)).frame(width: 126*s, height: 76*s).position(x: cx, y: cy - 60*s)
                    ForEach([-44,-22,0,22,44], id: \.self) { o in
                        Circle().fill(Color(hex: config.hairColor)).frame(width: 34*s, height: 34*s).position(x: cx + CGFloat(o)*s, y: cy - 74*s)
                    }
                    Circle().fill(Color(hex: config.hairColor)).frame(width: 30*s, height: 30*s).position(x: cx - 62*s, y: cy - 22*s)
                    Circle().fill(Color(hex: config.hairColor)).frame(width: 30*s, height: 30*s).position(x: cx + 62*s, y: cy - 22*s)
                }
            case "long":
                Ellipse().fill(Color(hex: config.hairColor)).frame(width: 118*s, height: 66*s).position(x: cx, y: cy - 64*s)
            default:
                ZStack {
                    Ellipse().fill(Color(hex: config.hairColor)).frame(width: 118*s, height: 72*s).position(x: cx, y: cy - 62*s)
                    RoundedRectangle(cornerRadius: 8*s).fill(Color(hex: config.hairColor)).frame(width: 18*s, height: 32*s).position(x: cx - 57*s, y: cy - 38*s)
                    RoundedRectangle(cornerRadius: 8*s).fill(Color(hex: config.hairColor)).frame(width: 18*s, height: 32*s).position(x: cx + 57*s, y: cy - 38*s)
                }
            }
        }
    }

    var glasses: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8*s).stroke(Color.black.opacity(0.75), lineWidth: 3*s).frame(width: 38*s, height: 28*s).position(x: cx - 27*s, y: cy - 18*s)
            RoundedRectangle(cornerRadius: 8*s).stroke(Color.black.opacity(0.75), lineWidth: 3*s).frame(width: 38*s, height: 28*s).position(x: cx + 27*s, y: cy - 18*s)
            Rectangle().fill(Color.black.opacity(0.75)).frame(width: 14*s, height: 3*s).position(x: cx, y: cy - 18*s)
            Rectangle().fill(Color.black.opacity(0.75)).frame(width: 18*s, height: 3*s).position(x: cx - 65*s, y: cy - 18*s)
            Rectangle().fill(Color.black.opacity(0.75)).frame(width: 18*s, height: 3*s).position(x: cx + 65*s, y: cy - 18*s)
        }
    }
}
