import SpriteKit
import UIKit

/// Shared poster colors and the small lighting, texture, and plaque kit.
enum Poster {
    static let ink = SKColor(red: 0.16, green: 0.09, blue: 0.08, alpha: 1)
    static let paper = SKColor(red: 0.96, green: 0.91, blue: 0.82, alpha: 1)
    static let shadow = SKColor(red: 0.25, green: 0.10, blue: 0.08, alpha: 0.34)
    static let highlight = SKColor(red: 1, green: 0.96, blue: 0.86, alpha: 0.62)
    static let shade = SKColor(red: 0.18, green: 0.08, blue: 0.06, alpha: 0.40)
    static let playerGold = SKColor(red: 0.93, green: 0.68, blue: 0.22, alpha: 1)
    static let enemyBlue = SKColor(red: 0.28, green: 0.46, blue: 0.78, alpha: 1)
    static let brick = SKColor(red: 0.76, green: 0.45, blue: 0.34, alpha: 1)
    static let wood = SKColor(red: 0.55, green: 0.34, blue: 0.18, alpha: 1)
    static let line: CGFloat = 2.4

    static let mortarTexture: SKTexture = {
        let image = renderer(side: 64, opaque: false) { context in
            let ink = UIColor(red: 0.16, green: 0.09, blue: 0.08, alpha: 0.9).cgColor
            context.setStrokeColor(ink)
            context.setLineWidth(3)
            context.setLineCap(.square)
            for y in stride(from: 0, through: 64, by: 16) {
                context.move(to: CGPoint(x: 0, y: CGFloat(y)))
                context.addLine(to: CGPoint(x: 64, y: CGFloat(y)))
            }
            var row = 0
            for y in stride(from: 0, to: 64, by: 16) {
                var x = row.isMultiple(of: 2) ? 0 : 16
                while x <= 64 {
                    context.move(to: CGPoint(x: CGFloat(x), y: CGFloat(y)))
                    context.addLine(to: CGPoint(x: CGFloat(x), y: CGFloat(y + 16)))
                    x += 32
                }
                row += 1
            }
            context.strokePath()
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        return texture
    }()

    static let woodTexture: SKTexture = {
        let image = renderer(side: 64, opaque: true) { context in
            UIColor(red: 0.62, green: 0.40, blue: 0.22, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            var seed: UInt64 = 11
            func unit() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1
                return CGFloat((seed >> 33) % 1000) / 1000
            }
            for x in stride(from: 0, to: 64, by: 8) {
                let dark = unit() > 0.45
                let color = dark
                    ? UIColor(red: 0.36, green: 0.20, blue: 0.10, alpha: 0.55)
                    : UIColor(red: 0.86, green: 0.68, blue: 0.42, alpha: 0.35)
                color.setFill()
                context.fill(CGRect(x: CGFloat(x), y: 0, width: dark ? 3 : 2, height: 64))
            }
            UIColor(red: 0.28, green: 0.14, blue: 0.08, alpha: 0.7).setFill()
            context.fillEllipse(in: CGRect(x: 40, y: 18, width: 9, height: 7))
            UIColor(red: 0.93, green: 0.78, blue: 0.52, alpha: 0.45).setFill()
            context.fill(CGRect(x: 0, y: 60, width: 64, height: 3))
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        return texture
    }()

    static func shadowEllipse(width: CGFloat, height: CGFloat = 8) -> SKShapeNode {
        let node = SKShapeNode(ellipseOf: CGSize(width: width, height: height))
        node.fillColor = shadow
        node.strokeColor = .clear
        return node
    }

    static func addLight(to parent: SKNode, size: CGSize) {
        let gleam = SKSpriteNode(color: highlight, size: CGSize(width: size.width * 0.42, height: max(3, size.height * 0.14)))
        gleam.position = CGPoint(x: -size.width * 0.18, y: size.height * 0.30)
        gleam.zPosition = 3
        parent.addChild(gleam)
        let edge = SKSpriteNode(color: shade, size: CGSize(width: size.width * 0.58, height: max(3, size.height * 0.16)))
        edge.position = CGPoint(x: size.width * 0.14, y: -size.height * 0.32)
        edge.zPosition = 3
        parent.addChild(edge)
    }

    static func outlined(_ text: String, size: CGFloat, color: SKColor) -> SKNode {
        let root = SKNode()
        let offsets = [
            CGPoint(x: 1.5, y: 0), CGPoint(x: -1.5, y: 0),
            CGPoint(x: 0, y: 1.5), CGPoint(x: 0, y: -1.5),
            CGPoint(x: 1.2, y: -1.2), CGPoint(x: -1.2, y: -1.2)
        ]
        for offset in offsets {
            let shadow = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            shadow.text = text
            shadow.fontSize = size
            shadow.fontColor = ink
            shadow.verticalAlignmentMode = .center
            shadow.horizontalAlignmentMode = .center
            shadow.position = offset
            root.addChild(shadow)
        }
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = text
        label.fontSize = size
        label.fontColor = color
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        root.addChild(label)
        return root
    }

    static func landingMark(at point: CGPoint) -> SKNode {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -9, y: -9))
        path.addLine(to: CGPoint(x: 9, y: 9))
        path.move(to: CGPoint(x: -9, y: 9))
        path.addLine(to: CGPoint(x: 9, y: -9))
        let mark = SKShapeNode(path: path)
        mark.strokeColor = ink
        mark.lineWidth = line + 1.2
        mark.lineCap = .round
        mark.position = point
        let dot = SKShapeNode(circleOfRadius: 3.5)
        dot.fillColor = playerGold
        dot.strokeColor = ink
        dot.lineWidth = 1.6
        mark.addChild(dot)
        return mark
    }

    /// Dark wood board: deep fill, thick ink, inner highlight.
    static func plaque(size: CGSize, grounded: Bool = true) -> SKNode {
        let root = SKNode()
        if grounded {
            let drop = shadowEllipse(width: size.width * 0.72, height: 14)
            drop.position = CGPoint(x: 8, y: -size.height / 2 + 4)
            drop.zPosition = -1
            root.addChild(drop)
        }
        let crop = SKCropNode()
        let mask = SKShapeNode(rectOf: size, cornerRadius: 16)
        mask.fillColor = .white
        mask.strokeColor = .clear
        crop.maskNode = mask
        tile(woodTexture, into: crop, size: size)
        let wash = SKSpriteNode(color: SKColor(red: 0.20, green: 0.10, blue: 0.07, alpha: 0.78), size: size)
        crop.addChild(wash)
        root.addChild(crop)
        let frame = SKShapeNode(rectOf: size, cornerRadius: 16)
        frame.fillColor = .clear
        frame.strokeColor = ink
        frame.lineWidth = line
        frame.zPosition = 2
        root.addChild(frame)
        let inner = SKShapeNode(rectOf: CGSize(width: max(8, size.width - 12), height: max(8, size.height - 12)), cornerRadius: 12)
        inner.fillColor = .clear
        inner.strokeColor = SKColor(red: 1, green: 0.93, blue: 0.78, alpha: 0.55)
        inner.lineWidth = 2
        inner.zPosition = 2
        root.addChild(inner)
        return root
    }

    static func darkened(_ color: SKColor, by amount: CGFloat) -> SKColor {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return SKColor(red: red * amount, green: green * amount, blue: blue * amount, alpha: alpha)
    }

    private static func tile(_ texture: SKTexture, into crop: SKCropNode, size: CGSize) {
        let tile: CGFloat = 64
        let columns = Int(ceil(size.width / tile)) + 1
        let rows = Int(ceil(size.height / tile)) + 1
        for row in 0..<rows {
            for column in 0..<columns {
                let sprite = SKSpriteNode(texture: texture, size: CGSize(width: tile, height: tile))
                sprite.position = CGPoint(
                    x: -size.width / 2 + tile / 2 + CGFloat(column) * tile,
                    y: -size.height / 2 + tile / 2 + CGFloat(row) * tile
                )
                crop.addChild(sprite)
            }
        }
    }

    private static func renderer(side: Int, opaque: Bool, draw: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = opaque
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            draw(context.cgContext)
        }
    }
}
