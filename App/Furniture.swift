import Foundation

/// One purchasable object in the tavern.
struct Furniture: Codable, Identifiable {
    var id: UUID = UUID()
    var kind: FurnitureKind
    var floor: Int          // 0 = ground
    var gx: Int             // grid cell (lower-left corner)
    var gy: Int
    var rot: Int = 0        // 0..3, 90° steps
    var occupiedSeats: [Int] = []   // seat indices on this furniture
    var seatTaken: [Bool] = []
}

enum FurnitureKind: String, Codable, CaseIterable {
    // Dining
    case smallTable, largeTable, bench, chair, stool
    // Bar
    case barCounter, aleBarrel, wineBarrel, beerTap, storageShelf
    // Kitchen
    case cookingStation, oven, prepTable, ingredientStorage, washingStation
    // Accommodation
    case singleBed, doubleBed, wardrobe, nightstand
    // Decoration
    case candle, chandelier, rug, painting, plant, fireplace, curtain, shield, bookshelf

    var displayName: String {
        switch self {
        case .smallTable: return "Small Table"
        case .largeTable: return "Large Table"
        case .bench: return "Bench"
        case .chair: return "Chair"
        case .stool: return "Stool"
        case .barCounter: return "Bar Counter"
        case .aleBarrel: return "Ale Barrel"
        case .wineBarrel: return "Wine Barrel"
        case .beerTap: return "Beer Tap"
        case .storageShelf: return "Storage Shelf"
        case .cookingStation: return "Cooking Station"
        case .oven: return "Oven"
        case .prepTable: return "Prep Table"
        case .ingredientStorage: return "Ingredient Storage"
        case .washingStation: return "Washing Station"
        case .singleBed: return "Single Bed"
        case .doubleBed: return "Double Bed"
        case .wardrobe: return "Wardrobe"
        case .nightstand: return "Nightstand"
        case .candle: return "Candle"
        case .chandelier: return "Chandelier"
        case .rug: return "Rug"
        case .painting: return "Painting"
        case .plant: return "Plant"
        case .fireplace: return "Fireplace"
        case .curtain: return "Curtains"
        case .shield: return "Shield"
        case .bookshelf: return "Bookshelf"
        }
    }

    var category: String {
        switch self {
        case .smallTable, .largeTable, .bench, .chair, .stool: return "Dining"
        case .barCounter, .aleBarrel, .wineBarrel, .beerTap, .storageShelf: return "Bar"
        case .cookingStation, .oven, .prepTable, .ingredientStorage, .washingStation: return "Kitchen"
        case .singleBed, .doubleBed, .wardrobe, .nightstand: return "Rooms"
        case .candle, .chandelier, .rug, .painting, .plant, .fireplace, .curtain, .shield, .bookshelf: return "Decor"
        }
    }

    /// footprint in cells (w, h) at rotation 0
    var size: (Int, Int) {
        switch self {
        case .smallTable: return (1, 1)
        case .largeTable: return (2, 1)
        case .bench: return (2, 1)
        case .chair: return (1, 1)
        case .stool: return (1, 1)
        case .barCounter: return (2, 1)
        case .aleBarrel, .wineBarrel: return (1, 1)
        case .beerTap: return (1, 1)
        case .storageShelf: return (2, 1)
        case .cookingStation: return (2, 1)
        case .oven: return (1, 1)
        case .prepTable: return (2, 1)
        case .ingredientStorage: return (1, 1)
        case .washingStation: return (1, 1)
        case .singleBed: return (1, 2)
        case .doubleBed: return (2, 2)
        case .wardrobe: return (1, 1)
        case .nightstand: return (1, 1)
        case .candle: return (1, 1)
        case .chandelier: return (1, 1)
        case .rug: return (2, 2)
        case .painting: return (1, 1)
        case .plant: return (1, 1)
        case .fireplace: return (2, 1)
        case .curtain: return (1, 1)
        case .shield: return (1, 1)
        case .bookshelf: return (1, 1)
        }
    }

    var price: Int {
        switch self {
        case .smallTable: return 60
        case .largeTable: return 110
        case .bench: return 40
        case .chair: return 35
        case .stool: return 20
        case .barCounter: return 150
        case .aleBarrel: return 80
        case .wineBarrel: return 120
        case .beerTap: return 90
        case .storageShelf: return 70
        case .cookingStation: return 180
        case .oven: return 160
        case .prepTable: return 90
        case .ingredientStorage: return 80
        case .washingStation: return 60
        case .singleBed: return 120
        case .doubleBed: return 200
        case .wardrobe: return 70
        case .nightstand: return 40
        case .candle: return 15
        case .chandelier: return 140
        case .rug: return 60
        case .painting: return 50
        case .plant: return 25
        case .fireplace: return 220
        case .curtain: return 30
        case .shield: return 35
        case .bookshelf: return 85
        }
    }

    /// prestige added to the tavern (decor & comfort)
    var prestige: Int {
        switch self {
        case .smallTable, .largeTable, .bench, .chair, .stool: return 1
        case .barCounter, .aleBarrel, .wineBarrel, .beerTap, .storageShelf: return 2
        case .cookingStation, .oven, .prepTable, .ingredientStorage, .washingStation: return 2
        case .singleBed, .doubleBed, .wardrobe, .nightstand: return 3
        case .candle: return 1
        case .chandelier: return 4
        case .rug: return 2
        case .painting: return 2
        case .plant: return 1
        case .fireplace: return 6
        case .curtain: return 1
        case .shield: return 1
        case .bookshelf: return 2
        }
    }

    /// seats this furniture provides (indices into the tavern seat list)
    var seatCount: Int {
        switch self {
        case .smallTable: return 1
        case .largeTable: return 3
        case .bench: return 2
        case .chair: return 1
        case .stool: return 1
        default: return 0
        }
    }

    /// Grid cells occupied at the current rotation (relative to gx, gy).
    func cells(gx: Int, gy: Int, rot: Int) -> [(Int, Int)] {
        let (w, h) = size
        let rw = rot % 2 == 1 ? h : w
        let rh = rot % 2 == 1 ? w : h
        var out = [(Int, Int)]()
        for dy in 0..<rh {
            for dx in 0..<rw { out.append((gx + dx, gy + dy)) }
        }
        return out
    }

    /// does it block walking?
    var blocks: Bool {
        switch self {
        case .rug, .candle, .chandelier, .painting, .curtain, .shield: return false
        default: return true
        }
    }

    /// can be placed on an upper floor?
    var needsFloor: Bool { true }

    /// wall-mounted (painting, shield, curtain) attach to a wall cell
    var wallMounted: Bool {
        self == .painting || self == .shield || self == .curtain
    }
}
