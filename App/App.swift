import SwiftUI

struct RootView: View {
    @StateObject var game = Game()

    var body: some View {
        ZStack {
            TavernSceneView(game: game)
                .ignoresSafeArea()
            HUD(game: game)
        }
        .onAppear { game.start() }
    }
}

struct ContentView: View {
    var body: some View {
        RootView()
    }
}
