import Foundation
import SwiftUI

extension Collection {
    subscript(safe index: Index) -> Iterator.Element? {
        index >= startIndex && index < endIndex ? self[index] : nil
    }
}

/// The whole game state + simulation, observed by the UI.
final class Game: ObservableObject {
    @Published var gold = 500
    @Published var day = 1
    @Published var minutes = 6 * 60        // minutes since midnight
    @Published var open = true
    @Published var speed: Int = 1          // 1 or 3
    @Published var supply = Supply()
    @Published var research = Research()
    @Published var staff = [StaffRuntime]()
    @Published var prestige = 0
    @Published var totalRevenue = 0
    @Published var lastReport: DayReport?

    @Published var floors = [TavernFloor]()
    @Published var furniture = [Furniture]()
    @Published var stairs = [Stairs]()

    @Published var customers = [Customer]()
    @Published var orders = [Order]()
    @Published var selected: Furniture?

    // day accounting
    var dayRevenue = 0
    var dayCustomers = 0
    var dayRestock = 0

    var sceneTick: (() -> Void)?   // set by the SceneKit view

    init() {
        if load() { return }
        // default tavern: 12x9 ground floor, walls around, one door
        var f = TavernFloor(width: 12, depth: 9, built: true)
        f.walls = Array(repeating: Array(repeating: WallCell(kind: 0), count: 12), count: 9)
        f.walls[4][0] = WallCell(kind: 1)   // entrance on south wall
        floors = [f]
        supply = Supply(ale: 8, wine: 4, mead: 2, bread: 6, stew: 3, pie: 2)
        staff = [
            StaffRecord(name: "Gorm", role: "bartender", wage: 12),
            StaffRecord(name: "Alda", role: "waitress", wage: 10),
        ].map { StaffRuntime(name: $0.name, role: $0.role, wage: $0.wage) }
        // starting furniture
        furniture.append(Furniture(kind: .barCounter, floor: 0, gx: 1, gy: 1, rot: 0))
        furniture.append(Furniture(kind: .smallTable, floor: 0, gx: 6, gy: 3, rot: 0))
        furniture.append(Furniture(kind: .smallTable, floor: 0, gx: 9, gy: 3, rot: 0))
        furniture.append(Furniture(kind: .bench, floor: 0, gx: 6, gy: 4, rot: 0))
        furniture.append(Furniture(kind: .bench, floor: 0, gx: 9, gy: 4, rot: 0))
        furniture.append(Furniture(kind: .fireplace, floor: 0, gx: 10, gy: 0, rot: 0))
        furniture.append(Furniture(kind: .aleBarrel, floor: 0, gx: 1, gy: 0, rot: 0))
        furniture.append(Furniture(kind: .cookingStation, floor: 0, gx: 3, gy: 0, rot: 0))
        furniture.append(Furniture(kind: .candle, floor: 0, gx: 5, gy: 1, rot: 0))
        furniture.append(Furniture(kind: .rug, floor: 0, gx: 6, gy: 5, rot: 0))
        // entrance mat + a plant by the door, and a chandelier over the hall
        furniture.append(Furniture(kind: .rug, floor: 0, gx: 4, gy: 1, rot: 0))
        furniture.append(Furniture(kind: .plant, floor: 0, gx: 3, gy: 1, rot: 0))
        furniture.append(Furniture(kind: .chandelier, floor: 0, gx: 7, gy: 6, rot: 0))
        recomputePrestige()
    }

    func floor(_ i: Int) -> TavernFloor? { i >= 0 && i < floors.count ? floors[i] : nil }

    func isBuilt(_ floor: Int, _ gx: Int, _ gy: Int) -> Bool {
        guard let f = floors[safe: floor], gy >= 0, gy < f.depth, gx >= 0, gx < f.width else { return false }
        return f.built
    }

    func wallAt(_ floor: Int, _ gx: Int, _ gy: Int) -> Int? {
        guard let f = floors[safe: floor], gy >= 0, gy < f.depth, gx >= 0, gx < f.width else { return nil }
        return f.walls[gy][gx].kind
    }

    func furnitureAt(_ floor: Int, _ gx: Int, _ gy: Int) -> Furniture? {
        furniture.first { $0.floor == floor && $0.cells().contains(where: { $0 == (gx, gy) }) }
    }

    func stairsAt(_ floor: Int, _ gx: Int, _ gy: Int) -> Stairs? {
        stairs.first { $0.floor == floor && $0.gx == gx && $0.gy == gy }
    }

    func canPlace(_ kind: FurnitureKind, floor: Int, gx: Int, gy: Int, rot: Int) -> Bool {
        guard isBuilt(floor, gx, gy) else { return false }
        let cs = Furniture(kind: kind, floor: floor, gx: gx, gy: gy, rot: rot).cells()
        for (x, y) in cs {
            guard isBuilt(floor, x, y) else { return false }
            if let wk = wallAt(floor, x, y), wk != 0 { return false }   // door/window cells stay free
            if stairsAt(floor, x, y) != nil { return false }
            if furnitureAt(floor, x, y) != nil { return false }
        }
        if kind.wallMounted {
            // must touch a solid wall cell
            let touches = cs.contains { wallAt(floor, $0.0, $0.1) != 0 }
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
        let cs = nf.cells()
        for (x, y) in cs {
            guard isBuilt(nf.floor, x, y) else { return false }
            if let wk = wallAt(nf.floor, x, y), wk != 0 { return false }
            if stairsAt(nf.floor, x, y) != nil { return false }
            if others.contains(where: { $0.floor == nf.floor && $0.cells().contains(where: { $0 == (x, y) }) }) { return false }
        }
        if let idx = furniture.firstIndex(where: { $0.id == f.id }) {
            furniture[idx] = nf
        }
        save()
        return true
    }

    func buildFloor(_ i: Int) -> Bool {
        guard floors.indices.contains(i) else { return false }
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
        guard isBuilt(floor, gx, gy), floors.indices.contains(floor) else { return false }
        let cost = kind == 0 ? 10 : (kind == 1 ? 40 : 30)
        guard spend(cost) else { return false }
        floors[floor].walls[gy][gx] = WallCell(kind: kind)
        save()
        return true
    }

    func removeWall(_ floor: Int, gx: Int, gy: Int) -> Bool {
        guard isBuilt(floor, gx, gy), floors.indices.contains(floor), floors[floor].walls[gy][gx].kind != 0 else { return false }
        floors[floor].walls[gy][gx] = WallCell(kind: 0)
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
        staff.append(StaffRuntime(name: name, role: role, wage: wage))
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
        default: break
        }
        dayRestock += unit * amount
        save()
        return true
    }

    // ---------- research ----------
    func researchBuy(_ key: String) -> Bool {
        switch key {
        case "biggerCell":
            guard spend(150) else { return false }
            research.biggerCell = true
        case "fasterStaff":
            guard spend(200) else { return false }
            research.fasterStaff = true
        case "cozyDecor":
            guard spend(120) else { return false }
            research.cozyDecor = true
        default: return false
        }
        save()
        return true
    }

    // ---------- money ----------
    func spend(_ amount: Int) -> Bool {
        guard gold >= amount else { return false }
        gold -= amount
        return true
    }

    func earn(_ amount: Int) {
        gold += amount
        dayRevenue += amount
        totalRevenue += amount
    }

    func capacity() -> Int {
        var seats = 0
        for f in furniture where f.kind.seatCount > 0 { seats += f.kind.seatCount }
        if research.biggerCell { seats += 2 }
        return seats
    }

    func recomputePrestige() {
        var p = 0
        for f in furniture { p += f.kind.prestige }
        if research.cozyDecor { p = Int(Double(p) * 1.5) }
        prestige = p
    }

    func toggleOpen() {
        open.toggle()
        save()
    }

    /// Quick placement: find the first free built cell and place there.
    func quickPlace(_ kind: FurnitureKind) -> Bool {
        for (fi, f) in floors.enumerated() where f.built {
            for gy in 0..<f.depth {
                for gx in 0..<f.width {
                    if canPlace(kind, floor: fi, gx: gx, gy: gy, rot: 0) {
                        return place(kind, floor: fi, gx: gx, gy: gy, rot: 0)
                    }
                }
            }
        }
        return false
    }

    // ---------- day cycle ----------
    func tick(dt: Double) {
        let gameMinutesPerSecond = 6.0 * Double(speed)   // 6 game-minutes per real second at speed 1
        minutes += Int(gameMinutesPerSecond * dt)
        if minutes >= 22 * 60 {   // closing time
            endDay()
        }
    }

    func endDay() {
        let wages = staff.reduce(0) { $0 + $1.wage }
        gold -= wages
        let report = DayReport(day: day, revenue: dayRevenue, wages: wages,
                              restockCost: dayRestock, customers: dayCustomers,
                              profit: dayRevenue - wages - dayRestock)
        lastReport = report
        day = day + 1
        minutes = 6 * 60
        dayRevenue = 0
        dayCustomers = 0
        dayRestock = 0
        customers.removeAll()
        orders.removeAll()
        for i in furniture.indices { furniture[i].seatTaken = Array(repeating: false, count: furniture[i].kind.seatCount) }
        save()
    }

    // ---------- save ----------
    func save() {
        let data = SaveData(gold: gold, day: day, minutes: minutes, open: open,
                            floors: floors, furniture: furniture, stairs: stairs,
                            supply: supply, research: research, staff: staff.map { StaffRecord(name: $0.name, role: $0.role, wage: $0.wage) },
                            prestige: prestige, totalRevenue: totalRevenue, lastReport: lastReport)
        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: "tavernSave")
        }
    }

    @discardableResult
    func load() -> Bool {
        guard let encoded = UserDefaults.standard.data(forKey: "tavernSave"),
              let data = try? JSONDecoder().decode(SaveData.self, from: encoded) else { return false }
        gold = data.gold; day = data.day; minutes = data.minutes; open = data.open
        floors = data.floors; furniture = data.furniture; stairs = data.stairs
        supply = data.supply; research = data.research
        staff = data.staff.map { StaffRuntime(name: $0.name, role: $0.role, wage: $0.wage) }
        prestige = data.prestige; totalRevenue = data.totalRevenue; lastReport = data.lastReport
        return true
    }
}
