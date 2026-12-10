import Foundation

/// A wall cell on a floor. kind: 0 = solid wall, 1 = door, 2 = window.
struct WallCell: Codable {
    var kind: Int
}

/// Stairs occupy one cell; connects floor f to f+1.
struct Stairs: Codable {
    var floor: Int
    var gx: Int
    var gy: Int
}

/// The whole tavern grid, per floor.
struct TavernFloor: Codable {
    var width: Int
    var depth: Int
    var built: Bool = false          // floor constructed?
    var floorMaterial: Int = 0       // 0 wood, 1 stone, 2 tile
    var wallMaterial: Int = 0        // 0 stone, 1 plaster+timber, 2 wood
    var walls: [[WallCell]] = []     // [depth][width]
}

/// Drinks and food the tavern stocks.
struct Supply: Codable {
    var ale: Int = 0
    var wine: Int = 0
    var mead: Int = 0
    var bread: Int = 0
    var stew: Int = 0
    var pie: Int = 0
}

struct MenuItem: Codable {
    var name: String
    var price: Int
    var supplyKey: String   // "ale", "wine", ...
    var isFood: Bool
}

let menu: [MenuItem] = [
    MenuItem(name: "Ale", price: 4, supplyKey: "ale", isFood: false),
    MenuItem(name: "Wine", price: 7, supplyKey: "wine", isFood: false),
    MenuItem(name: "Mead", price: 9, supplyKey: "mead", isFood: false),
    MenuItem(name: "Bread", price: 3, supplyKey: "bread", isFood: true),
    MenuItem(name: "Stew", price: 8, supplyKey: "stew", isFood: true),
    MenuItem(name: "Pie", price: 10, supplyKey: "pie", isFood: true),
]

func menuItem(_ key: String) -> MenuItem { menu.first { $0.supplyKey == key }! }

/// Research upgrades.
struct Research: Codable {
    var biggerCell: Bool = false     // +1 tavern capacity (more customers)
    var fasterStaff: Bool = false    // staff work 25% faster
    var cozyDecor: Bool = false      // decor prestige x1.5
}

struct StaffRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String
    var role: String   // "bartender" or "waitress"
    var wage: Int
}

/// Everything persisted.
struct SaveData: Codable {
    var gold: Int
    var day: Int
    var minutes: Int            // minutes since midnight, 0..1439
    var open: Bool
    var floors: [TavernFloor]
    var furniture: [Furniture]
    var stairs: [Stairs]
    var supply: Supply
    var research: Research
    var staff: [StaffRecord]
    var prestige: Int
    var totalRevenue: Int
    var lastReport: DayReport?
}

struct DayReport: Codable {
    var day: Int
    var revenue: Int
    var wages: Int
    var restockCost: Int
    var customers: Int
    var profit: Int
}
