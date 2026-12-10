import Foundation
import SceneKit

/// A customer: independent entity with its own state machine.
final class Customer {
    let id = UUID()
    let name: String
    let appearance: Int          // 0..5 palette variant
    let klass: Int               // 0 common, 1 merchant, 2 noble
    let budget: Int
    var hunger: Double
    var thirst: Double
    var patience: Double
    var satisfaction: Double
    var prefersFood: Bool

    // position in world coords (x, z), floor
    var pos: CGPoint = .zero
    var floor = 0
    var heading: CGFloat = 0

    enum State: String { case entering, seekingSeat, walkingToSeat, sitting, ordering, waiting, consuming, paying, leaving, complaining }
    var state: State = .entering

    var seat: Furniture?
    var seatIndex = 0
    var order: Order?
    var path: [CGPoint] = []
    var pathIndex = 0
    var timer: Double = 0
    var paid = 0
    var arrived = false
    var node: SCNNode?   // set by scene

    init(name: String, appearance: Int, klass: Int) {
        self.name = name
        self.appearance = appearance
        self.klass = klass
        switch klass {
        case 1: budget = 30 + Int.random(in: 0...20); prefersFood = Bool.random()
        case 2: budget = 60 + Int.random(in: 0...40); prefersFood = Bool.random()
        default: budget = 12 + Int.random(in: 0...10); prefersFood = Bool.random()
        }
        hunger = Double.random(in: 0.3...1.0)
        thirst = Double.random(in: 0.3...1.0)
        patience = 60 + Double.random(in: 0...60)
        satisfaction = 0.5
    }
}

/// An order at the bar or table.
final class Order {
    let id = UUID()
    var item: MenuItem
    var customer: Customer
    var floor = 0
    var atBar = false
    var progress: Double = 0
    var done = false
    var delivered = false
    var staff: StaffMember?
}
