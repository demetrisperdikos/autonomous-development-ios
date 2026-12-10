import Foundation
import SwiftUI

/// Simulation: customers, staff, orders, money, day cycle. Driven by a timer.
final class Simulation {
    weak var game: Game?
    private var timer: Timer?
    private var spawnAccumulator: Double = 0

    func start(_ game: Game) {
        self.game = game
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.step()
        }
    }

    func stop() { timer?.invalidate(); timer = nil }

    private func step() {
        guard let game = game else { return }
        let dt = 1.0 / 30.0
        game.tick(dt: dt)
        if game.open {
            spawn(dt)
            updateCustomers(dt)
            updateStaff(dt)
        }
        game.objectWillChange.send()
        game.sceneTick?()
    }

    // ---------- spawning ----------
    private func spawn(_ dt: Double) {
        guard let game = game else { return }
        let rate = 0.02 + Double(game.prestige) * 0.004   // customers per second
        let hour = Double(game.minutes) / 60.0
        let rush = (hour >= 11 && hour < 14) || (hour >= 18 && hour < 22) ? 1.8 : 1.0
        spawnAccumulator += rate * rush * dt * Double(game.speed)
        while spawnAccumulator >= 1.0 {
            spawnAccumulator -= 1.0
            if game.customers.count < game.capacity() {
                spawnCustomer()
            }
        }
    }

    private func spawnCustomer() {
        guard let game = game else { return }
        let used = Set(game.customers.map { $0.name })
        let names = ["Aldric", "Bran", "Cett", "Dunstan", "Eadric", "Fina", "Godwin", "Hilda",
                     "Ivo", "Jarrow", "Kenna", "Leofric", "Maud", "Oswin", "Rolf", "Sibyl",
                     "Tynmar", "Wulf", "Ymma", "Aelfric", "Beorna", "Cynric", "Edburh", "Flook",
                     "Guthrun", "Healfdene", "Offa", "Thrym", "Weorth", "Wyn",
                     "Aella", "Cedric", "Dina", "Egert", "Frida", "Gervase", "Hodge", "Isolde",
                     "Jose", "Kitty", "Lambert", "Mabel", "Natty", "Ostro", "Pernel", "Quina",
                     "Rowland", "Sanchia", "Tibba", "Ursel", "Victor", "Wido", "Ybbi", "Zoe"]
        let name = names.filter { !used.contains($0) }.randomElement() ?? "Wanderer \(game.customers.count + 1)"
        let klass = Int.random(in: 0...3)
        let c = Customer(name: name, appearance: Int.random(in: 0...5), klass: klass)
        // entrance: first door on floor 0
        if let d = findDoor(floor: 0) {
            c.pos = CGPoint(x: Double(d.gx) + 0.5, z: Double(d.gy) + 0.5)
        } else {
            c.pos = CGPoint(x: 0.5, z: 0.5)
        }
        c.state = .entering
        game.customers.append(c)
        game.dayCustomers += 1
    }

    private func findDoor(floor: Int) -> (gx: Int, gy: Int)? {
        guard let game = game, let f = game.floors[safe: floor] else { return nil }
        for gy in 0..<f.depth {
            for gx in 0..<f.width {
                if f.walls[gy][gx].kind == 1 { return (gx, gy) }
            }
        }
        return nil
    }

    // ---------- customers ----------
    private func updateCustomers(_ dt: Double) {
        guard let game = game else { return }
        var i = 0
        while i < game.customers.count {
            let c = game.customers[i]
            c.timer += dt * Double(game.speed)
            switch c.state {
            case .entering:
                // walk to the middle of the room, then look for a seat
                if c.timer > 1.0 {
                    c.state = .seekingSeat
                    c.timer = 0
                }
            case .seekingSeat:
                if let seat = findSeat(c) {
                    c.seat = seat
                    c.state = .walkingToSeat
                    c.timer = 0
                } else if c.timer > 8 {
                    // no seat: leave annoyed
                    // no seat: leave annoyed
                    c.state = .leaving
                    c.timer = 0
                }
            case .walkingToSeat:
                if walkToward(c, target: seatPoint(c.seat), dt) {
                    c.state = .sitting
                    c.timer = 0
                }
            case .sitting:
                if c.timer > 1.0 {
                    c.state = .ordering
                    c.timer = 0
                }
            case .ordering:
                if c.timer > 1.5 {
                    if let order = makeOrder(c) {
                        game.orders.append(order)
                        c.order = order
                        c.state = .waiting
                        c.timer = 0
                    } else {
                        // nothing in stock: complain and leave
                        c.state = .complaining
                        c.timer = 0
                    }
                }
            case .waiting:
                if let order = c.order, order.delivered {
                    c.state = .consuming
                    c.timer = 0
                } else if c.timer > c.patience {
                    c.state = .complaining
                    c.timer = 0
                }
            case .consuming:
                if c.timer > 4.0 {
                    // nobles sometimes order a second round
                    if c.klass >= 2 && c.rounds < 2 && Double.random(in: 0...1) < 0.4 {
                        c.rounds += 1
                        if let order = makeOrder(c) {
                            game.orders.append(order)
                            c.order = order
                            c.state = .waiting
                            c.timer = 0
                        } else {
                            c.state = .paying
                            c.timer = 0
                        }
                    } else {
                        c.state = .paying
                        c.timer = 0
                    }
                }
            case .paying:
                if let order = c.order {
                    game.earn(order.item.price)
                    c.paid += order.item.price
                    game.orders.removeAll { $0.id == order.id }
                    c.satisfaction = min(1.0, c.satisfaction + 0.2)
                }
                c.state = .leaving
                c.timer = 0
            case .complaining:
                if c.timer > 2.0 {
                    c.satisfaction = max(0.0, c.satisfaction - 0.3)
                    c.state = .leaving
                    c.timer = 0
                }
            case .leaving:
                if walkToward(c, target: doorPoint(), dt) {
                    game.customers.remove(at: i)
                    continue
                }
            }
            i += 1
        }
    }

    private func findSeat(_ c: Customer) -> Furniture? {
        guard let game = game else { return nil }
        let seatables = game.furniture.filter { $0.kind.seatCount > 0 && $0.floor == c.floor }
        for f in seatables {
            // first free seat index
            var idx = -1
            for i in 0..<f.kind.seatCount {
                if i < f.seatTaken.count && !f.seatTaken[i] { idx = i; break }
            }
            if idx >= 0 {
                f.seatTaken[idx] = true
                c.seatIndex = idx
                return f
            }
        }
        return nil
    }

    private func seatPoint(_ f: Furniture?) -> CGPoint {
        guard let f = f, let game = game else { return CGPoint(x: 2, z: 2) }
        let w = f.kind.width
        let idx = min(f.seatIndex, max(0, f.kind.seatCount - 1))
        // seat positions spread along the furniture
        let sx = Double(f.gx) + Double(idx % w) + 0.5
        let sz = Double(f.gy) + Double(idx / w) + 0.5
        return CGPoint(x: sx, z: sz)
    }

    private func doorPoint() -> CGPoint {
        if let d = findDoor(floor: 0) {
            return CGPoint(x: Double(d.gx) + 0.5, z: Double(d.gy) + 0.5)
        }
        return CGPoint(x: 0.5, z: 0.5)
    }

    private func barPoint() -> CGPoint {
        guard let game = game else { return CGPoint(x: 2, z: 2) }
        if let bar = game.furniture.first(where: { $0.kind.name == "Bar Counter" }) {
            return CGPoint(x: Double(bar.gx) + 0.5, z: Double(bar.gy) + 0.5)
        }
        return CGPoint(x: 2, z: 2)
    }

    /// BFS path over walkable cells (walls, doors, stairs, non-blocking furniture are walkable).
    func path(from: CGPoint, to: CGPoint, floor: Int) -> [CGPoint] {
        guard let game = game, let f = game.floors[safe: floor] else { return [to] }
        let w = f.width, d = f.depth
        let sx = Int(from.x), sy = Int(from.z)
        let tx = Int(to.x), tz = Int(to.z)
        guard sx >= 0, sx < w, sy >= 0, sy < d, tx >= 0, tx < w, tz >= 0, tz < d else { return [to] }
        var prev = [Int: Int]()
        var visited = Set<Int>([sy * w + sx])
        var queue = [(sx, sy)]
        var head = 0
        while head < queue.count {
            let (x, y) = queue[head]; head += 1
            if x == tx && y == tz { break }
            for (nx, ny) in [(x+1,y),(x-1,y),(x,y+1),(x,y-1)] {
                let key = ny * w + nx
                if visited.contains(key) { continue }
                guard nx >= 0, nx < w, ny >= 0, ny < d else { continue }
                if let wk = f.walls[ny][nx].kind, wk == 0 { continue }   // solid wall blocks
                if let furn = game.furnitureAt(floor: floor, gx: nx, gy: ny), furn.blocks { continue }
                visited.insert(key)
                prev[key] = y * w + x
                queue.append((nx, ny))
            }
        }
        let targetKey = tz * w + tx
        guard visited.contains(targetKey) else { return [to] }
        var cells = [targetKey]
        var cur = targetKey
        while let p = prev[cur] { cells.append(p); cur = p }
        cells.reverse()
        return cells.map { CGPoint(x: Double($0 % w) + 0.5, z: Double($0 / w) + 0.5) }
    }

    private func walkToward(_ c: Customer, target: CGPoint, dt: Double) -> Bool {
        let speed = 1.6 * dt * Double(game?.speed ?? 1)
        if c.path.isEmpty {
            c.path = path(from: c.pos, to: target, floor: c.floor)
            c.pathIndex = 0
        }
        guard c.pathIndex < c.path.count else { return true }
        let next = c.path[c.pathIndex]
        let dx = next.x - c.pos.x, dz = next.z - c.pos.z
        let dist = sqrt(dx * dx + dz * dz)
        if dist < speed {
            c.pos = next
            c.pathIndex += 1
            if c.pathIndex >= c.path.count { c.path = []; return true }
        } else {
            c.pos.x += dx / dist * speed
            c.pos.z += dz / dist * speed
        }
        c.heading = atan2(dz, dx)
        return false
    }

    private func makeOrder(_ c: Customer) -> Order? {
        guard let game = game else { return nil }
        let drinks = menu.filter { !$0.isFood }
        let foods = menu.filter { $0.isFood }
        var candidates = c.prefersFood ? foods : drinks
        if candidates.isEmpty { candidates = menu }
        // filter by budget and supply
        let affordable = candidates.filter { $0.price <= c.budget && supplyCount(game, $0.supplyKey) > 0 }
        guard let item = affordable.randomElement() ?? candidates.first else { return nil }
        // consume supply
        consumeSupply(game, item.supplyKey)
        let order = Order(item: item, customer: c, floor: c.floor, atBar: !item.isFood)
        return order
    }

    private func supplyCount(_ game: Game, _ key: String) -> Int {
        switch key {
        case "ale": return game.supply.ale
        case "wine": return game.supply.wine
        case "mead": return game.supply.mead
        case "bread": return game.supply.bread
        case "stew": return game.supply.stew
        case "pie": return game.supply.pie
        default: return 0
        }
    }

    private func consumeSupply(_ game: Game, _ key: String) {
        switch key {
        case "ale": game.supply.ale -= 1
        case "wine": game.supply.wine -= 1
        case "mead": game.supply.mead -= 1
        case "bread": game.supply.bread -= 1
        case "stew": game.supply.stew -= 1
        case "pie": game.supply.pie -= 1
        default: break
        }
    }

    // ---------- staff ----------
    private func updateStaff(_ dt: Double) {
        guard let game = game else { return }
        let speedMult = game.research.fasterStaff ? 1.25 : 1.0
        // bartender prepares drinks and cooks food; waitress delivers them
        for s in game.staff {
            let isBar = s.role == "bartender"
            if isBar {
                let pending = game.orders.filter { !$0.done && !$0.prepared && $0.atBar }
                if let order = pending.sorted(by: { $0.progress < $1.progress }).first {
                    s.order = order
                    order.staff = s
                    order.progress += dt * Double(game.speed) * speedMult * 0.8
                    if order.progress >= Double(order.item.price) { order.prepared = true }
                }
            } else {
                let pending = game.orders.filter { !$0.done && $0.prepared }
                if let order = pending.sorted(by: { $0.progress < $1.progress }).first {
                    s.order = order
                    order.staff = s
                    order.progress += dt * Double(game.speed) * speedMult * 1.0
                    if order.progress >= Double(order.item.price) { order.done = true; order.delivered = true }
                }
            }
        }
        // staff walk toward the order they serve (visual only)
        for s in game.staff {
            guard let order = s.order ?? game.orders.first(where: { !$0.done && $0.staff?.id == s.id }) else { continue }
            let target = order.atBar ? barPoint() : CGPoint(x: Double(order.customer.pos.x), z: Double(order.customer.pos.z))
            let speed = 1.8 * dt * Double(game.speed)
            let dx = target.x - s.pos.x, dz = target.z - s.pos.z
            let dist = sqrt(dx * dx + dz * dz)
            if dist > 0.05 {
                let step = min(speed, dist)
                s.pos.x += dx / dist * step
                s.pos.z += dz / dist * step
                s.heading = atan2(dz, dx)
            }
        }
        // drop finished orders whose customer has already paid
        game.orders.removeAll { $0.done && $0.customer.state == .paying }
        // free seats of customers who have left their seat
        for i in game.customers.indices {
            let c = game.customers[i]
            if c.state == .paying || c.state == .leaving || c.state == .complaining, let seat = c.seat, c.seatIndex < seat.seatTaken.count {
                seat.seatTaken[c.seatIndex] = false
                game.customers[i].seat = nil
            }
        }
    }
}