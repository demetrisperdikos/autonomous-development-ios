import SwiftUI

/// All on-screen controls: top bar, bottom bar, panels.
struct HUD: View {
    @ObservedObject var game: Game
    @State private var panel: Panel? = nil

    enum Panel: String { case build, supplies, staff, report, research }

    var body: some View {
        VStack {
            topBar
            Spacer()
            if let p = panel { panelView(p) }
            bottomBar
        }
        .padding(8)
    }

    // ---------- top bar ----------
    var topBar: some View {
        HStack(spacing: 10) {
            label("🪙 \(game.gold)")
            label("Day \(game.day)")
            label(timeString(game.minutes))
            Button(game.open ? "Open" : "Closed") { game.toggleOpen() }
                .buttonStyle(.bordered)
            Button(game.speed == 1 ? "▶" : "▶▶") { game.speed = game.speed == 1 ? 3 : 1 }
                .buttonStyle(.bordered)
            Spacer()
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    func label(_ text: String) -> some View {
        Text(text).font(.system(size: 14, weight: .semibold, design: .rounded))
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Color.brown.opacity(0.35), in: Capsule())
    }

    func timeString(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        return String(format: "%02d:%02d", h, m)
    }

    // ---------- bottom bar ----------
    var bottomBar: some View {
        HStack(spacing: 8) {
            button("Build", .build)
            button("Supplies", .supplies)
            button("Staff", .staff)
            button("Research", .research)
            button("Report", .report)
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    func button(_ title: String, _ p: Panel) -> some View {
        Button(title) { panel = (panel == p ? nil : p) }
            .buttonStyle(.borderedProminent)
            .tint(panel == p ? .orange : .brown)
    }

    // ---------- panels ----------
    @ViewBuilder
    func panelView(_ p: Panel) -> some View {
        switch p {
        case .build: BuildPanel(game: game)
        case .supplies: SuppliesPanel(game: game)
        case .staff: StaffPanel(game: game)
        case .research: ResearchPanel(game: game)
        case .report: ReportPanel(game: game)
        }
    }
}

struct BuildPanel: View {
    @ObservedObject var game: Game
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Build & Furniture").font(.headline)
            HStack {
                Button("Floor +1 (400)") { game.addFloor() }.buttonStyle(.bordered)
                Button("Build Floor (300)") { game.buildFloor(1) }.buttonStyle(.bordered)
                Button("Stairs (120)") { game.addStairs(0, 2, 2) }.buttonStyle(.bordered)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(FurnitureKind.allCases, id: \.self) { kind in
                        VStack {
                            Text(kind.displayName).font(.system(size: 11))
                            Text("\(kind.price)").font(.caption).foregroundColor(.yellow)
                            Button("Place") { game.quickPlace(kind) }.buttonStyle(.bordered)
                        }
                        .frame(width: 90)
                        .padding(6)
                        .background(Color.brown.opacity(0.3), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            .frame(height: 120)
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct SuppliesPanel: View {
    @ObservedObject var game: Game
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Supplies").font(.headline)
            ForEach(["ale", "wine", "mead", "bread", "stew", "pie"], id: \.self) { key in
                HStack {
                    Text(key.capitalized).frame(width: 70)
                    Text("\(supplyCount(game, key))").frame(width: 40)
                    Button("Buy 5 (\(unitPrice(key) * 5))") { game.buySupply(key, amount: 5) }
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    func supplyCount(_ game: Game, _ key: String) -> Int {
        switch key {
        case "ale": return game.supply.ale
        case "wine": return game.supply.wine
        case "mead": return game.supply.mead
        case "bread": return game.supply.bread
        case "stew": return game.supply.stew
        default: return game.supply.pie
        }
    }

    func unitPrice(_ key: String) -> Int {
        switch key {
        case "ale": return 2
        case "wine": return 4
        case "mead": return 5
        case "bread": return 1
        case "stew": return 3
        default: return 4
        }
    }
}

struct StaffPanel: View {
    @ObservedObject var game: Game
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Staff").font(.headline)
            ForEach(game.staff) { s in
                HStack {
                    Text("\(s.name) — \(s.role)")
                    Spacer()
                    Text("wage \(s.wage)/day")
                }
            }
            HStack {
                Button("Hire Bartender (80)") { game.hire(role: "bartender") }.buttonStyle(.bordered)
                Button("Hire Waitress (80)") { game.hire(role: "waitress") }.buttonStyle(.bordered)
            }
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ResearchPanel: View {
    @ObservedObject var game: Game
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Research").font(.headline)
            Button("Bigger Cell (150)") { game.researchBuy("biggerCell") }.buttonStyle(.bordered)
            Button("Faster Staff (200)") { game.researchBuy("fasterStaff") }.buttonStyle(.bordered)
            Button("Cozy Decor (120)") { game.researchBuy("cozyDecor") }.buttonStyle(.bordered)
            Text("Prestige: \(game.prestige)").font(.caption)
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ReportPanel: View {
    @ObservedObject var game: Game
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Daily Report").font(.headline)
            if let r = game.lastReport {
                Text("Day \(r.day)")
                Text("Revenue: \(r.revenue)")
                Text("Wages: \(r.wages)")
                Text("Restock: \(r.restockCost)")
                Text("Customers: \(r.customers)")
                Text("Profit: \(r.profit)").bold()
            } else {
                Text("No report yet — finish a day.")
            }
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}