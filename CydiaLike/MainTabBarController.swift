import UIKit

final class MainTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()

        let featured = nav(FeaturedViewController(), title: "Featured", icon: "star.fill")
        let sources = nav(SourcesViewController(), title: "Sources", icon: "tray.full.fill")
        let search = nav(SearchViewController(), title: "Search", icon: "magnifyingglass")
        let installed = nav(InstalledViewController(), title: "Installed", icon: "square.stack.3d.up.fill")
        let changes = nav(ChangesViewController(), title: "Changes", icon: "arrow.triangle.2.circlepath")

        viewControllers = [featured, sources, search, installed, changes]
    }

    private func nav(_ root: UIViewController, title: String, icon: String) -> UINavigationController {
        root.title = title
        root.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: icon), tag: 0)
        return UINavigationController(rootViewController: root)
    }
}
