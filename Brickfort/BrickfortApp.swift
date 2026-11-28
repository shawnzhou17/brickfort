import SwiftUI
import SpriteKit
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        .landscape
    }
}

@main
struct BrickfortApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            GameHost()
                .ignoresSafeArea()
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
        }
    }
}

struct GameHost: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> BattleHostController {
        BattleHostController()
    }

    func updateUIViewController(_ uiViewController: BattleHostController, context: Context) {}
}

final class BattleHostController: UIViewController {
    private let skView = SKView()
    private var presented = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.99, green: 0.82, blue: 0.58, alpha: 1)
        skView.ignoresSiblingOrder = true
        skView.preferredFramesPerSecond = 60
        skView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        skView.frame = view.bounds
        view.addSubview(skView)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let scene = view.window?.windowScene {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { _ in }
        }
        setNeedsUpdateOfSupportedInterfaceOrientations()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        skView.frame = view.bounds
        guard view.bounds.width > view.bounds.height, view.bounds.width > 64 else { return }
        if !presented {
            presented = true
            let scene = GameScene(size: view.bounds.size)
            scene.scaleMode = .resizeFill
            skView.presentScene(scene)
        } else if let scene = skView.scene {
            let bounds = view.bounds.size
            if abs(scene.size.width - bounds.width) > 1 || abs(scene.size.height - bounds.height) > 1 {
                scene.size = bounds
            }
        }
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { .landscapeRight }
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
}
