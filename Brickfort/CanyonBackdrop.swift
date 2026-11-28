import SpriteKit

/// Warm canyon behind the tanks. Far ridges sit on their own layer so the camera can lag them.
final class CanyonBackdrop: SKNode {
    private let farLayer = SKNode()

    func layout(width: CGFloat, height: CGFloat, groundTop: CGFloat) {
        removeAllChildren()
        farLayer.removeAllChildren()
        farLayer.position = .zero
        addChild(farLayer)

        let span = width * 2.6
        let sky = SKSpriteNode(color: SKColor(red: 0.99, green: 0.82, blue: 0.58, alpha: 1), size: CGSize(width: span, height: height * 2.2))
        sky.position = CGPoint(x: width / 2, y: height / 2)
        sky.zPosition = -1
        farLayer.addChild(sky)
        let painting = SKSpriteNode(texture: ArtKit.texture("canyon") ?? ArtKit.texture("backdrop") ?? SKTexture())
        let texSize = painting.texture?.size() ?? CGSize(width: 16, height: 9)
        let scale = max(span / max(texSize.width, 1), (height * 1.4) / max(texSize.height, 1))
        painting.size = CGSize(width: texSize.width * scale, height: texSize.height * scale)
        painting.position = CGPoint(x: width / 2, y: max(height / 2, groundTop))
        painting.zPosition = 0
        farLayer.addChild(painting)
    }

    func parallax(x: CGFloat, y: CGFloat) {
        farLayer.position = CGPoint(x: x * 0.55, y: y * 0.22)
    }

    private func mesa(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, color: SKColor, parent: SKNode) {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -width / 2, y: 0))
        path.addLine(to: CGPoint(x: -width * 0.22, y: height))
        path.addLine(to: CGPoint(x: -width * 0.04, y: height * 0.78))
        path.addLine(to: CGPoint(x: width * 0.16, y: height * 0.96))
        path.addLine(to: CGPoint(x: width / 2, y: 0))
        path.closeSubpath()
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = Poster.ink
        node.lineWidth = Poster.line
        node.position = CGPoint(x: x, y: y)
        node.zPosition = 2
        let gleam = SKShapeNode(rectOf: CGSize(width: width * 0.18, height: 5), cornerRadius: 2)
        gleam.fillColor = Poster.highlight
        gleam.strokeColor = .clear
        gleam.position = CGPoint(x: -width * 0.08, y: height * 0.62)
        gleam.zRotation = 0.15
        node.addChild(gleam)
        parent.addChild(node)
    }

    private func shrine(x: CGFloat, y: CGFloat) {
        let shadow = Poster.shadowEllipse(width: 36, height: 8)
        shadow.position = CGPoint(x: x, y: y - 14)
        shadow.zPosition = 2.2
        addChild(shadow)

        let wall = SKShapeNode(rectOf: CGSize(width: 28, height: 22), cornerRadius: 2)
        wall.fillColor = SKColor(red: 0.55, green: 0.62, blue: 0.72, alpha: 1)
        wall.strokeColor = Poster.ink
        wall.lineWidth = Poster.line
        wall.position = CGPoint(x: x, y: y)
        wall.zPosition = 2.4
        Poster.addLight(to: wall, size: CGSize(width: 28, height: 22))
        addChild(wall)

        let path = CGMutablePath()
        path.move(to: CGPoint(x: -18, y: 0))
        path.addLine(to: CGPoint(x: 0, y: 16))
        path.addLine(to: CGPoint(x: 18, y: 0))
        path.closeSubpath()
        let roof = SKShapeNode(path: path)
        roof.fillColor = Poster.enemyBlue
        roof.strokeColor = Poster.ink
        roof.lineWidth = Poster.line
        roof.position = CGPoint(x: x, y: y + 12)
        roof.zPosition = 2.5
        addChild(roof)
    }
}
