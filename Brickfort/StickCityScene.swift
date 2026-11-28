import SpriteKit
import UIKit

// Top-down stick-figure neighborhood. Original city, delivery jobs, no licensed characters.

private enum CityTune {
    static let road: CGFloat = 120
    static let blockW: CGFloat = 380
    static let blockH: CGFloat = 340
    static let cols = 3
    static let rows = 4
    static let pad: CGFloat = 36
    static let walkSpeed: CGFloat = 168
    static let driveSpeed: CGFloat = 320
    static let personRadius: CGFloat = 12
    static let carRadius: CGFloat = 20
}

private struct Shop {
    let name: String
    let hue: CGFloat
    let door: CGPoint
    let lines: [String]
}

private struct Errand {
    let fromIndex: Int
    let toIndex: Int
    let pay: Int
}

private struct Room {
    let bounds: CGRect
    let solids: [CGRect]
    let clerk: CGPoint
    let exit: CGPoint
    let counter: CGPoint
    let center: CGPoint
    let spawn: CGPoint
}

private final class Stickman {
    let node = SKNode()
    private let leftLeg: SKShapeNode
    private let rightLeg: SKShapeNode
    private let leftArm: SKShapeNode
    private let rightArm: SKShapeNode
    private let look = SKNode()
    private var phase: CGFloat = 0

    init(shirt: SKColor, hat: SKColor? = nil) {
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 18, height: 7))
        shadow.fillColor = SKColor(white: 0, alpha: 0.22)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -2)

        leftLeg = Stickman.limb(length: 14)
        rightLeg = Stickman.limb(length: 14)
        leftLeg.position = CGPoint(x: -3.5, y: 10)
        rightLeg.position = CGPoint(x: 3.5, y: 10)

        let shirtNode = SKShapeNode(rectOf: CGSize(width: 14, height: 13), cornerRadius: 3)
        shirtNode.fillColor = shirt
        shirtNode.strokeColor = SKColor(white: 0.1, alpha: 1)
        shirtNode.lineWidth = 1.5
        shirtNode.position = CGPoint(x: 0, y: 16)

        let body = Stickman.limb(length: 14)
        body.position = CGPoint(x: 0, y: 22)

        leftArm = Stickman.limb(length: 12)
        rightArm = Stickman.limb(length: 12)
        leftArm.position = CGPoint(x: 0, y: 20)
        rightArm.position = CGPoint(x: 0, y: 20)
        leftArm.zRotation = -0.3
        rightArm.zRotation = 0.3

        let head = SKShapeNode(circleOfRadius: 7)
        head.fillColor = SKColor(red: 0.96, green: 0.84, blue: 0.72, alpha: 1)
        head.strokeColor = SKColor(white: 0.1, alpha: 1)
        head.lineWidth = 1.5
        head.position = CGPoint(x: 0, y: 30)

        let leftEye = SKShapeNode(circleOfRadius: 1.2)
        let rightEye = SKShapeNode(circleOfRadius: 1.2)
        leftEye.fillColor = .black
        rightEye.fillColor = .black
        leftEye.strokeColor = .clear
        rightEye.strokeColor = .clear
        leftEye.position = CGPoint(x: -2.4, y: 0.4)
        rightEye.position = CGPoint(x: 2.4, y: 0.4)
        look.addChild(leftEye)
        look.addChild(rightEye)
        head.addChild(look)

        node.addChild(shadow)
        node.addChild(leftLeg)
        node.addChild(rightLeg)
        node.addChild(shirtNode)
        node.addChild(body)
        node.addChild(leftArm)
        node.addChild(rightArm)
        node.addChild(head)

        if let hat {
            let brim = SKShapeNode(rectOf: CGSize(width: 18, height: 3), cornerRadius: 1)
            brim.fillColor = SKColor(white: 0.12, alpha: 1)
            brim.strokeColor = .clear
            brim.position = CGPoint(x: 0, y: 36)
            let cap = SKShapeNode(rectOf: CGSize(width: 12, height: 6), cornerRadius: 2)
            cap.fillColor = hat
            cap.strokeColor = SKColor(white: 0.1, alpha: 1)
            cap.lineWidth = 1
            cap.position = CGPoint(x: 0, y: 39)
            node.addChild(brim)
            node.addChild(cap)
        }
    }

    func setMoving(_ direction: CGVector, dt: CGFloat, moving: Bool) {
        if moving {
            phase += dt * 11
            let swing = sin(phase)
            leftLeg.zRotation = swing * 0.6
            rightLeg.zRotation = -swing * 0.6
            leftArm.zRotation = -0.25 - swing * 0.45
            rightArm.zRotation = 0.25 + swing * 0.45
            let length = hypot(direction.dx, direction.dy)
            if length > 0.01 {
                look.position = CGPoint(x: direction.dx / length * 1.5, y: direction.dy / length * 1.5)
            }
        } else {
            leftLeg.zRotation = 0
            rightLeg.zRotation = 0
            leftArm.zRotation = -0.25
            rightArm.zRotation = 0.25
        }
    }

    private static func limb(length: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: 0, y: -length))
        let line = SKShapeNode(path: path)
        line.strokeColor = SKColor(white: 0.1, alpha: 1)
        line.lineWidth = 3
        line.lineCap = .round
        return line
    }
}

private final class Cruiser {
    let node = SKNode()
    var position: CGPoint {
        get { node.position }
        set { node.position = newValue }
    }

    init(paint: SKColor) {
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 30, height: 46))
        shadow.fillColor = SKColor(white: 0, alpha: 0.2)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 2, y: -3)

        let body = SKShapeNode(rectOf: CGSize(width: 26, height: 46), cornerRadius: 6)
        body.fillColor = paint
        body.strokeColor = SKColor(white: 0.1, alpha: 1)
        body.lineWidth = 2

        let glass = SKShapeNode(rectOf: CGSize(width: 16, height: 14), cornerRadius: 3)
        glass.fillColor = SKColor(red: 0.75, green: 0.9, blue: 0.96, alpha: 1)
        glass.strokeColor = .clear
        glass.position = CGPoint(x: 0, y: 8)

        let leftLamp = SKShapeNode(circleOfRadius: 2.5)
        let rightLamp = SKShapeNode(circleOfRadius: 2.5)
        leftLamp.fillColor = SKColor(red: 1, green: 0.95, blue: 0.7, alpha: 1)
        rightLamp.fillColor = leftLamp.fillColor
        leftLamp.strokeColor = .clear
        rightLamp.strokeColor = .clear
        leftLamp.position = CGPoint(x: -7, y: 20)
        rightLamp.position = CGPoint(x: 7, y: 20)

        node.addChild(shadow)
        node.addChild(body)
        node.addChild(glass)
        node.addChild(leftLamp)
        node.addChild(rightLamp)
        node.zRotation = -.pi / 2
    }
}

private final class Walker {
    let stick: Stickman
    var route: [CGPoint]
    var routeIndex = 0
    var scatter = CGVector.zero
    var scatterTime: CGFloat = 0
    let lines: [String]
    var lineIndex = 0
    var chatLeft: CGFloat = 0

    var position: CGPoint {
        get { stick.node.position }
        set { stick.node.position = newValue }
    }

    init(shirt: SKColor, route: [CGPoint], lines: [String]) {
        stick = Stickman(shirt: shirt)
        self.route = route
        self.lines = lines
        position = route[0]
    }
}

final class StickCityScene: SKScene {
    private let cameraNode = SKCameraNode()
    private let player = Stickman(shirt: SKColor(red: 0.95, green: 0.55, blue: 0.2, alpha: 1))
    private let cop = Stickman(
        shirt: SKColor(red: 0.25, green: 0.45, blue: 0.9, alpha: 1),
        hat: SKColor(red: 0.18, green: 0.32, blue: 0.72, alpha: 1)
    )
    private var cars: [Cruiser] = []
    private var walkers: [Walker] = []
    private var solids: [CGRect] = []
    private var shops: [Shop] = []
    private var errands: [Errand] = []
    private var room: Room?
    private var insideIndex: Int?
    private var interiorWalls: [SKSpriteNode] = []
    private let clerk = Stickman(shirt: SKColor(red: 0.55, green: 0.24, blue: 0.28, alpha: 1))
    private let interiorTitle = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private var clerkLine = 0
    private var copChatLeft: CGFloat = 0
    private let copLines = ["有事先问店员", "进门前先下车"]
    private var copLine = 0
    private var errandIndex = 0
    private var carrying = false
    private var driving: Cruiser?
    private var worldSize = CGSize.zero
    private var copHome = CGPoint.zero
    private var alertTime: CGFloat = 0
    private var bustLock: CGFloat = 0
    private var celebrateLeft: CGFloat = 0
    private var hintLeft: CGFloat = 5
    private var coins = 0
    private var playing = false
    private var didSetUp = false
    private var lastTime: TimeInterval?
    private var stickTouch: UITouch?
    private var stickVector = CGVector.zero

    private let parcel = SKShapeNode(rectOf: CGSize(width: 12, height: 10), cornerRadius: 2)
    private let marker = SKNode()
    private let joystick = SKNode()
    private let knob = SKShapeNode(circleOfRadius: 22)
    private let actionButton = SKShapeNode(circleOfRadius: 36)
    private let actionLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let missionLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let coinLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let alertLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
    private let hintLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
    private let toastLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let guide = SKNode()
    private let guideLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
    private let titleRoot = SKNode()
    private let bubble = SKNode()
    private let bubbleLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
    private let aimLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private var speechTime: CGFloat = 0
    private var toastTime: CGFloat = 0
    private let markerGlow = SKShapeNode(circleOfRadius: 18)

    private var focus: CGPoint {
        driving?.position ?? player.node.position
    }

    override func didMove(to view: SKView) {
        guard !didSetUp else { return }
        didSetUp = true
        backgroundColor = SKColor(red: 0.56, green: 0.74, blue: 0.42, alpha: 1)
        anchorPoint = .zero
        view.isMultipleTouchEnabled = true
        addChild(cameraNode)
        camera = cameraNode
        buildCity()
        buildInterior()
        spawnPeople()
        buildMarker()
        buildParcel()
        buildSpeech()
        buildHUD()
        refreshJobVisuals()
        SoundBoard.shared.playCity()
    }

    override func update(_ currentTime: TimeInterval) {
        guard didSetUp, !errands.isEmpty else { return }
        guard let last = lastTime else {
            lastTime = currentTime
            return
        }
        lastTime = currentTime
        let dt = CGFloat(min(currentTime - last, 1.0 / 30.0))
        let elapsed = CGFloat(currentTime)

        updateWalkers(dt)
        if playing {
            updatePlayer(dt)
            updateCop(dt)
            updateJobClock(dt)
            hintLeft = max(0, hintLeft - dt)
            toastTime = max(0, toastTime - dt)
            speechTime = max(0, speechTime - dt)
            if speechTime <= 0 {
                bubble.removeFromParent()
            }
        }
        placeParcel()
        markerGlow.alpha = 0.28 + 0.18 * sin(elapsed * 4)
        updateCamera()
        updateDepth()
        updateHUD()
        updateGuide()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard playing else {
            beginPlay()
            return
        }
        for touch in touches {
            let point = touch.location(in: cameraNode)
            if hypot(point.x - actionButton.position.x, point.y - actionButton.position.y) < 48 {
                performAction()
                continue
            }
            if stickTouch == nil, point.x < 20 {
                stickTouch = touch
                updateStick(touch)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let stickTouch, touches.contains(stickTouch) else { return }
        updateStick(stickTouch)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        endStick(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        endStick(touches)
    }

    private func beginPlay() {
        SoundBoard.shared.playTap()
        playing = true
        titleRoot.removeFromParent()
        missionLabel.isHidden = false
        coinLabel.isHidden = false
        joystick.isHidden = false
        actionButton.isHidden = false
        actionLabel.isHidden = false
        hintLabel.isHidden = false
    }

    private func endStick(_ touches: Set<UITouch>) {
        guard let stickTouch, touches.contains(stickTouch) else { return }
        self.stickTouch = nil
        stickVector = .zero
        knob.position = .zero
    }

    private func updateStick(_ touch: UITouch) {
        let point = touch.location(in: cameraNode)
        let delta = CGVector(dx: point.x - joystick.position.x, dy: point.y - joystick.position.y)
        let length = hypot(delta.dx, delta.dy)
        let limit: CGFloat = 46
        let clamped = min(length, limit)
        let nx = length > 0 ? delta.dx / length : 0
        let ny = length > 0 ? delta.dy / length : 0
        stickVector = CGVector(dx: nx * clamped / limit, dy: ny * clamped / limit)
        knob.position = CGPoint(x: nx * clamped, y: ny * clamped)
    }

    private func buildCity() {
        let width = CityTune.pad * 2
            + CGFloat(CityTune.cols) * CityTune.blockW
            + CGFloat(CityTune.cols + 1) * CityTune.road
        let height = CityTune.pad * 2
            + CGFloat(CityTune.rows) * CityTune.blockH
            + CGFloat(CityTune.rows + 1) * CityTune.road
        worldSize = CGSize(width: width, height: height)

        let grass = SKSpriteNode(color: SKColor(red: 0.64, green: 0.74, blue: 0.46, alpha: 1), size: worldSize)
        grass.position = CGPoint(x: worldSize.width / 2, y: worldSize.height / 2)
        grass.zPosition = -20
        addChild(grass)

        let roadColor = SKColor(red: 0.28, green: 0.20, blue: 0.16, alpha: 1)
        for column in 0...CityTune.cols {
            let x = CityTune.pad + CGFloat(column) * (CityTune.blockW + CityTune.road)
            let road = SKSpriteNode(
                color: roadColor,
                size: CGSize(width: CityTune.road, height: worldSize.height - CityTune.pad * 2)
            )
            road.position = CGPoint(x: x + CityTune.road / 2, y: worldSize.height / 2)
            road.zPosition = 0
            addChild(road)
        }
        for row in 0...CityTune.rows {
            let y = CityTune.pad + CGFloat(row) * (CityTune.blockH + CityTune.road)
            let road = SKSpriteNode(
                color: roadColor,
                size: CGSize(width: worldSize.width - CityTune.pad * 2, height: CityTune.road)
            )
            road.position = CGPoint(x: worldSize.width / 2, y: y + CityTune.road / 2)
            road.zPosition = 0
            addChild(road)
        }
        drawDashes()

        let names = [
            "便利店", "面馆", "车站",
            "学校", "诊所", "邮局",
            "书店", "菜场", "网吧",
            "旅馆", "码头", "花店",
        ]
        let greetings: [[String]] = [
            ["包裹在柜台这边", "冰柜里有汽水"],
            ["面要现在做吗", "汤是刚烧开的"],
            ["车还要等一会儿", "北边码头能卸货"],
            ["现在是课间", "走廊里走慢点"],
            ["先坐下量体温", "多喝点热水"],
            ["寄件放到柜台上", "地址要写清楚"],
            ["新漫画在左边", "店里请小声点"],
            ["今天番茄很甜", "挑好了拿到前面"],
            ["上机先去登记", "饮料别洒键盘"],
            ["今晚还有空房", "行李可以放前台"],
            ["船下午才离港", "送到的货放这里"],
            ["玫瑰今天刚到", "要的话我帮你包"],
        ]
        var nameIndex = 0
        for row in 0..<CityTune.rows {
            for column in 0..<CityTune.cols {
                let originX = CityTune.pad + CityTune.road + CGFloat(column) * (CityTune.blockW + CityTune.road)
                let originY = CityTune.pad + CityTune.road + CGFloat(row) * (CityTune.blockH + CityTune.road)
                let inset: CGFloat = 26
                let rect = CGRect(
                    x: originX + inset,
                    y: originY + inset,
                    width: CityTune.blockW - inset * 2,
                    height: CityTune.blockH - inset * 2
                )
                solids.append(rect)
                let name = names[nameIndex]
                let hue = CGFloat(nameIndex) / CGFloat(names.count)
                drawBuilding(rect, name: name, hue: hue)
                let door = CGPoint(x: rect.midX, y: rect.minY - 22)
                shops.append(Shop(name: name, hue: hue, door: door, lines: greetings[nameIndex]))
                nameIndex += 1
            }
        }

        errands = [
            Errand(fromIndex: 0, toIndex: 10, pay: 20),
            Errand(fromIndex: 5, toIndex: 2, pay: 30),
            Errand(fromIndex: 7, toIndex: 9, pay: 40),
        ]

        let paints = [
            SKColor(red: 0.86, green: 0.28, blue: 0.24, alpha: 1),
            SKColor(red: 0.95, green: 0.78, blue: 0.2, alpha: 1),
            SKColor(red: 0.2, green: 0.65, blue: 0.72, alpha: 1),
        ]
        let parks = [roadMid(column: 1, row: 0), roadMid(column: 0, row: 2), roadMid(column: 1, row: 4)]
        for (paint, spot) in zip(paints, parks) {
            let car = Cruiser(paint: paint)
            car.position = spot
            cars.append(car)
            addChild(car.node)
        }
    }

    private func drawDashes() {
        let dashColor = SKColor(white: 0.86, alpha: 0.95)
        for column in 0...CityTune.cols {
            let x = CityTune.pad + CGFloat(column) * (CityTune.blockW + CityTune.road) + CityTune.road / 2
            for row in 0..<CityTune.rows {
                var y = CityTune.pad + CityTune.road + CGFloat(row) * (CityTune.blockH + CityTune.road) + 24
                let end = y + CityTune.blockH - 70
                while y < end {
                    let dash = SKSpriteNode(color: dashColor, size: CGSize(width: 4, height: 14))
                    dash.position = CGPoint(x: x, y: y)
                    dash.zPosition = 1
                    addChild(dash)
                    y += 34
                }
            }
        }
        for row in 0...CityTune.rows {
            let y = CityTune.pad + CGFloat(row) * (CityTune.blockH + CityTune.road) + CityTune.road / 2
            for column in 0..<CityTune.cols {
                var x = CityTune.pad + CityTune.road + CGFloat(column) * (CityTune.blockW + CityTune.road) + 24
                let end = x + CityTune.blockW - 70
                while x < end {
                    let dash = SKSpriteNode(color: dashColor, size: CGSize(width: 14, height: 4))
                    dash.position = CGPoint(x: x, y: y)
                    dash.zPosition = 1
                    addChild(dash)
                    x += 34
                }
            }
        }
    }

    private func drawBuilding(_ rect: CGRect, name: String, hue: CGFloat) {
        let slot = Int((hue * 12).rounded()) % 4
        let walls = [Poster.paper, SKColor(red: 0.93, green: 0.78, blue: 0.62, alpha: 1), Poster.brick, SKColor(red: 0.78, green: 0.84, blue: 0.90, alpha: 1)]
        let roofs = [Poster.wood, Poster.brick, Poster.playerGold, Poster.enemyBlue]
        let wall = walls[slot]
        let roof = roofs[slot]
        let block = SKNode()
        block.position = CGPoint(x: rect.midX, y: rect.midY)
        block.zPosition = 2

        let shadow = Poster.shadowEllipse(width: rect.width * 0.86, height: 18)
        shadow.position = CGPoint(x: rect.midX, y: rect.minY + 8)
        shadow.zPosition = 1
        addChild(shadow)

        let body = SKShapeNode(rectOf: rect.size, cornerRadius: 4)
        body.fillColor = wall
        body.strokeColor = Poster.ink
        body.lineWidth = Poster.line
        Poster.addLight(to: body, size: rect.size)
        let roofHeight = rect.height * 0.22
        let roofNode = SKSpriteNode(texture: Poster.woodTexture, size: CGSize(width: rect.width, height: roofHeight))
        roofNode.color = roof
        roofNode.colorBlendFactor = 0.62
        roofNode.position = CGPoint(x: 0, y: rect.height / 2 - roofHeight / 2)
        roofNode.zPosition = 2
        let roofFrame = SKShapeNode(rectOf: roofNode.size, cornerRadius: 2)
        roofFrame.fillColor = .clear
        roofFrame.strokeColor = Poster.ink
        roofFrame.lineWidth = Poster.line
        roofFrame.position = roofNode.position
        roofFrame.zPosition = 3
        block.addChild(body)
        block.addChild(roofNode)
        block.addChild(roofFrame)

        let door = SKSpriteNode(color: SKColor(white: 0.18, alpha: 1), size: CGSize(width: 22, height: 28))
        door.position = CGPoint(x: 0, y: -rect.height / 2 + 14)
        block.addChild(door)
        let enterTag = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        enterTag.text = "进"
        enterTag.fontSize = 13
        enterTag.fontColor = .white
        enterTag.verticalAlignmentMode = .center
        enterTag.position = door.position
        block.addChild(enterTag)

        let mat = SKSpriteNode(color: SKColor(red: 0.48, green: 0.32, blue: 0.2, alpha: 1), size: CGSize(width: 36, height: 12))
        mat.position = CGPoint(x: rect.midX, y: rect.minY - 22)
        mat.zPosition = 3
        addChild(mat)

        let windowColor = SKColor(red: 0.65, green: 0.82, blue: 0.9, alpha: 1)
        for row in 0..<2 {
            for column in -1...1 {
                let window = SKSpriteNode(color: windowColor, size: CGSize(width: 16, height: 18))
                window.position = CGPoint(x: CGFloat(column) * 36, y: -10 + CGFloat(row) * 36)
                block.addChild(window)
            }
        }

        let sign = Poster.plaque(size: CGSize(width: min(132, rect.width - 24), height: 30), grounded: false)
        sign.position = CGPoint(x: 0, y: rect.height / 2 - roofHeight - 24)
        sign.zPosition = 4
        block.addChild(sign)
        let label = Poster.outlined(name, size: 14, color: .white)
        label.position = sign.position
        label.zPosition = 5
        block.addChild(label)
        addChild(block)
    }

    private func intersection(column: Int, row: Int) -> CGPoint {
        CGPoint(
            x: CityTune.pad + CGFloat(column) * (CityTune.blockW + CityTune.road) + CityTune.road / 2,
            y: CityTune.pad + CGFloat(row) * (CityTune.blockH + CityTune.road) + CityTune.road / 2
        )
    }

    private func roadMid(column: Int, row: Int) -> CGPoint {
        let left = intersection(column: column, row: row)
        let right = intersection(column: column + 1, row: row)
        return CGPoint(x: (left.x + right.x) / 2, y: left.y)
    }

    private func buildInterior() {
        let origin = CGPoint(x: -2200, y: -2600)
        let size = CGSize(width: 390, height: 780)
        let wall: CGFloat = 28
        let bounds = CGRect(x: origin.x, y: origin.y, width: size.width, height: size.height)
        let counter = CGRect(
            x: origin.x + 70,
            y: origin.y + 548,
            width: 250,
            height: 34
        )
        let solids = [
            CGRect(x: origin.x, y: origin.y, width: wall, height: size.height),
            CGRect(x: origin.x + size.width - wall, y: origin.y, width: wall, height: size.height),
            CGRect(x: origin.x, y: origin.y + size.height - wall, width: size.width, height: wall),
            CGRect(x: origin.x, y: origin.y, width: size.width, height: wall),
            counter,
        ]
        let clerkPoint = CGPoint(x: origin.x + size.width / 2, y: origin.y + 640)
        let exitPoint = CGPoint(x: origin.x + size.width / 2, y: origin.y + 78)
        room = Room(
            bounds: bounds,
            solids: solids,
            clerk: clerkPoint,
            exit: exitPoint,
            counter: CGPoint(x: counter.midX, y: counter.midY + 8),
            center: CGPoint(x: bounds.midX, y: bounds.midY),
            spawn: CGPoint(x: origin.x + size.width / 2, y: origin.y + 200)
        )

        let backdrop = SKSpriteNode(
            color: SKColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1),
            size: CGSize(width: 700, height: 1100)
        )
        backdrop.position = CGPoint(x: bounds.midX, y: bounds.midY)
        backdrop.zPosition = -8
        addChild(backdrop)

        let floor = SKSpriteNode(
            color: SKColor(red: 0.87, green: 0.76, blue: 0.58, alpha: 1),
            size: CGSize(width: size.width - wall * 2, height: size.height - wall * 2)
        )
        floor.position = CGPoint(x: bounds.midX, y: bounds.midY)
        floor.zPosition = -6
        addChild(floor)

        let wallColor = SKColor(hue: 0.08, saturation: 0.18, brightness: 0.9, alpha: 1)
        for solid in solids where solid != counter {
            let sprite = SKSpriteNode(color: wallColor, size: solid.size)
            sprite.position = CGPoint(x: solid.midX, y: solid.midY)
            sprite.zPosition = 2
            interiorWalls.append(sprite)
            addChild(sprite)
        }
        let desk = SKSpriteNode(texture: Poster.woodTexture, size: counter.size)
        desk.color = Poster.wood
        desk.colorBlendFactor = 0.4
        desk.position = CGPoint(x: counter.midX, y: counter.midY)
        desk.zPosition = 3
        addChild(desk)

        let mat = SKSpriteNode(color: SKColor(red: 0.62, green: 0.28, blue: 0.24, alpha: 1), size: CGSize(width: 54, height: 16))
        mat.position = exitPoint
        mat.zPosition = 1
        addChild(mat)
        let exitLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
        exitLabel.text = "出门"
        exitLabel.fontSize = 13
        exitLabel.fontColor = SKColor(white: 0.2, alpha: 1)
        exitLabel.verticalAlignmentMode = .center
        exitLabel.position = CGPoint(x: exitPoint.x, y: exitPoint.y + 22)
        exitLabel.zPosition = 4
        addChild(exitLabel)

        interiorTitle.fontSize = 22
        interiorTitle.fontColor = SKColor(white: 0.15, alpha: 1)
        interiorTitle.verticalAlignmentMode = .center
        interiorTitle.position = CGPoint(x: bounds.midX, y: origin.y + size.height - 58)
        interiorTitle.zPosition = 6
        addChild(interiorTitle)

        clerk.node.position = clerkPoint
        clerk.node.zPosition = 8
        addChild(clerk.node)
    }

    private func buildSpeech() {
        let background = SKShapeNode(rectOf: CGSize(width: 168, height: 36), cornerRadius: 10)
        background.fillColor = .white
        background.strokeColor = SKColor(white: 0.15, alpha: 1)
        background.lineWidth = 1.5
        bubble.addChild(background)
        bubbleLabel.fontSize = 13
        bubbleLabel.fontColor = SKColor(white: 0.12, alpha: 1)
        bubbleLabel.verticalAlignmentMode = .center
        bubbleLabel.position = CGPoint(x: 0, y: -1)
        bubble.addChild(bubbleLabel)
        bubble.position = CGPoint(x: 0, y: 58)
        bubble.zPosition = 30

        aimLabel.fontSize = 14
        aimLabel.fontColor = SKColor(red: 0.15, green: 0.12, blue: 0.08, alpha: 1)
        aimLabel.verticalAlignmentMode = .center
        aimLabel.zPosition = 5000
        aimLabel.isHidden = true
        let aimBg = SKShapeNode(rectOf: CGSize(width: 52, height: 24), cornerRadius: 8)
        aimBg.fillColor = SKColor(red: 1, green: 0.86, blue: 0.4, alpha: 1)
        aimBg.strokeColor = .clear
        aimBg.zPosition = -1
        aimLabel.addChild(aimBg)
        addChild(aimLabel)
    }

    private func spawnPeople() {
        player.node.position = intersection(column: 1, row: 1)
        addChild(player.node)

        let shirts = [
            SKColor(red: 0.45, green: 0.62, blue: 0.42, alpha: 1),
            SKColor(red: 0.72, green: 0.48, blue: 0.62, alpha: 1),
            SKColor(red: 0.4, green: 0.5, blue: 0.7, alpha: 1),
            SKColor(red: 0.7, green: 0.58, blue: 0.38, alpha: 1),
        ]
        let routes: [[CGPoint]] = [
            (0...CityTune.cols).map { intersection(column: $0, row: 1) },
            (0...CityTune.rows).map { intersection(column: 2, row: $0) },
            (0...CityTune.cols).reversed().map { intersection(column: $0, row: 3) },
            (0...CityTune.rows).reversed().map { intersection(column: 0, row: $0) },
        ]
        let chats: [[String]] = [
            ["包裹在店员手里", "进了门就能拿"],
            ["走到写着进的门口", "右下角可以进去"],
            ["开车别撞到我", "巡警会追上来"],
            ["黄旗插在店门口", "送到柜台有现金"],
        ]
        for (index, shirt) in shirts.enumerated() {
            let walker = Walker(shirt: shirt, route: routes[index], lines: chats[index])
            walkers.append(walker)
            addChild(walker.stick.node)
        }

        copHome = intersection(column: 3, row: 2)
        cop.node.position = copHome
        addChild(cop.node)
        let bang = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        bang.text = "!"
        bang.fontSize = 18
        bang.fontColor = SKColor(red: 0.85, green: 0.15, blue: 0.12, alpha: 1)
        bang.position = CGPoint(x: 0, y: 46)
        bang.name = "bang"
        bang.isHidden = true
        cop.node.addChild(bang)
    }

    private func buildMarker() {
        markerGlow.fillColor = SKColor(red: 0.98, green: 0.78, blue: 0.18, alpha: 1)
        markerGlow.strokeColor = .clear
        markerGlow.alpha = 0.4
        let pole = SKShapeNode(rectOf: CGSize(width: 3, height: 26))
        pole.fillColor = .white
        pole.strokeColor = SKColor(white: 0.1, alpha: 1)
        pole.lineWidth = 1
        pole.position = CGPoint(x: 0, y: 16)
        let flag = SKShapeNode(rectOf: CGSize(width: 16, height: 10), cornerRadius: 2)
        flag.fillColor = SKColor(red: 0.95, green: 0.76, blue: 0.16, alpha: 1)
        flag.strokeColor = SKColor(white: 0.1, alpha: 1)
        flag.lineWidth = 1
        flag.position = CGPoint(x: 9, y: 26)
        marker.addChild(markerGlow)
        marker.addChild(pole)
        marker.addChild(flag)
        marker.zPosition = 4
        addChild(marker)
    }

    private func buildParcel() {
        parcel.fillColor = SKColor(red: 0.62, green: 0.42, blue: 0.24, alpha: 1)
        parcel.strokeColor = SKColor(white: 0.1, alpha: 1)
        parcel.lineWidth = 1.5
        let tape = SKSpriteNode(color: SKColor(red: 0.86, green: 0.76, blue: 0.4, alpha: 1), size: CGSize(width: 12, height: 2))
        parcel.addChild(tape)
        addChild(parcel)
    }

    private func buildHUD() {
        func style(_ label: SKLabelNode, size: CGFloat, color: SKColor) {
            label.fontSize = size
            label.fontColor = color
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
        }

        let dim = SKSpriteNode(color: SKColor(white: 0, alpha: 0.48), size: size)
        dim.zPosition = 10
        titleRoot.addChild(dim)

        let board = Poster.plaque(size: CGSize(width: 440, height: 168))
        board.position = CGPoint(x: 0, y: 128)
        board.zPosition = 11
        titleRoot.addChild(board)

        let title = Poster.outlined("火柴街区", size: 42, color: .white)
        title.position = CGPoint(x: 0, y: 156)
        title.zPosition = 12

        let subtitle = SKLabelNode(fontNamed: "PingFangSC-Medium")
        subtitle.text = "进店、找人说话、开车送货"
        style(subtitle, size: 18, color: SKColor(white: 0.92, alpha: 1))
        subtitle.position = CGPoint(x: 0, y: 118)
        subtitle.zPosition = 11

        let start = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        start.text = "点击开始"
        style(start, size: 20, color: SKColor(red: 1, green: 0.86, blue: 0.4, alpha: 1))
        start.position = CGPoint(x: 0, y: -110)
        start.zPosition = 11
        titleRoot.addChild(title)
        titleRoot.addChild(subtitle)
        titleRoot.addChild(start)
        titleRoot.zPosition = 80
        cameraNode.addChild(titleRoot)

        style(missionLabel, size: 18, color: .white)
        missionLabel.position = CGPoint(x: 0, y: size.height / 2 - 64)
        missionLabel.zPosition = 40
        missionLabel.isHidden = true

        style(coinLabel, size: 16, color: SKColor(red: 1, green: 0.9, blue: 0.45, alpha: 1))
        coinLabel.horizontalAlignmentMode = .left
        coinLabel.position = CGPoint(x: -size.width / 2 + 22, y: size.height / 2 - 96)
        coinLabel.zPosition = 40
        coinLabel.isHidden = true

        style(alertLabel, size: 16, color: SKColor(red: 1, green: 0.45, blue: 0.4, alpha: 1))
        alertLabel.horizontalAlignmentMode = .right
        alertLabel.position = CGPoint(x: size.width / 2 - 22, y: size.height / 2 - 96)
        alertLabel.zPosition = 40
        alertLabel.isHidden = true

        style(hintLabel, size: 14, color: SKColor(white: 1, alpha: 0.92))
        hintLabel.text = "走近路人或写着「进」的门口，按右下角"
        hintLabel.position = CGPoint(x: 0, y: -size.height / 2 + 78)
        hintLabel.zPosition = 40
        hintLabel.isHidden = true

        style(toastLabel, size: 18, color: .white)
        toastLabel.position = CGPoint(x: 0, y: 120)
        toastLabel.zPosition = 40
        toastLabel.isHidden = true

        let base = SKShapeNode(circleOfRadius: 48)
        base.fillColor = SKColor(white: 1, alpha: 0.16)
        base.strokeColor = Poster.ink
        base.lineWidth = Poster.line
        knob.fillColor = SKColor(white: 1, alpha: 0.85)
        knob.strokeColor = .clear
        joystick.addChild(base)
        joystick.addChild(knob)
        joystick.position = CGPoint(x: -size.width / 2 + 96, y: -size.height / 2 + 168)
        joystick.zPosition = 40
        joystick.isHidden = true

        actionButton.fillColor = SKColor(white: 1, alpha: 0.2)
        actionButton.strokeColor = .white
        actionButton.lineWidth = 2
        actionButton.position = CGPoint(x: size.width / 2 - 78, y: -size.height / 2 + 168)
        actionButton.zPosition = 40
        actionButton.isHidden = true
        style(actionLabel, size: 15, color: .white)
        actionLabel.position = CGPoint(x: actionButton.position.x, y: actionButton.position.y - 1)
        actionLabel.zPosition = 41
        actionLabel.isHidden = true

        let arrow = SKShapeNode(path: {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 12, y: 0))
            path.addLine(to: CGPoint(x: -8, y: 7))
            path.addLine(to: CGPoint(x: -8, y: -7))
            path.closeSubpath()
            return path
        }())
        arrow.fillColor = SKColor(red: 1, green: 0.86, blue: 0.35, alpha: 1)
        arrow.strokeColor = SKColor(white: 0.1, alpha: 1)
        arrow.lineWidth = 1
        arrow.name = "arrow"
        guide.addChild(arrow)
        guide.zPosition = 45
        guide.isHidden = true
        style(guideLabel, size: 12, color: .white)
        guideLabel.zPosition = 45
        guideLabel.isHidden = true

        cameraNode.addChild(missionLabel)
        cameraNode.addChild(coinLabel)
        cameraNode.addChild(alertLabel)
        cameraNode.addChild(hintLabel)
        cameraNode.addChild(toastLabel)
        cameraNode.addChild(joystick)
        cameraNode.addChild(actionButton)
        cameraNode.addChild(actionLabel)
        cameraNode.addChild(guide)
        cameraNode.addChild(guideLabel)
    }

    private func speak(_ text: String, on host: SKNode) {
        bubble.removeFromParent()
        bubbleLabel.text = text
        host.addChild(bubble)
        speechTime = 3.4
    }

    private func updatePlayer(_ dt: CGFloat) {
        let magnitude = hypot(stickVector.dx, stickVector.dy)
        let moving = magnitude > 0.12
        let direction = stickVector
        if let car = driving {
            if moving {
                let velocity = CGVector(
                    dx: direction.dx / magnitude * CityTune.driveSpeed * dt,
                    dy: direction.dy / magnitude * CityTune.driveSpeed * dt
                )
                car.position = slide(car.position, by: velocity, radius: CityTune.carRadius, ignoring: car)
                car.node.zRotation = atan2(direction.dy, direction.dx) - .pi / 2
                bumpWalkers(with: car)
            }
        } else if moving {
            let velocity = CGVector(
                dx: direction.dx / magnitude * CityTune.walkSpeed * dt,
                dy: direction.dy / magnitude * CityTune.walkSpeed * dt
            )
            if insideIndex != nil {
                player.node.position = slideIndoor(player.node.position, by: velocity)
            } else {
                player.node.position = slide(player.node.position, by: velocity, radius: CityTune.personRadius, ignoring: nil)
            }
            player.setMoving(direction, dt: dt, moving: true)
        } else {
            player.setMoving(.zero, dt: dt, moving: false)
        }
    }

    private func bumpWalkers(with car: Cruiser) {
        for walker in walkers where walker.scatterTime <= 0 {
            let dx = walker.position.x - car.position.x
            let dy = walker.position.y - car.position.y
            let distance = hypot(dx, dy)
            guard distance < 36, distance > 0.1 else { continue }
            walker.scatter = CGVector(dx: dx / distance * 220, dy: dy / distance * 220)
            walker.scatterTime = 0.45
            if alertTime <= 0 {
                showToast("撞到路人，巡警过来了")
            }
            alertTime = max(alertTime, 7)
        }
    }

    private func updateWalkers(_ dt: CGFloat) {
        for walker in walkers {
            let direction: CGVector
            if walker.scatterTime > 0 {
                walker.chatLeft = 0
                walker.scatterTime -= dt
                direction = walker.scatter
                walker.position = slide(
                    walker.position,
                    by: CGVector(dx: walker.scatter.dx * dt, dy: walker.scatter.dy * dt),
                    radius: 10,
                    ignoring: nil
                )
            } else if walker.chatLeft > 0 {
                walker.chatLeft -= dt
                if insideIndex != nil || distance(walker.position, player.node.position) > 110 {
                    walker.chatLeft = 0
                }
                direction = .zero
            } else {
                let target = walker.route[walker.routeIndex]
                let dx = target.x - walker.position.x
                let dy = target.y - walker.position.y
                let span = hypot(dx, dy)
                if span < 8 {
                    walker.routeIndex = (walker.routeIndex + 1) % walker.route.count
                    direction = .zero
                } else {
                    direction = CGVector(dx: dx / span, dy: dy / span)
                    let nearby = insideIndex == nil && driving == nil && distance(walker.position, player.node.position) < 78
                    let speed: CGFloat = nearby ? 18 : 52
                    walker.position = slide(
                        walker.position,
                        by: CGVector(dx: direction.dx * speed * dt, dy: direction.dy * speed * dt),
                        radius: 10,
                        ignoring: nil
                    )
                }
            }
            let moving = hypot(direction.dx, direction.dy) > 0.1
            walker.stick.setMoving(direction, dt: dt, moving: moving)
        }
    }

    private func updateCop(_ dt: CGFloat) {
        bustLock = max(0, bustLock - dt)
        let bang = cop.node.childNode(withName: "bang")
        if insideIndex != nil {
            if alertTime > 0 { alertTime -= dt }
            bang?.isHidden = alertTime <= 0
            cop.setMoving(.zero, dt: dt, moving: false)
            return
        }
        if copChatLeft > 0 && alertTime <= 0 {
            copChatLeft -= dt
            if distance(cop.node.position, player.node.position) > 110 {
                copChatLeft = 0
            }
            cop.setMoving(.zero, dt: dt, moving: false)
            bang?.isHidden = true
            return
        }
        if alertTime > 0 {
            alertTime -= dt
            bang?.isHidden = false
            let target = focus
            let dx = target.x - cop.node.position.x
            let dy = target.y - cop.node.position.y
            let distance = hypot(dx, dy)
            if distance > 4 {
                let step = CGVector(dx: dx / distance * 112 * dt, dy: dy / distance * 112 * dt)
                cop.node.position = slide(cop.node.position, by: step, radius: 12, ignoring: nil)
                cop.setMoving(CGVector(dx: dx, dy: dy), dt: dt, moving: true)
            }
            if driving == nil, bustLock <= 0, distance < 28 {
                bustLock = 1.4
                alertTime = 0
                coins = max(0, coins - 5)
                showToast("被巡警拦住，现金 -5")
                let push = distance > 0.1 ? CGVector(dx: -dx / distance * 48, dy: -dy / distance * 48) : CGVector(dx: 40, dy: 0)
                player.node.position = slide(player.node.position, by: push, radius: CityTune.personRadius, ignoring: nil)
            }
        } else {
            bang?.isHidden = true
            let dx = copHome.x - cop.node.position.x
            let dy = copHome.y - cop.node.position.y
            let distance = hypot(dx, dy)
            if distance > 8 {
                let step = CGVector(dx: dx / distance * 70 * dt, dy: dy / distance * 70 * dt)
                cop.node.position = slide(cop.node.position, by: step, radius: 12, ignoring: nil)
                cop.setMoving(CGVector(dx: dx, dy: dy), dt: dt, moving: true)
            } else {
                cop.setMoving(.zero, dt: dt, moving: false)
            }
        }
    }

    private func updateJobClock(_ dt: CGFloat) {
        guard celebrateLeft > 0 else { return }
        celebrateLeft -= dt
        if celebrateLeft <= 0 {
            errandIndex = (errandIndex + 1) % errands.count
            carrying = false
            refreshJobVisuals()
        }
    }

    private func placeParcel() {
        guard let room else { return }
        let errand = errands[errandIndex]
        if carrying {
            parcel.isHidden = false
            parcel.position = CGPoint(x: focus.x + 14, y: focus.y + 20)
        } else if celebrateLeft > 0 {
            parcel.isHidden = true
        } else if insideIndex == errand.fromIndex {
            parcel.isHidden = false
            parcel.position = room.counter
        } else {
            parcel.isHidden = true
        }
        parcel.zPosition = 2100 - parcel.position.y
    }

    private func refreshJobVisuals() {
        guard celebrateLeft <= 0 else {
            marker.isHidden = true
            return
        }
        let errand = errands[errandIndex]
        let index = carrying ? errand.toIndex : errand.fromIndex
        marker.isHidden = false
        marker.position = shops[index].door
    }

    private func objectivePoint() -> CGPoint {
        let errand = errands[errandIndex]
        let shopIndex = carrying ? errand.toIndex : errand.fromIndex
        if let inside = insideIndex, inside == shopIndex, let room {
            return room.clerk
        }
        return shops[shopIndex].door
    }

    private func updateCamera() {
        if let room, insideIndex != nil {
            cameraNode.position = room.center
            return
        }
        let halfW = size.width / 2
        let halfH = size.height / 2
        let x = min(max(focus.x, halfW), max(halfW, worldSize.width - halfW))
        let y = min(max(focus.y, halfH), max(halfH, worldSize.height - halfH))
        cameraNode.position = CGPoint(x: x, y: y)
    }

    private func updateDepth() {
        player.node.zPosition = 2000 - player.node.position.y
        cop.node.zPosition = 2000 - cop.node.position.y
        for car in cars {
            car.node.zPosition = 2000 - car.position.y
        }
        for walker in walkers {
            walker.stick.node.zPosition = 2000 - walker.position.y
        }
        marker.zPosition = 2000 - marker.position.y - 1
        clerk.node.zPosition = 2000 - clerk.node.position.y
    }

    private func missionText() -> String {
        let errand = errands[errandIndex]
        let from = shops[errand.fromIndex].name
        let to = shops[errand.toIndex].name
        if celebrateLeft > 0 { return "送到了" }
        if let inside = insideIndex {
            if !carrying, inside == errand.fromIndex { return "找店员取包裹" }
            if carrying, inside == errand.toIndex { return "把包裹交给店员" }
        }
        if carrying { return "进入\(to)送达" }
        return "进入\(from)取包裹"
    }

    private func updateHUD() {
        guard playing else { return }
        missionLabel.text = missionText()
        coinLabel.text = "现金 \(coins)"
        alertLabel.isHidden = alertTime <= 0
        alertLabel.text = alertTime > 0 ? "巡警 \(Int(ceil(alertTime)))" : ""
        hintLabel.isHidden = hintLeft <= 0
        toastLabel.isHidden = toastTime <= 0
        toastLabel.alpha = min(1, toastTime)

        let action = currentAction()
        let title = actionTitle(action)
        let enabled = title != "···"
        actionLabel.text = title
        actionButton.alpha = enabled ? 1 : 0.4
        actionLabel.alpha = enabled ? 1 : 0.55
        actionButton.fillColor = enabled
            ? SKColor(red: 0.95, green: 0.58, blue: 0.18, alpha: 0.95)
            : SKColor(white: 1, alpha: 0.2)
        placeAim(action, title: title, enabled: enabled)
    }

    private func actionTitle(_ action: Action) -> String {
        switch action {
        case .drive: return "上车"
        case .park: return "下车"
        case .enterShop: return "进入"
        case .leaveShop: return "出门"
        case .talkWalker, .talkCop, .talkClerk: return "交谈"
        case .take: return "取货"
        case .dropoff: return "送达"
        case .none: return "···"
        }
    }

    private func placeAim(_ action: Action, title: String, enabled: Bool) {
        guard enabled else {
            aimLabel.isHidden = true
            return
        }
        let point: CGPoint
        switch action {
        case .drive(let car):
            point = car.position
        case .park:
            point = driving?.position ?? player.node.position
        case .enterShop(let index):
            point = shops[index].door
        case .leaveShop:
            point = room?.exit ?? player.node.position
        case .talkWalker(let index):
            point = walkers[index].position
        case .talkCop:
            point = cop.node.position
        case .talkClerk, .take, .dropoff:
            point = room?.clerk ?? player.node.position
        case .none:
            aimLabel.isHidden = true
            return
        }
        aimLabel.isHidden = false
        aimLabel.text = title
        aimLabel.position = CGPoint(x: point.x, y: point.y + 52)
    }

    private func updateGuide() {
        guard playing, celebrateLeft <= 0 else {
            guide.isHidden = true
            guideLabel.isHidden = true
            return
        }
        let target = objectivePoint()
        let dx = target.x - cameraNode.position.x
        let dy = target.y - cameraNode.position.y
        let onScreen = abs(dx) < size.width / 2 - 40 && abs(dy) < size.height / 2 - 40
        guide.isHidden = onScreen
        guideLabel.isHidden = onScreen
        guard !onScreen else { return }
        let scaleX = (size.width / 2 - 36) / max(abs(dx), 0.001)
        let scaleY = (size.height / 2 - 150) / max(abs(dy), 0.001)
        let scale = min(scaleX, scaleY, 1)
        let point = CGPoint(x: dx * scale, y: dy * scale)
        guide.position = point
        guide.zRotation = atan2(dy, dx)
        guideLabel.position = CGPoint(x: point.x, y: point.y + 18)
        guideLabel.text = "\(Int(hypot(dx, dy) / 8))米"
    }

    private enum Action {
        case none
        case drive(Cruiser)
        case park
        case enterShop(Int)
        case leaveShop
        case talkWalker(Int)
        case talkCop
        case talkClerk
        case take
        case dropoff
    }

    private func currentAction() -> Action {
        if let inside = insideIndex, let room {
            if celebrateLeft <= 0, distance(player.node.position, room.clerk) < 118 {
                let errand = errands[errandIndex]
                if !carrying, inside == errand.fromIndex { return .take }
                if carrying, inside == errand.toIndex { return .dropoff }
                return .talkClerk
            }
            if distance(player.node.position, room.clerk) < 118 {
                return .talkClerk
            }
            if distance(player.node.position, room.exit) < 52 {
                return .leaveShop
            }
            return .none
        }
        guard celebrateLeft <= 0 else { return .none }
        if driving != nil {
            return .park
        }
        let spot = player.node.position
        if let index = nearestWalker(to: spot, within: 56) {
            return .talkWalker(index)
        }
        if alertTime <= 0, distance(spot, cop.node.position) < 52 {
            return .talkCop
        }
        if let index = nearestShop(to: spot, within: 50) {
            return .enterShop(index)
        }
        if let car = nearestCar(to: spot, within: 74) {
            return .drive(car)
        }
        return .none
    }

    private func performAction() {
        SoundBoard.shared.playTap()
        switch currentAction() {
        case .drive(let car):
            driving = car
            player.node.isHidden = true
            bubble.removeFromParent()
        case .park:
            guard let car = driving else { return }
            let offsets = [
                CGPoint(x: 42, y: 0), CGPoint(x: -42, y: 0),
                CGPoint(x: 0, y: 42), CGPoint(x: 0, y: -42),
            ]
            var spot = car.position
            for offset in offsets {
                let candidate = CGPoint(x: car.position.x + offset.x, y: car.position.y + offset.y)
                if !blocked(candidate, radius: CityTune.personRadius, ignoring: nil) {
                    spot = candidate
                    break
                }
            }
            player.node.position = spot
            player.node.isHidden = false
            driving = nil
        case .enterShop(let index):
            guard let room else { return }
            insideIndex = index
            clerkLine = 0
            player.node.position = room.spawn
            interiorTitle.text = shops[index].name
            let tint = SKColor(hue: shops[index].hue, saturation: 0.22, brightness: 0.9, alpha: 1)
            for wall in interiorWalls {
                wall.color = tint
            }
            showToast("走进\(shops[index].name)")
            bubble.removeFromParent()
        case .leaveShop:
            guard let index = insideIndex else { return }
            let door = shops[index].door
            var spot = CGPoint(x: door.x, y: door.y - 58)
            if blocked(spot, radius: CityTune.personRadius, ignoring: nil) {
                spot.x += 86
            }
            insideIndex = nil
            player.node.position = spot
            bubble.removeFromParent()
        case .talkWalker(let index):
            let walker = walkers[index]
            let line = walker.lines[walker.lineIndex]
            walker.lineIndex = (walker.lineIndex + 1) % walker.lines.count
            walker.chatLeft = 3.6
            speak(line, on: walker.stick.node)
        case .talkCop:
            let line = copLines[copLine]
            copLine = (copLine + 1) % copLines.count
            copChatLeft = 3.6
            speak(line, on: cop.node)
        case .talkClerk:
            guard let index = insideIndex else { return }
            let lines = shops[index].lines
            speak(lines[clerkLine % lines.count], on: clerk.node)
            clerkLine += 1
        case .take:
            carrying = true
            speak("拿好，别弄丢", on: clerk.node)
            showToast("拿到包裹了")
            refreshJobVisuals()
        case .dropoff:
            let pay = errands[errandIndex].pay
            coins += pay
            carrying = false
            celebrateLeft = 1.5
            speak("收到，这是报酬", on: clerk.node)
            showToast("送达 +\(pay)")
            refreshJobVisuals()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .none:
            break
        }
    }

    private func nearestWalker(to point: CGPoint, within radius: CGFloat) -> Int? {
        var best: (Int, CGFloat)?
        for (index, walker) in walkers.enumerated() {
            let gap = distance(walker.position, point)
            if gap < radius, best == nil || gap < best!.1 {
                best = (index, gap)
            }
        }
        return best?.0
    }

    private func nearestShop(to point: CGPoint, within radius: CGFloat) -> Int? {
        var best: (Int, CGFloat)?
        for (index, shop) in shops.enumerated() {
            let gap = distance(shop.door, point)
            if gap < radius, best == nil || gap < best!.1 {
                best = (index, gap)
            }
        }
        return best?.0
    }

    private func nearestCar(to point: CGPoint, within radius: CGFloat) -> Cruiser? {
        cars
            .map { ($0, distance($0.position, point)) }
            .filter { $0.1 < radius }
            .min { $0.1 < $1.1 }?
            .0
    }

    private func showToast(_ text: String) {
        toastLabel.text = text
        toastTime = 1.8
    }

    private func slide(_ origin: CGPoint, by delta: CGVector, radius: CGFloat, ignoring: Cruiser?) -> CGPoint {
        var point = origin
        point.x += delta.dx
        if blocked(point, radius: radius, ignoring: ignoring) {
            point.x = origin.x
        }
        point.y += delta.dy
        if blocked(point, radius: radius, ignoring: ignoring) {
            point.y = origin.y
        }
        point.x = min(max(radius + 6, point.x), worldSize.width - radius - 6)
        point.y = min(max(radius + 6, point.y), worldSize.height - radius - 6)
        return point
    }

    private func slideIndoor(_ origin: CGPoint, by delta: CGVector) -> CGPoint {
        guard let room else { return origin }
        let radius = CityTune.personRadius
        var point = origin
        point.x += delta.dx
        if room.solids.contains(where: { $0.intersects(CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)) }) {
            point.x = origin.x
        }
        point.y += delta.dy
        if room.solids.contains(where: { $0.intersects(CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)) }) {
            point.y = origin.y
        }
        let inset = radius + 4
        point.x = min(max(room.bounds.minX + 28 + inset, point.x), room.bounds.maxX - 28 - inset)
        point.y = min(max(room.bounds.minY + 28 + inset, point.y), room.bounds.maxY - 28 - inset)
        return point
    }

    private func blocked(_ point: CGPoint, radius: CGFloat, ignoring: Cruiser?) -> Bool {
        let box = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
        if solids.contains(where: { $0.intersects(box) }) {
            return true
        }
        for car in cars where car !== ignoring {
            if distance(car.position, point) < radius + CityTune.carRadius {
                return true
            }
        }
        return false
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}
