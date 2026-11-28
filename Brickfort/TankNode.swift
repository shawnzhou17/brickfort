import SpriteKit
import UIKit

enum BattleSide {
    case player
    case enemy

    var facing: CGFloat { self == .player ? 1 : -1 }
}

enum TankLook {
    case plain
    case banded
    case plated
    case luxury

    static func forPlayer(blocks: Int, reinforce: Int) -> TankLook {
        if blocks >= 8 || reinforce >= 4 { return .luxury }
        if blocks >= 6 || reinforce >= 2 { return .plated }
        if blocks >= 4 || reinforce >= 1 { return .banded }
        return .plain
    }

    static func forEnemy(player: TankLook) -> TankLook {
        switch player {
        case .plain, .banded: return .plated
        case .plated, .luxury: return .luxury
        }
    }
}

final class CrewMember: SKNode {
    let kind: HeroKind
    let maxHP: Int
    var hp: Int
    var fallen = false
    var hasFired = false
    var aim: CGFloat
    var homeY: CGFloat = 0
    var bodyHeight: CGFloat = 34
    let rank: Int
    var perch: SKSpriteNode?
    let barrel = SKShapeNode()
    private let banner: SKColor
    private let accent: SKColor
    private let hpBack = SKSpriteNode(color: Poster.ink, size: CGSize(width: 26, height: 5))
    private let hpFill = SKSpriteNode(color: Poster.playerGold, size: CGSize(width: 24, height: 3))

    init(kind: HeroKind, maxHP: Int, tint: SKColor, banner: SKColor, accent: SKColor, aim: CGFloat, facing: CGFloat, rank: Int = 1) {
        self.kind = kind
        self.maxHP = maxHP
        self.hp = maxHP
        self.aim = aim
        self.banner = banner
        self.accent = accent
        self.rank = max(1, rank)
        super.init()

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 30, height: 8))
        shadow.fillColor = SKColor(red: 0.25, green: 0.1, blue: 0.08, alpha: 0.28)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: 2)
        addChild(shadow)
        if let texture = ArtKit.hero(kind) {
            let sprite = SKSpriteNode(texture: texture)
            let aspect = texture.size().width / max(texture.size().height, 1)
            var height: CGFloat = 52
            var width = height * aspect
            if width > 48 {
                width = 48
                height = width / aspect
            }
            bodyHeight = height
            sprite.size = CGSize(width: width, height: height)
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
            sprite.xScale = facing
            sprite.zPosition = 2
            addChild(sprite)
        }
        _ = tint

        hpBack.size = CGSize(width: 36, height: 7)
        hpFill.size = CGSize(width: 32, height: 5)
        hpBack.position = CGPoint(x: 0, y: bodyHeight + 6)
        hpBack.zPosition = 8
        hpFill.color = banner
        hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpFill.position = CGPoint(x: -16, y: bodyHeight + 6)
        hpFill.zPosition = 9
        addChild(hpBack)
        addChild(hpFill)
        if self.rank > 1 {
            let badge = SKLabelNode(fontNamed: "PingFangSC-Semibold")
            badge.text = "\(self.rank)"
            badge.fontSize = 9
            badge.fontColor = SKColor(red: 0.35, green: 0.18, blue: 0.05, alpha: 1)
            badge.verticalAlignmentMode = .center
            badge.position = CGPoint(x: 16, y: bodyHeight + 6)
            badge.zPosition = 10
            let plate = SKShapeNode(circleOfRadius: 6)
            plate.fillColor = SKColor(red: 1, green: 0.86, blue: 0.35, alpha: 1)
            plate.strokeColor = SKColor(red: 0.35, green: 0.18, blue: 0.05, alpha: 1)
            plate.lineWidth = 1
            plate.position = badge.position
            plate.zPosition = 9
            addChild(plate)
            addChild(badge)
        }
        refreshHP()
    }

    required init?(coder aDecoder: NSCoder) { nil }

    func refreshAim() {
        barrel.zRotation = aim
    }

    func refreshHP() {
        let shown = !fallen && hp > 0
        hpBack.isHidden = !shown
        hpFill.isHidden = !shown
        let ratio = maxHP > 0 ? CGFloat(hp) / CGFloat(maxHP) : 0
        hpFill.size = CGSize(width: max(0, 32 * ratio), height: 5)
        if ratio > 0.5 {
            hpFill.color = banner
        } else if ratio > 0.25 {
            hpFill.color = SKColor(red: 0.95, green: 0.62, blue: 0.16, alpha: 1)
        } else {
            hpFill.color = SKColor(red: 0.86, green: 0.22, blue: 0.16, alpha: 1)
        }
    }
}

enum CastlePart {
    case foundation
    case wall
    case battlement
    case tower
}

final class BlockPiece: SKNode {
    let column: Int
    let row: Int
    var maxHP: Int
    var hp: Int
    var crew: CrewMember?
    private var skin: SKSpriteNode?
    private let maskSprite = SKSpriteNode()
    private var cracks: [SKShapeNode] = []
    private let soot = SKSpriteNode(color: SKColor(white: 0.08, alpha: 1), size: CGSize(width: 50, height: 40))
    private let enemyTint: Bool

    init(column: Int, row: Int, hp: Int, material: FortMaterial, enemy: Bool, roof: Bool, tier: Int = 1) {
        self.column = column
        self.row = row
        self.maxHP = hp
        self.hp = hp
        self.enemyTint = enemy
        super.init()

        let shadow = Poster.shadowEllipse(width: 40, height: 10)
        shadow.position = CGPoint(x: 2, y: -18)
        shadow.zPosition = -1
        addChild(shadow)

        let crop = SKCropNode()
        crop.zPosition = 1
        let face = ArtKit.block(material) ?? ArtKit.castleFace(material, enemy: enemy)
        let core = SKSpriteNode(texture: face)
        core.size = CGSize(width: 46, height: 40)
        core.color = SKColor(white: 0.55, alpha: 1)
        core.colorBlendFactor = 0.2
        core.zPosition = 0
        addChild(core)
        let sprite = SKSpriteNode(texture: face)
        sprite.size = CGSize(width: 46, height: 40)
        sprite.color = .white
        sprite.colorBlendFactor = 0
        skin = sprite
        crop.addChild(sprite)
        maskSprite.size = CGSize(width: 46, height: 40)
        crop.maskNode = maskSprite
        addChild(crop)
        paintMask(missing: 0)

        if roof, let texture = ArtKit.texture("roof") {
            let cap = SKSpriteNode(texture: texture)
            cap.size = CGSize(width: 44, height: 36)
            cap.position = CGPoint(x: 0, y: 30)
            cap.zPosition = 2
            addChild(cap)
        } else if roof {
            addChild(coneRoof())
        }

        soot.alpha = 0
        soot.zPosition = 3
        addChild(soot)
        let seeds = [(CGFloat(-16), CGFloat(8), CGFloat(10), CGFloat(-6)), (CGFloat(6), CGFloat(12), CGFloat(-8), CGFloat(-10)), (CGFloat(-4), CGFloat(-2), CGFloat(14), CGFloat(-14))]
        for seed in seeds {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: seed.0, y: seed.1))
            path.addLine(to: CGPoint(x: seed.2, y: seed.3))
            path.addLine(to: CGPoint(x: seed.2 * 0.2, y: seed.3 - 8))
            let line = SKShapeNode(path: path)
            line.strokeColor = SKColor(white: 0.05, alpha: 0.9)
            line.lineWidth = 2.4
            line.lineCap = .round
            line.isHidden = true
            line.zPosition = 4
            cracks.append(line)
            addChild(line)
        }
        let shownTier = max(1, min(3, tier))
        for index in 0..<shownTier {
            let pip = SKShapeNode(circleOfRadius: 2.3)
            pip.fillColor = shownTier == 3
                ? SKColor(red: 1, green: 0.82, blue: 0.28, alpha: 1)
                : SKColor(white: 0.95, alpha: 1)
            pip.strokeColor = SKColor(red: 0.2, green: 0.12, blue: 0.08, alpha: 1)
            pip.lineWidth = 0.8
            pip.position = CGPoint(x: CGFloat(index - 1) * 7, y: -17)
            pip.zPosition = 5
            addChild(pip)
        }
    }

    required init?(coder aDecoder: NSCoder) { nil }

    func showCrack() {
        presentHit()
    }

    func presentHit() {
        let ratio = maxHP > 0 ? CGFloat(max(0, hp)) / CGFloat(maxHP) : 0
        let missing = 1 - ratio
        paintMask(missing: missing)
        soot.alpha = min(0.22, missing * 0.3)
        let shown = missing > 0.08 ? Int((missing * CGFloat(cracks.count)).rounded(.up)) : 0
        for (index, line) in cracks.enumerated() {
            line.isHidden = index >= shown
            line.lineWidth = 2.2 + missing * 2.4
        }
        let worn = missing * 0.78
        skin?.color = SKColor(white: 0.2, alpha: 1)
        skin?.colorBlendFactor = min(0.5, worn)
    }

    private func paintMask(missing: CGFloat) {
        let size = CGSize(width: 108, height: 92)
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            guard missing > 0.04 else { return }
            ctx.cgContext.setBlendMode(.destinationOut)
            let bites = [
                CGPoint(x: 54, y: 46),
                CGPoint(x: 30, y: 64),
                CGPoint(x: 78, y: 34),
                CGPoint(x: 22, y: 28),
                CGPoint(x: 70, y: 70),
                CGPoint(x: 40, y: 18)
            ]
            let count = min(bites.count, max(1, Int((missing * CGFloat(bites.count)).rounded(.up))))
            for index in 0..<count {
                let radius = (16 + CGFloat(index) * 6) * (0.45 + missing)
                let spot = bites[index]
                ctx.cgContext.fillEllipse(in: CGRect(x: spot.x - radius, y: spot.y - radius, width: radius * 2, height: radius * 2))
            }
        }
        maskSprite.texture = SKTexture(image: image)
        maskSprite.size = CGSize(width: 46, height: 40)
    }

    func openWindow(showingHero: Bool) {
        childNode(withName: "window")?.removeFromParent()
        let root = SKNode()
        root.name = "window"
        root.zPosition = 6
        root.position = CGPoint(x: 0, y: 4)
        let hole = SKShapeNode(rectOf: CGSize(width: 22, height: 18), cornerRadius: 3)
        hole.fillColor = SKColor(red: 0.10, green: 0.12, blue: 0.16, alpha: 1)
        hole.strokeColor = SKColor(red: 0.42, green: 0.24, blue: 0.10, alpha: 1)
        hole.lineWidth = 3
        root.addChild(hole)
        if showingHero {
            let sill = SKSpriteNode(color: SKColor(red: 0.55, green: 0.32, blue: 0.14, alpha: 1), size: CGSize(width: 24, height: 4))
            sill.position = CGPoint(x: 0, y: -10)
            root.addChild(sill)
        } else {
            let shutter = SKShapeNode(rectOf: CGSize(width: 16, height: 14), cornerRadius: 2)
            shutter.fillColor = SKColor(red: 0.62, green: 0.38, blue: 0.16, alpha: 1)
            shutter.strokeColor = SKColor(red: 0.28, green: 0.14, blue: 0.06, alpha: 1)
            shutter.lineWidth = 1.5
            root.addChild(shutter)
        }
        addChild(root)
    }

    private func coneRoof() -> SKNode {
        let root = SKNode()
        root.zPosition = 2
        root.position = CGPoint(x: 0, y: 8)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -22, y: 8))
        path.addLine(to: CGPoint(x: 0, y: 36))
        path.addLine(to: CGPoint(x: 22, y: 8))
        path.closeSubpath()
        let cone = SKShapeNode(path: path)
        cone.fillColor = SKColor(red: 0.33, green: 0.58, blue: 0.92, alpha: 1)
        cone.strokeColor = SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1)
        cone.lineWidth = 2.5
        cone.lineJoin = .round
        root.addChild(cone)
        let shade = CGMutablePath()
        shade.move(to: CGPoint(x: 1, y: 34))
        shade.addLine(to: CGPoint(x: 20, y: 10))
        shade.addLine(to: CGPoint(x: 1, y: 10))
        shade.closeSubpath()
        let dark = SKShapeNode(path: shade)
        dark.fillColor = SKColor(red: 0.18, green: 0.40, blue: 0.74, alpha: 1)
        dark.strokeColor = .clear
        root.addChild(dark)
        return root
    }

    private func battlement() -> SKNode {
        let root = SKNode()
        root.zPosition = 2
        let stone = SKColor(red: 0.90, green: 0.91, blue: 0.93, alpha: 1)
        let ink = SKColor(red: 0.10, green: 0.09, blue: 0.12, alpha: 1)
        for x in [CGFloat(-14), 0, 14] {
            let merlon = SKShapeNode(rectOf: CGSize(width: 10, height: 8), cornerRadius: 1)
            merlon.fillColor = stone
            merlon.strokeColor = ink
            merlon.lineWidth = 1.6
            merlon.position = CGPoint(x: x, y: 22)
            root.addChild(merlon)
        }
        return root
    }
}

final class TankNode: SKNode {
    let side: BattleSide
    let reinforce: Int
    let look: TankLook
    let spire: Bool
    private(set) var blocks: [BlockPiece] = []
    private(set) var wheels: [SKSpriteNode] = []
    var immobilizedTurns = 0
    var moveAnchorX: CGFloat = 0

    private(set) var roster: [CrewMember] = []
    private var fortMaxHP = 1

    var castleFraction: CGFloat {
        let current = blocks.reduce(0) { $0 + max(0, $1.hp) }
        return CGFloat(current) / CGFloat(max(fortMaxHP, 1))
    }

    var livingCrew: [CrewMember] {
        roster.filter { !$0.fallen }
    }

    func setCover(solid: Bool) {
        _ = solid
        for block in blocks {
            block.alpha = 1
        }
        for crew in roster where !crew.fallen {
            if let home = blocks.first(where: { $0.crew === crew }) {
                crew.isHidden = side == .enemy
                crew.zPosition = home.zPosition + (side == .player ? 0.4 : -0.35)
            } else {
                crew.isHidden = false
            }
        }
    }

    var defeated: Bool {
        blocks.isEmpty
    }

    init(side: BattleSide, layout: [FortBlock], reinforce: Int, heroes: [HeroKind], ranks: [HeroKind: Int] = [:], look: TankLook, crewHP: Int, spire: Bool) {
        self.side = side
        self.reinforce = reinforce
        self.look = look
        self.spire = spire
        super.init()
        build(layout: layout.isEmpty ? FortBlock.starter : layout, heroes: heroes, ranks: ranks, crewHP: crewHP)
    }

    required init?(coder aDecoder: NSCoder) { nil }

    func bob(_ time: TimeInterval) {
        for crew in livingCrew {
            let phase = CGFloat(time) * 3.2 + (crew.kind.usesHelmet ? 0 : 1.4)
            crew.position.y = crew.homeY + sin(phase) * 1.2
        }
    }

    func spinWheels(by dx: CGFloat) {
        let turn = -dx / 16
        for wheel in wheels {
            wheel.zRotation += turn
        }
    }

    func crew(at point: CGPoint, in scene: SKScene) -> CrewMember? {
        livingCrew.first { crew in
            let center = scene.convert(crew.position, from: crew.parent ?? self)
            let rect = CGRect(x: center.x - 20, y: center.y, width: 40, height: crew.bodyHeight)
            return rect.contains(point)
        }
    }

    func block(at point: CGPoint, in scene: SKScene) -> BlockPiece? {
        if let crew = crew(at: point, in: scene), let block = blocks.first(where: { $0.crew === crew }) {
            return block
        }
        let direct = blocks.filter { block in
            let center = scene.convert(block.position, from: self)
            let rect = CGRect(x: center.x - 36, y: center.y - 28, width: 72, height: 60)
            return rect.contains(point)
        }.max { $0.row < $1.row }
        if let direct { return direct }
        return blocks.min { lhs, rhs in
            let left = scene.convert(lhs.position, from: self)
            let right = scene.convert(rhs.position, from: self)
            return hypot(left.x - point.x, left.y - point.y) < hypot(right.x - point.x, right.y - point.y)
        }.flatMap { block in
            let center = scene.convert(block.position, from: self)
            return hypot(center.x - point.x, center.y - point.y) < 52 ? block : nil
        }
    }

    func highlight(_ kind: HeroKind?) {
        for crew in livingCrew {
            crew.alpha = kind == nil || crew.kind == kind ? 1 : 0.4
            crew.childNode(withName: "picked")?.removeFromParent()
            if crew.kind == kind {
                let ring = SKShapeNode(circleOfRadius: 16)
                ring.fillColor = .clear
                ring.strokeColor = Poster.playerGold
                ring.lineWidth = 3
                ring.position = CGPoint(x: 0, y: 18)
                ring.zPosition = 8
                ring.name = "picked"
                crew.addChild(ring)
            }
        }
    }

    func wheel(at point: CGPoint, in scene: SKScene) -> SKSpriteNode? {
        wheels.first { wheel in
            let center = scene.convert(wheel.position, from: self)
            return hypot(center.x - point.x, center.y - point.y) < 22
        }
    }

    func muzzle(of crew: CrewMember, in scene: SKScene) -> CGPoint {
        let origin = scene.convert(crew.position, from: crew.parent ?? self)
        let scale = crew.xScale
        let reach: CGFloat = (crew.kind.wideShot ? 16 : 18) * scale
        return CGPoint(
            x: origin.x + cos(crew.aim) * reach,
            y: origin.y + crew.bodyHeight * 0.55 * scale + sin(crew.aim) * reach
        )
    }

    func damageBlock(_ block: BlockPiece, amount: Int) -> Bool {
        guard amount > 0, blocks.contains(where: { $0 === block }) else { return false }
        block.hp -= amount
        block.presentHit()
        if block.hp <= 0 {
            let cracked = neighbors(of: block).filter { $0.hp < $0.maxHP }
            destroy(block)
            collapseLoose()
            for neighbor in cracked where blocks.contains(where: { $0 === neighbor }) {
                neighbor.hp -= 29 + (neighbor.column * 11 + neighbor.row * 7) % 23
                if neighbor.hp <= 0 {
                    destroy(neighbor)
                } else {
                    neighbor.presentHit()
                }
            }
            return true
        }
        block.showCrack()
        block.run(.sequence([
            .moveBy(x: side.facing * -4, y: 0, duration: 0.04),
            .moveBy(x: side.facing * 4, y: 0, duration: 0.04)
        ]))
        return false
    }

    func splash(around block: BlockPiece, amount: Int) {
        for neighbor in neighbors(of: block) where blocks.contains(where: { $0 === neighbor }) && neighbor.hp > 1 {
            let chip = max(23, amount + (neighbor.column * 5 - neighbor.row * 3))
            _ = damageBlock(neighbor, amount: chip)
        }
    }

    @discardableResult
    func repairOne() -> Bool {
        guard let block = blocks.filter({ $0.hp < $0.maxHP }).max(by: { ($0.maxHP - $0.hp) < ($1.maxHP - $1.hp) }) else {
            return false
        }
        block.hp = min(block.maxHP, block.hp + max(180, block.maxHP / 4))
        block.presentHit()
        return true
    }

    func collapseLoose() {
        var guardCount = 0
        var falling = true
        while falling && guardCount < 4 {
            falling = false
            guardCount += 1
            let loose = blocks.filter { block in
                block.row > 0 && !blocks.contains { $0.column == block.column && $0.row == block.row - 1 }
            }
            if loose.isEmpty { break }
            falling = true
            for block in loose where blocks.contains(where: { $0 === block }) {
                destroy(block)
            }
        }
    }

    func damageCrew(_ crew: CrewMember, amount: Int, push: CGVector = CGVector(dx: 1, dy: 0.35)) -> Bool {
        guard !crew.fallen, amount > 0 else { return false }
        crew.hp -= amount
        if crew.hp <= 0 {
            fell(crew, push: push)
            return true
        }
        crew.refreshHP()
        return false
    }

    func breakWheel(_ wheel: SKSpriteNode) {
        wheel.color = SKColor(white: 0.35, alpha: 1)
        wheel.colorBlendFactor = 0.75
        immobilizedTurns = max(immobilizedTurns, 1)
    }

    func slotPoint(column: Int, row: Int) -> CGPoint {
        FortGrid.point(column: column, row: row)
    }

    private func build(layout: [FortBlock], heroes: [HeroKind], ranks: [HeroKind: Int], crewHP: Int) {
        let span = layout.filter { $0.row == 0 }
        let minColumn = span.map(\.column).min() ?? 1
        let maxColumn = span.map(\.column).max() ?? 3
        let width = max(FortGrid.strideX, CGFloat(maxColumn - minColumn + 1) * FortGrid.strideX)
        let banner = side == .player ? Poster.playerGold : Poster.enemyBlue
        let groundShadow = Poster.shadowEllipse(width: width + 36, height: 16)
        groundShadow.position = CGPoint(x: 0, y: 2)
        groundShadow.zPosition = -2
        addChild(groundShadow)
        addHull(minColumn: minColumn, maxColumn: maxColumn)

        let defaultAim: CGFloat = side == .player ? 0.55 : .pi - 0.55
        let tint = side == .player
            ? SKColor(red: 0.64, green: 0.28, blue: 0.20, alpha: 1)
            : Poster.enemyBlue
        for cell in layout {
            addRoom(column: cell.column, row: cell.row)
            let tops = Dictionary(grouping: layout, by: \.column).mapValues { cells in
                cells.map(\.row).max() ?? 0
            }
            let isTop = cell.row == (tops[cell.column] ?? cell.row)
            let leftTop = tops[cell.column - 1] ?? -1
            let rightTop = tops[cell.column + 1] ?? -1
            let roof = isTop && cell.row > leftTop && cell.row > rightTop
            let block = BlockPiece(
                column: cell.column,
                row: cell.row,
                hp: cell.material.combatHP + max(0, cell.tier - 1) * 80 + reinforce * 70,
                material: cell.material,
                enemy: side == .enemy,
                roof: roof,
                tier: cell.tier
            )
            block.position = slotPoint(column: cell.column, row: cell.row)
            block.zPosition = CGFloat(cell.row) + 1
            blocks.append(block)
            addChild(block)
            if let kind = cell.hero {
                let bonus = (ranks[kind] ?? 1) >= 4 ? 1 : 0
                let crew = CrewMember(kind: kind, maxHP: crewHP + bonus, tint: tint, banner: banner, accent: kind.accent, aim: defaultAim, facing: side.facing, rank: ranks[kind] ?? 1)
                seatCrew(crew, on: block)
            }
        }
        if !blocks.contains(where: { $0.crew != nil }), let kind = heroes.first, let seat = blocks.max(by: { $0.row < $1.row }) {
            let crew = CrewMember(kind: kind, maxHP: crewHP, tint: tint, banner: banner, accent: kind.accent, aim: defaultAim, facing: side.facing)
            seatCrew(crew, on: seat)
        }
        fortMaxHP = max(1, blocks.reduce(0) { $0 + $1.maxHP })
        addWheels(width: width)

        if look == .plated || look == .luxury, let seat = blocks.max(by: { $0.position.y < $1.position.y }) {
            let flag = pennant()
            flag.position = CGPoint(x: 8, y: 18)
            flag.zPosition = 3
            seat.addChild(flag)
        }
    }

    private func seats() -> [BlockPiece] {
        blocks.sorted { lhs, rhs in
            if lhs.row != rhs.row { return lhs.row > rhs.row }
            if side == .player { return lhs.column > rhs.column }
            return lhs.column < rhs.column
        }
    }

    private func addRoom(column: Int, row: Int) {
        let room = SKNode()
        room.position = slotPoint(column: column, row: row)
        room.zPosition = CGFloat(row) + 0.15
        let wall = SKSpriteNode(color: SKColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1), size: CGSize(width: 50, height: 42))
        room.addChild(wall)
        let mortar = SKColor(white: 0.16, alpha: 0.9)
        for course in [-14, -4, 6, 16] {
            let line = SKSpriteNode(color: mortar, size: CGSize(width: 50, height: 1))
            line.position = CGPoint(x: 0, y: CGFloat(course))
            room.addChild(line)
        }
        let stagger = row.isMultiple(of: 2) ? 0 : 12
        for joint in stride(from: -24, through: 24, by: 16) {
            let brick = SKSpriteNode(color: mortar, size: CGSize(width: 1, height: 9))
            brick.position = CGPoint(x: CGFloat(joint + stagger), y: 1)
            room.addChild(brick)
        }
        addChild(room)
    }

    private func woodPerch() -> SKSpriteNode {
        let plank = SKSpriteNode(color: SKColor(red: 0.62, green: 0.38, blue: 0.16, alpha: 1), size: CGSize(width: 34, height: 8))
        if let texture = ArtKit.texture("block-wood") {
            plank.texture = texture
            plank.color = SKColor(red: 0.72, green: 0.46, blue: 0.2, alpha: 1)
            plank.colorBlendFactor = 0.25
        }
        let lip = SKSpriteNode(color: SKColor(red: 0.28, green: 0.14, blue: 0.06, alpha: 1), size: CGSize(width: 34, height: 3))
        lip.position = CGPoint(x: 0, y: -4)
        plank.addChild(lip)
        return plank
    }

    private func addHull(minColumn: Int, maxColumn: Int) {
        let left = FortGrid.point(column: minColumn, row: 0).x - 28
        let right = FortGrid.point(column: maxColumn, row: 0).x + 28
        let bedWidth = max(right - left, FortGrid.strideX + 28)
        let mid = (left + right) / 2
        let ink = SKColor(red: 0.16, green: 0.08, blue: 0.04, alpha: 1)
        let bed = SKShapeNode(rectOf: CGSize(width: bedWidth, height: 30), cornerRadius: 8)
        bed.fillColor = SKColor(red: 0.66, green: 0.40, blue: 0.18, alpha: 1)
        bed.strokeColor = ink
        bed.lineWidth = 3
        bed.position = CGPoint(x: mid, y: 16)
        bed.zPosition = 0.15
        addChild(bed)
        for index in 0..<4 {
            let grain = SKSpriteNode(color: SKColor(red: 0.42, green: 0.22, blue: 0.08, alpha: 0.55), size: CGSize(width: bedWidth - 18, height: 2))
            grain.position = CGPoint(x: mid, y: 8 + CGFloat(index) * 6)
            grain.zPosition = 0.16
            addChild(grain)
        }
        let rail = SKShapeNode(rectOf: CGSize(width: bedWidth + 10, height: 8), cornerRadius: 3)
        rail.fillColor = SKColor(red: 0.82, green: 0.56, blue: 0.28, alpha: 1)
        rail.strokeColor = ink
        rail.lineWidth = 2
        rail.position = CGPoint(x: mid, y: 30)
        rail.zPosition = 0.2
        addChild(rail)
    }

    private func addWheels(width: CGFloat) {
        var spots = [-width * 0.32, width * 0.32]
        if blocks.filter({ $0.row == 0 }).count >= 4 {
            spots.insert(0, at: 1)
        }
        for spot in spots {
            let wheelShadow = Poster.shadowEllipse(width: 24, height: 7)
            wheelShadow.position = CGPoint(x: spot, y: -2)
            wheelShadow.zPosition = -1
            addChild(wheelShadow)
            let wheel: SKSpriteNode
            if let texture = ArtKit.texture("wheel") {
                wheel = SKSpriteNode(texture: texture)
                wheel.size = CGSize(width: 30, height: 30)
            } else {
                wheel = SKSpriteNode(color: SKColor(white: 0.16, alpha: 1), size: CGSize(width: 26, height: 26))
            }
            wheel.position = CGPoint(x: spot, y: 0)
            wheels.append(wheel)
            addChild(wheel)
        }
    }

    private var stoneColor: SKColor {
        let lift: CGFloat = look == .plain ? 0 : 0.04
        if side == .player {
            return SKColor(red: 0.78 + lift, green: 0.46 + lift, blue: 0.34, alpha: 1)
        }
        return SKColor(red: 0.50 + lift, green: 0.56 + lift, blue: 0.66, alpha: 1)
    }

    private func pennant() -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: 16, y: 4))
        path.addLine(to: CGPoint(x: 0, y: 9))
        path.closeSubpath()
        let flag = SKShapeNode(path: path)
        flag.fillColor = side == .player ? Poster.playerGold : Poster.enemyBlue
        flag.strokeColor = Poster.ink
        flag.lineWidth = Poster.line
        return flag
    }

    private func neighbors(of block: BlockPiece) -> [BlockPiece] {
        blocks.filter { abs($0.column - block.column) + abs($0.row - block.row) == 1 }
    }

    private func seatCrew(_ crew: CrewMember, on block: BlockPiece) {
        crew.position = CGPoint(x: block.position.x, y: block.position.y - 6)
        block.openWindow(showingHero: side == .player)
        crew.homeY = crew.position.y
        crew.zPosition = block.zPosition + (side == .player ? 0.4 : -0.35)
        block.crew = crew
        roster.append(crew)
        addChild(crew)
        let plank = woodPerch()
        plank.position = CGPoint(x: block.position.x, y: crew.position.y - 1)
        plank.zPosition = crew.zPosition - 0.08
        addChild(plank)
        crew.perch = plank
        if side == .enemy {
            crew.isHidden = true
            plank.isHidden = true
        }
    }

    private func destroy(_ block: BlockPiece) {
        let column = block.column
        let crew = block.crew
        blocks.removeAll { $0 === block }
        block.crew = nil
        if let crew, !crew.fallen {
            crew.isHidden = false
            crew.zPosition = CGFloat(block.row) + 0.7
            crew.perch?.isHidden = false
            crew.perch?.zPosition = crew.zPosition - 0.08
        }
        let fly = side.facing * CGFloat.random(in: 18...42)
        block.run(.sequence([
            .group([
                .moveBy(x: fly, y: 36, duration: 0.22),
                .rotate(byAngle: side.facing * 1.2, duration: 0.22),
                .fadeOut(withDuration: 0.22)
            ]),
            .removeFromParent()
        ]))
    }

    private func fell(_ crew: CrewMember, push: CGVector) {
        crew.fallen = true
        crew.hp = 0
        crew.refreshHP()
        crew.isHidden = false
        crew.zPosition = 48

        let speed = max(1, hypot(push.dx, push.dy))
        var dx = push.dx / speed
        let dy = push.dy / speed
        if abs(dx) < 0.25 {
            dx = side == .player ? -1 : 1
        }
        let launch = CGVector(
            dx: dx * CGFloat.random(in: 110...170),
            dy: max(40, dy * 50) + CGFloat.random(in: 90...140)
        )
        let spin = (dx >= 0 ? 1 : -1) * CGFloat.random(in: 5.5...8.5)
        let start = crew.position
        let flight: TimeInterval = 0.9
        let origin = CGPoint(x: start.x, y: start.y + crew.bodyHeight * 0.55)
        sprayBlood(at: origin, direction: CGVector(dx: dx, dy: max(0.2, dy)))
        trailBlood(from: start, launch: launch)

        crew.run(.sequence([
            .customAction(withDuration: flight) { node, elapsed in
                let p = CGFloat(elapsed / flight)
                node.position = CGPoint(
                    x: start.x + launch.dx * p,
                    y: start.y + launch.dy * p - 260 * p * p
                )
                node.zRotation = spin * p
                node.alpha = p < 0.72 ? 1 : max(0, 1 - (p - 0.72) / 0.28)
            },
            .removeFromParent()
        ]))
    }

    private func sprayBlood(at origin: CGPoint, direction: CGVector) {
        let splash = SKShapeNode(ellipseOf: CGSize(width: 28, height: 16))
        splash.fillColor = SKColor(red: 0.72, green: 0.06, blue: 0.08, alpha: 0.95)
        splash.strokeColor = .clear
        splash.position = origin
        splash.zPosition = 46
        splash.setScale(0.25)
        addChild(splash)
        splash.run(.sequence([
            .group([
                .scale(to: 1.35, duration: 0.08),
                .fadeAlpha(to: 0.9, duration: 0.08)
            ]),
            .group([
                .scale(to: 1.7, duration: 0.16),
                .fadeOut(withDuration: 0.16)
            ]),
            .removeFromParent()
        ]))

        let stain = SKShapeNode(ellipseOf: CGSize(width: 18, height: 8))
        stain.fillColor = SKColor(red: 0.48, green: 0.04, blue: 0.06, alpha: 0.8)
        stain.strokeColor = .clear
        stain.position = CGPoint(x: origin.x + direction.dx * 6, y: origin.y - 10)
        stain.zPosition = 6
        stain.xScale = 0.4
        addChild(stain)
        stain.run(.sequence([
            .scaleX(to: 1.6, duration: 0.14),
            .wait(forDuration: 1.1),
            .fadeOut(withDuration: 0.45),
            .removeFromParent()
        ]))

        let aim = atan2(direction.dy, direction.dx)
        for index in 0..<7 {
            let streak = SKShapeNode(rectOf: CGSize(width: CGFloat.random(in: 12...26), height: 2.4), cornerRadius: 1)
            streak.fillColor = SKColor(red: 0.82, green: 0.08, blue: 0.1, alpha: 0.95)
            streak.strokeColor = .clear
            streak.position = origin
            streak.zRotation = aim + CGFloat(index - 3) * 0.16 + CGFloat.random(in: -0.08...0.08)
            streak.zPosition = 47
            addChild(streak)
            let travel = CGFloat.random(in: 28...72)
            streak.run(.sequence([
                .group([
                    .moveBy(x: cos(streak.zRotation) * travel, y: sin(streak.zRotation) * travel, duration: 0.16),
                    .fadeOut(withDuration: 0.22)
                ]),
                .removeFromParent()
            ]))
        }

        for index in 0..<18 {
            let wide = CGFloat.random(in: 3...9)
            let tall = CGFloat.random(in: 4...12)
            let drop = SKShapeNode(ellipseOf: CGSize(width: wide, height: tall))
            drop.fillColor = index % 4 == 0
                ? SKColor(red: 0.42, green: 0.02, blue: 0.05, alpha: 1)
                : SKColor(red: 0.86, green: 0.1, blue: 0.12, alpha: 1)
            drop.strokeColor = .clear
            drop.position = origin
            drop.zPosition = 49
            addChild(drop)
            let spread = CGFloat.random(in: -0.85...0.85)
            let reach = CGFloat.random(in: 40...130)
            let vx = direction.dx * reach + cos(aim + spread) * 24
            let vy = abs(direction.dy) * reach * 0.45 + CGFloat.random(in: 24...96)
            let life = TimeInterval.random(in: 0.42...0.78)
            let from = origin
            drop.run(.sequence([
                .customAction(withDuration: life) { node, elapsed in
                    let p = CGFloat(elapsed / life)
                    node.position = CGPoint(
                        x: from.x + vx * p,
                        y: from.y + vy * p - 240 * p * p
                    )
                    node.zRotation = spread + p * 2
                    node.alpha = p < 0.55 ? 1 : max(0, 1 - (p - 0.55) / 0.45)
                    node.setScale(max(0.35, 1 - p * 0.4))
                },
                .removeFromParent()
            ]))
        }
    }

    private func trailBlood(from start: CGPoint, launch: CGVector) {
        for step in 1...5 {
            let p = CGFloat(step) / 6
            let drop = SKShapeNode(ellipseOf: CGSize(width: CGFloat.random(in: 4...7), height: CGFloat.random(in: 5...8)))
            drop.fillColor = SKColor(red: 0.75, green: 0.07, blue: 0.09, alpha: 0.95)
            drop.strokeColor = .clear
            drop.position = CGPoint(
                x: start.x + launch.dx * p,
                y: start.y + launch.dy * p - 260 * p * p + 12
            )
            drop.alpha = 0
            drop.zPosition = 45
            addChild(drop)
            drop.run(.sequence([
                .wait(forDuration: TimeInterval(p) * 0.72),
                .fadeIn(withDuration: 0.02),
                .group([
                    .moveBy(x: CGFloat.random(in: -6...6), y: -18, duration: 0.32),
                    .fadeOut(withDuration: 0.32)
                ]),
                .removeFromParent()
            ]))
        }
    }
}
