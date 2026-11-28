import Foundation
import SpriteKit

enum FortGrid {
    static let columns = 5
    static let rows = 4
    static let strideX: CGFloat = 46
    static let strideY: CGFloat = 40

    static func point(column: Int, row: Int) -> CGPoint {
        CGPoint(x: CGFloat(column - 2) * strideX, y: 30 + CGFloat(row) * strideY)
    }
}

enum FortMaterial: String, CaseIterable {
    case wood
    case stone
    case iron

    var title: String {
        switch self {
        case .wood: return "木材"
        case .stone: return "石材"
        case .iron: return "钢材"
        }
    }

    var blurb: String {
        switch self {
        case .wood: return "便宜，一炮就裂"
        case .stone: return "多扛一炮"
        case .iron: return "最扛打，花钱"
        }
    }

    var hitPoints: Int {
        switch self {
        case .wood: return 1
        case .stone: return 2
        case .iron: return 3
        }
    }

    var combatHP: Int {
        switch self {
        case .wood: return 500
        case .stone: return 700
        case .iron: return 900
        }
    }

    var woodCost: Int {
        switch self {
        case .wood: return 8
        case .stone: return 4
        case .iron: return 2
        }
    }

    var coinCost: Int {
        switch self {
        case .wood: return 8
        case .stone: return 16
        case .iron: return 28
        }
    }

    var fill: SKColor {
        switch self {
        case .wood: return SKColor(red: 0.72, green: 0.48, blue: 0.30, alpha: 1)
        case .stone: return SKColor(red: 0.62, green: 0.58, blue: 0.52, alpha: 1)
        case .iron: return SKColor(red: 0.45, green: 0.50, blue: 0.56, alpha: 1)
        }
    }
}

struct FortBlock: Equatable {
    var column: Int
    var row: Int
    var material: FortMaterial
    var tier: Int = 1
    var hero: HeroKind? = nil

    static var starter: [FortBlock] {
        stacked(count: 3, material: .wood)
    }

    static func stacked(count: Int, material: FortMaterial) -> [FortBlock] {
        var cells: [FortBlock] = []
        var left = max(1, count)
        for row in 0..<FortGrid.rows where left > 0 {
            let take = min(FortGrid.columns, left)
            let start = (FortGrid.columns - take) / 2
            for column in start..<(start + take) {
                cells.append(FortBlock(column: column, row: row, material: material))
            }
            left -= take
        }
        return cells
    }

    static func parse(_ raw: String) -> [FortBlock] {
        raw.split(separator: ";").compactMap { piece in
            let parts = piece.split(separator: ",").map(String.init)
            guard parts.count >= 3,
                  let column = Int(parts[0]),
                  let row = Int(parts[1]),
                  let material = FortMaterial(rawValue: parts[2]),
                  (0..<FortGrid.columns).contains(column),
                  (0..<FortGrid.rows).contains(row) else { return nil }
            let tier = parts.count >= 4 ? max(1, min(3, Int(parts[3]) ?? 1)) : 1
            let hero = parts.count >= 5 && parts[4] != "-" ? HeroKind.migrated(parts[4]) : nil
            return FortBlock(column: column, row: row, material: material, tier: tier, hero: hero)
        }
    }

    static func store(_ blocks: [FortBlock]) -> String {
        blocks.map { "\($0.column),\($0.row),\($0.material.rawValue),\($0.tier),\($0.hero?.rawValue ?? "-")" }.joined(separator: ";")
    }
}

enum HeroKind: String, CaseIterable {
    case breaker
    case ranger
    case alchemist
    case frost
    case cannon
    case warden
    case mender
    case thunder

    var name: String {
        switch self {
        case .breaker: return "野猪"
        case .ranger: return "灰狼"
        case .alchemist: return "血蝠"
        case .frost: return "雪枭"
        case .cannon: return "铁犀"
        case .warden: return "狮卫"
        case .mender: return "灵狐"
        case .thunder: return "鬼火"
        }
    }

    var skillName: String {
        switch self {
        case .breaker: return "溅射破墙"
        case .ranger: return "点杀"
        case .alchemist: return "灼烧"
        case .frost: return "冻结"
        case .cannon: return "重炮"
        case .warden: return "护卫光环"
        case .mender: return "修补"
        case .thunder: return "雷击"
        }
    }

    var skillDetail: String {
        switch self {
        case .breaker: return "打墙，并震裂旁边一块"
        case .ranger: return "专打人，墙会弹开"
        case .alchemist: return "命中后再灼一层"
        case .frost: return "打中就让对方下一轮不能开车"
        case .cannon: return "慢而重，石墙也能一炮打穿"
        case .warden: return "在车上时，队友少挨一点伤害"
        case .mender: return "开火时修好自己一块裂砖"
        case .thunder: return "人和砖一起挨，旁边也震"
        }
    }

    var recruitCost: Int {
        switch self {
        case .breaker: return 0
        case .ranger: return 20
        case .alchemist: return 26
        case .frost: return 32
        case .cannon: return 40
        case .warden: return 48
        case .mender: return 56
        case .thunder: return 68
        }
    }

    var usesHelmet: Bool {
        switch self {
        case .breaker, .cannon, .warden, .thunder: return true
        case .ranger, .alchemist, .frost, .mender: return false
        }
    }

    var wideShot: Bool {
        self == .ranger || self == .thunder
    }

    var heavyBlast: Bool {
        self == .cannon || self == .breaker || self == .thunder
    }

    var gradeTitle: String {
        switch self {
        case .breaker, .ranger: return "普通"
        case .alchemist, .frost, .cannon: return "稀有"
        case .warden, .mender, .thunder: return "精锐"
        }
    }

    func combatSheet(rank: Int) -> (health: Int, power: Int, person: Int, wall: Int, shots: Int) {
        let safe = max(1, rank)
        let power = 8 + safe * 3
        let personBonus = safe >= 3 ? 8 : 0
        let wallBonus = safe >= 5 ? 6 : 0
        switch self {
        case .breaker: return (400, power, 72 + personBonus, 48 + wallBonus, 1)
        case .ranger: return (400, power, 96 + personBonus, 12, 1)
        case .alchemist: return (400, power, 64 + personBonus, 36 + wallBonus, 1)
        case .frost: return (400, power, 58 + personBonus, 30 + wallBonus, 1)
        case .cannon: return (400, power, 80 + personBonus, 70 + wallBonus, 1)
        case .warden: return (400, power, 50 + personBonus, 8, 1)
        case .mender: return (400, power, 44 + personBonus, 6, 1)
        case .thunder: return (400, power, 68 + personBonus, 40 + wallBonus, 3)
        }
    }

    func nextGain(rank: Int) -> (power: Int, person: Int, wall: Int) {
        guard rank < 10 else { return (0, 0, 0) }
        let person = rank < 3 && rank + 1 >= 3 ? 8 : 0
        let wall = rank < 5 && rank + 1 >= 5 ? 6 : 0
        return (3, person, wall)
    }

    var accent: SKColor {
        switch self {
        case .breaker: return SKColor(red: 0.86, green: 0.42, blue: 0.16, alpha: 1)
        case .ranger: return SKColor(red: 0.34, green: 0.62, blue: 0.32, alpha: 1)
        case .alchemist: return SKColor(red: 0.58, green: 0.28, blue: 0.70, alpha: 1)
        case .frost: return SKColor(red: 0.38, green: 0.70, blue: 0.84, alpha: 1)
        case .cannon: return SKColor(red: 0.70, green: 0.26, blue: 0.22, alpha: 1)
        case .warden: return SKColor(red: 0.78, green: 0.60, blue: 0.24, alpha: 1)
        case .mender: return SKColor(red: 0.30, green: 0.62, blue: 0.56, alpha: 1)
        case .thunder: return SKColor(red: 0.93, green: 0.74, blue: 0.20, alpha: 1)
        }
    }

    func heroDamage(rank: Int) -> Int {
        let bonus = rank >= 3 ? 1 : 0
        switch self {
        case .ranger: return 2 + bonus
        default: return 1 + bonus
        }
    }

    func blockDamage(rank: Int, reinforce: Int) -> Int {
        let bonus = rank >= 5 ? 1 : 0
        switch self {
        case .breaker: return 1 + reinforce + bonus
        case .cannon: return 2 + reinforce + bonus
        case .ranger, .warden, .mender: return 0
        default: return 1 + bonus
        }
    }

    static func migrated(_ raw: String) -> HeroKind? {
        switch raw {
        case "gunner": return .breaker
        case "scatter": return .ranger
        default: return HeroKind(rawValue: raw)
        }
    }
}

/// What you own stays until you spend it. A battle only spends the layout you already built.
final class ProgressStore {
    var xp = 0
    var coins = 0
    var wood = 20
    var trophies = 0
    var stars = 0
    var reinforce = 0
    var driveRange = 0
    var driveSpeed = 0
    var owned: [HeroKind] = [.breaker]
    var fielded: [HeroKind] = [.breaker]
    var ranks: [HeroKind: Int] = [.breaker: 1]
    var cards: [HeroKind: Int] = [:]
    var layout: [FortBlock] = FortBlock.starter
    var buildMaterial: FortMaterial = .wood
    var hasSpire = false
    var round = 1
    var lastCard = ""

    private let defaults = UserDefaults.standard

    var blocks: Int { layout.count }

    var seats: Int { min(8, max(1, layout.count)) }

    func load() {
        let ready = defaults.bool(forKey: "brickfort.rulesV2")
        coins = defaults.integer(forKey: "brickfort.coins")
        trophies = defaults.integer(forKey: "brickfort.trophies")
        round = max(1, defaults.integer(forKey: "brickfort.round"))
        if ready {
            xp = defaults.integer(forKey: "brickfort.xp")
            reinforce = max(0, defaults.integer(forKey: "brickfort.reinforce"))
            driveRange = min(4, max(0, defaults.integer(forKey: "brickfort.driveRange")))
            driveSpeed = min(4, max(0, defaults.integer(forKey: "brickfort.driveSpeed")))
            hasSpire = defaults.bool(forKey: "brickfort.spire")
            stars = defaults.integer(forKey: "brickfort.stars")
            if defaults.object(forKey: "brickfort.wood") == nil {
                wood = 20
            } else {
                wood = defaults.integer(forKey: "brickfort.wood")
            }
            if let raw = defaults.string(forKey: "brickfort.layout"), !raw.isEmpty {
                let parsed = FortBlock.parse(raw)
                layout = parsed.isEmpty ? FortBlock.starter : parsed
            } else {
                let count = max(3, defaults.integer(forKey: "brickfort.blocks"))
                layout = FortBlock.stacked(count: min(15, count), material: .wood)
            }
            if let material = FortMaterial(rawValue: defaults.string(forKey: "brickfort.material") ?? "") {
                buildMaterial = material
            }
            let ownedRaw = defaults.string(forKey: "brickfort.owned") ?? defaults.string(forKey: "brickfort.crew") ?? "breaker"
            owned = Self.heroList(ownedRaw)
            if owned.isEmpty { owned = [.breaker] }
            let fieldRaw = defaults.string(forKey: "brickfort.field") ?? ownedRaw
            fielded = Self.heroList(fieldRaw).filter { owned.contains($0) }
            if fielded.isEmpty { fielded = [owned[0]] }
            stampHeroesIfNeeded()
            trimFielded()
            ranks = Self.intMap(defaults.string(forKey: "brickfort.ranks") ?? "")
            cards = Self.intMap(defaults.string(forKey: "brickfort.cards") ?? "")
            for hero in owned where ranks[hero] == nil { ranks[hero] = 1 }
        } else {
            let legacyPower = defaults.integer(forKey: "brickfort.power")
            if legacyPower > 1 { coins += (legacyPower - 1) * 5 }
            xp = 0
            wood = 20
            reinforce = 0
            owned = [.breaker]
            fielded = [.breaker]
            ranks = [.breaker: 1]
            layout = FortBlock.starter
            stampHeroesIfNeeded()
            defaults.set(true, forKey: "brickfort.rulesV2")
            save()
        }
    }

    func save() {
        defaults.set(xp, forKey: "brickfort.xp")
        defaults.set(coins, forKey: "brickfort.coins")
        defaults.set(wood, forKey: "brickfort.wood")
        defaults.set(trophies, forKey: "brickfort.trophies")
        defaults.set(stars, forKey: "brickfort.stars")
        defaults.set(layout.count, forKey: "brickfort.blocks")
        defaults.set(reinforce, forKey: "brickfort.reinforce")
        defaults.set(driveRange, forKey: "brickfort.driveRange")
        defaults.set(driveSpeed, forKey: "brickfort.driveSpeed")
        defaults.set(owned.map(\.rawValue).joined(separator: ","), forKey: "brickfort.owned")
        defaults.set(fielded.map(\.rawValue).joined(separator: ","), forKey: "brickfort.field")
        defaults.set(FortBlock.store(layout), forKey: "brickfort.layout")
        defaults.set(buildMaterial.rawValue, forKey: "brickfort.material")
        defaults.set(Self.store(ranks), forKey: "brickfort.ranks")
        defaults.set(Self.store(cards), forKey: "brickfort.cards")
        defaults.set(hasSpire, forKey: "brickfort.spire")
        defaults.set(round, forKey: "brickfort.round")
    }

    func rank(of kind: HeroKind) -> Int { ranks[kind] ?? 1 }

    var level: Int { Self.level(for: xp) }

    static func level(for xp: Int) -> Int {
        var level = 1
        var spent = 0
        while level < 40 {
            let step = 20 + (level - 1) * 10
            if xp < spent + step { return level }
            spent += step
            level += 1
        }
        return level
    }

    func levelProgress() -> (current: Int, need: Int) {
        var spent = 0
        var cursor = 1
        let reached = level
        while cursor < reached {
            spent += 20 + (cursor - 1) * 10
            cursor += 1
        }
        return (xp - spent, 20 + (reached - 1) * 10)
    }

    func reinforceCost() -> Int { 8 * (reinforce + 1) }
    func driveRangeCost() -> Int { 30 + driveRange * 22 }
    func driveSpeedCost() -> Int { 30 + driveSpeed * 22 }
    var driveRangeOpen: Bool { driveRange < 4 }
    var driveSpeedOpen: Bool { driveSpeed < 4 }
    var moveBudget: CGFloat { 180 + CGFloat(driveRange) * 48 }
    var moveSpeed: CGFloat { 1 + CGFloat(driveSpeed) * 0.22 }
    var spireCost: Int { 18 }
    var reinforceOpen: Bool { reinforce < 4 }
    var spireOpen: Bool { !hasSpire }

    func vacancies() -> [(Int, Int)] {
        guard layout.count < FortGrid.columns * FortGrid.rows else { return [] }
        var open: [(Int, Int)] = []
        for row in 0..<FortGrid.rows {
            for column in 0..<FortGrid.columns {
                if layout.contains(where: { $0.column == column && $0.row == row }) { continue }
                let supported = row == 0 || layout.contains { $0.column == column && $0.row == row - 1 }
                if supported { open.append((column, row)) }
            }
        }
        return open
    }

    func canAffordPlace() -> Bool {
        coins >= buildMaterial.coinCost && wood >= buildMaterial.woodCost && !vacancies().isEmpty
    }

    struct BattlePayout {
        var xp = 0
        var coins = 0
        var wood = 0
        var cards = 0
        var trophies = 0
        var cardName = ""
        var firstWin = false
    }

    func grant(won: Bool) -> BattlePayout {
        lastCard = ""
        var payout = BattlePayout(
            xp: won ? 48 : 20,
            coins: won ? 110 : 60,
            wood: won ? 35 : 20,
            cards: won ? 3 : 1,
            trophies: won ? 1 : 0
        )
        if won {
            let today = Self.dayStamp()
            if defaults.string(forKey: "brickfort.firstWinDay") != today {
                defaults.set(today, forKey: "brickfort.firstWinDay")
                payout.coins += 200
                payout.wood += 70
                payout.cards += 5
                payout.firstWin = true
            }
        }
        xp += payout.xp
        coins += payout.coins
        wood += payout.wood
        trophies += payout.trophies
        let hero = fielded.randomElement() ?? owned[0]
        cards[hero, default: 0] += payout.cards
        payout.cardName = hero.name
        lastCard = hero.name
        round += 1
        save()
        return payout
    }

    private static func dayStamp() -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    @discardableResult
    func buyReinforce() -> Bool {
        let cost = reinforceCost()
        guard reinforceOpen, coins >= cost, wood >= 4 else { return false }
        coins -= cost
        wood -= 4
        reinforce += 1
        noteStar()
        save()
        return true
    }

    @discardableResult
    func buyDriveRange() -> Bool {
        let cost = driveRangeCost()
        guard driveRangeOpen, coins >= cost else { return false }
        coins -= cost
        driveRange += 1
        save()
        return true
    }

    @discardableResult
    func buyDriveSpeed() -> Bool {
        let cost = driveSpeedCost()
        guard driveSpeedOpen, coins >= cost else { return false }
        coins -= cost
        driveSpeed += 1
        save()
        return true
    }

    @discardableResult
    func place(column: Int, row: Int) -> Bool {
        guard canAffordPlace(), vacancies().contains(where: { $0.0 == column && $0.1 == row }) else { return false }
        coins -= buildMaterial.coinCost
        wood -= buildMaterial.woodCost
        layout.append(FortBlock(column: column, row: row, material: buildMaterial))
        trimFielded()
        noteStar()
        save()
        return true
    }

    @discardableResult
    func recruit(_ kind: HeroKind) -> Bool {
        guard !owned.contains(kind), coins >= kind.recruitCost else { return false }
        coins -= kind.recruitCost
        owned.append(kind)
        ranks[kind] = 1
        if fielded.count < seats { fielded.append(kind) }
        noteStar()
        save()
        return true
    }

    @discardableResult
    func setAboard(_ kind: HeroKind, aboard: Bool) -> Bool {
        guard owned.contains(kind) else { return false }
        if aboard {
            guard !fielded.contains(kind), fielded.count < seats else { return false }
            fielded.append(kind)
            if let empty = layout.firstIndex(where: { $0.hero == nil }) {
                layout[empty].hero = kind
            }
        } else {
            guard fielded.contains(kind), fielded.count > 1 else { return false }
            fielded.removeAll { $0 == kind }
            for index in layout.indices where layout[index].hero == kind {
                layout[index].hero = nil
            }
        }
        save()
        return true
    }

    func upgradeCost(_ kind: HeroKind) -> (cards: Int, coins: Int) {
        let rank = self.rank(of: kind)
        return (rank, 12 * rank)
    }

    @discardableResult
    func upgrade(_ kind: HeroKind) -> Bool {
        guard owned.contains(kind), rank(of: kind) < 10 else { return false }
        let cost = upgradeCost(kind)
        guard cards[kind, default: 0] >= cost.cards, coins >= cost.coins else { return false }
        cards[kind, default: 0] -= cost.cards
        coins -= cost.coins
        ranks[kind] = rank(of: kind) + 1
        noteStar()
        save()
        return true
    }

    @discardableResult
    func buySpire() -> Bool {
        guard spireOpen, coins >= spireCost else { return false }
        coins -= spireCost
        hasSpire = true
        noteStar()
        save()
        return true
    }

    var power: Int {
        let walls = layout.reduce(0) { sum, block in
            sum + block.material.hitPoints + block.tier + reinforce
        }
        let crew = layout.compactMap(\.hero).reduce(0) { sum, hero in
            sum + 8 + rank(of: hero) * 3
        }
        return walls * 5 + crew
    }

    @discardableResult
    func seatOrRest(_ kind: HeroKind) -> Bool {
        guard owned.contains(kind) else { return false }
        if let origin = layout.firstIndex(where: { $0.hero == kind }) {
            guard layout.filter({ $0.hero != nil }).count > 1 else { return false }
            layout[origin].hero = nil
            fielded = layout.compactMap(\.hero)
            save()
            return true
        }
        guard let empty = layout.firstIndex(where: { $0.hero == nil }) else { return false }
        layout[empty].hero = kind
        fielded = layout.compactMap(\.hero)
        save()
        return true
    }

    func station(_ kind: HeroKind, column: Int, row: Int) -> Bool {
        guard owned.contains(kind),
              let index = layout.firstIndex(where: { $0.column == column && $0.row == row }) else { return false }
        let displaced = layout[index].hero
        if displaced == kind { return true }
        if let origin = layout.firstIndex(where: { $0.hero == kind }) {
            layout[origin].hero = displaced
        } else if displaced != nil {
            return false
        }
        layout[index].hero = kind
        fielded = layout.compactMap(\.hero)
        save()
        return true
    }

    var castleLevel: Int {
        let score = layout.reduce(0) { sum, block in
            let materialRank = block.material == .wood ? 1 : (block.material == .stone ? 2 : 3)
            return sum + materialRank + max(0, block.tier - 1)
        }
        return max(1, score / max(1, layout.count))
    }

    var highestMaterial: FortMaterial {
        if layout.contains(where: { $0.material == .iron }) { return .iron }
        if layout.contains(where: { $0.material == .stone }) { return .stone }
        return .wood
    }

    func upgradeCost(column: Int, row: Int) -> (wood: Int, coins: Int)? {
        guard let block = layout.first(where: { $0.column == column && $0.row == row }) else { return nil }
        if block.material == .iron && block.tier >= 3 { return nil }
        return upgradePrice(of: block)
    }

    func upgradeQuote(column: Int, row: Int) -> String? {
        guard let block = layout.first(where: { $0.column == column && $0.row == row }) else { return nil }
        if block.material == .iron && block.tier >= 3 { return "这块已经是钢，并且满级" }
        let cost = upgradePrice(of: block)
        if block.tier < 3 {
            return "\(block.material.title) \(block.tier) 级 → \(block.tier + 1) 级 · \(cost.wood) 木 \(cost.coins) 金"
        }
        let next: FortMaterial = block.material == .wood ? .stone : .iron
        return "\(block.material.title) 换成 \(next.title) · \(cost.wood) 木 \(cost.coins) 金"
    }

    @discardableResult
    func upgradeBlock(column: Int, row: Int) -> Bool {
        guard let index = layout.firstIndex(where: { $0.column == column && $0.row == row }) else { return false }
        let block = layout[index]
        if block.material == .iron && block.tier >= 3 { return false }
        let cost = upgradePrice(of: block)
        guard wood >= cost.wood, coins >= cost.coins else { return false }
        wood -= cost.wood
        coins -= cost.coins
        if block.tier < 3 {
            layout[index].tier += 1
        } else if block.material == .wood {
            layout[index].material = .stone
            layout[index].tier = 1
        } else {
            layout[index].material = .iron
            layout[index].tier = 1
        }
        noteStar()
        save()
        return true
    }

    private func upgradePrice(of block: FortBlock) -> (wood: Int, coins: Int) {
        (4 + block.tier * 4, 8 + block.tier * 10)
    }

    private func stampHeroesIfNeeded() {
        if layout.contains(where: { $0.hero != nil }) {
            fielded = layout.compactMap(\.hero)
            return
        }
        let seats = layout.sorted { lhs, rhs in
            if lhs.row != rhs.row { return lhs.row > rhs.row }
            return lhs.column > rhs.column
        }
        for (hero, seat) in zip(fielded, seats) {
            guard let index = layout.firstIndex(where: { $0.column == seat.column && $0.row == seat.row }) else { continue }
            layout[index].hero = hero
        }
    }

    private func trimFielded() {
        if fielded.count > seats {
            fielded = Array(fielded.prefix(seats))
        }
        if fielded.isEmpty, let first = owned.first {
            fielded = [first]
        }
    }

    private func noteStar() {
        stars += 1
        if stars % 5 == 0 { coins += 20 }
    }

    private static func heroList(_ raw: String) -> [HeroKind] {
        var seen: [HeroKind] = []
        for piece in raw.split(separator: ",") {
            guard let hero = HeroKind.migrated(String(piece)), !seen.contains(hero) else { continue }
            seen.append(hero)
        }
        return seen
    }

    private static func intMap(_ raw: String) -> [HeroKind: Int] {
        var map: [HeroKind: Int] = [:]
        for piece in raw.split(separator: ",") {
            let parts = piece.split(separator: ":")
            guard parts.count == 2, let hero = HeroKind.migrated(String(parts[0])), let value = Int(parts[1]) else { continue }
            map[hero] = value
        }
        return map
    }

    private static func store(_ map: [HeroKind: Int]) -> String {
        map.map { "\($0.key.rawValue):\($0.value)" }.sorted().joined(separator: ",")
    }

#if DEBUG
    func debugAdd(coins: Int = 0, wood: Int = 0, xp: Int = 0, trophies: Int = 0) {
        self.coins = max(0, self.coins + coins)
        self.wood = max(0, self.wood + wood)
        self.xp = max(0, self.xp + xp)
        self.trophies = max(0, self.trophies + trophies)
        save()
    }

    func debugClearCoins() {
        coins = 0
        save()
    }

    func debugUnlockAll() {
        owned = Array(HeroKind.allCases)
        for hero in owned where ranks[hero] == nil { ranks[hero] = 1 }
        save()
    }

    func debugAddCards(_ count: Int) {
        for hero in owned { cards[hero, default: 0] += count }
        save()
    }

    func debugRank(by step: Int) {
        for hero in owned {
            ranks[hero] = min(10, max(1, rank(of: hero) + step))
        }
        save()
    }

    func debugForgeFull() {
        reinforce = 4
        hasSpire = true
        driveRange = 4
        driveSpeed = 4
        save()
    }

    func debugIronFort(stationEveryone: Bool) {
        var cells: [FortBlock] = []
        for row in 0..<FortGrid.rows {
            for column in 0..<FortGrid.columns {
                let kept = layout.first { $0.column == column && $0.row == row }?.hero
                cells.append(FortBlock(column: column, row: row, material: .iron, tier: 3, hero: stationEveryone ? nil : kept))
            }
        }
        if stationEveryone {
            for (index, hero) in HeroKind.allCases.enumerated() {
                let column = index % FortGrid.columns
                let row = FortGrid.rows - 1 - index / FortGrid.columns
                guard let cursor = cells.firstIndex(where: { $0.column == column && $0.row == row }) else { continue }
                cells[cursor].hero = hero
            }
            owned = Array(HeroKind.allCases)
            for hero in owned {
                ranks[hero] = 10
                cards[hero] = 99
            }
            coins = 99999
            wood = 9999
            xp = max(xp, 5000)
            trophies = max(trophies, 30)
            reinforce = 4
            hasSpire = true
        }
        layout = cells
        fielded = layout.compactMap(\.hero)
        save()
    }

    func debugReset() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("brickfort.") {
            defaults.removeObject(forKey: key)
        }
        load()
    }
#endif
}

enum RivalPlan {
    static func make(power: Int, salt: Int) -> (blocks: [FortBlock], reinforce: Int) {
        let shapes = [
            [1, 2, 2, 2, 1],
            [2, 1, 3, 1, 2],
            [1, 3, 2, 3, 1],
            [3, 2, 1, 2, 3],
            [1, 2, 4, 2, 1],
            [2, 3, 1, 3, 2]
        ]
        let heights = shapes[abs(salt) % shapes.count]
        var cells: [FortBlock] = []
        var tops: [(Int, Int)] = []
        for (column, rawHeight) in heights.enumerated() {
            let height = min(FortGrid.rows, max(1, rawHeight))
            for row in 0..<height {
                cells.append(FortBlock(column: column, row: row, material: .wood, tier: 1, hero: nil))
            }
            tops.append((column, height - 1))
        }
        var reinforce = 0
        var step = 0
        while rate(cells, reinforce: reinforce) < max(20, power - power / 6), step < 48 {
            let index = abs(salt + step * 3) % cells.count
            if cells[index].material == .wood {
                cells[index].material = .stone
            } else if cells[index].material == .stone {
                cells[index].material = .iron
            } else if cells[index].tier < 3 {
                cells[index].tier += 1
            } else if reinforce < 3 {
                reinforce += 1
            } else {
                break
            }
            step += 1
        }
        let roster = HeroKind.allCases
        let crewCount = min(4, max(1, power / 35))
        let ordered = tops.sorted { lhs, rhs in
            let left = (lhs.0 * 3 + salt) % 7
            let right = (rhs.0 * 3 + salt) % 7
            return left < right
        }
        for index in 0..<min(crewCount, ordered.count) {
            let spot = ordered[index]
            let kind = roster[abs(salt + index * 3) % roster.count]
            guard let cell = cells.firstIndex(where: { $0.column == spot.0 && $0.row == spot.1 }) else { continue }
            cells[cell].hero = kind
        }
        return (cells, reinforce)
    }

    private static func rate(_ cells: [FortBlock], reinforce: Int) -> Int {
        let walls = cells.reduce(0) { $0 + $1.material.hitPoints + $1.tier + reinforce }
        let crew = cells.compactMap(\.hero).count * 10
        return walls * 5 + crew
    }
}

enum FortStory {
    static func line(trophies: Int) -> String {
        let beats = [
            "锈堡抢走了炉火。这座会跑的城要把它夺回来。",
            "破城者先把墙炸开，游侠专打露出来的人。",
            "炼金师的火会再烧一下，冰术士让车停一轮。",
            "护卫在车上时，队友没那么容易倒下。",
            "金顶升起来那天，沙海远远就看得见砖垒。"
        ]
        return beats[min(trophies, beats.count - 1)]
    }
}
