import SpriteKit
import UIKit

enum ArtKit {
    private static var cache: [String: SKTexture] = [:]

    static func texture(_ name: String) -> SKTexture? {
        if let cached = cache[name] { return cached }
        let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Art")
            ?? Bundle.main.url(forResource: name, withExtension: "png")
            ?? Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "Art")
            ?? Bundle.main.url(forResource: name, withExtension: "jpg")
        guard let url, let image = UIImage(contentsOfFile: url.path) else { return nil }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        cache[name] = texture
        return texture
    }

    static func hero(_ kind: HeroKind) -> SKTexture? {
        texture(heroName(kind))
    }

    static func card(_ kind: HeroKind) -> SKTexture? {
        let name: String
        switch kind {
        case .breaker: name = "card-boar"
        case .ranger: name = "card-wolf"
        case .alchemist: name = "card-bat"
        case .frost: name = "card-owl"
        case .cannon: name = "card-rhino"
        case .warden: name = "card-lion"
        case .mender: name = "card-fox"
        case .thunder: name = "card-ghost"
        }
        return texture(name)
    }

    private static func heroName(_ kind: HeroKind) -> String {
        switch kind {
        case .breaker: return "hero-boar"
        case .ranger: return "hero-wolf"
        case .alchemist: return "hero-bat"
        case .frost: return "hero-owl"
        case .cannon: return "hero-rhino"
        case .warden: return "hero-lion"
        case .mender: return "hero-fox"
        case .thunder: return "hero-ghost"
        }
    }

    static func block(_ material: FortMaterial) -> SKTexture? {
        switch material {
        case .wood: return texture("block-wood")
        case .stone: return texture("block-stone")
        case .iron: return texture("block-iron")
        }
    }

    static func castleFace(_ material: FortMaterial, enemy: Bool) -> SKTexture {
        let key = "castle-face-\(material.rawValue)-\(enemy)"
        if let cached = cache[key] { return cached }
        let size = CGSize(width: 92, height: 80)
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 2
        let image = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let canvas = ctx.cgContext
            let ink = UIColor(red: 0.09, green: 0.08, blue: 0.1, alpha: 1)
            let rect = CGRect(x: 4, y: 4, width: 84, height: 72)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: 7)
            let fill: UIColor
            let mortar: UIColor
            switch material {
            case .wood:
                fill = UIColor(red: 0.80, green: 0.52, blue: 0.26, alpha: 1)
                mortar = UIColor(red: 0.48, green: 0.26, blue: 0.10, alpha: 1)
            case .stone:
                fill = enemy
                    ? UIColor(red: 0.72, green: 0.76, blue: 0.82, alpha: 1)
                    : UIColor(red: 0.86, green: 0.87, blue: 0.90, alpha: 1)
                mortar = UIColor(red: 0.55, green: 0.58, blue: 0.64, alpha: 1)
            case .iron:
                fill = UIColor(red: 0.46, green: 0.52, blue: 0.60, alpha: 1)
                mortar = UIColor(red: 0.28, green: 0.32, blue: 0.38, alpha: 1)
            }
            fill.setFill()
            path.fill()
            canvas.saveGState()
            path.addClip()
            if material == .wood {
                mortar.setStroke()
                canvas.setLineWidth(3)
                for y in stride(from: 18, through: 66, by: 16) {
                    canvas.move(to: CGPoint(x: 6, y: y))
                    canvas.addLine(to: CGPoint(x: 86, y: y))
                    canvas.strokePath()
                }
            } else {
                let courses = [CGFloat(16), 34, 52]
                let brick = material == .iron
                    ? UIColor(red: 0.58, green: 0.64, blue: 0.72, alpha: 1)
                    : UIColor(white: 0.96, alpha: 1)
                for (index, y) in courses.enumerated() {
                    let shift: CGFloat = index.isMultiple(of: 2) ? 0 : 14
                    var x = CGFloat(8) + shift
                    while x < 80 {
                        let piece = CGRect(x: x, y: y, width: 22, height: 14)
                        brick.setFill()
                        UIBezierPath(roundedRect: piece, cornerRadius: 2).fill()
                        mortar.setStroke()
                        canvas.setLineWidth(1.5)
                        canvas.stroke(piece)
                        x += 28
                    }
                }
            }
            canvas.restoreGState()
            ink.setStroke()
            path.lineWidth = 5
            path.stroke()
            UIColor(white: 1, alpha: 0.28).setStroke()
            let shine = UIBezierPath(roundedRect: rect.insetBy(dx: 3, dy: 3), cornerRadius: 5)
            shine.lineWidth = 2
            shine.stroke()
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        cache[key] = texture
        return texture
    }
}
