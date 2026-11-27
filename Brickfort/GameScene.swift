import SpriteKit
import UIKit

final class GameScene: SKScene {
    private enum Side {
        case player
        case enemy
    }

    private enum Phase {
        case title
        case aim
        case aiming
        case flying
        case waitEnemy
        case roundOver
    }

    private enum Tune {
        static let gravity: CGFloat = -980
        static let baseSpeed: CGFloat = 440
        static let speedPerLevel: CGFloat = 55
        static let groundTop: CGFloat = 118
        static let blockW: CGFloat = 30
        static let blockH: CGFloat = 24
        static let columns = 3
        static let playerRows = 4
        static let maxExtraRows = 3
        static let shotsPerRound = 3
        static let maxPower = 6
    }

    private final class Shot {
        let owner: Side
        var position: CGPoint
        var velocity: CGVector
        let node: SKShapeNode

        init(owner: Side, position: CGPoint, velocity: CGVector, node: SKShapeNode) {
            self.owner = owner
            self.position = position
            self.velocity = velocity
            self.node = node
        }
    }

    private var phase: Phase = .title
    private var roundIndex = 1
    private var coins = 0
    private var trophies = 0
    private var powerLevel = 1
    private var shotsLeft = Tune.shotsPerRound
    private var aimAngle: CGFloat = 0.75
    private var aimPower: CGFloat = 0.7
    private var didSetUp = false
    private var lastTime: TimeInterval = 0
    private var enemyWait: TimeInterval?
    private var settleWait: TimeInterval?
    private var settleOwner: Side?
    private var activeShot: Shot?
    private var demoArmed = false

    private let aimGuide = SKNode()
    private var playerCannon = SKNode()
    private var enemyCannon = SKNode()
    private var titleNode: SKNode?
    private var resultPanel: SKNode?
    private var upgradeLabel: SKLabelNode?

    private let roundLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let trophyLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let coinLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let shotLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
    private let hintLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")

    override func didMove(to view: SKView) {
        guard !didSetUp else { return }
        didSetUp = true
        backgroundColor = SKColor(red: 0.55, green: 0.76, blue: 0.90, alpha: 1)
        physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)
        loadProgress()
        buildScenery()
        buildForts()
        buildHUD()
        addChild(aimGuide)
        aimGuide.zPosition = 4
        showTitle()
        demoArmed = ProcessInfo.processInfo.arguments.contains("--demo")
        if demoArmed {
            titleNode?.removeFromParent()
            phase = .aim
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 0 : min(0.033, currentTime - lastTime)
        lastTime = currentTime
        guard dt > 0 else { return }

        if demoArmed && phase == .aim {
            demoArmed = false
            fire(from: .player, angle: 0.85, power: 0.82)
            shotsLeft -= 1
        }

        stepShot(CGFloat(dt))
        stepTimers(dt)
        updateHUD()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        if phase == .roundOver {
            let hit = nodes(at: point).compactMap(\.name)
            if hit.contains("next") {
                nextRound()
            } else if hit.contains("upgrade") {
                upgrade()
            }
            return
        }
        if phase == .title {
            titleNode?.run(.sequence([.fadeOut(withDuration: 0.15), .removeFromParent()]))
            titleNode = nil
            phase = .aim
            return
        }
        guard phase == .aim, shotsLeft > 0 else { return }
        phase = .aiming
        updateAim(point)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .aiming, let point = touches.first?.location(in: self) else { return }
        updateAim(point)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .aiming else { return }
        if let point = touches.first?.location(in: self) {
            updateAim(point)
        }
        aimGuide.removeAllChildren()
        fire(from: .player, angle: aimAngle, power: aimPower)
        shotsLeft -= 1
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .aiming else { return }
        phase = .aim
        aimGuide.removeAllChildren()
    }

    private func buildScenery() {
        let sun = SKShapeNode(circleOfRadius: 26)
        sun.fillColor = SKColor(red: 0.99, green: 0.84, blue: 0.42, alpha: 1)
        sun.strokeColor = .clear
        sun.position = CGPoint(x: 318, y: 760)
        sun.zPosition = -2
        addChild(sun)

        for hill in [
            (CGPoint(x: 70, y: 150), CGSize(width: 220, height: 90), SKColor(red: 0.62, green: 0.78, blue: 0.62, alpha: 1)),
            (CGPoint(x: 300, y: 140), CGSize(width: 260, height: 80), SKColor(red: 0.55, green: 0.74, blue: 0.58, alpha: 1))
        ] {
            let node = SKShapeNode(ellipseOf: hill.1)
            node.fillColor = hill.2
            node.strokeColor = .clear
            node.position = hill.0
            node.zPosition = -1
            addChild(node)
        }

        let ground = SKSpriteNode(color: SKColor(red: 0.86, green: 0.72, blue: 0.48, alpha: 1), size: CGSize(width: size.width, height: Tune.groundTop))
        ground.anchorPoint = CGPoint(x: 0.5, y: 0)
        ground.position = CGPoint(x: size.width / 2, y: 0)
        ground.zPosition = 0
        let body = SKPhysicsBody(rectangleOf: ground.size, center: CGPoint(x: 0, y: ground.size.height / 2))
        body.isDynamic = false
        body.friction = 0.9
        body.categoryBitMask = 1
        body.collisionBitMask = 1
        ground.physicsBody = body
        addChild(ground)

        let stripe = SKSpriteNode(color: SKColor(red: 0.76, green: 0.60, blue: 0.36, alpha: 1), size: CGSize(width: size.width, height: 10))
        stripe.anchorPoint = CGPoint(x: 0.5, y: 0)
        stripe.position = CGPoint(x: size.width / 2, y: Tune.groundTop - 10)
        stripe.zPosition = 1
        addChild(stripe)
    }

    private func buildForts() {
        childNode(withName: "block")?.removeFromParent()
        enumerateChildNodes(withName: "block") { node, _ in node.removeFromParent() }
        playerCannon.removeFromParent()
        enemyCannon.removeFromParent()

        let enemyRows = Tune.playerRows + min(Tune.maxExtraRows, roundIndex - 1)
        buildFort(side: .player, rows: Tune.playerRows)
        buildFort(side: .enemy, rows: enemyRows)
        playerCannon = makeCannon()
        enemyCannon = makeCannon()
        playerCannon.position = cannonPosition(.player)
        enemyCannon.position = cannonPosition(.enemy)
        playerCannon.zRotation = 0.75
        enemyCannon.zRotation = .pi - 0.75
        playerCannon.zPosition = 3
        enemyCannon.zPosition = 3
        addChild(playerCannon)
        addChild(enemyCannon)
    }

    private func buildFort(side: Side, rows: Int) {
        let originX = fortOriginX(side)
        for row in 0..<rows {
            for col in 0..<Tune.columns {
                let node = SKShapeNode(rectOf: CGSize(width: Tune.blockW - 2, height: Tune.blockH - 2), cornerRadius: 2)
                node.fillColor = stoneColor(side: side, row: row)
                node.strokeColor = SKColor(white: 0, alpha: 0.18)
                node.lineWidth = 1
                node.position = CGPoint(
                    x: originX + CGFloat(col) * Tune.blockW + Tune.blockW / 2,
                    y: Tune.groundTop + CGFloat(row) * Tune.blockH + Tune.blockH / 2
                )
                node.zPosition = 2
                node.name = "block"
                node.userData = ["side": side == .player ? "player" : "enemy"]
                let body = SKPhysicsBody(rectangleOf: CGSize(width: Tune.blockW - 2, height: Tune.blockH - 2))
                body.isDynamic = true
                body.pinned = true
                body.mass = 0.35
                body.friction = 0.75
                body.restitution = 0.04
                body.linearDamping = 0.35
                body.angularDamping = 0.3
                body.categoryBitMask = 1
                body.collisionBitMask = 1
                node.physicsBody = body
                if row == rows - 1 && col == 1 {
                    node.addChild(pennant(side: side))
                }
                addChild(node)
            }
        }
    }

    private func pennant(side: Side) -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: 18, y: 5))
        path.addLine(to: CGPoint(x: 0, y: 10))
        path.closeSubpath()
        let flag = SKShapeNode(path: path)
        flag.fillColor = side == .player
            ? SKColor(red: 0.25, green: 0.48, blue: 0.78, alpha: 1)
            : SKColor(red: 0.78, green: 0.28, blue: 0.22, alpha: 1)
        flag.strokeColor = .clear
        flag.position = CGPoint(x: -2, y: Tune.blockH / 2)
        return flag
    }

    private func makeCannon() -> SKNode {
        let root = SKNode()
        let base = SKShapeNode(rectOf: CGSize(width: 22, height: 8), cornerRadius: 2)
        base.fillColor = SKColor(white: 0.18, alpha: 1)
        base.strokeColor = .clear
        base.position = CGPoint(x: 0, y: -8)
        let barrel = SKShapeNode(rectOf: CGSize(width: 36, height: 10), cornerRadius: 3)
        barrel.fillColor = SKColor(white: 0.16, alpha: 1)
        barrel.strokeColor = .clear
        barrel.position = CGPoint(x: 16, y: 0)
        let mouth = SKShapeNode(circleOfRadius: 5)
        mouth.fillColor = SKColor(red: 0.95, green: 0.78, blue: 0.28, alpha: 1)
        mouth.strokeColor = .clear
        mouth.position = CGPoint(x: 34, y: 0)
        root.addChild(base)
        root.addChild(barrel)
        root.addChild(mouth)
        return root
    }

    private func buildHUD() {
        configure(roundLabel, size: 16, align: .left)
        configure(trophyLabel, size: 16, align: .center)
        configure(coinLabel, size: 16, align: .right)
        configure(shotLabel, size: 15, align: .left)
        configure(hintLabel, size: 15, align: .center)
        hintLabel.fontColor = SKColor(white: 0.15, alpha: 0.85)
        for label in [roundLabel, trophyLabel, coinLabel, shotLabel, hintLabel] {
            label.zPosition = 10
            addChild(label)
        }
        roundLabel.position = CGPoint(x: 20, y: size.height - 52)
        trophyLabel.position = CGPoint(x: size.width / 2, y: size.height - 52)
        coinLabel.position = CGPoint(x: size.width - 20, y: size.height - 52)
        shotLabel.position = CGPoint(x: 20, y: size.height - 80)
        hintLabel.position = CGPoint(x: size.width / 2, y: 470)
    }

    private func configure(_ label: SKLabelNode, size: CGFloat, align: SKLabelHorizontalAlignmentMode) {
        label.fontSize = size
        label.fontColor = SKColor(white: 0.12, alpha: 1)
        label.horizontalAlignmentMode = align
        label.verticalAlignmentMode = .center
    }

    private func showTitle() {
        let root = SKNode()
        root.zPosition = 12
        root.position = CGPoint(x: size.width / 2, y: 560)
        let title = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        title.text = "砖垒"
        title.fontSize = 54
        title.fontColor = SKColor(white: 0.12, alpha: 1)
        title.verticalAlignmentMode = .center
        let sub = SKLabelNode(fontNamed: "PingFangSC-Medium")
        sub.text = "点一下开始"
        sub.fontSize = 18
        sub.fontColor = SKColor(white: 0.18, alpha: 0.9)
        sub.position = CGPoint(x: 0, y: -42)
        sub.verticalAlignmentMode = .center
        root.addChild(title)
        root.addChild(sub)
        addChild(root)
        titleNode = root
    }

    private func updateHUD() {
        roundLabel.text = "第 \(roundIndex) 局"
        trophyLabel.text = "奖杯 \(trophies)"
        coinLabel.text = "金币 \(coins)"
        shotLabel.text = "炮弹 \(shotsLeft)    威力 \(powerLevel)"
        let showHint = phase == .aim || phase == .aiming
        hintLabel.isHidden = !showHint
        hintLabel.text = phase == .aiming ? "松开就开炮" : "按住瞄准，松手开炮"
    }

    private func updateAim(_ point: CGPoint) {
        let origin = playerCannon.position
        var angle = atan2(point.y - origin.y, point.x - origin.x)
        angle = min(1.2, max(0.25, angle))
        let distance = hypot(point.x - origin.x, point.y - origin.y)
        aimAngle = angle
        aimPower = min(1, max(0.35, (distance - 24) / 190))
        playerCannon.zRotation = angle
        drawAim(from: muzzle(of: playerCannon), angle: angle, power: aimPower, upgraded: true)
    }

    private func drawAim(from start: CGPoint, angle: CGFloat, power: CGFloat, upgraded: Bool) {
        aimGuide.removeAllChildren()
        let points = flightPoints(from: start, angle: angle, power: power, upgraded: upgraded, step: 5)
        for (index, point) in points.enumerated() where index % 2 == 0 {
            let dot = SKShapeNode(circleOfRadius: 3.5)
            dot.fillColor = SKColor(red: 0.95, green: 0.78, blue: 0.22, alpha: 0.9)
            dot.strokeColor = .clear
            dot.position = point
            aimGuide.addChild(dot)
        }
    }

    private func fire(from owner: Side, angle: CGFloat, power: CGFloat) {
        let cannon = owner == .player ? playerCannon : enemyCannon
        cannon.zRotation = angle
        let start = muzzle(of: cannon)
        let velocity = launchVelocity(angle: angle, power: power, upgraded: owner == .player)
        let node = SKShapeNode(circleOfRadius: 7)
        node.fillColor = SKColor(red: 0.96, green: 0.72, blue: 0.18, alpha: 1)
        node.strokeColor = SKColor(white: 0.15, alpha: 0.4)
        node.lineWidth = 1
        node.position = start
        node.zPosition = 6
        addChild(node)
        activeShot = Shot(owner: owner, position: start, velocity: velocity, node: node)
        phase = .flying
        play("shot")
    }

    private func stepShot(_ dt: CGFloat) {
        guard let shot = activeShot else { return }
        shot.velocity.dy += Tune.gravity * dt
        shot.position.x += shot.velocity.dx * dt
        shot.position.y += shot.velocity.dy * dt
        shot.node.position = shot.position

        let target: Side = shot.owner == .player ? .enemy : .player
        if let hit = blocks(on: target).first(where: { $0.frame.insetBy(dx: -4, dy: -4).contains(shot.position) }) {
            impact(at: hit.position, velocity: shot.velocity, target: target)
            finishFlight(owner: shot.owner)
            return
        }
        if shot.position.y <= Tune.groundTop || shot.position.x < -20 || shot.position.x > size.width + 20 {
            puff(at: CGPoint(x: min(max(shot.position.x, 12), size.width - 12), y: max(shot.position.y, Tune.groundTop)))
            finishFlight(owner: shot.owner)
        }
    }

    private func finishFlight(owner: Side) {
        activeShot?.node.removeFromParent()
        activeShot = nil
        settleOwner = owner
        settleWait = 0.45
        phase = .flying
    }

    private func stepTimers(_ dt: TimeInterval) {
        if var wait = settleWait {
            wait -= dt
            if wait <= 0 {
                settleWait = nil
                let owner = settleOwner ?? .player
                settleOwner = nil
                resolve(after: owner)
            } else {
                settleWait = wait
            }
        }
        if var wait = enemyWait {
            wait -= dt
            if wait <= 0 {
                enemyWait = nil
                guard phase != .roundOver else { return }
                let aim = enemyAim()
                fire(from: .enemy, angle: aim.angle, power: aim.power)
            } else {
                enemyWait = wait
            }
        }
    }

    private func resolve(after owner: Side) {
        guard phase != .roundOver else { return }
        if owner == .player {
            if pinnedCount(.enemy) == 0 {
                endRound(won: true)
                return
            }
            phase = .waitEnemy
            enemyWait = 0.45
        } else if pinnedCount(.player) == 0 {
            endRound(won: false)
        } else if shotsLeft == 0 {
            endRound(won: nil)
        } else {
            phase = .aim
        }
    }

    private func impact(at point: CGPoint, velocity: CGVector, target: Side) {
        puff(at: point)
        play("crumble")
        for block in blocks(on: target) {
            let dx = block.position.x - point.x
            let dy = block.position.y - point.y
            let distance = max(1, hypot(dx, dy))
            guard distance < 54 else { continue }
            guard let body = block.physicsBody else { continue }
            let wasPinned = body.pinned
            body.pinned = false
            if wasPinned && target == .enemy {
                coins += 1
            }
            let scale = (54 - distance) / 54
            body.applyImpulse(CGVector(
                dx: (dx / distance * 14 + velocity.dx * 0.004) * scale,
                dy: (dy / distance * 12 + 8) * scale
            ))
            body.angularVelocity = CGFloat.random(in: -6...6)
        }
        save()
    }

    private func endRound(won: Bool?) {
        guard phase != .roundOver else { return }
        enemyWait = nil
        settleWait = nil
        activeShot?.node.removeFromParent()
        activeShot = nil
        phase = .roundOver
        if won == true {
            trophies += 1
            coins += 5
            roundIndex += 1
        }
        save()
        aimGuide.removeAllChildren()

        let title: String
        let detail: String
        if won == true {
            title = "堡垒倒塌"
            detail = "奖杯 +1，下一座更高"
        } else if won == false {
            title = "你的堡垒倒了"
            detail = "金币还在，再试一次"
        } else {
            title = "双方都还站着"
            detail = "换个角度再打"
        }
        showResult(title: title, detail: detail)
    }

    private func showResult(title: String, detail: String) {
        resultPanel?.removeFromParent()
        let panel = SKNode()
        panel.zPosition = 20
        panel.position = CGPoint(x: size.width / 2, y: size.height * 0.56)

        let card = SKShapeNode(rectOf: CGSize(width: 286, height: 236), cornerRadius: 18)
        card.fillColor = SKColor(red: 0.14, green: 0.16, blue: 0.2, alpha: 0.94)
        card.strokeColor = .clear
        panel.addChild(card)

        let titleLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        titleLabel.text = title
        titleLabel.fontSize = 28
        titleLabel.fontColor = .white
        titleLabel.position = CGPoint(x: 0, y: 74)
        titleLabel.verticalAlignmentMode = .center
        panel.addChild(titleLabel)

        let detailLabel = SKLabelNode(fontNamed: "PingFangSC-Regular")
        detailLabel.text = detail
        detailLabel.fontSize = 16
        detailLabel.fontColor = SKColor(white: 0.86, alpha: 1)
        detailLabel.position = CGPoint(x: 0, y: 40)
        detailLabel.verticalAlignmentMode = .center
        panel.addChild(detailLabel)

        panel.addChild(button(title: "下一局", name: "next", y: -8))
        let upgrade = button(title: upgradeTitle(), name: "upgrade", y: -72)
        panel.addChild(upgrade)
        upgradeLabel = upgrade.children.compactMap { $0 as? SKLabelNode }.first
        addChild(panel)
        resultPanel = panel
    }

    private func button(title: String, name: String, y: CGFloat) -> SKNode {
        let root = SKNode()
        root.position = CGPoint(x: 0, y: y)
        root.name = name
        let shape = SKShapeNode(rectOf: CGSize(width: 210, height: 46), cornerRadius: 12)
        shape.fillColor = name == "next"
            ? SKColor(red: 0.93, green: 0.62, blue: 0.18, alpha: 1)
            : SKColor(red: 0.28, green: 0.48, blue: 0.72, alpha: 1)
        shape.strokeColor = .clear
        shape.name = name
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = title
        label.fontSize = 17
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.name = name
        root.addChild(shape)
        root.addChild(label)
        return root
    }

    private func upgradeTitle() -> String {
        if powerLevel >= Tune.maxPower { return "威力已满" }
        return "升级威力 · \(upgradeCost()) 金币"
    }

    private func upgradeCost() -> Int {
        8 * powerLevel
    }

    private func upgrade() {
        let cost = upgradeCost()
        guard powerLevel < Tune.maxPower, coins >= cost else { return }
        coins -= cost
        powerLevel += 1
        save()
        upgradeLabel?.text = upgradeTitle()
        updateHUD()
    }

    private func nextRound() {
        resultPanel?.removeFromParent()
        resultPanel = nil
        shotsLeft = Tune.shotsPerRound
        buildForts()
        phase = .aim
        save()
        updateHUD()
    }

    private func enemyAim() -> (angle: CGFloat, power: CGFloat) {
        let power: CGFloat = 0.78
        let startBase = cannonPosition(.enemy)
        var bestAngle: CGFloat = .pi - 0.8
        var bestScore = CGFloat.greatestFiniteMagnitude
        let target = CGPoint(x: fortOriginX(.player) + Tune.blockW * 1.5, y: Tune.groundTop + 70)
        for step in 0..<28 {
            let angle = CGFloat.pi - (0.28 + 0.95 * CGFloat(step) / 27)
            enemyCannon.position = startBase
            enemyCannon.zRotation = angle
            let points = flightPoints(from: muzzle(of: enemyCannon), angle: angle, power: power, upgraded: false, step: 2)
            let score = points.reduce(CGFloat.greatestFiniteMagnitude) { best, point in
                min(best, hypot(point.x - target.x, point.y - target.y))
            }
            if score < bestScore {
                bestScore = score
                bestAngle = angle
            }
        }
        return (bestAngle + CGFloat.random(in: -0.03...0.03), power)
    }

    private func flightPoints(from start: CGPoint, angle: CGFloat, power: CGFloat, upgraded: Bool, step: Int) -> [CGPoint] {
        var velocity = launchVelocity(angle: angle, power: power, upgraded: upgraded)
        var point = start
        var points: [CGPoint] = []
        let dt: CGFloat = 1.0 / 60.0
        for index in 0..<90 {
            velocity.dy += Tune.gravity * dt
            point.x += velocity.dx * dt
            point.y += velocity.dy * dt
            if index % step == 0 {
                points.append(point)
            }
            if point.y <= Tune.groundTop || point.x < 0 || point.x > size.width {
                break
            }
        }
        return points
    }

    private func launchVelocity(angle: CGFloat, power: CGFloat, upgraded: Bool) -> CGVector {
        let levelBonus = upgraded ? CGFloat(powerLevel - 1) * Tune.speedPerLevel : 0
        let speed = (Tune.baseSpeed + levelBonus) * (0.62 + 0.38 * power)
        return CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
    }

    private func muzzle(of cannon: SKNode) -> CGPoint {
        let angle = cannon.zRotation
        return CGPoint(
            x: cannon.position.x + cos(angle) * 34,
            y: cannon.position.y + sin(angle) * 34
        )
    }

    private func cannonPosition(_ side: Side) -> CGPoint {
        let x: CGFloat = side == .player ? 150 : size.width - 150
        return CGPoint(x: x, y: Tune.groundTop + 28)
    }

    private func fortOriginX(_ side: Side) -> CGFloat {
        side == .player ? 28 : size.width - 28 - CGFloat(Tune.columns) * Tune.blockW
    }

    private func blocks(on side: Side) -> [SKShapeNode] {
        var found: [SKShapeNode] = []
        enumerateChildNodes(withName: "block") { node, _ in
            guard let shape = node as? SKShapeNode else { return }
            let raw = shape.userData?["side"] as? String
            if (side == .player && raw == "player") || (side == .enemy && raw == "enemy") {
                found.append(shape)
            }
        }
        return found
    }

    private func pinnedCount(_ side: Side) -> Int {
        blocks(on: side).filter { $0.physicsBody?.pinned == true }.count
    }

    private func stoneColor(side: Side, row: Int) -> SKColor {
        let lift = CGFloat(row) * 0.025
        if side == .player {
            return SKColor(red: 0.42 + lift, green: 0.52 + lift, blue: 0.60, alpha: 1)
        }
        return SKColor(red: 0.66 + lift, green: 0.38, blue: 0.30, alpha: 1)
    }

    private func puff(at point: CGPoint) {
        let cloud = SKShapeNode(circleOfRadius: 8)
        cloud.fillColor = SKColor(white: 0.95, alpha: 0.75)
        cloud.strokeColor = .clear
        cloud.position = point
        cloud.zPosition = 7
        addChild(cloud)
        cloud.run(.sequence([
            .group([.scale(to: 2.6, duration: 0.22), .fadeOut(withDuration: 0.22)]),
            .removeFromParent()
        ]))
    }

    private func play(_ name: String) {
        run(SKAction.playSoundFileNamed("\(name).wav", waitForCompletion: false))
    }

    private func loadProgress() {
        let store = UserDefaults.standard
        coins = store.integer(forKey: "brickfort.coins")
        trophies = store.integer(forKey: "brickfort.trophies")
        let storedRound = store.integer(forKey: "brickfort.round")
        let storedPower = store.integer(forKey: "brickfort.power")
        roundIndex = max(1, storedRound)
        powerLevel = min(Tune.maxPower, max(1, storedPower == 0 ? 1 : storedPower))
    }

    private func save() {
        let store = UserDefaults.standard
        store.set(coins, forKey: "brickfort.coins")
        store.set(trophies, forKey: "brickfort.trophies")
        store.set(roundIndex, forKey: "brickfort.round")
        store.set(powerLevel, forKey: "brickfort.power")
    }
}
