import SwiftUI
import SpriteKit

@main
struct BrickfortApp: App {
    var body: some Scene {
        WindowGroup {
            GameScreen()
        }
    }
}

struct GameScreen: View {
    private let scene: GameScene = {
        let scene = GameScene(size: CGSize(width: 390, height: 844))
        scene.scaleMode = .aspectFill
        return scene
    }()

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
            .persistentSystemOverlays(.hidden)
            .background(Color(red: 0.55, green: 0.76, blue: 0.90))
    }
}
