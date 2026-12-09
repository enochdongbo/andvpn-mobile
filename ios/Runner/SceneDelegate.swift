import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    openURLContexts URLContexts: Set<UIOpenURLContext>
  ) {
    for ctx in URLContexts {
      _ = IncomingShare.handleOpenURL(ctx.url)
    }
    super.scene(scene, openURLContexts: URLContexts)
  }
}
