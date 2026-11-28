import SpriteKit
import UIKit

final class GameScene: SKScene {
    private enum Phase {
        case title
        case player
        case flying
        case resolving
        case enemy
        case roundOver
        case camp
    }

    private enum Lens {
        case wide, own, drive, aim, follow, hold, foe
    }

    private enum Tune {
        static let unit: CGFloat = 28
        static let gravity: CGFloat = -9.81 * unit
        static let groundTop: CGFloat = 78
        static let settle: TimeInterval = 1.15
        static let impactHold: TimeInterval = 0.85
        static let shotsPerTurn = 1
        static let gap: CGFloat = unit * 12
    }

    private final class Shell {
        let owner: BattleSide
        let kind: HeroKind
        let reinforce: Int
        var position: CGPoint
        var velocity: CGVector
        let node: SKNode
        var trail: CGFloat = 0
        let gravityScale: CGFloat

        init(owner: BattleSide, kind: HeroKind, reinforce: Int, position: CGPoint, velocity: CGVector, node: SKNode, gravityScale: CGFloat) {
            self.owner = owner
            self.kind = kind
            self.reinforce = reinforce
            self.position = position
            self.velocity = velocity
            self.node = node
            self.gravityScale = gravityScale
        }
    }

    private let progress = ProgressStore()
    private var phase: Phase = .title
    private var booted = false
    private var player = TankNode(side: .player, layout: FortBlock.starter, reinforce: 0, heroes: [.breaker], look: .plain, crewHP: 3, spire: false)
    private var enemy = TankNode(side: .enemy, layout: FortBlock.stacked(count: 4, material: .stone), reinforce: 0, heroes: [.breaker, .ranger], look: .plated, crewHP: 2, spire: true)
    private var shopOpen = false
    private var shopTab = 0
    private var placing = false
    private var ghosts: [SKNode] = []
    private var gainedWood = 0
    private var browsing = false
    private var board = "shop"
    private var heroFocus: HeroKind = .breaker
    private var awaitingUpgrade = false
    private var pendingHero: HeroKind?
    private var castleTab = 0
    private var pickedColumn: Int?
    private var pickedRow: Int?
    private var campDock: SKNode?
#if DEBUG
    private var devPanel: SKNode?
    private var devButton: SKNode?
#endif
    private var selected: CrewMember?
    private var shell: Shell?
    private var aimGuide = SKNode()
    private var titleNode: SKNode?
    private var resultPanel: SKNode?
    private var moving = false
    private var moveDir: CGFloat = 0
    private var dragHero: HeroKind?
    private var dragGhost: SKNode?
    private var aiming = false
    private var chargePower: CGFloat = 0
    private var chargeReady = false
    private var playerLocked = false
    private var fuel: CGFloat = 100
    private let fuelRail = SKNode()
    private let fuelFill = SKSpriteNode(color: Poster.playerGold, size: CGSize(width: 8, height: 104))
    private let fuelKnob = SKShapeNode(circleOfRadius: 8)
    private var foeFuel: CGFloat = 100
    private var turnTime: TimeInterval = 30
    private var battleTurn = 1
    private var playerShots = 0
    private var enemyShots = 0
    private var lens: Lens = .wide
    private var camScale: CGFloat = 1
    private var holdPoint = CGPoint.zero
    private var foeThink: TimeInterval = 0
    private var foeDrive: TimeInterval = 0
    private var foeDriveDir: CGFloat = 0
    private var foePlan = false
    private let hudRoot = SKNode()
    private let moveLeft = SKNode()
    private let moveRight = SKNode()
    private let moveCaption = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let soldierBar = SKNode()
    private let allyHeads = SKNode()
    private let foeHeads = SKNode()
    private var headStamp = ""
    private let aimMarker = SKNode()
    private var resolveWait: TimeInterval = 0
    private var enemyWait: TimeInterval = 0
    private var stun: CGFloat = 0
    private var shakeMag: CGFloat = 0
    private var lastTime: TimeInterval = 0
    private var rewardsApplied = false
    private var lastWon = false
    private var enemyShaky = false
    private var gainedXP = 0
    private var gainedCoins = 0
    private var gainedCards = 0
    private var gainedTrophies = 0
    private var gainedCardName = ""
    private var gainedFirstWin = false
    private var demoArmed = false
    private var statusText = ""

    private let cameraNode = SKCameraNode()
    private let canyon = CanyonBackdrop()
    private let hudBar = SKSpriteNode(color: SKColor(red: 0.22, green: 0.10, blue: 0.10, alpha: 0.38), size: CGSize(width: 10, height: 54))
    private let ground = SKSpriteNode(color: SKColor(red: 0.90, green: 0.67, blue: 0.40, alpha: 1), size: CGSize(width: 10, height: 10))
    private let stripe = SKSpriteNode(color: SKColor(red: 0.62, green: 0.34, blue: 0.22, alpha: 1), size: CGSize(width: 10, height: 8))
    private let roundLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let levelLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let coinLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
    private let buildLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
    private let playerFortFill = SKSpriteNode(color: SKColor(red: 0.24, green: 0.62, blue: 0.98, alpha: 1), size: CGSize(width: 120, height: 7))
    private let enemyFortFill = SKSpriteNode(color: SKColor(red: 0.92, green: 0.24, blue: 0.2, alpha: 1), size: CGSize(width: 120, height: 7))
    private let roundPlate = SKShapeNode(rectOf: CGSize(width: 78, height: 20), cornerRadius: 6)
    private let timerPlate = SKShapeNode(rectOf: CGSize(width: 74, height: 24), cornerRadius: 8)
    private var fortBarWidth: CGFloat = 160
    private let hintLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
    private let fireHaptic = UIImpactFeedbackGenerator(style: .medium)
    private let breakHaptic = UIImpactFeedbackGenerator(style: .heavy)

    override func didMove(to view: SKView) {
        guard !booted else { return }
        booted = true
        progress.load()
        backgroundColor = SKColor(red: 0.99, green: 0.82, blue: 0.58, alpha: 1)
        addChild(cameraNode)
        camera = cameraNode
        buildArena()
        fireHaptic.prepare()
        breakHaptic.prepare()
        SoundBoard.shared.playCanyon()
        demoArmed = ProcessInfo.processInfo.arguments.contains("--demo")
        if demoArmed {
            startBattle()
            phase = .player
        } else {
            enterCamp()
            showTitle()
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard booted else { return }
        layoutArena()
        guard phase == .camp else { return }
        if resultPanel != nil {
            refreshOpenBoard()
        } else {
            showDock()
            showBuildSlots()
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 0 : min(0.033, currentTime - lastTime)
        lastTime = currentTime
        decayShake()
        player.bob(currentTime)
        enemy.bob(currentTime)
        guard dt > 0 else { return }

        if demoArmed && phase == .player {
            demoArmed = false
            if let crew = player.livingCrew.first {
                selected = crew
                let angle: CGFloat = 0.7
                let speed = 14 * Tune.unit
                launch(from: player, crew: crew, velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed))
            }
        }

        if stun > 0 { stun -= CGFloat(dt) }
        drivePlayer(CGFloat(dt))
        driveFoe(dt)
        stepShell(CGFloat(dt))
        stepClock(dt)
        refreshAimMarker(currentTime)
        refreshLaunchPads()
        refreshBattleControls()
        updateHUD()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
#if DEBUG
        if handleDevTap(point) { return }
#endif
        if placing {
            handlePlaceTap(point)
            return
        }
        if phase == .title {
            titleNode?.run(.sequence([.fadeOut(withDuration: 0.12), .removeFromParent()]))
            titleNode = nil
            enterCamp()
            return
        }
        if phase == .camp {
            if resultPanel != nil || placing {
                handleCampTap(point)
            } else if let crew = campHero(at: point), !nodes(at: point).contains(where: { ["open-heroes", "open-castle", "launch"].contains($0.name ?? "") }) {
                beginHeroDrag(crew.kind, at: point)
            } else {
                handleCampTap(point)
            }
            return
        }
        if phase == .roundOver {
            handleResultTap(point)
            return
        }
        let local = hudRoot.convert(point, from: self)
        if canSteer {
            if !moveLeft.isHidden, hypot(local.x - moveLeft.position.x, local.y - moveLeft.position.y) < 40 {
                moveDir = -1
                return
            }
            if !moveRight.isHidden, hypot(local.x - moveRight.position.x, local.y - moveRight.position.y) < 40 {
                moveDir = 1
                return
            }
        }
        guard phase == .player else { return }
        if let crew = head(at: local) {
            selected = crew
            headStamp = ""
            SoundBoard.shared.playTap()
            return
        }
        if let crew = hero(at: point) {
            selected = crew
            headStamp = ""
            aiming = true
            updateAim(point)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        if phase == .camp, dragHero != nil {
            dragGhost?.position = point
            return
        }
        if aiming, phase == .player {
            updateAim(point)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        moveDir = 0
        if dragHero != nil, let point = touches.first?.location(in: self) {
            finishHeroDrag(at: point)
            return
        }
        guard phase == .player, aiming, let point = touches.first?.location(in: self) else {
            aiming = false
            if phase == .player { aimGuide.removeAllChildren() }
            return
        }
        updateAim(point)
        if chargeReady, let crew = selected, !crew.hasFired {
            crew.hasFired = true
            launch(from: player, crew: crew, velocity: launchVelocity(from: crew, finger: point))
        }
        aiming = false
        aimGuide.removeAllChildren()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        moveDir = 0
        aiming = false
        aimGuide.removeAllChildren()
        cancelHeroDrag()
    }

    private func campHero(at point: CGPoint) -> CrewMember? {
        player.livingCrew.min { lhs, rhs in
            let left = convert(lhs.position, from: lhs.parent ?? player)
            let right = convert(rhs.position, from: rhs.parent ?? player)
            let leftDistance = hypot(left.x - point.x, left.y + lhs.bodyHeight * 0.45 - point.y)
            let rightDistance = hypot(right.x - point.x, right.y + rhs.bodyHeight * 0.45 - point.y)
            return leftDistance < rightDistance
        }.flatMap { crew in
            let origin = convert(crew.position, from: crew.parent ?? player)
            return hypot(origin.x - point.x, origin.y + crew.bodyHeight * 0.45 - point.y) < 42 ? crew : nil
        }
    }

    private func beginHeroDrag(_ kind: HeroKind, at point: CGPoint) {
        dragHero = kind
        dragGhost?.removeFromParent()
        let ghost = SKNode()
        ghost.position = point
        ghost.zPosition = 40
        ghost.setScale(1.2)
        if let texture = ArtKit.hero(kind) {
            let sprite = SKSpriteNode(texture: texture)
            let aspect = texture.size().width / max(texture.size().height, 1)
            let height: CGFloat = 46
            sprite.size = CGSize(width: height * aspect, height: height)
            ghost.addChild(sprite)
        }
        addChild(ghost)
        dragGhost = ghost
        player.highlight(kind)
        player.livingCrew.first { $0.kind == kind }?.alpha = 0.35
        hintLabel.isHidden = false
        hintLabel.text = "拖到另一块砖上松开"
    }

    private func finishHeroDrag(at point: CGPoint) {
        let kind = dragHero
        cancelHeroDrag()
        guard let kind else { return }
        guard let block = player.block(at: point, in: self) else {
            hintLabel.text = "\(kind.name)回到了原来的砖上"
            return
        }
        if block.crew?.kind == kind {
            hintLabel.text = "按住\(kind.name)，拖到另一块砖"
            return
        }
        if progress.station(kind, column: block.column, row: block.row) {
            SoundBoard.shared.playTap()
            rebuildPlayer()
            player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
            showBuildSlots()
            hintLabel.text = "\(kind.name)换到了这块砖 · 战力 \(progress.power)"
        } else {
            SoundBoard.shared.playDeny()
            hintLabel.text = "这块砖站不了人"
        }
    }

    private func cancelHeroDrag() {
        dragHero = nil
        dragGhost?.removeFromParent()
        dragGhost = nil
        if player.parent != nil {
            player.highlight(nil)
        }
    }

    private func buildArena() {
        canyon.zPosition = -4
        addChild(canyon)

        ground.anchorPoint = CGPoint(x: 0.5, y: 0)
        ground.zPosition = 0
        stripe.anchorPoint = CGPoint(x: 0.5, y: 0)
        stripe.zPosition = 1
        addChild(ground)
        addChild(stripe)

        hudBar.anchorPoint = CGPoint(x: 0.5, y: 1)
        hudBar.texture = Poster.woodTexture
        hudBar.color = SKColor(red: 0.28, green: 0.13, blue: 0.08, alpha: 0.94)
        hudBar.colorBlendFactor = 0.82
        hudBar.zPosition = 1
        hudRoot.zPosition = 80
        hudRoot.addChild(hudBar)
        installControls()

        for label in [roundLabel, levelLabel, coinLabel, buildLabel] {
            label.fontColor = .white
            label.zPosition = 2
            hudRoot.addChild(label)
        }
        hintLabel.fontColor = .white
        hintLabel.zPosition = 2
        hudRoot.addChild(hintLabel)
        roundPlate.fillColor = SKColor(white: 0.08, alpha: 0.9)
        roundPlate.strokeColor = .white
        roundPlate.lineWidth = 1.2
        roundPlate.zPosition = 1
        roundPlate.isHidden = true
        timerPlate.fillColor = SKColor(red: 0.18, green: 0.55, blue: 0.95, alpha: 1)
        timerPlate.strokeColor = .white
        timerPlate.lineWidth = 1.4
        timerPlate.zPosition = 1
        timerPlate.isHidden = true
        hudRoot.addChild(roundPlate)
        hudRoot.addChild(timerPlate)
        installFortBar(playerFortFill, name: "我方")
        installFortBar(enemyFortFill, name: "对方")
        cameraNode.addChild(hudRoot)
        roundLabel.fontSize = 16
        levelLabel.fontSize = 16
        coinLabel.fontSize = 16
        buildLabel.fontSize = 14
        hintLabel.fontSize = 13
        roundLabel.horizontalAlignmentMode = .center
        levelLabel.horizontalAlignmentMode = .center
        coinLabel.horizontalAlignmentMode = .right
        buildLabel.horizontalAlignmentMode = .left
        hintLabel.horizontalAlignmentMode = .center
        aimGuide.zPosition = 36
        addChild(aimGuide)
#if DEBUG
        installDevButton()
#endif
        layoutArena()
    }

    private func layoutArena() {
        canyon.layout(width: size.width, height: size.height, groundTop: Tune.groundTop)
        let span = size.width * 2.6
        ground.size = CGSize(width: span, height: Tune.groundTop)
        ground.position = CGPoint(x: size.width / 2, y: 0)
        stripe.color = Poster.wood
        stripe.size = CGSize(width: span, height: 8)
        stripe.position = CGPoint(x: size.width / 2, y: Tune.groundTop - 8)
        hudBar.size = CGSize(width: size.width + 8, height: 64)
        hudBar.position = CGPoint(x: 0, y: size.height / 2 + 2)
        let top = size.height / 2 - 18
        let left = -size.width / 2
        fortBarWidth = min(230, size.width * 0.3)
        roundLabel.position = CGPoint(x: 0, y: top)
        levelLabel.position = CGPoint(x: 0, y: top - 24)
        roundPlate.position = roundLabel.position
        timerPlate.position = levelLabel.position
        coinLabel.position = CGPoint(x: size.width / 2 - 28, y: top)
        buildLabel.position = CGPoint(x: left + 28, y: top - 24)
        hintLabel.position = CGPoint(x: 0, y: top - 46)
        layoutFortBar(playerFortFill, x: -fortBarWidth * 0.55 - 36, y: top + 2, width: fortBarWidth)
        layoutFortBar(enemyFortFill, x: fortBarWidth * 0.55 + 36, y: top + 2, width: fortBarWidth)
        fuelRail.position = CGPoint(x: left + 28, y: -size.height / 2 + 214)
        moveLeft.position = CGPoint(x: left + 86, y: -size.height / 2 + 86)
        moveRight.position = CGPoint(x: left + 170, y: -size.height / 2 + 86)
        moveCaption.position = CGPoint(x: left + 128, y: -size.height / 2 + 132)
        soldierBar.position = CGPoint(x: 28, y: -size.height / 2 + 36)
        let headTop = size.height / 2 - 128
        allyHeads.position = CGPoint(x: -size.width / 2 + 36, y: headTop)
        foeHeads.position = CGPoint(x: size.width / 2 - 36, y: headTop)
        titleNode?.position = CGPoint(x: size.width / 2, y: size.height * 0.64)
        resultPanel?.position = CGPoint(x: size.width / 2, y: size.height * 0.58)
        player.position.y = Tune.groundTop + 13
        enemy.position.y = Tune.groundTop + 13
        if phase == .title || phase == .camp || phase == .roundOver {
            snapWide()
        }
#if DEBUG
        devButton?.position = CGPoint(x: size.width / 2 - 92, y: top - 48)
        devPanel?.position = CGPoint(x: 0, y: 10)
#endif
    }

    private func makePlayer(look: TankLook) -> TankNode {
        TankNode(
            side: .player,
            layout: progress.layout,
            reinforce: progress.reinforce,
            heroes: progress.fielded,
            ranks: progress.ranks,
            look: look,
            crewHP: 400,
            spire: progress.hasSpire
        )
    }

    private func rebuildPlayer() {
        let x = player.position.x
        player.removeFromParent()
        player = makePlayer(look: TankLook.forPlayer(blocks: progress.blocks, reinforce: progress.reinforce))
        player.position = CGPoint(x: x, y: Tune.groundTop + 13)
        player.zPosition = 3
        addChild(player)
    }

    private func startBattle() {
        resultPanel?.removeFromParent()
        resultPanel = nil
        shell?.node.removeFromParent()
        shell = nil
        aimGuide.removeAllChildren()
        player.removeFromParent()
        enemy.removeFromParent()
        rewardsApplied = false
        statusText = ""

        clearGhosts()
        cancelHeroDrag()
        placing = false
        battleTurn = 1
        refillMove()
        foeFuel = 100
        turnTime = 30
        camScale = 1
        let look = TankLook.forPlayer(blocks: progress.blocks, reinforce: progress.reinforce)
        player = makePlayer(look: look)
        let plan = RivalPlan.make(power: max(24, progress.power), salt: progress.round * 5 + progress.trophies * 3)
        let rivalHeroes = plan.blocks.compactMap(\.hero)
        enemy = TankNode(
            side: .enemy,
            layout: plan.blocks,
            reinforce: plan.reinforce,
            heroes: rivalHeroes.isEmpty ? [.breaker] : rivalHeroes,
            ranks: [:],
            look: .forEnemy(player: look),
            crewHP: 400,
            spire: true
        )
        campDock?.isHidden = true
        enemy.isHidden = false
        player.position = CGPoint(x: clampX(.player, size.width * 0.22), y: Tune.groundTop + 13)
        enemy.position = CGPoint(x: clampX(.enemy, size.width * 0.78), y: Tune.groundTop + 13)
        player.zPosition = 3
        enemy.zPosition = 3
        addChild(player)
        addChild(enemy)
        beginPlayerTurn()
    }

    private func enterCamp() {
        snapWide()
        phase = .camp
        browsing = false
        pendingHero = nil
        pickedColumn = nil
        pickedRow = nil
        resultPanel?.removeFromParent()
        resultPanel = nil
        titleNode?.removeFromParent()
        titleNode = nil
        shell?.node.removeFromParent()
        shell = nil
        clearGhosts()
        placing = false
        enemy.isHidden = true
        rebuildPlayer()
        player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
        player.zPosition = 3
        aimGuide.removeAllChildren()
        statusText = "战力 \(progress.power)"
        hintLabel.isHidden = false
        hintLabel.text = "按住英雄拖到另一块砖。点空位加木砖，点空砖升级。"
        showDock()
        showBuildSlots()
    }

    private func showDock() {
        campDock?.removeFromParent()
        let dock = SKNode()
        dock.zPosition = 30
        let buttonH: CGFloat = 46
        dock.position = CGPoint(x: size.width / 2, y: 10 + buttonH / 2)
        let titles = ["英雄", "开战"]
        let names = ["open-heroes", "launch"]
        let margin: CGFloat = 28
        let gap: CGFloat = 16
        let available = max(280, size.width - margin * 2)
        let goldShare: CGFloat = 1.25
        let unit = (available - gap) / (1 + goldShare)
        let widths = [unit, unit * goldShare]
        var cursor = -available / 2
        for index in 0..<2 {
            let width = widths[index]
            let gold = index == 1
            let plate = UiChrome.button(
                title: titles[index],
                name: names[index],
                width: width,
                height: buttonH,
                fill: gold ? Poster.playerGold : SKColor(red: 0.93, green: 0.84, blue: 0.62, alpha: 1),
                ink: Poster.ink
            )
            plate.position = CGPoint(x: cursor + width / 2, y: 0)
            dock.addChild(plate)
            cursor += width + gap
        }
        addChild(dock)
        campDock = dock
    }

    private func driveChip(title: String, name: String, x: CGFloat) -> SKNode {
        let root = UiChrome.button(
            title: title,
            name: name,
            width: 168,
            height: 36,
            fill: SKColor(red: 0.22, green: 0.48, blue: 0.82, alpha: 1),
            ink: .white
        )
        root.position = CGPoint(x: x, y: 72)
        return root
    }

    private func buyDrive(_ action: () -> Bool, cost: Int) {
        if action() {
            SoundBoard.shared.playTap()
            if browsing, board == "castle" { showCastleBoard() }
            updateHUD()
            hintLabel.isHidden = false
            hintLabel.text = "车升级了"
        } else {
            SoundBoard.shared.playDeny()
            hintLabel.isHidden = false
            hintLabel.text = cost > progress.coins ? "金币不够" : "已经升满了"
        }
    }

    private func boardBand(keepDock: Bool) -> (width: CGFloat, height: CGFloat, bottom: CGFloat) {
        let topInset: CGFloat = 68
        let bottom: CGFloat = keepDock ? 78 : 12
        let available = max(CGFloat(200), size.height - topInset - bottom)
        let height = min(CGFloat(440), available)
        let width = min(max(CGFloat(320), size.width - 24), CGFloat(1040))
        return (width, height, bottom)
    }

    private func closeBoard() {
        browsing = false
        resultPanel?.removeFromParent()
        resultPanel = nil
        campDock?.isHidden = false
        if phase == .camp {
            showBuildSlots()
        }
    }

    private func handleCampTap(_ point: CGPoint) {
        if placing {
            handlePlaceTap(point)
            return
        }
        if resultPanel != nil {
            handleResultTap(point)
            return
        }
        let names = nodes(at: point).compactMap(\.name)
        if let pending = pendingHero, let block = player.block(at: point, in: self) {
            if progress.station(pending, column: block.column, row: block.row) {
                SoundBoard.shared.playTap()
                pendingHero = nil
                player.highlight(nil)
                rebuildPlayer()
                player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
                showBuildSlots()
                hintLabel.text = "\(pending.name)上场了 · 战力 \(progress.power)"
            } else {
                SoundBoard.shared.playDeny()
                hintLabel.text = "这块砖上已经有人了"
            }
            return
        }
        if let slot = names.first(where: { $0.hasPrefix("slot-") }) {
            placeBasicSlot(slot)
            return
        }
        if let block = player.block(at: point, in: self), player.crew(at: point, in: self) == nil {
            if progress.upgradeBlock(column: block.column, row: block.row) {
                SoundBoard.shared.playTap()
                rebuildPlayer()
                player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
                showBuildSlots()
                updateHUD()
                hintLabel.text = "这块砖升了一级 · 战力 \(progress.power)"
            } else {
                SoundBoard.shared.playDeny()
                hintLabel.isHidden = false
                hintLabel.text = progress.upgradeQuote(column: block.column, row: block.row) ?? "木头或金币不够"
            }
            return
        }
        if let block = player.block(at: point, in: self) {
            if let pending = pendingHero {
                if block.crew?.kind == pending {
                    pendingHero = nil
                    player.highlight(nil)
                    hintLabel.text = "取消了。直接点一个英雄，再点另一块砖"
                    return
                }
                if progress.station(pending, column: block.column, row: block.row) {
                    SoundBoard.shared.playTap()
                    pendingHero = nil
                    rebuildPlayer()
                    player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
                    hintLabel.text = "\(pending.name)换到了这块砖 · 战力 \(progress.power)"
                } else {
                    SoundBoard.shared.playDeny()
                }
                return
            }
            if let crew = block.crew {
                pendingHero = crew.kind
                player.highlight(crew.kind)
                SoundBoard.shared.playTap()
                hintLabel.isHidden = false
                hintLabel.text = "点另一块砖，\(crew.kind.name)就站过去"
                return
            }
        }
        if awaitingUpgrade, let block = player.block(at: point, in: self) {
            pickedColumn = block.column
            pickedRow = block.row
            awaitingUpgrade = false
            SoundBoard.shared.playTap()
            showCastleBoard()
            return
        }
        if names.contains("open-heroes") {
            SoundBoard.shared.playTap()
            showHeroBoard()
        } else if names.contains("launch") {
            SoundBoard.shared.playTap()
            campDock?.removeFromParent()
            campDock = nil
            startBattle()
        }
    }

    private func showBuildSlots() {
        clearGhosts()
        guard phase == .camp, resultPanel == nil else { return }
        for slot in progress.vacancies() {
            let ghost = SKShapeNode(rectOf: CGSize(width: 40, height: 34), cornerRadius: 4)
            ghost.fillColor = SKColor(white: 1, alpha: 0.16)
            ghost.strokeColor = SKColor(white: 0.96, alpha: 0.95)
            ghost.lineWidth = 3
            ghost.position = convert(player.slotPoint(column: slot.0, row: slot.1), from: player)
            ghost.zPosition = 16
            ghost.name = "slot-\(slot.0)-\(slot.1)"
            addChild(ghost)
            ghosts.append(ghost)
        }
    }

    private func placeBasicSlot(_ slot: String) {
        let parts = slot.split(separator: "-")
        guard parts.count == 3, let column = Int(parts[1]), let row = Int(parts[2]) else { return }
        progress.buildMaterial = .wood
        if progress.place(column: column, row: row) {
            SoundBoard.shared.playTap()
            rebuildPlayer()
            player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
            showBuildSlots()
            updateHUD()
            hintLabel.isHidden = false
            hintLabel.text = "加上一块木砖 · 战力 \(progress.power)"
        } else {
            SoundBoard.shared.playDeny()
            hintLabel.isHidden = false
            hintLabel.text = "加木砖要 8 木和 8 金"
        }
    }

    private func showHeroBoard() {
        board = "heroes"
        browsing = true
        clearGhosts()
        campDock?.isHidden = true
        if !HeroKind.allCases.contains(heroFocus) {
            heroFocus = progress.owned.first ?? .breaker
        }
        let band = boardBand(keepDock: false)
        let width = band.width
        let height = band.height
        let panel = heroShell(width: width, height: height)
        seatPanel(panel, height: height, bottom: band.bottom)
        addChild(panel)
        resultPanel = panel
        addHeroPage(to: panel, width: width, height: height)
        hintLabel.isHidden = true
    }

    private func showCastleBoard() {
        board = "castle"
        browsing = true
        campDock?.isHidden = true
        resultPanel?.removeFromParent()
        let hud = SKNode()
        hud.zPosition = 24
        addCastleSummary(to: hud)
        addCastleTabs(to: hud)
        let back = button(title: "返回", name: "back", y: 0, width: 88)
        back.position = CGPoint(x: size.width - 62, y: size.height - 36)
        hud.addChild(back)
        if castleTab == 0 {
            addCastleBuildBar(to: hud)
        } else if castleTab == 2 {
            addCastleFoundationBar(to: hud)
        } else {
            addUpgradeMarks(to: hud)
        }
        addChild(hud)
        resultPanel = hud
        hintLabel.isHidden = true
    }

    private func addCastleSummary(to hud: SKNode) {
        let cardWidth: CGFloat = size.width < 760 ? 148 : 176
        let card = SKShapeNode(rectOf: CGSize(width: cardWidth, height: 132), cornerRadius: 12)
        card.fillColor = SKColor(red: 0.08, green: 0.07, blue: 0.08, alpha: 0.88)
        card.strokeColor = .white
        card.lineWidth = 1.5
        card.position = CGPoint(x: 16 + cardWidth / 2, y: size.height * 0.62)
        hud.addChild(card)
        let title = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        title.text = "城堡"
        title.fontSize = 22
        title.fontColor = .white
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: card.position.x - cardWidth / 2 + 14, y: card.position.y + 42)
        let level = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        level.text = "等级 \(progress.castleLevel)"
        level.fontSize = 16
        level.fontColor = Poster.playerGold
        level.horizontalAlignmentMode = .left
        level.verticalAlignmentMode = .center
        level.position = CGPoint(x: title.position.x, y: card.position.y + 18)
        let blocks = SKLabelNode(fontNamed: "PingFangSC-Medium")
        blocks.text = "砖数 \(progress.blocks)/\(FortGrid.columns * FortGrid.rows)"
        blocks.fontSize = 13
        blocks.fontColor = .white
        blocks.horizontalAlignmentMode = .left
        blocks.verticalAlignmentMode = .center
        blocks.position = CGPoint(x: title.position.x, y: card.position.y - 8)
        let tier = SKLabelNode(fontNamed: "PingFangSC-Medium")
        tier.text = "最高 \(progress.highestMaterial.title)"
        tier.fontSize = 13
        tier.fontColor = .white
        tier.horizontalAlignmentMode = .left
        tier.verticalAlignmentMode = .center
        tier.position = CGPoint(x: title.position.x, y: card.position.y - 30)
        let note = SKLabelNode(fontNamed: "PingFangSC-Regular")
        note.text = castleTab == 1 ? "点一块砖，花掉上面的材料" : (castleTab == 0 ? "选材料，再砌到空位" : "加固、金顶，或给车加行程和车速")
        note.fontSize = 11
        note.fontColor = SKColor(white: 0.82, alpha: 1)
        note.horizontalAlignmentMode = .left
        note.verticalAlignmentMode = .center
        note.position = CGPoint(x: title.position.x, y: card.position.y - 52)
        hud.addChild(title)
        hud.addChild(level)
        hud.addChild(blocks)
        hud.addChild(tier)
        hud.addChild(note)
        guard size.width >= 760 else { return }
        var y = size.height * 0.72
        for kind in progress.fielded.prefix(6) {
            let row = SKNode()
            row.position = CGPoint(x: size.width - 78, y: y)
            let plate = SKShapeNode(rectOf: CGSize(width: 118, height: 36), cornerRadius: 8)
            plate.fillColor = kind.accent
            plate.strokeColor = .white
            plate.lineWidth = 1.2
            if let texture = ArtKit.hero(kind) {
                let face = SKSpriteNode(texture: texture)
                face.size = CGSize(width: 24, height: 28)
                face.position = CGPoint(x: -40, y: 0)
                row.addChild(face)
            }
            let name = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            name.text = "\(kind.name)  \(progress.rank(of: kind))级"
            name.fontSize = 12
            name.fontColor = .white
            name.horizontalAlignmentMode = .left
            name.verticalAlignmentMode = .center
            name.position = CGPoint(x: -22, y: 0)
            row.addChild(plate)
            row.addChild(name)
            hud.addChild(row)
            y -= 42
        }
    }

    private func addCastleTabs(to hud: SKNode) {
        let titles = ["砌墙", "升级", "地基"]
        let gap: CGFloat = 10
        let buttonW = min(150, (size.width - 48 - gap * 2) / 3)
        let total = buttonW * 3 + gap * 2
        var x = size.width / 2 - total / 2
        for index in 0..<3 {
            let selected = castleTab == index
            let plate = SKShapeNode(rectOf: CGSize(width: buttonW, height: 42), cornerRadius: 10)
            plate.fillColor = selected ? Poster.playerGold : SKColor(red: 0.16, green: 0.45, blue: 0.86, alpha: 1)
            plate.strokeColor = .white
            plate.lineWidth = selected ? 2.4 : 1.2
            plate.position = CGPoint(x: x + buttonW / 2, y: 34)
            plate.name = "castle-tab-\(index)"
            let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            label.text = titles[index]
            label.fontSize = 16
            label.fontColor = selected ? Poster.ink : .white
            label.verticalAlignmentMode = .center
            label.position = plate.position
            label.name = plate.name
            hud.addChild(plate)
            hud.addChild(label)
            x += buttonW + gap
        }
    }

    private func addCastleBuildBar(to hud: SKNode) {
        let step = min(150, (size.width - 80) / 3)
        for (index, material) in FortMaterial.allCases.enumerated() {
            let card = materialCard(material, selected: progress.buildMaterial == material)
            card.setScale(0.72)
            card.position = CGPoint(x: size.width / 2 + CGFloat(index - 1) * step, y: 118)
            hud.addChild(card)
        }
        let material = progress.buildMaterial
        let title = progress.vacancies().isEmpty
            ? "车上已经砌满"
            : "砌上去 · \(material.woodCost) 木 \(material.coinCost) 金"
        let place = button(title: title, name: progress.canAffordPlace() ? "place" : "locked", y: 0, width: min(280, size.width - 220))
        place.position = CGPoint(x: size.width / 2, y: 72)
        hud.addChild(place)
    }

    private func addCastleFoundationBar(to hud: SKNode) {
        let reinforceTitle = progress.reinforceOpen ? "加固 · \(progress.reinforceCost()) 金" : "已经最厚"
        let left = button(title: reinforceTitle, name: progress.reinforceOpen ? "reinforce" : "locked", y: 0, width: min(220, size.width * 0.28))
        left.position = CGPoint(x: size.width / 2 - 120, y: 96)
        let spireTitle = progress.hasSpire ? "金顶已装上" : "金顶 · \(progress.spireCost) 金"
        let right = button(title: spireTitle, name: progress.spireOpen ? "spire" : "locked", y: 0, width: min(220, size.width * 0.28))
        right.position = CGPoint(x: size.width / 2 + 120, y: 96)
        hud.addChild(left)
        hud.addChild(right)
        let rangeTitle = progress.driveRangeOpen ? "行程 \(progress.driveRange)/4 · \(progress.driveRangeCost())金" : "行程已满"
        let range = button(title: rangeTitle, name: progress.driveRangeOpen ? "drive-range" : "locked", y: 0, width: min(220, size.width * 0.28))
        range.position = CGPoint(x: size.width / 2 - 120, y: 148)
        let speedTitle = progress.driveSpeedOpen ? "车速 \(progress.driveSpeed)/4 · \(progress.driveSpeedCost())金" : "车速已满"
        let speed = button(title: speedTitle, name: progress.driveSpeedOpen ? "drive-speed" : "locked", y: 0, width: min(220, size.width * 0.28))
        speed.position = CGPoint(x: size.width / 2 + 120, y: 148)
        hud.addChild(range)
        hud.addChild(speed)
    }

    private func addUpgradeMarks(to hud: SKNode) {
        for block in progress.layout {
            let scenePoint = convert(player.slotPoint(column: block.column, row: block.row), from: player)
            let mark = SKNode()
            mark.position = scenePoint
            let name = "cell-\(block.column)-\(block.row)"
            let selected = pickedColumn == block.column && pickedRow == block.row
            let frame = SKShapeNode(rectOf: CGSize(width: 42, height: 36), cornerRadius: 3)
            frame.fillColor = SKColor(white: 1, alpha: selected ? 0.22 : 0.06)
            frame.strokeColor = selected ? SKColor(red: 1, green: 0.86, blue: 0.2, alpha: 1) : SKColor(white: 1, alpha: 0.92)
            frame.lineWidth = selected ? 2.6 : 1.3
            frame.name = name
            mark.addChild(frame)
            if let cost = progress.upgradeCost(column: block.column, row: block.row) {
                mark.addChild(costLine(text: "\(cost.coins)", color: Poster.playerGold, y: 5, name: name))
                mark.addChild(costLine(text: "\(cost.wood)", color: SKColor(red: 0.55, green: 0.9, blue: 0.4, alpha: 1), y: -8, name: name))
            } else {
                mark.addChild(costLine(text: "满级", color: .white, y: 0, name: name))
            }
            hud.addChild(mark)
        }
    }

    private func costLine(text: String, color: SKColor, y: CGFloat, name: String) -> SKNode {
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = text
        label.fontSize = 9
        label.fontColor = color
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: y)
        label.name = name
        return label
    }

    private func showTitle() {
        snapWide()
        phase = .title
        let root = SKNode()
        root.zPosition = 30
        root.position = CGPoint(x: size.width / 2, y: size.height * 0.64)
        root.addChild(Poster.plaque(size: CGSize(width: 380, height: 150)))
        let title = Poster.outlined("砖垒", size: 48, color: .white)
        title.position = CGPoint(x: 0, y: 16)
        let note = Poster.outlined("点一下，去夺回炉火", size: 16, color: Poster.paper)
        note.position = CGPoint(x: 0, y: -28)
        root.addChild(title)
        root.addChild(note)
        let play = UiChrome.button(title: "进入营地", name: "enter", width: 188, height: 48, fill: Poster.playerGold, ink: Poster.ink)
        play.position = CGPoint(x: 0, y: -96)
        root.addChild(play)
        addChild(root)
        titleNode = root
        phase = .title
    }

    private func beginPlayerTurn(nextRound: Bool = false) {
        if nextRound { battleTurn += 1 }
        if player.immobilizedTurns > 0 {
            player.immobilizedTurns -= 1
            playerLocked = true
        } else {
            playerLocked = false
        }
        refillMove()
        turnTime = 20
        playerShots = 0
        for crew in player.livingCrew {
            crew.hasFired = false
            crew.alpha = 1
        }
        player.moveAnchorX = player.position.x
        selected = player.livingCrew.first { !$0.hasFired }
        phase = .player
        player.setCover(solid: false)
        enemy.setCover(solid: true)
        rebuildSoldierBar()
    }

    private func installFortBar(_ fill: SKSpriteNode, name: String) {
        let root = SKNode()
        root.zPosition = 3
        let back = SKSpriteNode(color: SKColor(white: 0.12, alpha: 0.88), size: CGSize(width: 124, height: 11))
        back.zPosition = 0
        let caption = SKLabelNode(fontNamed: "PingFangSC-Medium")
        caption.text = "100%"
        caption.name = "pct"
        caption.fontSize = 11
        caption.fontColor = .white
        caption.horizontalAlignmentMode = .left
        caption.verticalAlignmentMode = .center
        caption.position = CGPoint(x: 28, y: 0)
        caption.horizontalAlignmentMode = .left
        let role = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        role.text = name
        role.name = "role"
        role.fontSize = 10
        role.fontColor = name == "我方" ? Poster.playerGold : SKColor(red: 1, green: 0.55, blue: 0.48, alpha: 1)
        role.horizontalAlignmentMode = .left
        role.verticalAlignmentMode = .center
        role.position = CGPoint(x: -60, y: 14)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: -58, y: 0)
        fill.zPosition = 1
        root.addChild(back)
        root.addChild(fill)
        root.addChild(caption)
        root.addChild(role)
        hudRoot.addChild(root)
    }

    private func layoutFortBar(_ fill: SKSpriteNode, x: CGFloat, y: CGFloat, width: CGFloat) {
        guard let root = fill.parent else { return }
        root.position = CGPoint(x: x, y: y)
        for child in root.children {
            if let back = child as? SKSpriteNode, back != fill {
                back.size = CGSize(width: width, height: 12)
            }
            if let caption = child as? SKLabelNode {
                if caption.name == "role" {
                    caption.position = CGPoint(x: -width / 2 + 4, y: 14)
                } else {
                    caption.position = CGPoint(x: width / 2 - 36, y: 0)
                }
            }
        }
        fill.position = CGPoint(x: -width / 2 + 4, y: 0)
    }

    private func setFortFill(_ fill: SKSpriteNode, fraction: CGFloat) {
        let ratio = max(0, min(1, fraction))
        fill.size = CGSize(width: max(4, (fortBarWidth - 8) * ratio), height: 8)
        if let caption = fill.parent?.childNode(withName: "pct") as? SKLabelNode {
            caption.text = "\(Int((ratio * 100).rounded()))%"
        }
    }

    private func updateHUD() {
        let progressLine = progress.levelProgress()
        let inBattle = phase == .player || phase == .flying || phase == .resolving || phase == .enemy
        roundPlate.isHidden = !inBattle
        timerPlate.isHidden = !inBattle
        coinLabel.isHidden = inBattle
        if inBattle {
            hudBar.color = SKColor(red: 0.05, green: 0.05, blue: 0.07, alpha: 0.94)
            hudBar.colorBlendFactor = 0.94
            roundLabel.text = "第 \(battleTurn) 轮"
            roundLabel.fontColor = .white
            if phase == .player {
                let seconds = max(0, Int(ceil(turnTime)))
                levelLabel.text = "\(seconds)s"
                levelLabel.fontColor = .white
                timerPlate.fillColor = turnTime <= 5
                    ? SKColor(red: 0.9, green: 0.24, blue: 0.18, alpha: 1)
                    : SKColor(red: 0.18, green: 0.55, blue: 0.95, alpha: 1)
            } else if phase == .enemy {
                levelLabel.text = "对方"
                levelLabel.fontColor = .white
                timerPlate.fillColor = SKColor(red: 0.75, green: 0.22, blue: 0.18, alpha: 1)
            } else {
                levelLabel.text = "飞行"
                levelLabel.fontColor = .white
                timerPlate.fillColor = SKColor(red: 0.18, green: 0.55, blue: 0.95, alpha: 1)
            }
        } else {
            hudBar.color = SKColor(red: 0.28, green: 0.13, blue: 0.08, alpha: 0.94)
            hudBar.colorBlendFactor = 0.82
            levelLabel.fontColor = .white
            roundLabel.fontColor = .white
            roundLabel.text = "第 \(progress.round) 局"
            levelLabel.text = "等级 \(progress.level)  \(progressLine.current)/\(progressLine.need)"
        }
        coinLabel.text = "\(progress.coins) 金  \(progress.wood) 木"
        let showForts = inBattle
        playerFortFill.parent?.isHidden = !showForts
        enemyFortFill.parent?.isHidden = !showForts
        if showForts {
            setFortFill(playerFortFill, fraction: player.castleFraction)
            setFortFill(enemyFortFill, fraction: enemy.castleFraction)
        }
        if inBattle {
            buildLabel.text = "本轮 1 发"
            let ratio = max(0, min(1, fuel / 100))
            fuelFill.size = CGSize(width: 8, height: max(2, 104 * ratio))
            fuelKnob.position = CGPoint(x: 0, y: -52 + 104 * ratio)
            fuelFill.color = ratio <= 0.18
                ? SKColor(red: 0.9, green: 0.24, blue: 0.18, alpha: 1)
                : Poster.playerGold
        } else {
            buildLabel.text = "战力 \(progress.power)   城砖 \(progress.blocks)   车上 \(progress.fielded.count)/\(progress.seats)"
        }
        hintLabel.isHidden = browsing || phase == .title || phase == .roundOver
        if !statusText.isEmpty && phase == .roundOver {
            hintLabel.isHidden = false
            hintLabel.text = statusText
        } else if phase == .camp {
            if statusText.isEmpty {
                hintLabel.text = "点英雄，再点砖，就能换位"
            }
        } else if phase == .player, !aiming {
            let name = (selected ?? player.livingCrew.first)?.kind.name ?? "炮手"
            if playerLocked {
                hintLabel.text = "\(name) 冻住了，不能开车"
            } else if fuel <= 0 {
                hintLabel.text = "\(name) 这回合的行程用完了。按住英雄往后拉"
            } else {
                hintLabel.text = "按住英雄往后拉，松手发射。左边滑轨是剩下的行程"
            }
        } else if phase == .enemy || (phase == .flying && shell?.owner == .enemy) {
            hintLabel.text = fuel <= 0 ? "躲开的行程用完了" : "对方开火了，按住左右躲开"
        } else if phase != .camp {
            hintLabel.text = ""
        }
    }

    private func pullVector(from origin: CGPoint, finger: CGPoint) -> CGVector {
        let maxPull = Tune.unit * 3
        var pull = CGVector(dx: origin.x - finger.x, dy: origin.y - finger.y)
        let length = hypot(pull.dx, pull.dy)
        if length > maxPull, length > 0 {
            pull.dx *= maxPull / length
            pull.dy *= maxPull / length
        }
        return pull
    }

    private func launchVelocity(from crew: CrewMember, finger: CGPoint) -> CGVector {
        let origin = convert(crew.position, from: crew.parent ?? player)
        let pull = pullVector(from: origin, finger: finger)
        return CGVector(dx: pull.dx * 7.8, dy: pull.dy * 7.8)
    }

    private func updateAim(_ point: CGPoint) {
        guard let crew = selected ?? player.livingCrew.first else { return }
        selected = crew
        let origin = convert(crew.position, from: crew.parent ?? player)
        let pull = pullVector(from: origin, finger: point)
        let used = hypot(pull.dx, pull.dy)
        let overCancel = hypot(point.x - origin.x, point.y - origin.y) <= Tune.unit * 1.3
        chargePower = min(1, used / (Tune.unit * 3))
        chargeReady = used > Tune.unit * 0.3 && !overCancel
        if used > 1 {
            crew.aim = atan2(pull.dy, pull.dx)
            crew.refreshAim()
        }
        let muzzle = player.muzzle(of: crew, in: self)
        let finger = CGPoint(x: origin.x - pull.dx, y: origin.y - pull.dy)
        let style = attackStyle(crew.kind)
        let velocity = CGVector(dx: pull.dx * 7.8 * style.speed, dy: pull.dy * 7.8 * style.speed)
        drawAim(from: muzzle, velocity: velocity, origin: origin, finger: finger, cancel: origin, armed: chargeReady, hovering: overCancel, tint: style.tint, gravityScale: style.gravity)
        let degrees = Int((crew.aim * 180 / .pi).rounded())
        hintLabel.isHidden = false
        if overCancel {
            hintLabel.text = "松开取消"
        } else if !chargeReady {
            hintLabel.text = "再拉远一点"
        } else {
            hintLabel.text = "力度 \(Int((chargePower * 100).rounded()))%   角度 \(degrees)°"
        }
    }

    private func attackStyle(_ kind: HeroKind) -> (speed: CGFloat, gravity: CGFloat, tint: SKColor) {
        switch kind {
        case .ranger:
            return (1.32, 0.55, SKColor(red: 0.95, green: 0.82, blue: 0.28, alpha: 1))
        case .cannon:
            return (0.74, 1.25, SKColor(red: 0.55, green: 0.58, blue: 0.64, alpha: 1))
        case .frost:
            return (1.05, 0.8, SKColor(red: 0.55, green: 0.88, blue: 1, alpha: 1))
        case .alchemist:
            return (0.96, 1.05, SKColor(red: 0.72, green: 0.28, blue: 0.9, alpha: 1))
        case .thunder:
            return (1.12, 0.88, SKColor(red: 1, green: 0.92, blue: 0.35, alpha: 1))
        case .mender:
            return (0.92, 0.7, SKColor(red: 0.45, green: 0.86, blue: 0.48, alpha: 1))
        case .warden:
            return (1.18, 0.64, SKColor(red: 1, green: 0.78, blue: 0.28, alpha: 1))
        case .breaker:
            return (1, 1.05, SKColor(red: 1, green: 0.46, blue: 0.16, alpha: 1))
        }
    }

    private func drawAim(from start: CGPoint, velocity: CGVector, origin: CGPoint, finger: CGPoint, cancel: CGPoint, armed: Bool, hovering: Bool, tint: SKColor, gravityScale: CGFloat) {
        aimGuide.removeAllChildren()
        let band = SKShapeNode()
        let bandPath = CGMutablePath()
        bandPath.move(to: origin)
        bandPath.addLine(to: finger)
        band.path = bandPath
        band.strokeColor = armed ? Poster.playerGold : SKColor(red: 0.86, green: 0.28, blue: 0.22, alpha: 1)
        band.lineWidth = 5
        band.lineCap = .round
        aimGuide.addChild(band)
        let puck = SKShapeNode(circleOfRadius: 16)
        puck.fillColor = hovering ? SKColor(red: 1, green: 0.2, blue: 0.24, alpha: 1) : (armed ? Poster.paper : SKColor(red: 0.96, green: 0.55, blue: 0.48, alpha: 1))
        puck.strokeColor = Poster.ink
        puck.lineWidth = 2.4
        puck.position = finger
        aimGuide.addChild(puck)
        let cancelRing = SKShapeNode(circleOfRadius: Tune.unit * 1.3)
        cancelRing.fillColor = SKColor(red: 0.72, green: 0.11, blue: 0.11, alpha: hovering ? 0.55 : 0.28)
        cancelRing.strokeColor = Poster.ink
        cancelRing.lineWidth = 2
        cancelRing.position = cancel
        aimGuide.addChild(cancelRing)
        let cancelLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        cancelLabel.text = hovering ? "松开取消" : "取消"
        cancelLabel.fontSize = hovering ? 13 : 12
        cancelLabel.fontColor = .white
        cancelLabel.verticalAlignmentMode = .center
        cancelLabel.position = cancel
        aimGuide.addChild(cancelLabel)
        guard armed else { return }
        let points = flight(from: start, velocity: velocity, gravityScale: gravityScale)
        for (index, point) in points.enumerated() where index % 2 == 0 {
            let fade = 1 - CGFloat(index) / CGFloat(max(points.count, 1))
            let dot = SKShapeNode(circleOfRadius: 4.2)
            dot.fillColor = tint.withAlphaComponent(0.35 + fade * 0.6)
            dot.strokeColor = .clear
            dot.position = point
            aimGuide.addChild(dot)
        }
    }

    private func launch(from tank: TankNode, crew: CrewMember, velocity: CGVector) {
        let style = attackStyle(crew.kind)
        let shot = CGVector(dx: velocity.dx * style.speed, dy: velocity.dy * style.speed)
        let speed = max(1, hypot(shot.dx, shot.dy))
        crew.aim = atan2(shot.dy, shot.dx)
        crew.refreshAim()
        let muzzle = tank.muzzle(of: crew, in: self)
        let start = CGPoint(x: muzzle.x + shot.dx / speed * Tune.unit * 0.8, y: muzzle.y + shot.dy / speed * Tune.unit * 0.8)
        let node = shellNode(for: crew.kind)
        node.position = start
        node.zPosition = 7
        addChild(node)
        let flash = SKShapeNode(circleOfRadius: crew.kind == .cannon ? 16 : 10)
        flash.fillColor = style.tint.withAlphaComponent(0.95)
        flash.strokeColor = .clear
        flash.position = start
        flash.zPosition = 8
        addChild(flash)
        flash.run(.sequence([
            .group([.scale(to: 1.7, duration: 0.07), .fadeOut(withDuration: 0.07)]),
            .removeFromParent()
        ]))
        shell = Shell(owner: tank.side, kind: crew.kind, reinforce: tank.reinforce, position: start, velocity: shot, node: node, gravityScale: style.gravity)
        aimGuide.removeAllChildren()
        pendingOwner = tank.side
        phase = .flying
        player.setCover(solid: true)
        fireHaptic.impactOccurred()
        SoundBoard.shared.playShot(power: min(1, speed / (Tune.unit * 23.4)))
        let kick = -tank.side.facing * 10
        tank.run(.sequence([.moveBy(x: kick, y: 0, duration: 0.05), .moveBy(x: -kick, y: 0, duration: 0.08)]))
    }

    private func flight(from start: CGPoint, velocity: CGVector, gravityScale: CGFloat = 1) -> [CGPoint] {
        var velocity = velocity
        var point = start
        var points: [CGPoint] = []
        let step: CGFloat = 0.08
        for _ in 0..<40 {
            velocity.dy += Tune.gravity * gravityScale * step
            point.x += velocity.dx * step
            point.y += velocity.dy * step
            points.append(point)
            if point.y <= Tune.groundTop { break }
        }
        return points
    }

    private func stepShell(_ dt: CGFloat) {
        guard let shell else { return }
        shell.velocity.dy += Tune.gravity * shell.gravityScale * dt
        shell.position.x += shell.velocity.dx * dt
        shell.position.y += shell.velocity.dy * dt
        shell.node.position = shell.position
        shell.node.zRotation = atan2(shell.velocity.dy, shell.velocity.dx)
        shell.trail += dt
        if shell.trail > 0.04 {
            shell.trail = 0
            let speed = max(1, hypot(shell.velocity.dx, shell.velocity.dy))
            let tail = CGPoint(
                x: shell.position.x - shell.velocity.dx / speed * 10,
                y: shell.position.y - shell.velocity.dy / speed * 10
            )
            smokePuff(at: tail, tint: attackStyle(shell.kind).tint, start: 8, end: 26, life: 0.72)
        }

        let target = shell.owner == .player ? enemy : player
        if target.crew(at: shell.position, in: self) != nil
            || target.block(at: shell.position, in: self) != nil
            || target.wheel(at: shell.position, in: self) != nil
            || shell.position.y <= Tune.groundTop
            || shell.position.x < -24
            || shell.position.x > size.width + 24 {
            resolveImpact(shell)
        }
    }

    private func resolveImpact(_ shell: Shell) {
        let point = shell.position
        holdPoint = point
        let impactUnits = hypot(shell.velocity.dx, shell.velocity.dy) / Tune.unit
        let impact = max(1, Int((impactUnits / 8).rounded()))
        let target = shell.owner == .player ? enemy : player
        self.shell?.node.removeFromParent()
        self.shell = nil

        let rank = shell.owner == .player ? progress.rank(of: shell.kind) : max(1, progress.trophies / 3)
        let shooter = shell.owner == .player ? player : enemy
        if shell.kind == .mender, shooter.repairOne() {
            float("修好", at: CGPoint(x: shooter.position.x, y: shooter.position.y + 70))
        }
        if shell.kind == .frost, target.crew(at: point, in: self) != nil || target.block(at: point, in: self) != nil {
            target.immobilizedTurns = max(target.immobilizedTurns, 1)
            float("冻住", at: CGPoint(x: point.x, y: point.y + 18))
        }
        if let block = target.block(at: point, in: self) {
            let amount = brickDamage(impactUnits: impactUnits, kind: shell.kind, at: point)
            let broke = target.damageBlock(block, amount: amount)
            if shell.kind == .breaker || shell.kind == .thunder {
                let splash = max(41, amount * 3 / 10 + Int(point.x.truncatingRemainder(dividingBy: 13)))
                target.splash(around: block, amount: splash)
            }
            float("-\(amount)", at: point)
            if broke || shell.kind.heavyBlast {
                explode(at: point, heavy: true, skill: shell.kind)
            }
            debris(at: point, facing: target.side.facing)
            punch(broke ? 12 : 5, heavy: broke || shell.kind.heavyBlast)
        } else if let crew = target.crew(at: point, in: self) {
            var amount = heroChip(impactUnits: impactUnits, kind: shell.kind, at: point)
            if target.livingCrew.contains(where: { $0.kind == .warden && $0 !== crew }) {
                amount = max(18, amount * 4 / 5)
            }
            let fell = target.damageCrew(crew, amount: amount, push: shell.velocity)
            if shell.kind == .alchemist, !fell {
                _ = target.damageCrew(crew, amount: 1)
                float("灼烧", at: CGPoint(x: point.x + 16, y: point.y))
            }
            if shell.kind == .thunder, let block = target.block(at: point, in: self) {
                let broke = target.damageBlock(block, amount: shell.kind.blockDamage(rank: rank, reinforce: shell.reinforce))
                if broke {
                    target.splash(around: block, amount: brickDamage(impactUnits: impactUnits, kind: shell.kind, at: point) / 3)
                }
            }
            float("-\(amount)", at: point)
            explode(at: point, heavy: fell || shell.kind.heavyBlast, skill: shell.kind)
            punch(fell ? 9 : 5, heavy: fell || shell.kind.heavyBlast)
        } else if let wheel = target.wheel(at: point, in: self) {
            target.breakWheel(wheel)
            float("轮子", at: point)
            explode(at: point, heavy: false, skill: .cannon)
            punch(7, heavy: true)
        } else {
            puff(at: CGPoint(x: min(max(point.x, 16), size.width - 16), y: max(point.y, Tune.groundTop)))
            SoundBoard.shared.playScatter()
        }

        phase = .resolving
        resolveWait = Tune.settle
    }

    private func stepClock(_ dt: TimeInterval) {
        if phase == .player {
            turnTime -= dt
            if turnTime <= 0 {
                turnTime = 0
                aiming = false
                moveDir = 0
                aimGuide.removeAllChildren()
                beginEnemyTurn()
            }
        }
        if resolveWait > 0 {
            resolveWait -= dt
            if resolveWait <= 0 {
                resolveWait = 0
                finishShot(by: pendingOwner)
            }
        }
        if enemyWait > 0 {
            enemyWait -= dt
            if enemyWait <= 0 {
                enemyWait = 0
                enemyFire()
            }
        }
    }

    private var pendingOwner: BattleSide = .player

    private func finishShot(by owner: BattleSide) {
        if enemy.defeated {
            explode(at: CGPoint(x: enemy.position.x, y: enemy.position.y + 36), heavy: true, skill: .cannon)
            endRound(won: true)
            return
        }
        if player.defeated {
            explode(at: CGPoint(x: player.position.x, y: player.position.y + 36), heavy: true, skill: .cannon)
            endRound(won: false)
            return
        }
        if owner == .player {
            advanceAfterPlayerShot()
        } else {
            advanceAfterEnemyShot()
        }
    }

    private func advanceAfterPlayerShot() {
        if enemy.defeated {
            endRound(won: true)
            return
        }
        if player.defeated {
            endRound(won: false)
            return
        }
        playerShots += 1
        if playerShots < Tune.shotsPerTurn, let next = player.livingCrew.first(where: { !$0.hasFired }) {
            selected = next
            phase = .player
            player.setCover(solid: false)
            rebuildSoldierBar()
            return
        }
        beginEnemyTurn()
    }

    private func beginEnemyTurn() {
        for crew in enemy.livingCrew { crew.hasFired = false }
        enemyShots = 0
        foeFuel = 100
        refillMove()
        foeThink = 1.2
        foeDrive = 0
        foePlan = false
        enemyShaky = enemy.immobilizedTurns > 0
        if enemyShaky { enemy.immobilizedTurns = 0 }
        player.setCover(solid: true)
        enemy.setCover(solid: true)
        phase = .enemy
    }

    private func advanceAfterEnemyShot() {
        if enemy.defeated {
            endRound(won: true)
            return
        }
        if player.defeated {
            endRound(won: false)
            return
        }
        enemyShots += 1
        if enemyShots < Tune.shotsPerTurn, enemy.livingCrew.contains(where: { !$0.hasFired }) {
            foeThink = 0.7
            foeDrive = 0
            foePlan = false
            phase = .enemy
            return
        }
        beginPlayerTurn(nextRound: true)
    }

    private func enemyFire() {
        guard phase == .enemy, !enemy.defeated, !player.defeated else { return }
        let ready = enemy.livingCrew.filter { !$0.hasFired }
        let sniper = ready.first { $0.kind == .ranger || $0.kind == .frost }
        guard let crew = (Int.random(in: 0...2) == 0 ? sniper : nil)
                ?? ready.first(where: { $0.kind.heavyBlast })
                ?? ready.first else {
            beginPlayerTurn(nextRound: true)
            return
        }
        crew.hasFired = true
        pendingOwner = .enemy
        launch(from: enemy, crew: crew, velocity: enemyLaunchVelocity(for: crew))
    }

    private func enemyLaunchVelocity(for crew: CrewMember) -> CGVector {
        let start = enemy.muzzle(of: crew, in: self)
        let aimBlock = player.blocks.randomElement()
        let target = aimBlock.map { convert($0.position, from: player) } ?? player.position
        var best = CGVector(dx: -280, dy: 220)
        var bestScore = CGFloat.greatestFiniteMagnitude
        for step in 0..<14 {
            let angle = CGFloat.pi - (0.28 + 0.95 * CGFloat(step) / 13)
            let style = attackStyle(crew.kind)
            for power in [CGFloat(11), 14, 18] {
                let speed = power * Tune.unit * style.speed
                let velocity = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
                let score = flight(from: start, velocity: velocity, gravityScale: style.gravity).reduce(bestScore) { partial, point in
                    min(partial, hypot(point.x - target.x, point.y - target.y))
                }
                if score < bestScore {
                    bestScore = score
                    best = velocity
                }
            }
        }
        let wobble: CGFloat = enemyShaky ? 0.14 : 0.05
        let angle = atan2(best.dy, best.dx) + CGFloat.random(in: -wobble...wobble)
        let speed = hypot(best.dx, best.dy) * CGFloat.random(in: 0.94...1.04)
        return CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
    }

    private func brickDamage(impactUnits: CGFloat, kind: HeroKind, at point: CGPoint) -> Int {
        let power = min(1.08, max(0.18, impactUnits / 16.7))
        let grain = abs(sin(point.x * 0.173 + point.y * 0.091 + impactUnits * 1.37))
        var damage = (143 + Double(power) * 691) * (0.84 + Double(grain) * 0.33)
        switch kind {
        case .cannon: damage *= 1.17
        case .breaker: damage *= 1.09
        case .thunder: damage *= 1.05
        case .ranger, .warden, .mender: damage *= 0.81
        default: break
        }
        var value = Int(damage.rounded())
        if value % 10 == 0 {
            value += 3 + Int(grain * 6)
        }
        return min(967, max(137, value))
    }

    private func heroChip(impactUnits: CGFloat, kind: HeroKind, at point: CGPoint) -> Int {
        let pull = min(1, max(0.25, impactUnits / 16))
        let grain = abs(sin(point.x * 0.19 + point.y * 0.11 + impactUnits))
        var amount = 36 + pull * 48 + grain * 11
        switch kind {
        case .cannon: amount *= 1.2
        case .breaker: amount *= 1.08
        case .ranger, .warden, .mender: amount *= 0.82
        default: break
        }
        var value = Int(amount.rounded())
        if value % 10 == 0 { value += 3 + Int(grain * 5) }
        return min(120, max(28, value))
    }

    private func endRound(won: Bool) {
        guard phase != .roundOver else { return }
        snapWide()
        lastWon = won
        if !rewardsApplied {
            rewardsApplied = true
            let payout = progress.grant(won: won)
            gainedXP = payout.xp
            gainedCoins = payout.coins
            gainedWood = payout.wood
            gainedCards = payout.cards
            gainedTrophies = payout.trophies
            gainedCardName = payout.cardName
            gainedFirstWin = payout.firstWin
        }
        aimGuide.removeAllChildren()
        phase = .roundOver
        if won {
            SoundBoard.shared.playCheer()
        }
        showResult()
    }

    private func shellNode(for kind: HeroKind) -> SKNode {
        let root = SKNode()
        let ink = Poster.ink
        switch kind {
        case .breaker:
            let bomb = SKShapeNode(circleOfRadius: 8)
            bomb.fillColor = SKColor(red: 0.28, green: 0.16, blue: 0.12, alpha: 1)
            bomb.strokeColor = ink
            bomb.lineWidth = 2
            let fuse = SKShapeNode(rectOf: CGSize(width: 3, height: 8), cornerRadius: 1)
            fuse.fillColor = SKColor(red: 0.95, green: 0.45, blue: 0.15, alpha: 1)
            fuse.strokeColor = .clear
            fuse.position = CGPoint(x: 0, y: 9)
            root.addChild(bomb)
            root.addChild(fuse)
        case .ranger:
            let shaft = SKShapeNode(rectOf: CGSize(width: 22, height: 3), cornerRadius: 1)
            shaft.fillColor = SKColor(red: 0.55, green: 0.36, blue: 0.18, alpha: 1)
            shaft.strokeColor = ink
            shaft.lineWidth = 1.2
            let head = CGMutablePath()
            head.move(to: CGPoint(x: 12, y: 0))
            head.addLine(to: CGPoint(x: 6, y: 5))
            head.addLine(to: CGPoint(x: 6, y: -5))
            head.closeSubpath()
            let tip = SKShapeNode(path: head)
            tip.fillColor = SKColor(red: 0.95, green: 0.82, blue: 0.28, alpha: 1)
            tip.strokeColor = ink
            tip.lineWidth = 1.2
            root.addChild(shaft)
            root.addChild(tip)
        case .cannon:
            let ball = SKShapeNode(circleOfRadius: 11)
            ball.fillColor = SKColor(red: 0.32, green: 0.34, blue: 0.38, alpha: 1)
            ball.strokeColor = ink
            ball.lineWidth = 2.4
            let shine = SKShapeNode(circleOfRadius: 3)
            shine.fillColor = SKColor(white: 0.85, alpha: 1)
            shine.strokeColor = .clear
            shine.position = CGPoint(x: -3, y: 3)
            root.addChild(ball)
            root.addChild(shine)
        case .frost:
            let gem = CGMutablePath()
            gem.move(to: CGPoint(x: 0, y: 12))
            gem.addLine(to: CGPoint(x: 8, y: 0))
            gem.addLine(to: CGPoint(x: 0, y: -12))
            gem.addLine(to: CGPoint(x: -8, y: 0))
            gem.closeSubpath()
            let ice = SKShapeNode(path: gem)
            ice.fillColor = SKColor(red: 0.72, green: 0.93, blue: 1, alpha: 1)
            ice.strokeColor = SKColor(red: 0.2, green: 0.45, blue: 0.7, alpha: 1)
            ice.lineWidth = 2
            root.addChild(ice)
        case .alchemist:
            let vial = SKShapeNode(rectOf: CGSize(width: 10, height: 14), cornerRadius: 4)
            vial.fillColor = SKColor(red: 0.62, green: 0.2, blue: 0.82, alpha: 0.95)
            vial.strokeColor = ink
            vial.lineWidth = 1.6
            let neck = SKShapeNode(rectOf: CGSize(width: 4, height: 5))
            neck.fillColor = SKColor(red: 0.85, green: 0.75, blue: 0.95, alpha: 1)
            neck.strokeColor = ink
            neck.lineWidth = 1
            neck.position = CGPoint(x: 0, y: 9)
            root.addChild(vial)
            root.addChild(neck)
        case .thunder:
            for offset in [CGFloat(-7), 0, 7] {
                let orb = SKShapeNode(circleOfRadius: 4.5)
                orb.fillColor = SKColor(red: 1, green: 0.92, blue: 0.4, alpha: 1)
                orb.strokeColor = SKColor(red: 0.45, green: 0.28, blue: 0.05, alpha: 1)
                orb.lineWidth = 1.4
                orb.position = CGPoint(x: offset * 0.3, y: offset)
                root.addChild(orb)
            }
        case .mender:
            let leaf = CGMutablePath()
            leaf.move(to: CGPoint(x: 0, y: 12))
            leaf.addQuadCurve(to: CGPoint(x: 0, y: -10), control: CGPoint(x: 10, y: 2))
            leaf.addQuadCurve(to: CGPoint(x: 0, y: 12), control: CGPoint(x: -10, y: 2))
            let shape = SKShapeNode(path: leaf)
            shape.fillColor = SKColor(red: 0.4, green: 0.78, blue: 0.38, alpha: 1)
            shape.strokeColor = SKColor(red: 0.15, green: 0.4, blue: 0.18, alpha: 1)
            shape.lineWidth = 1.6
            root.addChild(shape)
        case .warden:
            let spear = SKShapeNode(rectOf: CGSize(width: 20, height: 3), cornerRadius: 1)
            spear.fillColor = SKColor(red: 0.95, green: 0.78, blue: 0.28, alpha: 1)
            spear.strokeColor = ink
            spear.lineWidth = 1.2
            let aura = SKShapeNode(circleOfRadius: 9)
            aura.fillColor = SKColor(red: 1, green: 0.86, blue: 0.35, alpha: 0.28)
            aura.strokeColor = SKColor(red: 0.85, green: 0.55, blue: 0.1, alpha: 1)
            aura.lineWidth = 1.6
            root.addChild(aura)
            root.addChild(spear)
        }
        return root
    }

    private func showResult() {
        shopOpen = false
        var lines = [
            lastWon ? "对方的城塌了" : "你的城散了",
            FortStory.line(trophies: progress.trophies),
            "金币 +\(gainedCoins)    木材 +\(gainedWood)",
            "经验 +\(gainedXP)    卡牌 +\(gainedCards) \(gainedCardName)\(gainedTrophies > 0 ? "    奖杯 +\(gainedTrophies)" : "")"
        ]
        if gainedFirstWin {
            lines.append("含每日首胜：金币 +200  木材 +70  卡牌 +5")
        }
        let panel = panelShell(width: 560, height: gainedFirstWin ? 320 : 286)
        var y: CGFloat = (gainedFirstWin ? 118 : 102)
        for (index, text) in lines.enumerated() {
            let label = SKLabelNode(fontNamed: index == 0 ? "PingFangSC-Semibold" : "PingFangSC-Regular")
            label.text = text
            label.fontSize = index == 0 ? 26 : (index < 2 ? 14 : 16)
            label.fontColor = index == 0 ? .white : (index >= 2 ? SKColor(red: 1, green: 0.86, blue: 0.42, alpha: 1) : SKColor(white: 0.86, alpha: 1))
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: y)
            panel.addChild(label)
            y -= index == 0 ? 40 : 28
        }
        panel.addChild(button(title: "回营地", name: "camp", y: gainedFirstWin ? -78 : -64, width: 200))
        panel.addChild(button(title: "再战", name: "rematch", y: gainedFirstWin ? -130 : -116, width: 200))
        addChild(panel)
        resultPanel = panel
        statusText = ""
        hintLabel.isHidden = true
    }

    private func showShop() {
        board = "shop"
        shopOpen = true
        clearGhosts()
        placing = false
        let keepDock = size.height - 68 - 78 >= 250
        campDock?.isHidden = !keepDock
        let band = boardBand(keepDock: keepDock)
        let width = band.width
        let height = band.height
        let panel = panelShell(width: width, height: height)
        seatPanel(panel, height: height, bottom: band.bottom)
        let top = height / 2 - 22
        let backWidth: CGFloat = 88
        panel.addChild(shopTitle("商店", x: -width / 2 + 22, y: top, size: 22))
        panel.addChild(shopTitle("\(progress.coins) 金   \(progress.wood) 木   锻造 \(progress.stars)", x: width / 2 - backWidth - 36, y: top, size: 13))
        panel.addChild(cornerBack(width: width, top: top))
        let tabs = ["英雄", "城砖", "锻造"]
        let tabGap = min(150, (width - 80) / 3)
        for (index, title) in tabs.enumerated() {
            let tab = shopTabNode(title, name: "tab-\(index)", selected: shopTab == index, width: max(96, tabGap - 12))
            tab.position = CGPoint(x: CGFloat(index - 1) * tabGap, y: top - 34)
            panel.addChild(tab)
        }
        let contentTop = top - 58
        let floor = -height / 2 + 14
        switch shopTab {
        case 1: addFortPage(to: panel, width: width, top: contentTop, floor: floor)
        case 2: addForgePage(to: panel, width: width, top: contentTop, floor: floor)
        default:
            showHeroBoard()
            return
        }
        addChild(panel)
        resultPanel = panel
        hintLabel.isHidden = true
    }

    private func heroShell(width: CGFloat, height: CGFloat) -> SKNode {
        resultPanel?.removeFromParent()
        let panel = SKNode()
        panel.zPosition = 20
        let right = UiChrome.frame(size: CGSize(width: width, height: height), fill: UiChrome.navy, stroke: Poster.playerGold, radius: 16, width: 3)
        panel.addChild(right)
        let leftWidth = width * 0.46
        let left = UiChrome.frame(
            size: CGSize(width: leftWidth, height: height - 8),
            fill: UiChrome.navyDeep,
            stroke: SKColor(white: 1, alpha: 0.08),
            radius: 14,
            width: 1
        )
        left.position = CGPoint(x: -width / 2 + leftWidth / 2 + 4, y: 0)
        panel.addChild(left)
        return panel
    }

    private func addHeroPage(to panel: SKNode, width: CGFloat, height: CGFloat) {
        let kind = heroFocus
        let owned = progress.owned.contains(kind)
        let rank = progress.rank(of: kind)
        let cost = progress.upgradeCost(kind)
        let have = progress.cards[kind] ?? 0
        let sheet = kind.combatSheet(rank: max(1, rank))
        let gain = kind.nextGain(rank: rank)
        let canUpgrade = owned && rank < 10 && have >= cost.cards && progress.coins >= cost.coins
        let top = height / 2
        let leftWidth = width * 0.46
        let leftX = -width / 2 + 16

        if let texture = ArtKit.texture("button-back") {
            let back = SKSpriteNode(texture: texture)
            let aspect = texture.size().width / max(texture.size().height, 1)
            back.size = CGSize(width: 36 * aspect, height: 36)
            back.position = CGPoint(x: leftX + 10, y: top - 24)
            back.name = "back"
            panel.addChild(back)
        } else {
            let back = SKShapeNode(circleOfRadius: 16)
            back.fillColor = SKColor(white: 0.12, alpha: 0.9)
            back.strokeColor = .white
            back.lineWidth = 2
            back.position = CGPoint(x: leftX + 8, y: top - 24)
            back.name = "back"
            let arrow = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            arrow.text = "←"
            arrow.fontSize = 18
            arrow.fontColor = .white
            arrow.verticalAlignmentMode = .center
            arrow.position = back.position
            arrow.name = "back"
            panel.addChild(back)
            panel.addChild(arrow)
        }
        panel.addChild(currencyPill(text: "\(progress.coins)", tint: Poster.playerGold, x: leftX + 78, y: top - 24, icon: "icon-coin"))
        panel.addChild(currencyPill(text: "\(progress.wood)", tint: SKColor(red: 0.45, green: 0.78, blue: 0.32, alpha: 1), x: leftX + 168, y: top - 24))

        let grade = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        grade.text = kind.gradeTitle
        grade.fontSize = 13
        grade.fontColor = UiChrome.rarityColor(kind.gradeTitle)
        grade.horizontalAlignmentMode = .left
        grade.verticalAlignmentMode = .center
        grade.position = CGPoint(x: leftX, y: top - 54)
        let name = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        name.text = kind.name
        name.fontSize = 26
        name.fontColor = .white
        name.horizontalAlignmentMode = .left
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: leftX + 46, y: top - 54)
        let level = SKLabelNode(fontNamed: "PingFangSC-Medium")
        level.text = owned ? "Lv \(rank)" : "尚未招募"
        level.fontSize = 14
        level.fontColor = SKColor(white: 0.82, alpha: 1)
        level.horizontalAlignmentMode = .left
        level.verticalAlignmentMode = .center
        level.position = CGPoint(x: leftX, y: top - 78)
        panel.addChild(grade)
        panel.addChild(name)
        panel.addChild(level)

        let portrait = SKNode()
        portrait.position = CGPoint(x: leftX + 58, y: top - 168)
        portrait.addChild(UiChrome.portraitWell(radius: 40, stroke: UiChrome.rarityColor(kind.gradeTitle)))
        if let texture = ArtKit.hero(kind) {
            let sprite = SKSpriteNode(texture: texture)
            let aspect = texture.size().width / max(texture.size().height, 1)
            let spriteH: CGFloat = 68
            sprite.size = CGSize(width: min(64, spriteH * aspect), height: spriteH)
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            portrait.addChild(sprite)
        }
        panel.addChild(portrait)

        let statX = leftX + leftWidth * 0.62
        let statW = min(168, leftWidth * 0.48)
        let statTop = top - 108
        let rows: [(String, String, String, String)] = [
            ("生命", "\(sheet.health)", "", "icon-heart"),
            ("战力", "\(sheet.power)", gain.power > 0 && owned ? "+\(gain.power)" : "", "icon-shield"),
            ("对人", "\(sheet.person)", gain.person > 0 && owned ? "+\(gain.person)" : "", "icon-attack"),
            ("对墙", "\(sheet.wall)", gain.wall > 0 && owned ? "+\(gain.wall)" : "", "icon-shield"),
            ("弹数", "\(sheet.shots)", "", "icon-attack")
        ]
        for (index, row) in rows.enumerated() {
            panel.addChild(statLine(title: row.0, value: row.1, bonus: row.2, icon: row.3, x: statX, y: statTop - CGFloat(index) * 24, width: statW))
        }

        let meterY = -height / 2 + 92
        let need = max(1, cost.cards)
        panel.addChild(cardMeter(
            have: have,
            need: rank >= 10 ? have : need,
            x: leftX + leftWidth * 0.42,
            y: meterY,
            width: leftWidth - 36,
            ready: canUpgrade,
            caption: rank >= 10 ? "已满级" : nil
        ))

        let buttonY = -height / 2 + 58
        if owned {
            let title = rank >= 10 ? "满级" : (canUpgrade ? "升级" : "升级  \(cost.coins) 金")
            let upgrade = chunkyButton(
                title: title,
                name: rank >= 10 ? "locked" : "up-\(kind.rawValue)",
                width: 148,
                fill: canUpgrade ? SKColor(red: 0.36, green: 0.82, blue: 0.28, alpha: 1) : SKColor(white: 0.35, alpha: 1),
                ink: canUpgrade ? SKColor(red: 0.08, green: 0.28, blue: 0.08, alpha: 1) : .white
            )
            upgrade.position = CGPoint(x: leftX + 86, y: buttonY)
            panel.addChild(upgrade)
            let fighting = progress.layout.contains { $0.hero == kind }
            let stand = chunkyButton(
                title: fighting ? "休息" : "参战",
                name: "act-\(kind.rawValue)",
                width: 72,
                fill: fighting
                    ? SKColor(red: 0.45, green: 0.28, blue: 0.18, alpha: 1)
                    : SKColor(red: 0.22, green: 0.55, blue: 0.95, alpha: 1),
                ink: .white
            )
            stand.position = CGPoint(x: leftX + 206, y: buttonY)
            panel.addChild(stand)
        } else {
            let recruit = chunkyButton(
                title: "招募  \(kind.recruitCost) 金",
                name: "act-\(kind.rawValue)",
                width: 220,
                fill: SKColor(red: 0.36, green: 0.82, blue: 0.28, alpha: 1),
                ink: SKColor(red: 0.08, green: 0.28, blue: 0.08, alpha: 1)
            )
            recruit.position = CGPoint(x: leftX + 120, y: buttonY)
            panel.addChild(recruit)
        }

        let blurb = SKShapeNode(rectOf: CGSize(width: leftWidth - 28, height: 40), cornerRadius: 10)
        blurb.fillColor = SKColor(red: 0.16, green: 0.58, blue: 0.95, alpha: 1)
        blurb.strokeColor = SKColor(red: 0.05, green: 0.28, blue: 0.62, alpha: 1)
        blurb.lineWidth = 2
        blurb.position = CGPoint(x: leftX + (leftWidth - 28) / 2, y: -height / 2 + 22)
        let blurbText = SKLabelNode(fontNamed: "PingFangSC-Medium")
        blurbText.text = "\(kind.skillName)：\(kind.skillDetail)"
        blurbText.fontSize = 12
        blurbText.fontColor = .white
        blurbText.verticalAlignmentMode = .center
        blurbText.position = blurb.position
        panel.addChild(blurb)
        panel.addChild(blurbText)

        let heading = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        heading.text = "已装备"
        heading.fontSize = 20
        heading.fontColor = .white
        heading.horizontalAlignmentMode = .left
        heading.verticalAlignmentMode = .center
        heading.position = CGPoint(x: width * 0.04, y: top - 24)
        let crew = SKLabelNode(fontNamed: "PingFangSC-Medium")
        crew.text = "车上 \(progress.fielded.count)/\(progress.seats)"
        crew.fontSize = 13
        crew.fontColor = SKColor(white: 0.8, alpha: 1)
        crew.horizontalAlignmentMode = .right
        crew.verticalAlignmentMode = .center
        crew.position = CGPoint(x: width / 2 - 18, y: top - 24)
        panel.addChild(heading)
        panel.addChild(crew)

        let gridLeft = width * 0.05
        let gridRight = width / 2 - 14
        let gridWidth = gridRight - gridLeft
        let cardW = (gridWidth - 18) / 4
        let cardH = min(cardW * 1.22, (height - 70) / 2 - 6)
        let gridTop = top - 52
        for (index, hero) in HeroKind.allCases.enumerated() {
            let column = index % 4
            let row = index / 4
            let card = rosterCard(hero, size: CGSize(width: cardW, height: cardH), selected: hero == kind)
            card.position = CGPoint(
                x: gridLeft + cardW / 2 + CGFloat(column) * (cardW + 6),
                y: gridTop - cardH / 2 - CGFloat(row) * (cardH + 8)
            )
            panel.addChild(card)
        }
    }

    private func currencyPill(text: String, tint: SKColor, x: CGFloat, y: CGFloat, icon: String? = nil) -> SKNode {
        let root = SKNode()
        root.position = CGPoint(x: x, y: y)
        let plate = SKShapeNode(rectOf: CGSize(width: 78, height: 24), cornerRadius: 12)
        plate.fillColor = SKColor(white: 0.08, alpha: 0.85)
        plate.strokeColor = .clear
        if let icon, let texture = ArtKit.texture(icon) {
            let mark = SKSpriteNode(texture: texture)
            mark.size = CGSize(width: 16, height: 16)
            mark.position = CGPoint(x: -28, y: 0)
            root.addChild(mark)
        } else {
            let gem = SKShapeNode(circleOfRadius: 7)
            gem.fillColor = tint
            gem.strokeColor = .white
            gem.lineWidth = 1
            gem.position = CGPoint(x: -28, y: 0)
            root.addChild(gem)
        }
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = text
        label.fontSize = 13
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .left
        label.position = CGPoint(x: -16, y: 0)
        root.addChild(plate)
        root.addChild(label)
        return root
    }

    private func statLine(title: String, value: String, bonus: String, icon: String? = nil, x: CGFloat, y: CGFloat, width: CGFloat) -> SKNode {
        let root = SKNode()
        root.position = CGPoint(x: x, y: y)
        let plate = SKShapeNode(rectOf: CGSize(width: width, height: 20), cornerRadius: 6)
        plate.fillColor = SKColor(red: 0.07, green: 0.08, blue: 0.2, alpha: 0.95)
        plate.strokeColor = .clear
        var titleX = -width / 2 + 8
        if let icon, let texture = ArtKit.texture(icon) {
            let mark = SKSpriteNode(texture: texture)
            mark.size = CGSize(width: 14, height: 14)
            mark.position = CGPoint(x: -width / 2 + 12, y: 0)
            root.addChild(mark)
            titleX = -width / 2 + 24
        }
        let titleLabel = SKLabelNode(fontNamed: "PingFangSC-Medium")
        titleLabel.text = title
        titleLabel.fontSize = 11
        titleLabel.fontColor = SKColor(white: 0.78, alpha: 1)
        titleLabel.horizontalAlignmentMode = .left
        titleLabel.verticalAlignmentMode = .center
        titleLabel.position = CGPoint(x: titleX, y: 0)
        let valueLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        valueLabel.text = value
        valueLabel.fontSize = 13
        valueLabel.fontColor = .white
        valueLabel.horizontalAlignmentMode = .left
        valueLabel.verticalAlignmentMode = .center
        valueLabel.position = CGPoint(x: -width / 2 + 42, y: 0)
        root.addChild(plate)
        root.addChild(titleLabel)
        root.addChild(valueLabel)
        if !bonus.isEmpty {
            let bonusLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            bonusLabel.text = bonus
            bonusLabel.fontSize = 12
            bonusLabel.fontColor = SKColor(red: 0.45, green: 0.95, blue: 0.38, alpha: 1)
            bonusLabel.horizontalAlignmentMode = .right
            bonusLabel.verticalAlignmentMode = .center
            bonusLabel.position = CGPoint(x: width / 2 - 8, y: 0)
            root.addChild(bonusLabel)
        }
        return root
    }

    private func cardMeter(have: Int, need: Int, x: CGFloat, y: CGFloat, width: CGFloat, ready: Bool, caption: String? = nil) -> SKNode {
        let root = SKNode()
        root.position = CGPoint(x: x, y: y)
        let back = SKShapeNode(rectOf: CGSize(width: width, height: 18), cornerRadius: 5)
        back.fillColor = SKColor(white: 0.1, alpha: 1)
        back.strokeColor = .clear
        let ratio = need > 0 ? min(1, CGFloat(have) / CGFloat(max(need, 1))) : 1
        let fillWidth = max(6, (width - 4) * ratio)
        let fill = SKShapeNode(rectOf: CGSize(width: fillWidth, height: 14), cornerRadius: 4)
        fill.fillColor = ready
            ? SKColor(red: 0.38, green: 0.84, blue: 0.28, alpha: 1)
            : SKColor(red: 0.25, green: 0.48, blue: 0.86, alpha: 1)
        fill.strokeColor = .clear
        fill.position = CGPoint(x: -width / 2 + 2 + fillWidth / 2, y: 0)
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = caption ?? "\(have)/\(need)"
        label.fontSize = 11
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        if ready {
            let arrow = SKShapeNode(circleOfRadius: 8)
            arrow.fillColor = SKColor(red: 0.38, green: 0.84, blue: 0.28, alpha: 1)
            arrow.strokeColor = .white
            arrow.lineWidth = 1
            arrow.position = CGPoint(x: -width / 2 - 2, y: 0)
            let mark = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            mark.text = "↑"
            mark.fontSize = 11
            mark.fontColor = .white
            mark.verticalAlignmentMode = .center
            mark.position = arrow.position
            root.addChild(arrow)
            root.addChild(mark)
        }
        root.addChild(back)
        root.addChild(fill)
        root.addChild(label)
        return root
    }

    private func chunkyButton(title: String, name: String, width: CGFloat, fill: SKColor, ink: SKColor) -> SKNode {
        UiChrome.button(title: title, name: name, width: width, height: 40, fill: fill, ink: ink)
    }

    private func rosterCard(_ kind: HeroKind, size: CGSize, selected: Bool) -> SKNode {
        let root = SKNode()
        let owned = progress.owned.contains(kind)
        let rank = progress.rank(of: kind)
        let have = progress.cards[kind] ?? 0
        let need = max(1, progress.upgradeCost(kind).cards)
        let ready = owned && rank < 10 && have >= need && progress.coins >= progress.upgradeCost(kind).coins
        let painted = ArtKit.card(kind)
        let face = SKShapeNode(rectOf: size, cornerRadius: 10)
        face.fillColor = owned ? kind.accent : SKColor(white: 0.22, alpha: 1)
        face.strokeColor = selected ? .white : UiChrome.rarityColor(kind.gradeTitle)
        face.lineWidth = selected ? 3.5 : 2.6
        face.fillColor = painted == nil ? face.fillColor : .clear
        root.addChild(face)
        if let texture = painted ?? ArtKit.hero(kind) {
            let sprite = SKSpriteNode(texture: texture)
            if painted != nil {
                sprite.size = size
            } else {
                let aspect = texture.size().width / max(texture.size().height, 1)
                let spriteH = size.height * 0.62
                sprite.size = CGSize(width: min(size.width - 12, spriteH * aspect), height: spriteH)
                sprite.position = CGPoint(x: 0, y: 6)
            }
            sprite.alpha = owned ? 1 : 0.45
            root.addChild(sprite)
        }
        let badge = SKShapeNode(rectOf: CGSize(width: 34, height: 14), cornerRadius: 4)
        badge.fillColor = SKColor(white: 0.06, alpha: 0.88)
        badge.strokeColor = .clear
        badge.position = CGPoint(x: size.width / 2 - 22, y: size.height / 2 - 12)
        let level = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        level.text = owned ? "Lv\(rank)" : "未有"
        level.fontSize = 9
        level.fontColor = .white
        level.verticalAlignmentMode = .center
        level.position = badge.position
        root.addChild(badge)
        root.addChild(level)
        let barW = size.width - 12
        let ratio = !owned ? 0 : (rank >= 10 ? 1 : min(1, CGFloat(have) / CGFloat(need)))
        let bar = SKShapeNode(rectOf: CGSize(width: barW, height: 12), cornerRadius: 3)
        bar.fillColor = SKColor(white: 0.08, alpha: 0.8)
        bar.strokeColor = .clear
        bar.position = CGPoint(x: 0, y: -size.height / 2 + 12)
        let fillW = max(4, (barW - 2) * ratio)
        let fill = SKShapeNode(rectOf: CGSize(width: fillW, height: 8), cornerRadius: 2)
        fill.fillColor = ready
            ? SKColor(red: 0.42, green: 0.88, blue: 0.3, alpha: 1)
            : SKColor(red: 0.2, green: 0.45, blue: 0.9, alpha: 1)
        fill.strokeColor = .clear
        fill.position = CGPoint(x: -barW / 2 + 1 + fillW / 2, y: bar.position.y)
        let count = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        count.text = !owned ? "招募" : (rank >= 10 ? "满级" : "\(have)/\(need)")
        count.fontSize = 8
        count.fontColor = .white
        count.verticalAlignmentMode = .center
        count.position = bar.position
        root.addChild(bar)
        root.addChild(fill)
        root.addChild(count)
        if ready {
            let arrow = SKShapeNode(circleOfRadius: 8)
            arrow.fillColor = SKColor(red: 0.38, green: 0.84, blue: 0.28, alpha: 1)
            arrow.strokeColor = .white
            arrow.lineWidth = 1
            arrow.position = CGPoint(x: -size.width / 2 + 12, y: -size.height / 2 + 12)
            let mark = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            mark.text = "↑"
            mark.fontSize = 10
            mark.fontColor = .white
            mark.verticalAlignmentMode = .center
            mark.position = arrow.position
            root.addChild(arrow)
            root.addChild(mark)
        }
        if progress.fielded.contains(kind) {
            let tag = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            tag.text = "车上"
            tag.fontSize = 9
            tag.fontColor = SKColor(red: 0.15, green: 0.35, blue: 0.08, alpha: 1)
            tag.verticalAlignmentMode = .center
            tag.position = CGPoint(x: -size.width / 2 + 20, y: size.height / 2 - 12)
            let plate = SKShapeNode(rectOf: CGSize(width: 28, height: 12), cornerRadius: 3)
            plate.fillColor = SKColor(red: 0.55, green: 0.95, blue: 0.4, alpha: 1)
            plate.strokeColor = .clear
            plate.position = tag.position
            root.addChild(plate)
            root.addChild(tag)
        }
        let hit = SKSpriteNode(color: .clear, size: size)
        hit.name = "pick-\(kind.rawValue)"
        hit.zPosition = 2
        root.addChild(hit)
        return root
    }

    private func addFortPage(to panel: SKNode, width: CGFloat, top: CGFloat, floor: CGFloat) {
        let span = max(120, top - floor)
        let gap: CGFloat = span < 190 ? 6 : 10
        let buttonH: CGFloat = 40
        let noteH: CGFloat = 18
        let cardH = min(78, max(48, span - noteH - buttonH * 2 - gap * 3))
        let noteY = top - noteH / 2
        let cardY = noteY - noteH / 2 - gap - cardH / 2
        let placeY = cardY - cardH / 2 - gap - buttonH / 2
        let sideY = min(placeY - buttonH / 2 - gap - buttonH / 2, floor + buttonH / 2)
        panel.addChild(shopTitle("先选材料，再点砌上去，然后点车上的空位。", x: 0, y: noteY, size: 13))
        let step = min(220, (width - 28) / 3)
        let fit = min(1, cardH / 78, (step - 10) / 190)
        for (index, material) in FortMaterial.allCases.enumerated() {
            let card = materialCard(material, selected: progress.buildMaterial == material)
            card.setScale(fit)
            card.position = CGPoint(x: CGFloat(index - 1) * step, y: cardY)
            panel.addChild(card)
        }
        let material = progress.buildMaterial
        let placeTitle = progress.vacancies().isEmpty
            ? "车上已经砌满"
            : "砌上去 · \(material.woodCost) 木 \(material.coinCost) 金"
        panel.addChild(button(title: placeTitle, name: progress.canAffordPlace() ? "place" : "locked", y: placeY, width: min(420, width - 48)))
        let sideWidth = min(240, (width - 56) / 2)
        let reinforceTitle = progress.reinforceOpen
            ? "加固 · \(progress.reinforceCost()) 金"
            : "已经最厚"
        let left = button(title: reinforceTitle, name: progress.reinforceOpen ? "reinforce" : "locked", y: 0, width: sideWidth)
        left.position = CGPoint(x: -sideWidth / 2 - 10, y: sideY)
        panel.addChild(left)
        let spireTitle = progress.hasSpire ? "金顶已装上" : "金顶 · \(progress.spireCost) 金"
        let right = button(title: spireTitle, name: progress.spireOpen ? "spire" : "locked", y: 0, width: sideWidth)
        right.position = CGPoint(x: sideWidth / 2 + 10, y: sideY)
        panel.addChild(right)
    }

    private func addForgePage(to panel: SKNode, width: CGFloat, top: CGFloat, floor: CGFloat) {
        let until = 5 - (progress.stars % 5)
        panel.addChild(shopTitle("每完成 5 次建造或升级，多送 20 金。还差 \(until) 次。", x: 0, y: top - 16, size: 13))
        let roster = progress.owned
        let columns = width < 640 ? 1 : 2
        let rows = max(1, Int((Double(roster.count) / Double(columns)).rounded(.up)))
        let rowPitch = min(52, max(40, (top - 36 - floor) / CGFloat(rows)))
        let rowWidth = columns == 1 ? width - 36 : width * 0.44
        for (index, kind) in roster.enumerated() {
            let column = index % columns
            let row = index / columns
            let x = columns == 1 ? 0 : (column == 0 ? -width * 0.24 : width * 0.24)
            let y = top - 40 - CGFloat(row) * rowPitch
            guard y - 22 > floor else { continue }
            panel.addChild(forgeRow(kind, x: x, y: y, width: rowWidth))
        }
    }

    private func shopTitle(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat = 18) -> SKNode {
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = text
        label.fontSize = size
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = x < 0 ? .left : (x > 0 ? .right : .center)
        if x == 0 { label.horizontalAlignmentMode = .center }
        label.position = CGPoint(x: x, y: y)
        return label
    }

    private func shopTabNode(_ title: String, name: String, selected: Bool, width: CGFloat = 132) -> SKNode {
        let root = SKNode()
        root.name = name
        let shape = SKShapeNode(rectOf: CGSize(width: width, height: 32), cornerRadius: 10)
        shape.fillColor = selected ? Poster.playerGold : SKColor(red: 0.28, green: 0.16, blue: 0.10, alpha: 1)
        shape.strokeColor = Poster.ink
        shape.lineWidth = Poster.line
        shape.name = name
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = title
        label.fontSize = 16
        label.fontColor = selected ? Poster.ink : .white
        label.verticalAlignmentMode = .center
        label.name = name
        root.addChild(shape)
        root.addChild(label)
        return root
    }

    private func heroCard(_ kind: HeroKind, width: CGFloat, height: CGFloat, x: CGFloat, y: CGFloat) -> SKNode {
        let root = SKNode()
        root.position = CGPoint(x: x, y: y)
        let owned = progress.owned.contains(kind)
        let aboard = progress.fielded.contains(kind)
        let shape = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 12)
        shape.fillColor = Poster.darkened(kind.accent, by: owned ? 0.78 : 0.45)
        shape.strokeColor = aboard ? Poster.playerGold : Poster.ink
        shape.lineWidth = aboard ? 4 : Poster.line
        root.addChild(shape)
        let name = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        name.text = kind.name
        name.fontSize = 16
        name.fontColor = .white
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: 0, y: 28)
        let skill = SKLabelNode(fontNamed: "PingFangSC-Medium")
        skill.text = kind.skillName
        skill.fontSize = 12
        skill.fontColor = Poster.paper
        skill.verticalAlignmentMode = .center
        skill.position = CGPoint(x: 0, y: 10)
        let detail = SKLabelNode(fontNamed: "PingFangSC-Regular")
        detail.text = kind.skillDetail
        detail.fontSize = 11
        detail.fontColor = SKColor(white: 0.92, alpha: 1)
        detail.verticalAlignmentMode = .center
        detail.position = CGPoint(x: 0, y: -8)
        let actionName = "act-\(kind.rawValue)"
        let actionText: String
        if !owned {
            actionText = "招募 \(kind.recruitCost) 金"
        } else if phase == .camp {
            actionText = "站砖"
        } else if aboard {
            actionText = "下车"
        } else {
            actionText = "上车"
        }
        if phase == .camp, owned {
            let stand = SKShapeNode(rectOf: CGSize(width: width / 2 - 16, height: 26), cornerRadius: 8)
            stand.fillColor = Poster.playerGold
            stand.strokeColor = Poster.ink
            stand.lineWidth = 1.6
            stand.position = CGPoint(x: -width / 4 + 4, y: -30)
            stand.name = actionName
            let standLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            standLabel.text = actionText
            standLabel.fontSize = 13
            standLabel.fontColor = Poster.ink
            standLabel.verticalAlignmentMode = .center
            standLabel.position = stand.position
            standLabel.name = actionName
            let upgradeName = "up-\(kind.rawValue)"
            let upgrade = SKShapeNode(rectOf: CGSize(width: width / 2 - 16, height: 26), cornerRadius: 8)
            upgrade.fillColor = Poster.paper
            upgrade.strokeColor = Poster.ink
            upgrade.lineWidth = 1.6
            upgrade.position = CGPoint(x: width / 4 - 4, y: -30)
            upgrade.name = upgradeName
            let upgradeLabel = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            upgradeLabel.text = "升级"
            upgradeLabel.fontSize = 13
            upgradeLabel.fontColor = Poster.ink
            upgradeLabel.verticalAlignmentMode = .center
            upgradeLabel.position = upgrade.position
            upgradeLabel.name = upgradeName
            root.addChild(name)
            root.addChild(skill)
            root.addChild(detail)
            root.addChild(stand)
            root.addChild(standLabel)
            root.addChild(upgrade)
            root.addChild(upgradeLabel)
            return root
        }
        let pill = SKShapeNode(rectOf: CGSize(width: width - 24, height: 26), cornerRadius: 8)
        pill.fillColor = aboard ? Poster.playerGold : Poster.paper
        pill.strokeColor = Poster.ink
        pill.lineWidth = 1.6
        pill.position = CGPoint(x: 0, y: -30)
        pill.name = actionName
        let action = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        action.text = actionText
        action.fontSize = 13
        action.fontColor = Poster.ink
        action.verticalAlignmentMode = .center
        action.position = pill.position
        action.name = actionName
        root.addChild(name)
        root.addChild(skill)
        root.addChild(detail)
        root.addChild(pill)
        root.addChild(action)
        return root
    }

    private func materialCard(_ material: FortMaterial, selected: Bool) -> SKNode {
        let root = SKNode()
        let name = "mat-\(material.rawValue)"
        let shape = SKShapeNode(rectOf: CGSize(width: 190, height: 78), cornerRadius: 12)
        shape.fillColor = material.fill
        shape.strokeColor = selected ? Poster.playerGold : Poster.ink
        shape.lineWidth = selected ? 5 : Poster.line
        shape.name = name
        let title = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        title.text = "\(material.title)  \(material.combatHP) 血"
        title.fontSize = 16
        title.fontColor = .white
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: 0, y: 16)
        title.name = name
        let detail = SKLabelNode(fontNamed: "PingFangSC-Medium")
        detail.text = material.blurb
        detail.fontSize = 12
        detail.fontColor = Poster.paper
        detail.verticalAlignmentMode = .center
        detail.position = CGPoint(x: 0, y: -8)
        detail.name = name
        let cost = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        cost.text = "\(material.woodCost) 木 · \(material.coinCost) 金"
        cost.fontSize = 12
        cost.fontColor = .white
        cost.verticalAlignmentMode = .center
        cost.position = CGPoint(x: 0, y: -26)
        cost.name = name
        root.addChild(shape)
        root.addChild(title)
        root.addChild(detail)
        root.addChild(cost)
        return root
    }

    private func forgeRow(_ kind: HeroKind, x: CGFloat, y: CGFloat, width: CGFloat) -> SKNode {
        let root = SKNode()
        root.position = CGPoint(x: x, y: y)
        let rank = progress.rank(of: kind)
        let cost = progress.upgradeCost(kind)
        let shape = SKShapeNode(rectOf: CGSize(width: width, height: 44), cornerRadius: 10)
        shape.fillColor = Poster.darkened(kind.accent, by: 0.7)
        shape.strokeColor = Poster.ink
        shape.lineWidth = Poster.line
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = "\(kind.name)  \(rank) 级 · 卡 \(progress.cards[kind] ?? 0)"
        label.fontSize = 13
        label.fontColor = .white
        label.horizontalAlignmentMode = .left
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: -width / 2 + 12, y: 0)
        let actionName = rank >= 10 ? "locked" : "up-\(kind.rawValue)"
        let pill = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        pill.text = rank >= 10 ? "满级" : "升级 \(cost.cards) 卡 \(cost.coins) 金"
        pill.fontSize = 12
        pill.fontColor = Poster.ink
        pill.verticalAlignmentMode = .center
        pill.position = CGPoint(x: width / 2 - 78, y: 0)
        pill.name = actionName
        let chip = SKShapeNode(rectOf: CGSize(width: 132, height: 26), cornerRadius: 8)
        chip.fillColor = Poster.paper
        chip.strokeColor = Poster.ink
        chip.lineWidth = 1.4
        chip.position = pill.position
        chip.name = actionName
        root.addChild(shape)
        root.addChild(label)
        root.addChild(chip)
        root.addChild(pill)
        return root
    }

    private func seatPanel(_ panel: SKNode, height: CGFloat, bottom: CGFloat = 12) {
        let topInset: CGFloat = 68
        let fitted = min(height, max(160, size.height - topInset - bottom))
        panel.position = CGPoint(x: size.width / 2, y: bottom + fitted / 2)
    }

    private func cornerBack(width: CGFloat, top: CGFloat) -> SKNode {
        let back = button(title: "返回", name: "back", y: 0, width: 96)
        back.position = CGPoint(x: width / 2 - 64, y: top)
        return back
    }

    private func panelShell(width: CGFloat = 520, height: CGFloat) -> SKNode {
        resultPanel?.removeFromParent()
        let panel = SKNode()
        panel.zPosition = 20
        panel.position = CGPoint(x: size.width / 2, y: size.height * 0.52)
        panel.addChild(Poster.plaque(size: CGSize(width: width, height: height)))
        return panel
    }

    private func button(title: String, name: String, y: CGFloat, width: CGFloat = 420) -> SKNode {
        let gold = name == "rematch" || name == "place" || name == "launch"
        let root = UiChrome.button(
            title: title,
            name: name,
            width: width,
            height: 44,
            fill: gold ? Poster.playerGold : Poster.enemyBlue,
            ink: gold ? Poster.ink : .white
        )
        root.position = CGPoint(x: 0, y: y)
        return root
    }

    private func handleResultTap(_ point: CGPoint) {
        let names = nodes(at: point).compactMap(\.name)
        if names.contains("locked") {
            SoundBoard.shared.playDeny()
            statusText = "还不能买，或缺材料，或已经满了"
            hintLabel.isHidden = false
            hintLabel.text = statusText
            return
        }
        if names.contains("rematch") {
            SoundBoard.shared.playTap()
            shopOpen = false
            startBattle()
            return
        }
        if names.contains("camp") {
            SoundBoard.shared.playTap()
            enterCamp()
            return
        }
        if names.contains("shop") {
            SoundBoard.shared.playTap()
            showHeroBoard()
            return
        }
        if names.contains("back") {
            SoundBoard.shared.playTap()
            if browsing {
                closeBoard()
            } else {
                showResult()
            }
            return
        }
        if board == "castle", let cell = names.first(where: { $0.hasPrefix("cell-") }) {
            let parts = cell.split(separator: "-")
            guard parts.count == 3, let column = Int(parts[1]), let row = Int(parts[2]) else { return }
            pickedColumn = column
            pickedRow = row
            if progress.upgradeBlock(column: column, row: row) {
                SoundBoard.shared.playTap()
                rebuildPlayer()
                player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
                showCastleBoard()
            } else {
                SoundBoard.shared.playDeny()
                hintLabel.isHidden = false
                hintLabel.text = progress.upgradeQuote(column: column, row: row) ?? "木头或金币不够，或这块砖已经到顶"
                showCastleBoard()
            }
            return
        }
        if let castleTabName = names.first(where: { $0.hasPrefix("castle-tab-") }) {
            castleTab = Int(castleTabName.dropFirst("castle-tab-".count)) ?? 0
            SoundBoard.shared.playTap()
            showCastleBoard()
            return
        }
        if names.contains("pick-block") {
            SoundBoard.shared.playTap()
            awaitingUpgrade = true
            pendingHero = nil
            closeBoard()
            hintLabel.isHidden = false
            hintLabel.text = "点城堡上要升级的那块砖"
            return
        }
        if names.contains("raise-block") {
            guard let column = pickedColumn, let row = pickedRow else {
                SoundBoard.shared.playDeny()
                hintLabel.text = "先点选一块砖"
                return
            }
            if progress.upgradeBlock(column: column, row: row) {
                SoundBoard.shared.playTap()
                rebuildPlayer()
                player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
                showCastleBoard()
            } else {
                SoundBoard.shared.playDeny()
                hintLabel.text = "木头或金币不够，或这块砖已经到顶"
            }
            return
        }
        if let tab = names.first(where: { $0.hasPrefix("tab-") }) {
            shopTab = Int(tab.dropFirst(4)) ?? 0
            SoundBoard.shared.playTap()
            showShop()
            return
        }
        if let materialName = names.first(where: { $0.hasPrefix("mat-") }),
           let material = FortMaterial(rawValue: String(materialName.dropFirst(4))) {
            progress.buildMaterial = material
            progress.save()
            SoundBoard.shared.playTap()
            refreshOpenBoard()
            return
        }
        if names.contains("place") {
            beginPlacement()
            return
        }
        if names.contains("drive-range") {
            buyDrive(progress.buyDriveRange, cost: progress.driveRangeCost())
            return
        }
        if names.contains("drive-speed") {
            buyDrive(progress.buyDriveSpeed, cost: progress.driveSpeedCost())
            return
        }
        if names.contains("reinforce") {
            buy(progress.buyReinforce, cost: progress.reinforceCost())
            return
        }
        if names.contains("spire") {
            buy(progress.buySpire, cost: progress.spireCost)
            return
        }
        if let pick = names.first(where: { $0.hasPrefix("pick-") }),
           let kind = HeroKind(rawValue: String(pick.dropFirst(5))) {
            heroFocus = kind
            SoundBoard.shared.playTap()
            showHeroBoard()
            return
        }
        if let action = names.first(where: { $0.hasPrefix("act-") }),
           let kind = HeroKind(rawValue: String(action.dropFirst(4))) {
            heroFocus = kind
            if phase == .camp {
                if progress.owned.contains(kind) {
                    if progress.seatOrRest(kind) {
                        SoundBoard.shared.playTap()
                        rebuildPlayer()
                        player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
                        showHeroBoard()
                    } else {
                        SoundBoard.shared.playDeny()
                        hintLabel.isHidden = false
                        hintLabel.text = progress.layout.contains(where: { $0.hero == nil })
                            ? "至少留一个英雄上场"
                            : "没有空砖了，先点城堡上的空位加一块"
                    }
                } else {
                    buy({ progress.recruit(kind) }, cost: kind.recruitCost)
                }
                return
            }
            if progress.owned.contains(kind) {
                let aboard = progress.fielded.contains(kind)
                if progress.setAboard(kind, aboard: !aboard) {
                    SoundBoard.shared.playTap()
                    showShop()
                } else {
                    SoundBoard.shared.playDeny()
                    statusText = aboard ? "车上至少留一个人" : "座位满了，先让一个人下车，或再砌一块砖"
                    hintLabel.isHidden = false
                    hintLabel.text = statusText
                }
            } else {
                buy({ progress.recruit(kind) }, cost: kind.recruitCost)
            }
            return
        }
        if let upgrade = names.first(where: { $0.hasPrefix("up-") }),
           let kind = HeroKind(rawValue: String(upgrade.dropFirst(3))) {
            heroFocus = kind
            buy({ progress.upgrade(kind) }, cost: progress.upgradeCost(kind).coins)
        }
    }

    private func beginPlacement() {
        guard progress.canAffordPlace() else {
            SoundBoard.shared.playDeny()
            statusText = progress.vacancies().isEmpty ? "没有能砌的空位了" : "木头或金币不够"
            hintLabel.isHidden = false
            hintLabel.text = statusText
            return
        }
        SoundBoard.shared.playTap()
        shopOpen = false
        resultPanel?.removeFromParent()
        resultPanel = nil
        campDock?.isHidden = true
        placing = true
        hintLabel.isHidden = false
        hintLabel.text = "点金色格子，砌上\(progress.buildMaterial.title)。点右上角可以取消"
        for slot in progress.vacancies() {
            let ghost = SKShapeNode(rectOf: CGSize(width: 34, height: 24), cornerRadius: 4)
            ghost.fillColor = Poster.playerGold.withAlphaComponent(0.55)
            ghost.strokeColor = Poster.ink
            ghost.lineWidth = Poster.line
            ghost.position = convert(player.slotPoint(column: slot.0, row: slot.1), from: player)
            ghost.zPosition = 16
            ghost.name = "slot-\(slot.0)-\(slot.1)"
            ghost.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.35, duration: 0.4),
                .fadeAlpha(to: 1, duration: 0.4)
            ])))
            addChild(ghost)
            ghosts.append(ghost)
        }
        let cancel = button(title: "取消", name: "place-cancel", y: 0, width: 140)
        cancel.position = CGPoint(x: size.width - 120, y: size.height - 36)
        cancel.zPosition = 30
        addChild(cancel)
        ghosts.append(cancel)
    }

    private func handlePlaceTap(_ point: CGPoint) {
        let names = nodes(at: point).compactMap(\.name)
        if names.contains("place-cancel") {
            SoundBoard.shared.playTap()
            clearGhosts()
            placing = false
            refreshOpenBoard()
            return
        }
        guard let slot = names.first(where: { $0.hasPrefix("slot-") }) else { return }
        let parts = slot.split(separator: "-")
        guard parts.count == 3, let column = Int(parts[1]), let row = Int(parts[2]) else { return }
        if progress.place(column: column, row: row) {
            SoundBoard.shared.playTap()
            clearGhosts()
            placing = false
            rebuildPlayer()
            if phase == .camp {
                player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
            }
            updateHUD()
            refreshOpenBoard()
        } else {
            SoundBoard.shared.playDeny()
        }
    }

    private func refreshOpenBoard() {
        switch board {
        case "castle": showCastleBoard()
        default: showHeroBoard()
        }
    }

    private func clearGhosts() {
        for ghost in ghosts { ghost.removeFromParent() }
        ghosts.removeAll()
    }

    private func buy(_ action: () -> Bool, cost: Int) {
        if action() {
            SoundBoard.shared.playTap()
            statusText = ""
            if phase == .camp {
                refreshOpenBoard()
                if let panel = resultPanel {
                    UiChrome.celebrate(panel)
                }
            } else {
                showResult()
            }
            updateHUD()
        } else {
            SoundBoard.shared.playDeny()
            statusText = cost > progress.coins ? "金币不够" : "材料或卡牌不够"
            hintLabel.isHidden = false
            hintLabel.text = statusText
            resultPanel?.run(.sequence([
                .moveBy(x: -8, y: 0, duration: 0.04),
                .moveBy(x: 16, y: 0, duration: 0.06),
                .moveBy(x: -8, y: 0, duration: 0.04)
            ]))
        }
    }

    private func clampX(_ side: BattleSide, _ x: CGFloat) -> CGFloat {
        if side == .player {
            let maxX = enemy.parent == nil ? size.width * 0.36 : max(110, enemy.position.x - Tune.gap)
            return min(max(x, 110), maxX)
        }
        let minX = player.parent == nil ? size.width * 0.64 : min(size.width - 110, player.position.x + Tune.gap)
        return min(max(x, minX), size.width - 110)
    }

    private lazy var puffTexture: SKTexture = {
        let size = CGSize(width: 64, height: 64)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let center = CGPoint(x: 32, y: 32)
            for radius in stride(from: 30, through: 1, by: -1) {
                let fade = CGFloat(radius) / 30
                UIColor(white: 1, alpha: pow(1 - fade, 1.4)).setFill()
                ctx.cgContext.fillEllipse(in: CGRect(x: center.x - CGFloat(radius), y: center.y - CGFloat(radius), width: CGFloat(radius) * 2, height: CGFloat(radius) * 2))
            }
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        return texture
    }()

    private func smokePuff(at point: CGPoint, tint: SKColor, start: CGFloat, end: CGFloat, life: TimeInterval, drift: CGPoint = CGPoint(x: CGFloat.random(in: -8...8), y: CGFloat.random(in: 4...14))) {
        let painted = ArtKit.texture("smoke")
        let puff = SKSpriteNode(texture: painted ?? puffTexture)
        puff.size = CGSize(width: start * (painted == nil ? 1 : 1.6), height: start * (painted == nil ? 1 : 1.4))
        puff.color = tint
        puff.colorBlendFactor = painted == nil ? 0.55 : 0
        puff.alpha = 0.72
        puff.zRotation = CGFloat.random(in: 0...(.pi * 2))
        puff.position = point
        puff.zPosition = 6
        addChild(puff)
        puff.run(.sequence([
            .group([
                .scale(to: end / max(start, 1), duration: life),
                .moveBy(x: drift.x, y: drift.y, duration: life),
                .fadeOut(withDuration: life)
            ]),
            .removeFromParent()
        ]))
    }

    private func paintedBurst(_ name: String, at point: CGPoint, size: CGSize, z: CGFloat, grow: CGFloat, life: TimeInterval) {
        guard let texture = ArtKit.texture(name) else { return }
        let sprite = SKSpriteNode(texture: texture)
        sprite.size = size
        sprite.position = point
        sprite.zPosition = z
        addChild(sprite)
        sprite.run(.sequence([
            .group([
                .scale(to: grow, duration: life * 0.45),
                .fadeOut(withDuration: life)
            ]),
            .removeFromParent()
        ]))
    }

    private func shockRing(at point: CGPoint, color: SKColor, width: CGFloat, scale: CGFloat) {
        let ring = SKShapeNode(circleOfRadius: 12)
        ring.fillColor = .clear
        ring.strokeColor = color
        ring.lineWidth = width
        ring.position = point
        ring.zPosition = 15
        addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: scale, duration: 0.28), .fadeOut(withDuration: 0.28)]),
            .removeFromParent()
        ]))
    }

    private func explode(at point: CGPoint, heavy: Bool, skill: HeroKind) {
        let fire = attackStyle(skill).tint
        impactFlourish(skill, at: point, heavy: heavy)
        let soft = skill == .ranger || skill == .frost || skill == .mender || skill == .warden
        shockRing(at: point, color: fire, width: soft ? 3 : 5, scale: soft ? 2.4 : (heavy ? 4.2 : 3.2))
        if soft {
            let flash = SKSpriteNode(texture: puffTexture)
            flash.size = CGSize(width: 28, height: 28)
            flash.color = fire
            flash.colorBlendFactor = 0.8
            flash.position = point
            flash.zPosition = 16
            addChild(flash)
            flash.run(.sequence([
                .group([.scale(to: 2.2, duration: 0.18), .fadeOut(withDuration: 0.22)]),
                .removeFromParent()
            ]))
            for _ in 0..<3 {
                smokePuff(at: point, tint: fire, start: 12, end: 36, life: 0.55)
            }
            return
        }

        if ArtKit.texture("explosion") != nil {
            paintedBurst("explosion", at: point, size: CGSize(width: heavy ? 96 : 72, height: heavy ? 58 : 44), z: 18, grow: 1.2, life: 0.34)
            paintedBurst("fire", at: point, size: CGSize(width: 40, height: 34), z: 17, grow: 1.35, life: 0.4)
            paintedBurst("debris", at: point, size: CGSize(width: 52, height: 32), z: 16, grow: 1.25, life: 0.46)
        } else {
        let core = SKSpriteNode(texture: puffTexture)
        core.size = CGSize(width: heavy ? 36 : 24, height: heavy ? 36 : 24)
        core.color = .white
        core.colorBlendFactor = 0.15
        core.position = point
        core.zPosition = 18
        addChild(core)
        core.run(.sequence([
            .group([.scale(to: 2.4, duration: 0.08), .fadeOut(withDuration: 0.12)]),
            .removeFromParent()
        ]))

        let flame = SKSpriteNode(texture: puffTexture)
        flame.size = CGSize(width: heavy ? 48 : 32, height: heavy ? 48 : 32)
        flame.color = fire
        flame.colorBlendFactor = 0.72
        flame.position = point
        flame.zPosition = 16
        addChild(flame)
        flame.run(.sequence([
            .group([.scale(to: heavy ? 3.4 : 2.6, duration: 0.22), .fadeOut(withDuration: 0.28)]),
            .removeFromParent()
        ]))

        let inner = SKShapeNode(circleOfRadius: 12)
        inner.fillColor = .clear
        inner.strokeColor = .white
        inner.lineWidth = 2
        inner.position = point
        inner.zPosition = 17
        addChild(inner)
        inner.run(.sequence([
            .group([.scale(to: heavy ? 2.2 : 1.6, duration: 0.16), .fadeOut(withDuration: 0.16)]),
            .removeFromParent()
        ]))
        }

        let smokeCount = heavy ? 7 : 5
        for index in 0..<smokeCount {
            let drift = CGPoint(x: CGFloat(index - smokeCount / 2) * 10, y: CGFloat.random(in: 8...24))
            smokePuff(
                at: CGPoint(x: point.x + drift.x * 0.2, y: point.y),
                tint: SKColor(white: 0.78, alpha: 1),
                start: 14,
                end: heavy ? 52 : 38,
                life: 0.85,
                drift: drift
            )
        }

        let scorch = SKShapeNode(ellipseOf: CGSize(width: heavy ? 52 : 34, height: heavy ? 16 : 11))
        scorch.fillColor = SKColor(red: 0.16, green: 0.08, blue: 0.06, alpha: 0.32)
        scorch.strokeColor = .clear
        scorch.position = CGPoint(x: point.x, y: max(Tune.groundTop + 2, point.y - 8))
        scorch.zPosition = 1.5
        addChild(scorch)
        scorch.run(.sequence([
            .wait(forDuration: 1.6),
            .fadeOut(withDuration: 0.8),
            .removeFromParent()
        ]))

        let count = heavy ? 14 : 9
        for _ in 0..<count {
            let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4.5))
            spark.fillColor = fire
            spark.strokeColor = .clear
            spark.position = point
            spark.zPosition = 17
            addChild(spark)
            let hop = CGFloat.random(in: 16...62)
            let side = CGFloat.random(in: -58...58)
            spark.run(.sequence([
                .group([
                    .moveBy(x: side * 0.65, y: hop, duration: 0.16),
                    .scale(to: 1.4, duration: 0.16)
                ]),
                .group([
                    .moveBy(x: side * 0.35, y: -hop * 0.7, duration: 0.28),
                    .fadeOut(withDuration: 0.28)
                ]),
                .removeFromParent()
            ]))
        }
        for _ in 0..<(heavy ? 8 : 5) {
            let chip = SKShapeNode(rectOf: CGSize(width: CGFloat.random(in: 5...8), height: CGFloat.random(in: 3...5)), cornerRadius: 1)
            chip.fillColor = SKColor(red: 0.42, green: 0.28, blue: 0.18, alpha: 1)
            chip.strokeColor = .clear
            chip.position = point
            chip.zPosition = 16
            addChild(chip)
            let side = CGFloat.random(in: -70...70)
            let hop = CGFloat.random(in: 20...54)
            chip.run(.sequence([
                .group([
                    .moveBy(x: side * 0.55, y: hop, duration: 0.18),
                    .rotate(byAngle: CGFloat.random(in: -2...2), duration: 0.5)
                ]),
                .group([
                    .moveBy(x: side * 0.4, y: -36, duration: 0.32),
                    .scale(to: 0.25, duration: 0.32),
                    .fadeOut(withDuration: 0.32)
                ]),
                .removeFromParent()
            ]))
        }
        if heavy || skill == .cannon || skill == .breaker || skill == .thunder {
            SoundBoard.shared.playBoom()
        }
    }

    private func impactFlourish(_ skill: HeroKind, at point: CGPoint, heavy: Bool) {
        switch skill {
        case .frost:
            let beam = SKShapeNode(rectOf: CGSize(width: 8, height: 78), cornerRadius: 4)
            beam.fillColor = UiChrome.ice
            beam.strokeColor = .white
            beam.lineWidth = 1.5
            beam.position = point
            beam.zPosition = 17
            beam.alpha = 0.9
            addChild(beam)
            beam.run(.sequence([
                .group([
                    .scaleY(to: 1.35, duration: 0.08),
                    .fadeAlpha(to: 1, duration: 0.08)
                ]),
                .fadeOut(withDuration: 0.2),
                .removeFromParent()
            ]))
            for index in 0..<8 {
                let flake = SKShapeNode(circleOfRadius: 3)
                flake.fillColor = SKColor(red: 0.85, green: 0.96, blue: 1, alpha: 1)
                flake.strokeColor = SKColor(red: 0.35, green: 0.62, blue: 0.9, alpha: 1)
                flake.lineWidth = 1
                flake.position = point
                flake.zPosition = 16
                addChild(flake)
                let angle = CGFloat(index) / 8 * .pi * 2
                flake.run(.sequence([
                    .group([
                        .moveBy(x: cos(angle) * 36, y: sin(angle) * 28 + 10, duration: 0.35),
                        .fadeOut(withDuration: 0.35)
                    ]),
                    .removeFromParent()
                ]))
            }
        case .alchemist:
            let cloud = SKShapeNode(circleOfRadius: 22)
            cloud.fillColor = SKColor(red: 0.42, green: 0.82, blue: 0.24, alpha: 0.38)
            cloud.strokeColor = SKColor(red: 0.48, green: 0.18, blue: 0.62, alpha: 0.95)
            cloud.lineWidth = 2
            cloud.position = point
            cloud.zPosition = 15
            cloud.setScale(0.35)
            addChild(cloud)
            cloud.run(.sequence([
                .group([
                    .scale(to: 2.1, duration: 0.28),
                    .fadeAlpha(to: 0.5, duration: 0.28)
                ]),
                .wait(forDuration: 0.4),
                .fadeOut(withDuration: 0.35),
                .removeFromParent()
            ]))
            for index in 0..<5 {
                let bubble = SKShapeNode(circleOfRadius: CGFloat(4 + index))
                bubble.fillColor = .clear
                bubble.strokeColor = UiChrome.poison
                bubble.lineWidth = 1.5
                bubble.position = CGPoint(x: point.x + CGFloat(index - 2) * 10, y: point.y)
                bubble.zPosition = 16
                addChild(bubble)
                bubble.run(.sequence([
                    .group([
                        .moveBy(x: 0, y: 18 + CGFloat(index) * 4, duration: 0.7),
                        .scale(to: 1.4, duration: 0.7),
                        .fadeOut(withDuration: 0.7)
                    ]),
                    .removeFromParent()
                ]))
            }
            for _ in 0..<6 {
                let drop = SKShapeNode(circleOfRadius: CGFloat.random(in: 3...5))
                drop.fillColor = SKColor(red: 0.62, green: 0.18, blue: 0.78, alpha: 0.95)
                drop.strokeColor = .clear
                drop.position = point
                drop.zPosition = 16
                addChild(drop)
                drop.run(.sequence([
                    .group([
                        .moveBy(x: CGFloat.random(in: -28...28), y: CGFloat.random(in: -36...8), duration: 0.32),
                        .fadeOut(withDuration: 0.32)
                    ]),
                    .removeFromParent()
                ]))
            }
        case .thunder:
            for index in 0..<3 {
                let bolt = CGMutablePath()
                bolt.move(to: point)
                let end = CGPoint(x: point.x + CGFloat(index - 1) * 28, y: point.y + CGFloat.random(in: 18...46))
                bolt.addLine(to: CGPoint(x: (point.x + end.x) / 2 + 8, y: (point.y + end.y) / 2))
                bolt.addLine(to: end)
                let line = SKShapeNode(path: bolt)
                line.strokeColor = SKColor(red: 1, green: 0.95, blue: 0.55, alpha: 1)
                line.lineWidth = 3
                line.lineCap = .round
                line.zPosition = 17
                addChild(line)
                line.run(.sequence([.fadeOut(withDuration: 0.18), .removeFromParent()]))
            }
            for index in 0..<6 {
                let rain = SKShapeNode(rectOf: CGSize(width: 3, height: 12), cornerRadius: 1)
                rain.fillColor = SKColor(red: 1, green: 0.92, blue: 0.45, alpha: 1)
                rain.strokeColor = .clear
                rain.position = CGPoint(x: point.x + CGFloat(index - 3) * 14, y: point.y + 48)
                rain.zPosition = 17
                addChild(rain)
                rain.run(.sequence([
                    .group([
                        .moveBy(x: CGFloat(index - 3) * 4, y: -56, duration: 0.28),
                        .fadeOut(withDuration: 0.28)
                    ]),
                    .removeFromParent()
                ]))
            }
        case .mender:
            for index in 0..<5 {
                let petal = SKShapeNode(ellipseOf: CGSize(width: 8, height: 12))
                petal.fillColor = SKColor(red: 0.5, green: 0.86, blue: 0.42, alpha: 1)
                petal.strokeColor = .clear
                petal.position = point
                petal.zRotation = CGFloat(index)
                petal.zPosition = 16
                addChild(petal)
                petal.run(.sequence([
                    .group([
                        .moveBy(x: CGFloat(index - 2) * 10, y: 28, duration: 0.4),
                        .rotate(byAngle: 1.2, duration: 0.4),
                        .fadeOut(withDuration: 0.4)
                    ]),
                    .removeFromParent()
                ]))
            }
        case .warden:
            let halo = SKShapeNode(circleOfRadius: 14)
            halo.fillColor = SKColor(red: 1, green: 0.84, blue: 0.3, alpha: 0.25)
            halo.strokeColor = SKColor(red: 1, green: 0.72, blue: 0.16, alpha: 1)
            halo.lineWidth = 3
            halo.position = point
            halo.zPosition = 16
            addChild(halo)
            halo.run(.sequence([
                .group([.scale(to: 2.8, duration: 0.28), .fadeOut(withDuration: 0.28)]),
                .removeFromParent()
            ]))
        case .ranger:
            let slash = SKShapeNode(rectOf: CGSize(width: 28, height: 3), cornerRadius: 1)
            slash.fillColor = SKColor(red: 1, green: 0.9, blue: 0.4, alpha: 1)
            slash.strokeColor = .clear
            slash.position = point
            slash.zRotation = 0.4
            slash.zPosition = 17
            addChild(slash)
            slash.run(.sequence([
                .group([.scaleX(to: 1.8, duration: 0.12), .fadeOut(withDuration: 0.16)]),
                .removeFromParent()
            ]))
        case .cannon, .breaker:
            for _ in 0..<5 {
                let chip = SKShapeNode(rectOf: CGSize(width: 6, height: 4), cornerRadius: 1)
                chip.fillColor = skill == .cannon
                    ? SKColor(red: 0.45, green: 0.47, blue: 0.52, alpha: 1)
                    : SKColor(red: 0.55, green: 0.32, blue: 0.16, alpha: 1)
                chip.strokeColor = .clear
                chip.position = point
                chip.zPosition = 16
                addChild(chip)
                chip.run(.sequence([
                    .group([
                        .moveBy(x: CGFloat.random(in: -40...40), y: CGFloat.random(in: 10...40), duration: 0.28),
                        .rotate(byAngle: 2, duration: 0.28),
                        .fadeOut(withDuration: 0.28)
                    ]),
                    .removeFromParent()
                ]))
            }
        }
        _ = heavy
    }

    private func punch(_ amount: CGFloat, heavy: Bool) {
        shakeMag = max(shakeMag, amount)
        stun = max(stun, heavy ? 0.06 : 0.035)
        if heavy {
            breakHaptic.impactOccurred()
            SoundBoard.shared.playHit(heavy: true)
        } else {
            SoundBoard.shared.playHit(heavy: false)
        }
    }

    private func refreshAimMarker(_ time: TimeInterval) {
        if phase == .player || phase == .flying || phase == .resolving || phase == .enemy {
            for crew in player.livingCrew {
                crew.alpha = crew.hasFired ? 0.4 : 1
            }
        }
        guard phase == .player, let crew = selected, !crew.hasFired else {
            aimMarker.removeFromParent()
            return
        }
        if aimMarker.parent == nil {
            aimMarker.removeAllChildren()
            let arrow = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: -9, y: 14))
            path.addLine(to: CGPoint(x: 9, y: 14))
            path.closeSubpath()
            arrow.path = path
            arrow.fillColor = Poster.playerGold
            arrow.strokeColor = Poster.ink
            arrow.lineWidth = 2
            aimMarker.addChild(arrow)
            aimMarker.zPosition = 35
            addChild(aimMarker)
        }
        let spot = convert(crew.position, from: crew.parent ?? player)
        let bob = sin(CGFloat(time) * 4) * 5
        aimMarker.position = CGPoint(x: spot.x, y: spot.y + crew.bodyHeight + 8 + bob)
    }

    private func decayShake() {
        shakeMag *= 0.84
        let jitter = shakeMag < 0.4 ? 0 : shakeMag
        let dx = CGFloat.random(in: -1...1) * jitter
        let dy = CGFloat.random(in: -1...1) * jitter
        syncLens()
        let frame = desiredFrame()
        let look = CGPoint(x: frame.0.x + dx, y: frame.0.y + dy)
        cameraNode.position.x += (look.x - cameraNode.position.x) * 0.14
        cameraNode.position.y += (look.y - cameraNode.position.y) * 0.14
        camScale += (frame.1 - camScale) * 0.14
        cameraNode.setScale(max(0.55, camScale))
        canyon.parallax(x: dx, y: dy)
        if phase == .player || phase == .flying || phase == .resolving || phase == .enemy {
            let driving = phase == .player && (moving || moveDir != 0)
            player.setCover(solid: phase != .player || driving)
            enemy.setCover(solid: true)
        }
    }

    private func syncLens() {
        switch phase {
        case .title, .camp, .roundOver:
            lens = .wide
        case .player:
            if aiming { lens = .aim }
            else if moving || moveDir != 0 { lens = .drive }
            else { lens = .own }
        case .flying:
            lens = .follow
        case .resolving:
            lens = resolveWait > Tune.settle - Tune.impactHold ? .hold : (pendingOwner == .player ? .own : .foe)
        case .enemy:
            lens = shell == nil ? .foe : .follow
        }
    }

    private func desiredFrame() -> (CGPoint, CGFloat) {
        let mid = CGPoint(x: size.width / 2, y: size.height / 2)
        switch lens {
        case .wide:
            return (mid, 1)
        case .own, .drive, .foe:
            return (CGPoint(x: size.width / 2, y: size.height * 0.46), 1)
        case .aim:
            let shift = chargePower * size.width * 0.06
            return (CGPoint(x: size.width / 2 + shift, y: size.height * 0.48), 1)
        case .follow:
            let spot = shell?.position ?? holdPoint
            holdPoint = spot
            let x = min(max(spot.x, size.width * 0.32), size.width * 0.68)
            return (CGPoint(x: x, y: size.height * 0.48), 1)
        case .hold:
            let x = min(max(holdPoint.x, size.width * 0.32), size.width * 0.68)
            return (CGPoint(x: x, y: size.height * 0.46), 1)
        }
    }

    private func snapWide() {
        lens = .wide
        camScale = 1
        cameraNode.setScale(1)
        cameraNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
    }

    private var canSteer: Bool {
        if playerLocked || fuel <= 0 || aiming { return false }
        if phase == .player || phase == .enemy { return true }
        return phase == .flying && shell?.owner == .enemy
    }

    private func refillMove() {
        fuel = 100
    }

    private func spendMove(_ moved: CGFloat) {
        guard abs(moved) > 0.2 else { return }
        fuel = max(0, fuel - abs(moved) / progress.moveBudget * 100)
    }

    private func drivePlayer(_ dt: CGFloat) {
        moving = false
        guard canSteer, moveDir != 0 else { return }
        let dx = moveDir * 3.5 * Tune.unit * progress.moveSpeed * dt
        let next = clampX(.player, player.position.x + dx)
        let moved = next - player.position.x
        guard abs(moved) > 0.01 else { return }
        player.position.x = next
        player.spinWheels(by: moved)
        spendMove(moved)
        moving = true
        dust(at: CGPoint(x: player.position.x, y: Tune.groundTop + 4))
    }

    private func driveFoe(_ dt: TimeInterval) {
        guard phase == .enemy, shell == nil, resolveWait <= 0, enemyWait <= 0 else { return }
        if enemy.defeated {
            endRound(won: true)
            return
        }
        if player.defeated {
            endRound(won: false)
            return
        }
        if foeThink > 0 {
            foeThink -= dt
            return
        }
        if !foePlan {
            foePlan = true
            if !enemyShaky, CGFloat.random(in: 0...1) < 0.65, foeFuel > 20 {
                foeDriveDir = Bool.random() ? -1 : 1
                foeDrive = TimeInterval.random(in: 0.6...1.2)
            }
        }
        if foeDrive > 0, foeFuel > 0 {
            let dx = foeDriveDir * 3.5 * Tune.unit * CGFloat(dt)
            let next = clampX(.enemy, enemy.position.x + dx)
            let moved = next - enemy.position.x
            enemy.position.x = next
            enemy.spinWheels(by: moved)
            foeFuel = max(0, foeFuel - 25 * CGFloat(dt))
            foeDrive -= dt
            return
        }
        enemyFire()
    }

    private func installControls() {
        func driveButton(pointsLeft: Bool, name: String) -> SKNode {
            let root = SKNode()
            root.name = name
            root.zPosition = 6
            let shadow = SKShapeNode(ellipseOf: CGSize(width: 78, height: 18))
            shadow.fillColor = SKColor(red: 0.35, green: 0.18, blue: 0.08, alpha: 0.28)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: 0, y: -30)
            shadow.name = name
            root.addChild(shadow)
            let lip = SKShapeNode(rectOf: CGSize(width: 78, height: 68), cornerRadius: 24)
            lip.fillColor = SKColor(red: 0.55, green: 0.32, blue: 0.14, alpha: 1)
            lip.strokeColor = SKColor(red: 0.32, green: 0.16, blue: 0.08, alpha: 1)
            lip.lineWidth = 3
            lip.position = CGPoint(x: 0, y: -4)
            lip.name = name
            root.addChild(lip)
            let face = SKShapeNode(rectOf: CGSize(width: 70, height: 58), cornerRadius: 20)
            face.fillColor = SKColor(red: 1, green: 0.94, blue: 0.78, alpha: 1)
            face.strokeColor = .clear
            face.position = CGPoint(x: 0, y: 2)
            face.name = name
            root.addChild(face)
            let gloss = SKShapeNode(rectOf: CGSize(width: 52, height: 14), cornerRadius: 7)
            gloss.fillColor = SKColor(white: 1, alpha: 0.55)
            gloss.strokeColor = .clear
            gloss.position = CGPoint(x: 0, y: 16)
            gloss.name = name
            root.addChild(gloss)
            let arrow = CGMutablePath()
            let tip: CGFloat = pointsLeft ? -16 : 16
            let tail: CGFloat = pointsLeft ? 10 : -10
            arrow.move(to: CGPoint(x: tip, y: 0))
            arrow.addLine(to: CGPoint(x: tail, y: 14))
            arrow.addLine(to: CGPoint(x: tail, y: 6))
            arrow.addLine(to: CGPoint(x: tail + (pointsLeft ? 8 : -8), y: 6))
            arrow.addLine(to: CGPoint(x: tail + (pointsLeft ? 8 : -8), y: -6))
            arrow.addLine(to: CGPoint(x: tail, y: -6))
            arrow.addLine(to: CGPoint(x: tail, y: -14))
            arrow.closeSubpath()
            let icon = SKShapeNode(path: arrow)
            icon.fillColor = SKColor(red: 0.33, green: 0.55, blue: 0.78, alpha: 1)
            icon.strokeColor = SKColor(red: 0.16, green: 0.28, blue: 0.42, alpha: 1)
            icon.lineWidth = 2
            icon.position = CGPoint(x: 0, y: -1)
            icon.zPosition = 1
            icon.name = name
            root.addChild(icon)
            return root
        }
        moveLeft.addChild(driveButton(pointsLeft: true, name: "move-left"))
        moveRight.addChild(driveButton(pointsLeft: false, name: "move-right"))
        moveCaption.text = "按住开车"
        moveCaption.fontSize = 14
        moveCaption.fontColor = SKColor(red: 0.28, green: 0.16, blue: 0.08, alpha: 1)
        moveCaption.zPosition = 6
        moveLeft.isHidden = true
        moveRight.isHidden = true
        moveCaption.isHidden = true
        soldierBar.isHidden = true
        allyHeads.zPosition = 6
        foeHeads.zPosition = 6
        let track = SKShapeNode(rectOf: CGSize(width: 16, height: 120), cornerRadius: 8)
        track.fillColor = SKColor(white: 0.1, alpha: 0.88)
        track.strokeColor = .white
        track.lineWidth = 2
        fuelFill.anchorPoint = CGPoint(x: 0.5, y: 0)
        fuelFill.position = CGPoint(x: 0, y: -52)
        fuelKnob.fillColor = .white
        fuelKnob.strokeColor = Poster.ink
        fuelKnob.lineWidth = 1.6
        fuelKnob.position = CGPoint(x: 0, y: 52)
        fuelRail.zPosition = 6
        fuelRail.addChild(track)
        fuelRail.addChild(fuelFill)
        fuelRail.addChild(fuelKnob)
        fuelRail.isHidden = true
        hudRoot.addChild(moveCaption)
        hudRoot.addChild(moveLeft)
        hudRoot.addChild(moveRight)
        hudRoot.addChild(fuelRail)
        hudRoot.addChild(allyHeads)
        hudRoot.addChild(foeHeads)
    }

    private func rebuildSoldierBar() {
        headStamp = ""
        refreshHeads()
    }

    private func refreshHeads() {
        let battle = phase == .player || phase == .flying || phase == .resolving || phase == .enemy
        allyHeads.isHidden = true
        foeHeads.isHidden = !battle
        soldierBar.isHidden = !battle
        guard battle else { return }
        let stamp = (player.roster + enemy.roster).map {
            "\($0.kind.rawValue):\($0.fallen):\($0.hasFired):\($0 === selected)"
        }.joined(separator: "|")
        guard stamp != headStamp else { return }
        headStamp = stamp
        fillCards(soldierBar, crew: player.roster, selectable: true, horizontal: true)
        fillCards(foeHeads, crew: enemy.roster, selectable: false, horizontal: false)
    }

    private func fillCards(_ bar: SKNode, crew: [CrewMember], selectable: Bool, horizontal: Bool) {
        bar.removeAllChildren()
        let card = horizontal ? CGSize(width: 46, height: 52) : CGSize(width: 36, height: 42)
        let gap: CGFloat = horizontal ? 52 : min(46, max(120, size.height - 200) / CGFloat(max(crew.count, 1)))
        let span = CGFloat(max(crew.count - 1, 0)) * gap
        for (index, member) in crew.enumerated() {
            let chosen = selectable && member === selected && !member.fallen && !member.hasFired
            let root = battleCard(member, size: card, chosen: chosen)
            root.name = selectable ? "head-\(index)" : nil
            if horizontal {
                root.position = CGPoint(x: -span / 2 + CGFloat(index) * gap, y: 0)
            } else {
                root.position = CGPoint(x: 0, y: -gap * CGFloat(index))
            }
            bar.addChild(root)
        }
    }

    private func battleCard(_ member: CrewMember, size: CGSize, chosen: Bool) -> SKNode {
        let root = SKNode()
        let face = SKShapeNode(rectOf: size, cornerRadius: 7)
        face.fillColor = member.kind.accent
        face.strokeColor = chosen ? .white : SKColor(white: 0, alpha: 0.35)
        face.lineWidth = chosen ? 3 : 1.4
        face.name = root.name
        if let card = ArtKit.card(member.kind) {
            face.fillColor = .clear
            let sprite = SKSpriteNode(texture: card)
            sprite.size = size
            root.addChild(sprite)
        }
        root.addChild(face)
        if ArtKit.card(member.kind) == nil, let texture = ArtKit.hero(member.kind) {
            let sprite = SKSpriteNode(texture: texture)
            let aspect = texture.size().width / max(texture.size().height, 1)
            let height = size.height * 0.62
            sprite.size = CGSize(width: min(size.width - 8, height * aspect), height: height)
            sprite.position = CGPoint(x: 0, y: 2)
            root.addChild(sprite)
        }
        let badge = SKShapeNode(rectOf: CGSize(width: 28, height: 12), cornerRadius: 3)
        badge.fillColor = SKColor(white: 0.05, alpha: 0.88)
        badge.strokeColor = .clear
        badge.position = CGPoint(x: size.width / 2 - 16, y: size.height / 2 - 8)
        let level = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        level.text = "Lv\(member.rank)"
        level.fontSize = 8
        level.fontColor = .white
        level.verticalAlignmentMode = .center
        level.position = badge.position
        root.addChild(badge)
        root.addChild(level)
        if member.fallen {
            root.alpha = 0.55
            let mark = CGMutablePath()
            mark.move(to: CGPoint(x: -8, y: 8))
            mark.addLine(to: CGPoint(x: 8, y: -8))
            mark.move(to: CGPoint(x: 8, y: 8))
            mark.addLine(to: CGPoint(x: -8, y: -8))
            let cross = SKShapeNode(path: mark)
            cross.strokeColor = SKColor(red: 0.9, green: 0.15, blue: 0.12, alpha: 1)
            cross.lineWidth = 3
            cross.lineCap = .round
            cross.zPosition = 3
            root.addChild(cross)
        } else if member.hasFired {
            root.alpha = 0.4
        }
        return root
    }

    private func head(at local: CGPoint) -> CrewMember? {
        guard !soldierBar.isHidden else { return nil }
        let picked = soldierBar.convert(local, from: hudRoot)
        for (index, node) in soldierBar.children.enumerated() where abs(picked.x - node.position.x) < 26 && abs(picked.y - node.position.y) < 30 {
            guard player.roster.indices.contains(index) else { return nil }
            let crew = player.roster[index]
            guard !crew.fallen, !crew.hasFired else { return nil }
            return crew
        }
        return nil
    }

    private func refreshBattleControls() {
        let show = canSteer
        moveLeft.isHidden = !show
        moveRight.isHidden = !show
        moveCaption.isHidden = !show
        moveCaption.text = phase == .player ? "按住开车" : "躲开"
        let battle = phase == .player || phase == .flying || phase == .resolving || phase == .enemy
        fuelRail.isHidden = !battle
        refreshHeads()
    }

    private func hero(at point: CGPoint) -> CrewMember? {
        player.livingCrew.filter { !$0.hasFired }.min { lhs, rhs in
            let left = convert(lhs.position, from: lhs.parent ?? player)
            let right = convert(rhs.position, from: rhs.parent ?? player)
            return hypot(left.x - point.x, left.y + lhs.bodyHeight * 0.5 - point.y) < hypot(right.x - point.x, right.y + rhs.bodyHeight * 0.5 - point.y)
        }.flatMap { crew in
            let origin = convert(crew.position, from: crew.parent ?? player)
            return hypot(origin.x - point.x, origin.y + crew.bodyHeight * 0.5 - point.y) < 36 ? crew : nil
        }
    }

    private func refreshLaunchPads() {
        guard aiming else {
            aimGuide.removeAllChildren()
            return
        }
    }

    private func debris(at point: CGPoint, facing: CGFloat) {
        for _ in 0..<5 {
            let chip = SKShapeNode(rectOf: CGSize(width: 7, height: 5), cornerRadius: 1)
            chip.fillColor = SKColor(red: 0.55, green: 0.48, blue: 0.42, alpha: 1)
            chip.strokeColor = .clear
            chip.position = point
            chip.zPosition = 8
            addChild(chip)
            chip.run(.sequence([
                .group([
                    .moveBy(x: facing * CGFloat.random(in: 10...40), y: CGFloat.random(in: 12...36), duration: 0.24),
                    .rotate(byAngle: CGFloat.random(in: -2...2), duration: 0.24),
                    .fadeOut(withDuration: 0.24)
                ]),
                .removeFromParent()
            ]))
        }
    }

    private func puff(at point: CGPoint) {
        let cloud = SKShapeNode(circleOfRadius: 8)
        cloud.fillColor = SKColor(white: 0.95, alpha: 0.75)
        cloud.strokeColor = .clear
        cloud.position = point
        cloud.zPosition = 8
        addChild(cloud)
        cloud.run(.sequence([
            .group([.scale(to: 2.4, duration: 0.18), .fadeOut(withDuration: 0.18)]),
            .removeFromParent()
        ]))
    }

    private func dust(at point: CGPoint) {
        let speck = SKShapeNode(circleOfRadius: 4)
        speck.fillColor = SKColor(red: 0.86, green: 0.74, blue: 0.5, alpha: 0.7)
        speck.strokeColor = .clear
        speck.position = point
        speck.zPosition = 2
        addChild(speck)
        speck.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
    }

    private func float(_ text: String, at point: CGPoint) {
        let damage = text.hasPrefix("-")
        let label = Poster.outlined(text, size: damage ? 34 : 22, color: damage ? SKColor(red: 1, green: 0.93, blue: 0.55, alpha: 1) : .white)
        label.position = point
        label.zPosition = 40
        addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 36, duration: 0.55), .fadeOut(withDuration: 0.7)]),
            .removeFromParent()
        ]))
    }

#if DEBUG
    private func installDevButton() {
        guard devButton == nil else { return }
        let plate = SKShapeNode(rectOf: CGSize(width: 92, height: 40), cornerRadius: 16)
        plate.fillColor = SKColor(red: 1, green: 0.82, blue: 0.28, alpha: 1)
        plate.strokeColor = SKColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 1)
        plate.lineWidth = 3
        plate.name = "dev-open"
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = "开发"
        label.fontSize = 18
        label.fontColor = Poster.ink
        label.verticalAlignmentMode = .center
        label.name = "dev-open"
        let root = SKNode()
        root.zPosition = 50
        root.name = "dev-open"
        root.addChild(plate)
        root.addChild(label)
        hudRoot.addChild(root)
        devButton = root
    }

    private func devControl(at point: CGPoint, in root: SKNode) -> String? {
        for child in root.children {
            if let name = child.name, name.hasPrefix("dev-") {
                let local = child.convert(point, from: self)
                if abs(local.x) < 86, abs(local.y) < 26 { return name }
            }
            if let found = devControl(at: point, in: child) { return found }
        }
        return nil
    }

    private func handleDevTap(_ point: CGPoint) -> Bool {
        if devPanel == nil {
            guard let button = devButton, devControl(at: point, in: button) != nil else { return false }
            SoundBoard.shared.playTap()
            showDevPanel()
            return true
        }
        guard let panel = devPanel else { return false }
        guard let action = devControl(at: point, in: panel), action != "dev-open" else {
            closeDevPanel()
            return true
        }
        let rebuild: Bool
        switch action {
        case "dev-coins-100":
            progress.debugAdd(coins: 100)
            rebuild = false
        case "dev-coins-1000":
            progress.debugAdd(coins: 1000)
            rebuild = false
        case "dev-coins-zero":
            progress.debugClearCoins()
            rebuild = false
        case "dev-wood-50":
            progress.debugAdd(wood: 50)
            rebuild = false
        case "dev-wood-500":
            progress.debugAdd(wood: 500)
            rebuild = false
        case "dev-xp":
            progress.debugAdd(xp: 200)
            rebuild = false
        case "dev-trophy":
            progress.debugAdd(trophies: 5)
            rebuild = false
        case "dev-unlock":
            progress.debugUnlockAll()
            rebuild = false
        case "dev-cards":
            progress.debugAddCards(10)
            rebuild = false
        case "dev-rank":
            progress.debugRank(by: 1)
            rebuild = false
        case "dev-rank-max":
            progress.debugRank(by: 10)
            rebuild = false
        case "dev-forge":
            progress.debugForgeFull()
            rebuild = true
        case "dev-iron":
            progress.debugIronFort(stationEveryone: false)
            rebuild = true
        case "dev-max":
            progress.debugIronFort(stationEveryone: true)
            rebuild = true
        case "dev-reset":
            progress.debugReset()
            rebuild = true
        case "dev-close":
            closeDevPanel()
            return true
        case "dev-fuel":
            fuel = 100
            foeFuel = 100
            rebuild = false
        case "dev-crack":
            if let block = enemy.blocks.max(by: { $0.hp < $1.hp }) {
                let broke = enemy.damageBlock(block, amount: block.maxHP)
                float(broke ? "后门拆开" : "后门 -1", at: convert(block.position, from: enemy))
            }
            rebuild = false
        case "dev-win":
            closeDevPanel()
            if phase == .player || phase == .flying || phase == .resolving || phase == .enemy {
                endRound(won: true)
            }
            return true
        case "dev-camp":
            closeDevPanel()
            rewardsApplied = true
            shell?.node.removeFromParent()
            shell = nil
            enterCamp()
            return true
        default:
            return true
        }
        SoundBoard.shared.playTap()
        updateHUD()
        if rebuild, phase == .camp || phase == .title {
            rebuildPlayer()
            player.position = CGPoint(x: size.width * 0.5, y: Tune.groundTop + 13)
        }
        showDevPanel()
        return true
    }

    private func closeDevPanel() {
        devPanel?.removeFromParent()
        devPanel = nil
    }

    private func showDevPanel() {
        closeDevPanel()
        let width = min(780, size.width - 48)
        let height: CGFloat = 348
        let panel = panelShell(width: width, height: height)
        panel.zPosition = 60
        panel.position = CGPoint(x: 0, y: 10)
        let title = Poster.outlined("开发  金\(progress.coins)  木\(progress.wood)  级\(progress.level)  杯\(progress.trophies)", size: 18, color: Poster.playerGold)
        title.position = CGPoint(x: 0, y: height / 2 - 28)
        panel.addChild(title)
        let rows: [[(String, String)]] = [
            [("金+100", "dev-coins-100"), ("金+1000", "dev-coins-1000"), ("金归零", "dev-coins-zero"), ("木+50", "dev-wood-50")],
            [("木+500", "dev-wood-500"), ("经验+200", "dev-xp"), ("奖杯+5", "dev-trophy"), ("解锁英雄", "dev-unlock")],
            [("卡牌+10", "dev-cards"), ("等级+1", "dev-rank"), ("升到10级", "dev-rank-max"), ("加固满", "dev-forge")],
            [("铁堡", "dev-iron"), ("全满", "dev-max"), ("重置存档", "dev-reset"), ("关闭", "dev-close")],
            [("拆一块", "dev-crack"), ("这局赢", "dev-win"), ("回营地", "dev-camp"), ("油加满", "dev-fuel")]
        ]
        for (row, items) in rows.enumerated() {
            for (column, item) in items.enumerated() {
                let chip = devChip(item.0, name: item.1)
                chip.position = CGPoint(x: (CGFloat(column) - 1.5) * 176, y: 104 - CGFloat(row) * 50)
                panel.addChild(chip)
            }
        }
        cameraNode.addChild(panel)
        devPanel = panel
    }

    private func devChip(_ title: String, name: String) -> SKNode {
        let root = SKNode()
        root.name = name
        let shape = SKShapeNode(rectOf: CGSize(width: 160, height: 40), cornerRadius: 10)
        shape.fillColor = name == "dev-max" ? Poster.playerGold : (name == "dev-reset" ? SKColor(red: 0.75, green: 0.22, blue: 0.18, alpha: 1) : Poster.enemyBlue)
        shape.strokeColor = Poster.ink
        shape.lineWidth = 2
        shape.name = name
        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = title
        label.fontSize = 16
        label.fontColor = name == "dev-max" ? Poster.ink : .white
        label.verticalAlignmentMode = .center
        label.name = name
        root.addChild(shape)
        root.addChild(label)
        return root
    }
#endif
}
