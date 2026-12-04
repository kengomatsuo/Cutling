//
//  SettingsMiniature.swift
//  Cutling
//
//  Settings itself, for the picture in the setup guide (SettingsDemo.swift): the parts iOS's Settings is built from, a
//  UINavigationController, grouped UITableViews with the system's own cells, UISwitches, disclosure chevron, header and
//  footer, laid out at the width Settings has on this device, so iOS draws Cutling's page and its Keyboards page here as it
//  draws them in Settings, on every iOS, in light and dark, left to right or right to left. Nothing in it is drawn by
//  Cutling but the touch mark. What the rows say is iOS's (SettingsWords), and what the switches show is this device's.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import CoreTelephony
import SwiftUI
import UIKit

// MARK: - What Settings shows on this device

/// The words, names and switches of Cutling's two pages in Settings, as this device's Settings has them.
struct SettingsMiniatureContent: Equatable {
    var words = SettingsWords()
    /// Cutling's name in the language Settings is in: the title of its page.
    var appName = "Cutling"
    /// The keyboard's own name: the label of its switch.
    var keyboardName = "Cutling"
    var backgroundRefreshOn = true
    var cellularDataOn = true
    /// A simulator has no cellular radio, and its Settings shows the Cellular Data switch off and dimmed.
    var cellularDataEnabled = true
    var rightToLeft = false
    /// iOS 26 and later draw Settings in their own look and words.
    var newSystem = true

    /// The languages of the device, in the person's order. A language chosen for Cutling alone (Settings > Cutling >
    /// Language) replaces the list inside the app, and Settings is not in that language, so the device's own list is read
    /// from where iOS keeps it. A launch argument (a test or screenshot run in one language) stands for the device's.
    static var deviceLanguages: [String] {
        if UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["AppleLanguages"] != nil {
            return Locale.preferredLanguages
        }
        let device = CFPreferencesCopyValue("AppleLanguages" as CFString, kCFPreferencesAnyApplication,
                                            kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? [String]
        return device ?? Locale.preferredLanguages
    }

    @MainActor static func current() -> SettingsMiniatureContent {
        var content = SettingsMiniatureContent()
        let languages = deviceLanguages
        if #available(iOS 26, *) { content.newSystem = true } else { content.newSystem = false }
        let table = Bundle.main.url(forResource: "SettingsWords", withExtension: "plist")
            .flatMap { NSDictionary(contentsOf: $0) as? SettingsWords.Table } ?? [:]
        content.words = SettingsWords.resolve(table, newSystem: content.newSystem, languages: languages)
        let language = SettingsWords.language(among: Array((table[content.newSystem ? "new" : "old"] ?? [:]).keys), for: languages)
        content.rightToLeft = Locale.Language(identifier: language).characterDirection == .rightToLeft
        content.appName = displayName(of: .main, for: languages) ?? "Cutling"
        let keyboard = Bundle.main.builtInPlugInsURL.flatMap { Bundle(url: $0.appendingPathComponent("CutlingKeyboard.appex")) }
        content.keyboardName = keyboard.flatMap { displayName(of: $0, for: languages) } ?? content.appName
        content.backgroundRefreshOn = UIApplication.shared.backgroundRefreshStatus == .available
        content.cellularDataOn = CellularDataSwitch.shared.isOn
        #if targetEnvironment(simulator)
        content.cellularDataEnabled = false
        #endif
        return content
    }

    /// A bundle's name as iOS shows it to a person with these languages: from the bundle's own localization for them.
    private static func displayName(of bundle: Bundle, for languages: [String]) -> String? {
        let plain = (bundle.infoDictionary?["CFBundleDisplayName"] ?? bundle.infoDictionary?["CFBundleName"]) as? String
        guard let localization = Bundle.preferredLocalizations(from: bundle.localizations, forPreferences: languages).first,
              let url = bundle.url(forResource: "InfoPlist", withExtension: "strings", subdirectory: nil, localization: localization),
              let names = NSDictionary(contentsOf: url) as? [String: String] else { return plain }
        return names["CFBundleDisplayName"] ?? names["CFBundleName"] ?? plain
    }
}

/// Settings > Cutling > Cellular Data, as iOS reports it. iOS answers a moment after it is first asked.
nonisolated final class CellularDataSwitch: @unchecked Sendable {
    static let shared = CellularDataSwitch()
    private let data = CTCellularData()
    private let lock = NSLock()
    private var restricted = false

    private init() {
        #if targetEnvironment(simulator)
        // A simulator has no cellular radio, and its Settings shows the switch off.
        restricted = true
        #else
        restricted = data.restrictedState == .restricted
        data.cellularDataRestrictionDidUpdateNotifier = { [weak self] state in
            guard let self, state != .restrictedStateUnknown else { return }
            lock.lock(); restricted = state == .restricted; lock.unlock()
        }
        #endif
    }

    var isOn: Bool { lock.lock(); defer { lock.unlock() }; return !restricted }
}

// MARK: - One page

/// One page of Settings: a grouped table of the system's cells, each a switch or a row that opens a page.
final class SettingsMiniaturePage: UITableViewController {
    struct Row: Equatable {
        var title: String
        var icon: SettingsMiniatureIcon?
        /// The switch's state; nil for a row that opens a page and so ends in a chevron.
        var isOn: Bool?
        /// A switch Settings shows dimmed, as it can not be changed.
        var isEnabled = true
    }

    private(set) var rows: [Row]
    private let header: String?
    private let footer: (text: String, link: String)?
    /// The cells, kept: the picture has at most three, and its switches and pressed row are reached through them.
    private var cells: [UITableViewCell] = []

    init(title: String, header: String? = nil, rows: [Row], footer: (text: String, link: String)? = nil) {
        self.rows = rows
        self.header = header
        self.footer = footer
        super.init(style: .insetGrouped)
        self.title = title
        navigationItem.largeTitleDisplayMode = .never
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.isScrollEnabled = false
        cells = rows.map(cell)
    }

    private func cell(for row: Row) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        if SettingsMiniatureBuild.current == .configured {
            var content = UIListContentConfiguration.cell()
            content.text = row.title
            content.image = row.icon?.image
            cell.contentConfiguration = content
        } else {
            cell.textLabel?.text = row.title
            cell.imageView?.image = row.icon?.image
        }
        if let isOn = row.isOn {
            let toggle = UISwitch()
            toggle.isOn = isOn
            toggle.isEnabled = row.isEnabled
            cell.accessoryView = toggle
            cell.selectionStyle = .none
        } else {
            cell.accessoryType = .disclosureIndicator
        }
        return cell
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 1 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { cells[indexPath.row] }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { header }

    override func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        guard let footer else { return nil }
        // The system's grouped footer, its last words in the tint as Settings sets a link.
        let view = UITableViewHeaderFooterView(reuseIdentifier: nil)
        var content = UIListContentConfiguration.groupedFooter()
        let text = NSMutableAttributedString(string: footer.text + " ")
        text.append(NSAttributedString(string: footer.link, attributes: [.foregroundColor: UIColor.tintColor]))
        content.attributedText = text
        view.contentConfiguration = content
        return view
    }

    // MARK: Changes the picture plays

    /// Sets the rows; a last row that is new grows in and one that left closes, as the table animates them.
    func setRows(_ new: [Row], animated: Bool) {
        let old = rows
        guard new != old else { return }
        rows = new
        guard isViewLoaded else { return }
        let kept = min(old.count, new.count)
        if animated, old.prefix(kept).map(\.title) == new.prefix(kept).map(\.title), old.count != new.count {
            for index in 0..<kept { setOn(new[index].isOn, at: index, animated: true) }
            let changed = (kept..<max(old.count, new.count)).map { IndexPath(row: $0, section: 0) }
            if new.count > old.count {
                cells.append(contentsOf: new[kept...].map(cell))
                tableView.insertRows(at: changed, with: .automatic)
            } else {
                cells.removeLast(old.count - kept)
                tableView.deleteRows(at: changed, with: .automatic)
            }
        } else if old.map(\.title) == new.map(\.title) {
            for index in new.indices { setOn(new[index].isOn, at: index, animated: animated) }
        } else {
            cells = new.map(cell)
            tableView.reloadData()
        }
    }

    private func setOn(_ isOn: Bool?, at index: Int, animated: Bool) {
        guard let isOn, let toggle = toggle(at: index), toggle.isOn != isOn else { return }
        toggle.setOn(isOn, animated: animated)
    }

    func toggle(at index: Int) -> UISwitch? {
        cells.indices.contains(index) ? cells[index].accessoryView as? UISwitch : nil
    }

    /// The foot of what the page shows, in the table's space: under the footer's last line where there is a footer, else
    /// the last row's foot.
    var contentBottom: CGFloat {
        tableView.layoutIfNeeded()
        let row = tableView.rectForRow(at: IndexPath(row: rows.count - 1, section: 0)).maxY
        guard footer != nil, let view = tableView.footerView(forSection: 0) else { return row }
        let labels = Self.labels(in: view)
        guard !labels.isEmpty else { return max(row, tableView.rectForFooter(inSection: 0).maxY) }
        return labels.map { $0.convert($0.bounds, to: tableView).maxY }.max() ?? row
    }

    private static func labels(in view: UIView) -> [UIView] {
        view.subviews.flatMap { ($0 is UILabel || $0 is UITextView) ? [$0] : labels(in: $0) }
    }

    func setPressed(_ pressed: Bool, at index: Int, animated: Bool) {
        guard cells.indices.contains(index) else { return }
        cells[index].setHighlighted(pressed, animated: animated)
    }
}

/// Which of the system's parts the pages are built from, while the proof finds the one Settings itself uses on each iOS
/// (`-SETTINGS_DEMO_BUILD classic|configured|list`).
enum SettingsMiniatureBuild: String {
    /// UITableViewCell's own label and image view, as Preferences' cells have them.
    case classic
    /// UITableViewCell with the list content configuration.
    case configured
    /// SwiftUI's List.
    case list

    /// Set by the gallery's previews.
    static var forced: SettingsMiniatureBuild?

    static var current: SettingsMiniatureBuild {
        #if DEBUG
        if let forced { return forced }
        if let name = UserDefaults.standard.string(forKey: "SETTINGS_DEMO_BUILD"), let build = SettingsMiniatureBuild(rawValue: name) { return build }
        #endif
        return .classic
    }
}

/// A page as SwiftUI's List builds it.
struct SettingsMiniatureList: View {
    let header: String?
    let rows: [SettingsMiniaturePage.Row]
    let footer: (text: String, link: String)?

    var body: some View {
        List {
            Section {
                ForEach(rows, id: \.title) { row in
                    if let isOn = row.isOn {
                        Toggle(isOn: .constant(isOn)) { label(row) }.disabled(!row.isEnabled)
                    } else {
                        HStack {
                            label(row)
                            Spacer()
                            Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                    }
                }
            } header: {
                if let header { Text(header) }
            } footer: {
                if let footer { Text(footer.text + " ") + Text(footer.link).foregroundColor(Color(.systemBlue)) }
            }
        }
        .scrollDisabled(true)
    }

    @ViewBuilder private func label(_ row: SettingsMiniaturePage.Row) -> some View {
        if let icon = row.icon?.image {
            Label { Text(row.title) } icon: { Image(uiImage: icon) }
        } else {
            Text(row.title)
        }
    }
}

/// The three icons Settings leads these rows with. iOS makes them inside Settings and gives apps no way to ask for
/// them, so they are Settings' own pixels, shot from each look of each system (Assets.xcassets/Settings).
enum SettingsMiniatureIcon: String {
    case backgroundAppRefresh = "BackgroundAppRefresh"
    case cellularData = "CellularData"
    case keyboard = "Keyboard"

    var image: UIImage? {
        var system = "17"
        if #available(iOS 26, *) { system = "26" }
        return UIImage(named: "Settings/\(rawValue)\(system)") ?? UIImage(named: "Settings/\(rawValue)26")
    }
}

// MARK: - The two pages in their navigation controller

/// Cutling's page in Settings and its Keyboards page, in a navigation controller as Settings has them, showing one moment
/// of the picture's loop (`SettingsDemoState`). It takes no touch and VoiceOver skips it.
final class SettingsMiniatureController: UIViewController {
    let mode: SettingsDemoMode
    private let content: SettingsMiniatureContent
    private let stack = UINavigationController()
    /// Settings' own first page, never seen: it stands under Cutling's page so that page has its back button.
    private let settingsList = UIViewController()
    private let appPage: SettingsMiniaturePage
    private let keyboardsPage: SettingsMiniaturePage
    private let mark = SettingsTouchMark()
    private var shown: SettingsDemoState
    private var laidOutOnce = false

    /// Under the last row, down to the picture's foot.
    static let footMargin: CGFloat = 16

    init(mode: SettingsDemoMode, content: SettingsMiniatureContent, state: SettingsDemoState) {
        self.mode = mode
        self.content = content
        shown = state
        let words = content.words
        appPage = SettingsMiniaturePage(title: content.appName, header: words.allowAccess(to: content.appName), rows: [
            .init(title: words.backgroundAppRefresh, icon: .backgroundAppRefresh, isOn: content.backgroundRefreshOn),
            .init(title: words.cellularData, icon: .cellularData, isOn: content.cellularDataOn, isEnabled: content.cellularDataEnabled),
            .init(title: words.keyboards, icon: .keyboard),
        ])
        keyboardsPage = SettingsMiniaturePage(title: words.keyboards, rows: Self.keyboardRows(content, state),
                                              footer: (words.footer, words.footerLink))
        super.init(nibName: nil, bundle: nil)
        settingsList.title = words.settings
        stack.setViewControllers(pages(for: state), animated: false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private static func keyboardRows(_ content: SettingsMiniatureContent, _ state: SettingsDemoState) -> [SettingsMiniaturePage.Row] {
        var rows = [SettingsMiniaturePage.Row(title: content.keyboardName, isOn: state.cutlingOn)]
        if state.fullAccessShown {
            // iOS 26 leads Allow Full Access with the keyboard icon; iOS 17 gives it none.
            rows.append(.init(title: content.words.allowFullAccess, icon: content.newSystem ? .keyboard : nil, isOn: state.fullAccessOn))
        }
        return rows
    }

    private func pages(for state: SettingsDemoState) -> [UIViewController] {
        guard SettingsMiniatureBuild.current == .list else {
            return state.page == .keyboards ? [settingsList, appPage, keyboardsPage] : [settingsList, appPage]
        }
        let words = content.words
        let app = UIHostingController(rootView: SettingsMiniatureList(header: words.allowAccess(to: content.appName), rows: appPage.rows, footer: nil))
        app.title = content.appName
        let keyboards = UIHostingController(rootView: SettingsMiniatureList(header: nil, rows: Self.keyboardRows(content, state),
                                                                            footer: (words.footer, words.footerLink)))
        keyboards.title = words.keyboards
        for page in [app, keyboards] { page.navigationItem.largeTitleDisplayMode = .never }
        return state.page == .keyboards ? [settingsList, app, keyboards] : [settingsList, app]
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // Settings is in the device's language and at the default text size, whatever Cutling is set to.
        traitOverrides.preferredContentSizeCategory = .large
        traitOverrides.layoutDirection = content.rightToLeft ? .rightToLeft : .leftToRight
        view.semanticContentAttribute = content.rightToLeft ? .forceRightToLeft : .forceLeftToRight
        stack.view.semanticContentAttribute = view.semanticContentAttribute
        stack.navigationBar.semanticContentAttribute = view.semanticContentAttribute
        // Settings has the system's tint, not Cutling's green.
        view.tintColor = .systemBlue
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        // Settings stands under the status bar, and iOS lays a bar out differently where there is none (taller, as in a
        // sheet). So the pages get the status bar's own height as their top safe area and stand that much higher than
        // the picture, whose top edge is then the top of Settings' bar.
        stack.additionalSafeAreaInsets.top = Self.statusBarHeight
        addChild(stack)
        view.addSubview(stack.view)
        stack.didMove(toParent: self)
        view.clipsToBounds = true
        stack.view.alpha = shown.dissolved ? 0 : 1
        mark.alpha = 0
        view.addSubview(mark)
    }

    /// A picture made mid-loop (a still, the gallery) starts with its mark and its pressed row where they belong, which
    /// only the laid-out pages can say.
    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let top = Self.statusBarHeight
        let frame = CGRect(x: 0, y: -top, width: view.bounds.width, height: view.bounds.height + top)
        if stack.view.frame != frame { stack.view.frame = frame }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !laidOutOnce, view.bounds.width > 0 else { return }
        laidOutOnce = true
        let first = shown
        shown.mark = nil
        shown.markPressed = false
        shown.rowPressed = false
        show(first, animated: false)
    }

    /// The picture stands in the middle of a page: no bar or screen edge of Cutling's may push Settings' own bar down
    /// when the page scrolls it under them.
    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        let around = view.safeAreaInsets, added = additionalSafeAreaInsets
        let wanted = UIEdgeInsets(top: added.top - around.top, left: added.left - around.left,
                                  bottom: added.bottom - around.bottom, right: added.right - around.right)
        if wanted != added { additionalSafeAreaInsets = wanted }
    }

    // MARK: Showing a moment

    func show(_ state: SettingsDemoState, animated: Bool) {
        let old = shown
        shown = state
        guard isViewLoaded else { return }
        if state.dissolved != old.dissolved {
            UIView.animate(withDuration: animated ? 0.2 : 0, delay: 0, options: [state.dissolved ? .curveEaseOut : .curveEaseIn, .beginFromCurrentState]) {
                self.stack.view.alpha = state.dissolved ? 0 : 1
            }
        }
        if state.page != old.page { stack.setViewControllers(pages(for: state), animated: animated) }
        keyboardsPage.setRows(Self.keyboardRows(content, state), animated: animated)
        if state.rowPressed != old.rowPressed { appPage.setPressed(state.rowPressed, at: appPage.rows.count - 1, animated: animated) }
        showMark(state, from: old, animated: animated)
    }

    private func showMark(_ state: SettingsDemoState, from old: SettingsDemoState, animated: Bool) {
        let visible = state.mark != nil && !state.dissolved
        if let target = state.mark, state.mark != old.mark, let point = point(of: target) {
            // Lands where it will tap: placed unseen, then it appears.
            mark.center = point
            mark.transform = CGAffineTransform(scaleX: 0.7, y: 0.7)
        }
        let scale: CGFloat = state.markPressed ? 0.86 : 1
        let change = {
            self.mark.alpha = visible ? 1 : 0
            if visible { self.mark.transform = CGAffineTransform(scaleX: scale, y: scale) }
        }
        guard animated else { return change() }
        let pressing = state.markPressed != old.markPressed && state.mark == old.mark
        UIView.animate(withDuration: pressing ? 0.1 : 0.2, delay: 0, options: [.curveEaseOut, .beginFromCurrentState], animations: change)
    }

    /// Where the touch lands, in the picture: the middle of a switch, or 0.72 of the way along the Keyboards row.
    private func point(of target: SettingsDemoMark) -> CGPoint? {
        view.layoutIfNeeded()
        switch target {
        case .keyboards:
            appPage.tableView.layoutIfNeeded()
            let row = appPage.tableView.rectForRow(at: IndexPath(row: appPage.rows.count - 1, section: 0))
            let along: CGFloat = content.rightToLeft ? 0.28 : 0.72
            return appPage.tableView.convert(CGPoint(x: appPage.tableView.bounds.width * along, y: row.midY), to: view)
        case .cutlingSwitch, .fullAccessSwitch:
            keyboardsPage.tableView.layoutIfNeeded()
            guard let toggle = keyboardsPage.toggle(at: target == .cutlingSwitch ? 0 : 1) else { return nil }
            return toggle.convert(CGPoint(x: toggle.bounds.midX, y: toggle.bounds.midY), to: view)
        }
    }

    // MARK: Size

    /// The status bar's height on this device: the top safe area of the app's window.
    static var statusBarHeight: CGFloat {
        if let known = knownStatusBarHeight { return known }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow) ?? windows.first else { return 0 }
        knownStatusBarHeight = window.safeAreaInsets.top
        return window.safeAreaInsets.top
    }
    private static var knownStatusBarHeight: CGFloat?

    /// How tall Settings is from the top of its bar to `footMargin` under what the page showing shows: its last row, or
    /// on the Keyboards page the footer's last line, which a picture that cut it would show cut through.
    private var measuredHeight: CGFloat {
        view.layoutIfNeeded()
        guard let page = stack.topViewController as? SettingsMiniaturePage else { return 0 }
        let bottom = page.contentBottom
        return page.tableView.convert(CGPoint(x: 0, y: bottom), to: view).y + Self.footMargin
    }

    private static var heights: [String: CGFloat] = [:]

    /// The picture's height at `width`: its tallest moment, measured once on the real pages. Mode `add` shows Cutling's
    /// page (a header and three rows) and then the Keyboards page with both switches and its footer, whichever is taller
    /// in this language; mode `fullAccess` is the Keyboards page alone. The pages are laid out for the measurement in a
    /// window of their own that is never seen, since a table outside a window does not size its header, rows and footer.
    static func designHeight(mode: SettingsDemoMode, width: CGFloat, content: SettingsMiniatureContent) -> CGFloat {
        let key = "\(mode) \(width) \(content.words.keyboards) \(content.appName) \(SettingsMiniatureBuild.current)"
        if let known = heights[key] { return known }
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return 260 }
        let keyboards = SettingsDemoState(page: .keyboards, cutlingOn: true, fullAccessShown: true)
        let moments = mode == .add ? [SettingsDemoState(), keyboards] : [keyboards]
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: width, height: 900)
        window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue - 1)
        window.alpha = 0
        window.isUserInteractionEnabled = false
        var height: CGFloat = 0
        for moment in moments {
            let controller = SettingsMiniatureController(mode: mode, content: content, state: moment)
            window.rootViewController = controller
            window.isHidden = false
            window.layoutIfNeeded()
            height = max(height, controller.measuredHeight.rounded(.up))
        }
        window.isHidden = true
        window.rootViewController = nil
        guard height > footMargin else { return 260 }
        heights[key] = height
        return height
    }
}

/// The circle that shows where a finger touches: 44 across with a 2-point ring. It appears at 0.7 of its size, rests at
/// full size and presses to 0.86.
private final class SettingsTouchMark: UIView {
    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
        layer.cornerRadius = 22
        layer.borderWidth = 2
        backgroundColor = UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(red: 200 / 255, green: 200 / 255, blue: 208 / 255, alpha: 0.3)
            : UIColor(red: 120 / 255, green: 120 / 255, blue: 128 / 255, alpha: 0.3) }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (mark: SettingsTouchMark, _) in mark.colourRing() }
        colourRing()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private func colourRing() {
        let ring = traitCollection.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.75)
            : UIColor(red: 60 / 255, green: 60 / 255, blue: 67 / 255, alpha: 0.45)
        layer.borderColor = ring.cgColor
    }
}
#endif
