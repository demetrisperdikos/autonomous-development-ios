import Foundation
import SwiftUI

/// The whole game state + simulation, observed by the UI.
final class Game: ObservableObject {
    @Published var gold = 500
    @Published var day = 1
    @Published var minutes = 6 * 60        // minutes since midnight
    @Published var open = true
    @Published var speed: Int = 1          // 1 or 3
    @Published var supply = Supply()
    @Published var research = Research()
    @Published var staff = [StaffMember]()
    @Published var prestige = 0
    @Published var totalRevenue = 0
    @Published var lastReport: DayReport?

    @Published var floors = [TavernFloor]()
    @Published var furniture = [Furniture]()
    @Published var stairs = [Stairs]()

    @Published var customers = [Customer]()
    @Published var orders = [Order]()

    // day accounting
    var dayRevenue = 0
    var dayCustomers = 0
    var dayRestock = 0

    var sceneTick: (() -> Void)?   // set by the SceneKit view

    init() {
        // default tavern: 12x9 ground floor, walls around, one door
        var f = TavernFloor(width: 12, depth: 9, built: true)
        f.walls = Array(repeating: Array(repeating: WallCell(kind: 0), count: 12), count: 9)
        f.walls[4][0] = WallCell(kind: 1)   // entrance on south wall
        floors = [f]
        supply = Supply(ale: 8, wine: 4, mead: 2, bread: 6, stew: 3, pie: 2)
        staff = [
            StaffMember(name: "Gorm", role: "bartender", wage: 12),
            StaffMember(name: "Alda", role: "waitress", wage: 10),
        ]
        // starting furniture
        furniture.append(Furniture(kind: .barCounter, floor: 0, gx: 1, gy: 1, rot: 0))
        furniture.append(Furniture(kind: .smallTable, floor: 0, gx: 6, gy: 3, rot: 0))
        furniture.append(Furniture(kind: .smallTable, floor: 0, gx: 9, gy: 3, rot: 0))
        furniture.append(Furniture(kind: .bench, floor: 0, gx: 6, gy: 4, rot: 0))
        furniture.append(Furniture(kind: .bench, floor: 0, gx: 9, gy: 4, rot: 0))
        furniture.append(Furniture(kind: .aleBarrel, floor: 0, gx: 1, gy: 2, rot: 0))
        furniture.append(Furniture(kind: .candle, floor: 0, gx: 5, gy: 1, rot: 0))
        recomputePrestige()
    }

    func recomputePrestige() {
        prestige = furniture.reduce(0) { $0 + $1.kind.prestige }
    }

    func start() {
        load()
    }

    // ---------- time ----------
    func tick(dt: Double) {
        let gameMinutes = dt * 60.0 * Double(speed)   // 1 real second = 1 game minute at speed 1
        minutes += Int(gameMinutes)
        if minutes >= 24 * 60 {
            minutes -= 24 * 60
            day += 1
        }
        // open hours 06:00 - 22:00
        let wasOpen = open
        open = minutes >= 6 * 60 && minutes < 22 * 60
        if wasOpen && !open { endDay() }
    }

    func endDay() {
        let wages = staff.reduce(0) { $0 + $1.wage }
        gold -= wages
        let report = DayReport(day: day, revenue: dayRevenue, wages: wages,
                              restockCost: dayRestock, customers: dayCustomers,
                              profit: dayRevenue - wages - dayRestock)
        lastReport = report
        dayRevenue = 0
        dayCustomers = 0
        dayRestock = 0
        save()
    }

    // ---------- money ----------
    func earn(_ amount: Int) {
        gold += amount
        dayRevenue += amount
        totalRevenue += amount
    }

    func spend(_ amount: Int) -> Bool {
        guard gold >= amount else { return false }
        gold -= amount
        return true
    }

    // ---------- construction ----------
    func footprint(_ f: Furniture) -> (Int, Int) {
        let (w, h) = f.kind.size
        return f.rot % 2 == 0 ? (w, h) : (h, w)
    }

    func cells(_ f: Furniture) -> [(Int, Int)] {
        let (w, h) = footprint(f)
        var out = [(Int, Int)]()
        for dx in 0..<w { for dy in 0..<h { out.append((f.gx + dx, f.gy + dy)) } }
        return out
    }

    func floor(_ i: Int) -> TavernFloor? { i >= 0 && i < floors.count ? floors[i] : nil }

    func isBuilt(_ floor: Int, _ gx: Int, _ gy: Int) -> Bool {
        guard let f = floor(floor) else { return false }
        return f.built && gx >= 0 && gx < f.width && gy >= 0 && gy < f.depth
    }

    func wallAt(_ floor: Int, _ gx: Int, _ gy: Int) -> Int? {
        guard let f = floor(floor), gy >= 0, gy < f.depth, gx >= 0, gx < f.width else { return nil }
        return f.walls[gy][gx].kind
    }

    func furnitureAt(_ floor: Int, _ gx: Int, _ gy: Int) -> Furniture? {
        furniture.first { $0.floor == floor && $0.kind.size != (0, 0) && cells($0).contains((gx, gy)) }
    }

    func stairsAt(_ floor: Int, _ gx: Int, _ gy: Int) -> Stairs? {
        stairs.first { $0.floor == floor && $0.gx == gx && $0.gy == gy }
    }

    func canPlace(_ kind: FurnitureKind, floor: Int, gx: Int, gy: Int, rot: Int) -> Bool {
        guard isBuilt(floor, gx, gy) else { return false }
        let probe = Furniture(kind: kind, floor: floor, gx: gx, gy: gy, rot: rot)
        let cs = cells(probe)
        for (x, y) in cs {
            guard isBuilt(floor, x, y) else { return false }
            if let wk = wallAt(floor, x, y), wk != 0 { return false }   // door/window cells stay free
            if stairsAt(floor, x, y) != nil { return false }
            if furnitureAt(floor, x, y) != nil { return false }
        }
        if kind.wallMounted {
            // must touch a solid wall cell
            let touches = cs.contains { wallAt(floor, $0.0, $0.1) == 0 }
            if !touches { return false }
        }
        return true
    }

    func place(_ kind: FurnitureKind, floor: Int, gx: Int, gy: Int, rot: Int) -> Bool {
        guard canPlace(kind, floor: floor, gx: gx, gy: gy, rot: rot) else { return false }
        guard spend(kind.price) else { return false }
        var f = Furniture(kind: kind, floor: floor, gx: gx, gy: gy, rot: rot)
        f.seatTaken = Array(repeating: false, count: kind.seatCount)
        furniture.append(f)
        recomputePrestige()
        save()
        return true
    }

    func remove(_ f: Furniture) {
        gold += f.kind.price / 2
        furniture.removeAll { $0.id == f.id }
        recomputePrestige()
        save()
    }

    func move(_ f: Furniture, to gx: Int, gy: Int, rot: Int) -> Bool {
        var nf = f
        nf.gx = gx; nf.gy = gy; nf.rot = rot
        let others = furniture.filter { $0.id != f.id && $0.floor == f.floor }
        let probe = nf
        for (x, y) in cells(probe) {
            guard isBuilt(f.floor, x, y) else { return false }
            if let wk = wallAt(f.floor, x, y), wk != 0 { return false }
            if stairsAt(f.floor, x, y) != nil { return false }
            if others.contains(where: { $0.floor == f.floor && cells($0).contains((x, y)) }) { return false }
        }
        f.gx = gx; f.gy = gy; f.rot = rot
        save()
        return true
    }

    func buildFloor(_ i: Int) -> Bool {
        guard i < floors.count else { return false }
        guard spend(300) else { return false }
        floors[i].built = true
        save()
        return true
    }

    func addFloor() -> Bool {
        guard floors.count < 3 else { return false }
        guard spend(400) else { return false }
        var f = TavernFloor(width: floors[0].width, depth: floors[0].depth)
        f.walls = Array(repeating: Array(repeating: WallCell(kind: 0), count: f.width), count: f.depth)
        floors.append(f)
        save()
        return true
    }

    func buildWall(_ floor: Int, gx: Int, gy: Int, kind: Int) -> Bool {
        guard isBuilt(floor, gx, gy), var f = floor(floor) else { return false }
        let cost = kind == 0 ? 10 : (kind == 1 ? 40 : 30)
        guard spend(cost) else { return false }
        f.walls[gy][gx] = WallCell(kind: kind)
        save()
        return true
    }

    func removeWall(_ floor: Int, gx: Int, gy: Int) -> Bool {
        guard isBuilt(floor, gx, gy), var f = floor(floor), f.walls[gy][gx].kind != 0 else { return false }
        f.walls[gy][gx] = WallCell(kind: 0)
        save()
        return true
    }

    func addStairs(_ floor: Int, gx: Int, gy: Int) -> Bool {
        guard floor + 1 < floors.count else { return false }
        guard isBuilt(floor, gx, gy), isBuilt(floor + 1, gx, gy) else { return false }
        guard spend(120) else { return false }
        stairs.append(Stairs(floor: floor, gx: gx, gy: gy))
        save()
        return true
    }

    // ---------- staff ----------
    func hire(role: String) -> Bool {
        let names = ["Bram", "Sela", "Tomas", "Ida", "Rurik", "Helga", "Osric", "Marta", "Cedric", "Nell"]
        let used = Set(staff.map { $0.name })
        let name = names.first { !used.contains($0) } ?? "Worker \(staff.count + 1)"
        let wage = role == "bartender" ? 12 : 10
        guard spend(80) else { return false }
        staff.append(StaffMember(name: name, role: role, wage: wage))
        save()
        return true
    }

    // ---------- supply ----------
    func buySupply(_ key: String, amount: Int) -> Bool {
        let unit: Int
        switch key {
        case "ale": unit = 2
        case "wine": unit = 4
        case "mead": unit = 5
        case "bread": unit = 1
        case "stew": unit = 3
        default: unit = 4
        }
        guard spend(unit * amount) else { return false }
        switch key {
        case "ale": supply.ale += amount
        case "wine": supply.wine += amount
        case "mead": supply.mead += amount
        case "bread": supply.bread += amount
        case "stew": supply.stew += amount
        case "pie": supply.pie += amount
        }
        dayRestock += unit * amount
        save()
        return true
    }

    // ---------- research ----------
    func researchItem(_ r: Research, which: String) -> Bool {
        let cost = 250
        guard spend(cost) else { return false }
        switch which {
        case "biggerCell": research.biggerCell = true
        case "fasterStaff": research.fasterStaff = true
        case "cozyDecor": research.cozyDecor = true
        }
        save()
        return true
    }

    // ---------- save ----------
    func save() {
        let data = SaveData(gold: gold, day: day, minutes: minutes, open: open,
                            floors: floors, furniture: furniture, stairs: stairs,
                            supply: supply, research: research, staff: staff,
                            prestige: prestige, totalRevenue: totalRevenue, lastReport: lastReport)
        if let json = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(json, forKey: "tavern-save")
        }
    }

    func load() {
        guard let json = UserDefaults.standard.data(forKey: "tavern-save"),
              let data = try? JSONDecoder().decode(SaveData.self, from: json) else { return }
        gold = data.gold; day = data.day; minutes = data.minutes; open = data.open
        floors = data.floors; furniture = data.furniture; stairs = data.stairs
        supply = data.supply; research = data.research; staff = data.staff
        prestige = data.prestige; totalRevenue = data.totalRevenue; lastReport = data.lastReport
    }

    func capacity() -> Int {
        let seats = furniture.reduce(0) { $0 + $1.kind.seatCount }
        let beds = furniture.filter { $0.kind == .singleBed || $0.kind == .doubleBed }.count
        let base = seats + beds * 2
        return research.biggerCell ? base + 4 : base
    }
}
