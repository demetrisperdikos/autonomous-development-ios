import SwiftUI

@main
struct MainApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    var body: some View {
        ZStack {
            Color(red: 0.36, green: 0.22, blue: 0.12).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Autonomous Development").font(.system(size: 48, weight: .heavy, design: .serif)).foregroundStyle(.yellow)
                Text("Getting ready…").foregroundStyle(.white.opacity(0.85))
            }
        }
    }
}
