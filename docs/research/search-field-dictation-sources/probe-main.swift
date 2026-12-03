import UIKit
import SwiftUI

// Variant chosen by launch argument: -variant X
let variant = UserDefaults.standard.string(forKey: "variant") ?? "A"

final class SC: UIViewController, UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {}
}

struct SUI: View {
    @State var t = ""
    let v: String
    var body: some View {
        NavigationStack {
            List(0..<20, id: \.self) { Text("row \($0)") }
                .navigationTitle("probe \(v)")
                .searchable(text: $t, placement: v == "S2" ? .navigationBarDrawer(displayMode: .always) : .automatic)
                .modifier(Dict(v: v))
        }
    }
}
struct Dict: ViewModifier {
    let v: String
    func body(content: Content) -> some View {
        if v == "S3" { content.searchDictationBehavior(.inline(activation: .onSelect)) }
        else { content }
    }
}

final class Host: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "probe \(variant)"
        switch variant {
        case "C": // bare UISearchTextField
            let f = UISearchTextField(frame: CGRect(x: 20, y: 140, width: 350, height: 44))
            f.placeholder = "Search"
            view.addSubview(f)
        case "T": // bare UITextField with a UISearchTextField-like style
            let f = UITextField(frame: CGRect(x: 20, y: 140, width: 350, height: 44))
            f.borderStyle = .roundedRect; f.placeholder = "plain UITextField"
            view.addSubview(f)
        case "B": // UISearchBar in a plain view
            let b = UISearchBar(frame: CGRect(x: 0, y: 120, width: 390, height: 56))
            b.placeholder = "Search"; view.addSubview(b)
        case "A", "P", "I":
            let sc = UISearchController(searchResultsController: nil)
            sc.searchResultsUpdater = nil
            navigationItem.searchController = sc
            if variant == "P" { navigationItem.preferredSearchBarPlacement = .stacked }
            if variant == "I" { navigationItem.preferredSearchBarPlacement = .integrated }
            navigationItem.hidesSearchBarWhenScrolling = false
        case "K": // toolbar-integrated bottom search (iOS 26)
            let sc = UISearchController(searchResultsController: nil)
            navigationItem.searchController = sc
            if #available(iOS 26.0, *) {
                navigationItem.preferredSearchBarPlacement = .integratedButton
                navigationItem.searchBarPlacementAllowsToolbarIntegration = true
            }
        default: break
        }
    }
}

@main final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        if variant.hasPrefix("S") {
            window?.rootViewController = UIHostingController(rootView: SUI(v: variant))
        } else if variant == "TAB" {
            let tb = UITabBarController()
            let h = UINavigationController(rootViewController: Host())
            h.tabBarItem = UITabBarItem(title: "Home", image: UIImage(systemName: "house"), tag: 0)
            let s = UISearchTab { _ in
                let n = UINavigationController(rootViewController: UIViewController())
                let sc = UISearchController(searchResultsController: nil)
                n.viewControllers[0].navigationItem.searchController = sc
                return n
            }
            tb.tabs = [UITab(title: "Home", image: UIImage(systemName: "house"), identifier: "h") { _ in h }, s]
            window?.rootViewController = tb
        } else {
            window?.rootViewController = UINavigationController(rootViewController: Host())
        }
        window?.makeKeyAndVisible()
        return true
    }
}
