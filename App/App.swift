import SwiftUI

struct RootView: View {
    @StateObject var game = Game()
    let simulation = Simulation()

    var body: some View {
        ZStack {
            TavernSceneView(game: game)
                .ignoresSafeArea()
            HUD(game: game)
        }
        .onAppear { simulation.start(game) }
    }
}

struct ContentView: View {
    var body: some View {
        RootView()
    }
}
