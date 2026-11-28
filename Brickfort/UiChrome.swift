import SpriteKit

/// Shared panels, rarity frames, and motion. Screens pull from here so buttons and cards stay one family.
enum UiChrome {
    static let navy = SKColor(red: 0.10, green: 0.13, blue: 0.28, alpha: 0.98)
    static let navyDeep = SKColor(red: 0.07, green: 0.09, blue: 0.20, alpha: 1)
    static let common = SKColor(red: 0.72, green: 0.62, blue: 0.48, alpha: 1)
    static let rare = SKColor(red: 0.35, green: 0.62, blue: 0.95, alpha: 1)
    static let elite = SKColor(red: 0.95, green: 0.74, blue: 0.22, alpha: 1)
    static let poison = SKColor(red: 0.46, green: 0.86, blue: 0.28, alpha: 1)
    static let ice = SKColor(red: 0.72, green: 0.94, blue: 1, alpha: 1)

    static func rarityColor(_ title: String) -> SKColor {
        switch title {
        case "精锐": return elite
        case "稀有": return rare
        default: return common
        }
    }

    static func frame(size: CGSize, fill: SKColor, stroke: SKColor, radius: CGFloat = 14, width: CGFloat = 3) -> SKShapeNode {
        let node = SKShapeNode(rectOf: size, cornerRadius: radius)
        node.fillColor = fill
        node.strokeColor = stroke
        node.lineWidth = width
        return node
    }

    static func portraitWell(radius: CGFloat, stroke: SKColor) -> SKNode {
        let root = SKNode()
        let shadow = SKShapeNode(circleOfRadius: radius + 2)
        shadow.fillColor = SKColor(white: 0, alpha: 0.35)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 2, y: -3)
        let disc = SKShapeNode(circleOfRadius: radius)
        disc.fillColor = SKColor(white: 0.08, alpha: 0.72)
        disc.strokeColor = stroke
        disc.lineWidth = 3
        root.addChild(shadow)
        root.addChild(disc)
        return root
    }

    static func enter(_ panel: SKNode) {
        panel.setScale(0.94)
        panel.alpha = 0
        panel.run(.group([
            .scale(to: 1, duration: 0.18),
            .fadeIn(withDuration: 0.16)
        ]))
    }

    static func celebrate(_ panel: SKNode) {
        panel.run(.sequence([
            .scale(to: 1.03, duration: 0.08),
            .scale(to: 1, duration: 0.12)
        ]))
    }

    /// One button family for the dock, hero page, and result screens.
    /// A Kenney (or any) PNG named in Art/ replaces the drawn face. CC0 art can drop in without code changes.
    static func button(title: String, name: String, width: CGFloat, height: CGFloat = 44, fill: SKColor, ink: SKColor, art: String? = nil) -> SKNode {
        let root = SKNode()
        root.name = name
        if let art, let texture = ArtKit.texture(art) {
            let face = SKSpriteNode(texture: texture)
            let aspect = texture.size().width / max(texture.size().height, 1)
            let fitted = min(height, width / max(aspect, 0.1))
            face.size = CGSize(width: fitted * aspect, height: fitted)
            face.name = name
            root.addChild(face)
        } else if let texture = ArtKit.texture("ui-button") {
            let face = SKSpriteNode(texture: texture)
            face.centerRect = CGRect(x: 0.35, y: 0.35, width: 0.3, height: 0.3)
            face.size = CGSize(width: width, height: height)
            face.color = fill
            face.colorBlendFactor = 0.35
            face.name = name
            root.addChild(face)
        } else {
            let radius = min(16, height * 0.36)
            let lip = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: radius)
            lip.fillColor = Poster.darkened(fill, by: 0.62)
            lip.strokeColor = Poster.ink
            lip.lineWidth = 2
            lip.position = CGPoint(x: 0, y: -4)
            lip.name = name
            let face = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: radius)
            face.fillColor = fill
            face.strokeColor = SKColor(white: 1, alpha: 0.55)
            face.lineWidth = 2
            face.position = CGPoint(x: 0, y: 1)
            face.name = name
            let gloss = SKShapeNode(rectOf: CGSize(width: max(12, width - 22), height: max(6, height * 0.22)), cornerRadius: 5)
            gloss.fillColor = SKColor(white: 1, alpha: 0.28)
            gloss.strokeColor = .clear
            gloss.position = CGPoint(x: 0, y: height * 0.22)
            gloss.name = name
            root.addChild(lip)
            root.addChild(face)
            root.addChild(gloss)
        }
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = title
        label.fontSize = min(20, max(13, height * 0.38))
        label.fontColor = ink
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: 1)
        label.name = name
        let hit = SKSpriteNode(color: .clear, size: CGSize(width: width, height: height + 10))
        hit.name = name
        root.addChild(label)
        root.addChild(hit)
        return root
    }
}
