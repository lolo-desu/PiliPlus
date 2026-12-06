import Flutter
import UIKit

/// Native iOS 26/27 Liquid Glass UIKit bridge for PiliPlus.
///
/// Registers:
/// - `piliplus/native_glass_view`         -> Real `UIVisualEffectView(effect: UIGlassEffect)` passthrough backdrop
/// - `piliplus/native_tab_bar`            -> Real iOS 26/27 floating Liquid Glass `UITabBar`
/// - `piliplus/native_glass_button`       -> Real `UIButton.Configuration.glass()` / `.clearGlass()` / `.prominentGlass()` (+ optional `UIMenu`)
/// - `piliplus/native_segmented_control`  -> Real iOS 26/27 `UISegmentedControl`
/// - `piliplus/native_ui` (MethodChannel) -> Native `UIAlertController` alerts, action sheets, and haptics
final class LiquidGlassPlugin: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()

    registrar.register(
      NativeGlassViewFactory(messenger: messenger),
      withId: "piliplus/native_glass_view"
    )
    registrar.register(
      NativeTabBarViewFactory(messenger: messenger),
      withId: "piliplus/native_tab_bar"
    )
    registrar.register(
      NativeGlassButtonViewFactory(messenger: messenger),
      withId: "piliplus/native_glass_button"
    )
    registrar.register(
      NativeSegmentedControlViewFactory(messenger: messenger),
      withId: "piliplus/native_segmented_control"
    )

    let channel = FlutterMethodChannel(
      name: "piliplus/native_ui",
      binaryMessenger: messenger
    )
    let instance = LiquidGlassPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "isLiquidGlassAvailable":
      if #available(iOS 26.0, *) {
        result(true)
      } else {
        result(false)
      }
    case "isReduceTransparencyEnabled":
      result(UIAccessibility.isReduceTransparencyEnabled)
    case "hapticSelection":
      let gen = UISelectionFeedbackGenerator()
      gen.selectionChanged()
      result(nil)
    case "hapticImpact":
      let styleStr = args["style"] as? String ?? "light"
      let style: UIImpactFeedbackGenerator.FeedbackStyle
      switch styleStr {
      case "medium": style = .medium
      case "heavy": style = .heavy
      case "soft": style = .soft
      case "rigid": style = .rigid
      default: style = .light
      }
      let gen = UIImpactFeedbackGenerator(style: style)
      gen.impactOccurred()
      result(nil)
    case "showConfirmDialog":
      DispatchQueue.main.async {
        Self.presentConfirmAlert(args: args, result: result)
      }
    case "showActionSheet":
      DispatchQueue.main.async {
        Self.presentActionSheet(args: args, result: result)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
    let window = scenes
      .flatMap(\.windows)
      .first(where: { $0.isKeyWindow })
      ?? scenes.flatMap(\.windows).first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }

  private static func presentConfirmAlert(
    args: [String: Any],
    result: @escaping FlutterResult
  ) {
    guard let presenter = topViewController() else {
      result(nil)
      return
    }
    let title = args["title"] as? String
    let message = args["message"] as? String
    let confirmTitle = args["confirmTitle"] as? String ?? "确认"
    let cancelTitle = args["cancelTitle"] as? String ?? "取消"
    let isDestructive = args["isDestructive"] as? Bool ?? false
    let isDark = args["isDark"] as? Bool

    let alert = UIAlertController(
      title: title,
      message: message,
      preferredStyle: .alert
    )
    if let isDark {
      alert.overrideUserInterfaceStyle = isDark ? .dark : .light
    }
    if let tintArgb = (args["tintColor"] as? NSNumber)?.intValue {
      alert.view.tintColor = UIColor.fromARGB(tintArgb)
    }

    var completed = false
    let finish: (Bool?) -> Void = { value in
      guard !completed else { return }
      completed = true
      result(value)
    }

    alert.addAction(
      UIAlertAction(title: cancelTitle, style: .cancel) { _ in
        finish(false)
      }
    )
    alert.addAction(
      UIAlertAction(
        title: confirmTitle,
        style: isDestructive ? .destructive : .default
      ) { _ in
        finish(true)
      }
    )

    presenter.present(alert, animated: true)
  }

  private static func presentActionSheet(
    args: [String: Any],
    result: @escaping FlutterResult
  ) {
    guard let presenter = topViewController() else {
      result(nil)
      return
    }
    let title = args["title"] as? String
    let message = args["message"] as? String
    let cancelTitle = args["cancelTitle"] as? String ?? "取消"
    let options = args["options"] as? [[String: Any]] ?? []
    let isDark = args["isDark"] as? Bool

    let sheet = UIAlertController(
      title: title,
      message: message,
      preferredStyle: .actionSheet
    )
    if let isDark {
      sheet.overrideUserInterfaceStyle = isDark ? .dark : .light
    }
    if let tintArgb = (args["tintColor"] as? NSNumber)?.intValue {
      sheet.view.tintColor = UIColor.fromARGB(tintArgb)
    }

    var completed = false
    let finish: (Int?) -> Void = { value in
      guard !completed else { return }
      completed = true
      result(value)
    }

    for (index, item) in options.enumerated() {
      let itemTitle = item["title"] as? String ?? ""
      let isDestructive = item["destructive"] as? Bool ?? false
      sheet.addAction(
        UIAlertAction(
          title: itemTitle,
          style: isDestructive ? .destructive : .default
        ) { _ in
          finish(index)
        }
      )
    }
    sheet.addAction(
      UIAlertAction(title: cancelTitle, style: .cancel) { _ in
        finish(nil)
      }
    )

    if let popover = sheet.popoverPresentationController {
      popover.sourceView = presenter.view
      popover.sourceRect = CGRect(
        x: presenter.view.bounds.midX,
        y: presenter.view.bounds.maxY - 64,
        width: 1,
        height: 1
      )
      popover.permittedArrowDirections = []
    }

    presenter.present(sheet, animated: true)
  }
}

// MARK: - 1. Native UIGlassEffect Backdrop PlatformView

private final class PassthroughGlassContainerView: UIView {
  let effectView = UIVisualEffectView(effect: nil)
  private let fallbackFillView = UIView()

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    isUserInteractionEnabled = false

    effectView.backgroundColor = .clear
    effectView.isOpaque = false
    effectView.isUserInteractionEnabled = false
    effectView.translatesAutoresizingMaskIntoConstraints = false
    addSubview(effectView)

    fallbackFillView.isUserInteractionEnabled = false
    fallbackFillView.isHidden = true
    fallbackFillView.translatesAutoresizingMaskIntoConstraints = false
    addSubview(fallbackFillView)

    NSLayoutConstraint.activate([
      effectView.leadingAnchor.constraint(equalTo: leadingAnchor),
      effectView.trailingAnchor.constraint(equalTo: trailingAnchor),
      effectView.topAnchor.constraint(equalTo: topAnchor),
      effectView.bottomAnchor.constraint(equalTo: bottomAnchor),
      fallbackFillView.leadingAnchor.constraint(equalTo: leadingAnchor),
      fallbackFillView.trailingAnchor.constraint(equalTo: trailingAnchor),
      fallbackFillView.topAnchor.constraint(equalTo: topAnchor),
      fallbackFillView.bottomAnchor.constraint(equalTo: bottomAnchor),
    ])
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    // Pure optical glass backing layer: never intercept Flutter gestures.
    return nil
  }

  func configure(with args: [String: Any]) {
    let variant = args["variant"] as? String ?? "regular"
    let isDark = args["isDark"] as? Bool ?? false
    let isCapsule = args["isCapsule"] as? Bool ?? false
    let interactive = args["interactive"] as? Bool ?? false
    let reduceTransparency =
      (args["reduceTransparency"] as? Bool ?? false)
      || UIAccessibility.isReduceTransparencyEnabled

    let tl = (args["topLeft"] as? NSNumber)?.doubleValue ?? 22.0
    let tr = (args["topRight"] as? NSNumber)?.doubleValue ?? tl
    let bl = (args["bottomLeft"] as? NSNumber)?.doubleValue ?? tl
    let br = (args["bottomRight"] as? NSNumber)?.doubleValue ?? tl

    let tintColor: UIColor? = (args["tintColor"] as? NSNumber).map {
      UIColor.fromARGB($0.intValue)
    }

    overrideUserInterfaceStyle = isDark ? .dark : .light
    effectView.overrideUserInterfaceStyle = isDark ? .dark : .light

    if reduceTransparency {
      effectView.isHidden = true
      fallbackFillView.isHidden = false
      if let reducedArgb = (args["reducedFillColor"] as? NSNumber)?.intValue {
        fallbackFillView.backgroundColor = UIColor.fromARGB(reducedArgb)
      } else {
        fallbackFillView.backgroundColor =
          isDark
          ? UIColor(white: 0.12, alpha: 0.96)
          : UIColor(white: 0.96, alpha: 0.96)
      }
      applyFallbackCorners(
        to: fallbackFillView,
        isCapsule: isCapsule,
        tl: tl,
        tr: tr,
        bl: bl,
        br: br
      )
      return
    }

    fallbackFillView.isHidden = true
    effectView.isHidden = false

    if #available(iOS 26.0, *) {
      let style: UIGlassEffect.Style = (variant == "clear") ? .clear : .regular
      let glass = UIGlassEffect(style: style)
      glass.isInteractive = interactive
      if let tintColor {
        glass.tintColor = tintColor
      } else if variant == "clear" {
        // Calibrated subtle dark clear tint over dynamic video/media
        glass.tintColor = UIColor(white: 0.05, alpha: 0.24)
      }
      effectView.effect = glass

      // IMPORTANT: Use UIView.cornerConfiguration instead of layer.cornerRadius
      // so iOS 26/27 native edge refraction & rim specular highlights stay intact.
      if isCapsule {
        effectView.cornerConfiguration = .capsule()
      } else if tl == tr && tr == bl && bl == br {
        effectView.cornerConfiguration = .corners(radius: .fixed(tl))
      } else {
        effectView.cornerConfiguration = .corners(
          topLeftRadius: .fixed(tl),
          topRightRadius: .fixed(tr),
          bottomLeftRadius: .fixed(bl),
          bottomRightRadius: .fixed(br)
        )
      }
    } else {
      let blurStyle: UIBlurEffect.Style
      if variant == "clear" {
        blurStyle = .systemUltraThinMaterialDark
      } else {
        blurStyle =
          isDark ? .systemChromeMaterialDark : .systemChromeMaterialLight
      }
      effectView.effect = UIBlurEffect(style: blurStyle)
      applyFallbackCorners(
        to: effectView,
        isCapsule: isCapsule,
        tl: tl,
        tr: tr,
        bl: bl,
        br: br
      )
    }
  }

  private func applyFallbackCorners(
    to target: UIView,
    isCapsule: Bool,
    tl: Double,
    tr: Double,
    bl: Double,
    br: Double
  ) {
    target.clipsToBounds = true
    target.layer.cornerCurve = .continuous
    if isCapsule {
      target.layer.cornerRadius = max(bounds.height, 44.0) / 2.0
      target.layer.maskedCorners = [
        .layerMinXMinYCorner, .layerMaxXMinYCorner,
        .layerMinXMaxYCorner, .layerMaxXMaxYCorner,
      ]
    } else {
      let maxR = max(max(tl, tr), max(bl, br))
      target.layer.cornerRadius = maxR
      var mask: CACornerMask = []
      if tl > 0 { mask.insert(.layerMinXMinYCorner) }
      if tr > 0 { mask.insert(.layerMaxXMinYCorner) }
      if bl > 0 { mask.insert(.layerMinXMaxYCorner) }
      if br > 0 { mask.insert(.layerMaxXMaxYCorner) }
      target.layer.maskedCorners = mask
    }
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    if !fallbackFillView.isHidden && fallbackFillView.layer.cornerRadius > 400 {
      fallbackFillView.layer.cornerRadius = bounds.height / 2.0
    }
  }
}

private final class NativeGlassPlatformView: NSObject, FlutterPlatformView {
  private let container: PassthroughGlassContainerView
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.container = PassthroughGlassContainerView(frame: frame)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_glass_view/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    if let params = args as? [String: Any] {
      container.configure(with: params)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update", let params = call.arguments as? [String: Any] {
        DispatchQueue.main.async {
          self?.container.configure(with: params)
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView {
    container
  }
}

private final class NativeGlassViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeGlassPlatformView(
      frame: frame,
      viewIdentifier: viewId,
      arguments: args,
      messenger: messenger
    )
  }
}

// MARK: - 2. Native iOS 26/27 Floating Liquid Glass UITabBar PlatformView

private final class NativeTabBarPlatformView: NSObject, FlutterPlatformView,
  UITabBarDelegate
{
  private let container: UIView
  private let tabBar: UITabBar
  private let channel: FlutterMethodChannel
  private var itemCount = 0

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.container = UIView(frame: frame)
    self.tabBar = UITabBar(frame: frame)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_tab_bar/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    container.backgroundColor = .clear
    container.isOpaque = false

    tabBar.delegate = self
    tabBar.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(tabBar)

    NSLayoutConstraint.activate([
      tabBar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      tabBar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      tabBar.topAnchor.constraint(equalTo: container.topAnchor),
      tabBar.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])

    if let params = args as? [String: Any] {
      apply(params: params)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update", let params = call.arguments as? [String: Any] {
        DispatchQueue.main.async {
          self?.apply(params: params)
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView {
    container
  }

  private func apply(params: [String: Any]) {
    let isDark = params["isDark"] as? Bool ?? false
    container.overrideUserInterfaceStyle = isDark ? .dark : .light
    tabBar.overrideUserInterfaceStyle = isDark ? .dark : .light

    if let tintArgb = (params["tintColor"] as? NSNumber)?.intValue {
      tabBar.tintColor = UIColor.fromARGB(tintArgb)
    }

    if let rawItems = params["items"] as? [[String: Any]] {
      var barItems: [UITabBarItem] = []
      barItems.reserveCapacity(rawItems.count)
      for (index, item) in rawItems.enumerated() {
        let title = item["title"] as? String ?? ""
        let symbol = item["symbol"] as? String ?? "circle"
        let selectedSymbol = item["selectedSymbol"] as? String ?? symbol
        let badge = item["badge"] as? String

        let barItem = UITabBarItem(
          title: title,
          image: UIImage(systemName: symbol),
          selectedImage: UIImage(systemName: selectedSymbol)
        )
        barItem.tag = index
        barItem.badgeValue = (badge != nil && !badge!.isEmpty) ? badge : nil
        barItems.append(barItem)
      }
      let selectedIndex = (params["selectedIndex"] as? NSNumber)?.intValue ?? 0
      itemCount = barItems.count
      tabBar.items = barItems
      if selectedIndex >= 0 && selectedIndex < barItems.count {
        tabBar.selectedItem = barItems[selectedIndex]
      }
    } else if let selectedIndex = (params["selectedIndex"] as? NSNumber)?.intValue,
      let items = tabBar.items,
      selectedIndex >= 0 && selectedIndex < items.count
    {
      tabBar.selectedItem = items[selectedIndex]
    }
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    let index = item.tag
    guard index >= 0 && index < max(itemCount, tabBar.items?.count ?? 0) else {
      return
    }
    channel.invokeMethod("onSelect", arguments: index)
  }
}

private final class NativeTabBarViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeTabBarPlatformView(
      frame: frame,
      viewIdentifier: viewId,
      arguments: args,
      messenger: messenger
    )
  }
}

// MARK: - 3. Native iOS 26/27 UIButton.Configuration.glass() PlatformView

private final class NativeGlassButtonPlatformView: NSObject, FlutterPlatformView {
  private let container: UIView
  private let button: UIButton
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.container = UIView(frame: frame)
    self.button = UIButton(type: .system)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_glass_button/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    container.backgroundColor = .clear
    container.isOpaque = false

    button.translatesAutoresizingMaskIntoConstraints = false
    button.addTarget(self, action: #selector(handleTap), for: .touchUpInside)
    container.addSubview(button)

    NSLayoutConstraint.activate([
      button.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      button.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      button.topAnchor.constraint(equalTo: container.topAnchor),
      button.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])

    if let params = args as? [String: Any] {
      apply(params: params)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update", let params = call.arguments as? [String: Any] {
        DispatchQueue.main.async {
          self?.apply(params: params)
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView {
    container
  }

  @objc private func handleTap() {
    channel.invokeMethod("onTap", arguments: nil)
  }

  private func apply(params: [String: Any]) {
    let style = params["style"] as? String ?? "glass"
    let isDark = params["isDark"] as? Bool ?? false
    let title = params["title"] as? String
    let symbol = params["symbol"] as? String
    let symbolSize = (params["symbolSize"] as? NSNumber)?.doubleValue ?? 17.0
    let enabled = params["enabled"] as? Bool ?? true

    container.overrideUserInterfaceStyle = isDark ? .dark : .light
    button.overrideUserInterfaceStyle = isDark ? .dark : .light
    button.isEnabled = enabled

    var config: UIButton.Configuration
    if #available(iOS 26.0, *) {
      switch style {
      case "clear":
        config = .clearGlass()
      case "prominent":
        config = .prominentGlass()
      case "prominentClear":
        config = .prominentClearGlass()
      default:
        config = .glass()
      }
    } else {
      config = (style == "prominent") ? .filled() : .tinted()
      config.cornerStyle = .capsule
    }

    if let title, !title.isEmpty {
      config.title = title
    }
    if let symbol, !symbol.isEmpty {
      let symConfig = UIImage.SymbolConfiguration(
        pointSize: symbolSize,
        weight: .medium
      )
      config.image = UIImage(systemName: symbol, withConfiguration: symConfig)
      config.imagePadding = (title != nil && !title!.isEmpty) ? 6 : 0
    }

    if let fgArgb = (params["foregroundColor"] as? NSNumber)?.intValue {
      config.baseForegroundColor = UIColor.fromARGB(fgArgb)
    }
    if let bgArgb = (params["tintColor"] as? NSNumber)?.intValue {
      config.baseBackgroundColor = UIColor.fromARGB(bgArgb)
    }

    config.cornerStyle = .capsule
    config.contentInsets = NSDirectionalEdgeInsets(
      top: 4,
      leading: (title != nil && !title!.isEmpty) ? 12 : 4,
      bottom: 4,
      trailing: (title != nil && !title!.isEmpty) ? 12 : 4
    )

    button.configuration = config

    if let menuItems = params["menuItems"] as? [[String: Any]], !menuItems.isEmpty {
      let actions: [UIAction] = menuItems.enumerated().map { idx, item in
        let itemTitle = item["title"] as? String ?? ""
        let itemSymbol = item["symbol"] as? String
        let checked = item["checked"] as? Bool ?? false
        let destructive = item["destructive"] as? Bool ?? false
        return UIAction(
          title: itemTitle,
          image: itemSymbol.flatMap { UIImage(systemName: $0) },
          attributes: destructive ? [.destructive] : [],
          state: checked ? .on : .off
        ) { [weak self] _ in
          self?.channel.invokeMethod("onMenuSelected", arguments: idx)
        }
      }
      button.menu = UIMenu(children: actions)
      button.showsMenuAsPrimaryAction = true
    } else {
      button.menu = nil
      button.showsMenuAsPrimaryAction = false
    }
  }
}

private final class NativeGlassButtonViewFactory: NSObject,
  FlutterPlatformViewFactory
{
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeGlassButtonPlatformView(
      frame: frame,
      viewIdentifier: viewId,
      arguments: args,
      messenger: messenger
    )
  }
}

// MARK: - 4. Native iOS 26/27 UISegmentedControl PlatformView

private final class NativeSegmentedControlPlatformView: NSObject,
  FlutterPlatformView
{
  private let container: UIView
  private let segmented: UISegmentedControl
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.container = UIView(frame: frame)
    let params = args as? [String: Any] ?? [:]
    let labels = params["labels"] as? [String] ?? []
    self.segmented = UISegmentedControl(items: labels)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_segmented_control/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    container.backgroundColor = .clear
    container.isOpaque = false

    segmented.translatesAutoresizingMaskIntoConstraints = false
    segmented.addTarget(
      self,
      action: #selector(handleChanged),
      for: .valueChanged
    )
    container.addSubview(segmented)

    NSLayoutConstraint.activate([
      segmented.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      segmented.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      segmented.topAnchor.constraint(equalTo: container.topAnchor),
      segmented.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])

    apply(params: params, rebuildItems: false)

    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update", let p = call.arguments as? [String: Any] {
        DispatchQueue.main.async {
          self?.apply(params: p, rebuildItems: true)
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView {
    container
  }

  @objc private func handleChanged() {
    channel.invokeMethod("onChanged", arguments: segmented.selectedSegmentIndex)
  }

  private func apply(params: [String: Any], rebuildItems: Bool) {
    let isDark = params["isDark"] as? Bool ?? false
    container.overrideUserInterfaceStyle = isDark ? .dark : .light
    segmented.overrideUserInterfaceStyle = isDark ? .dark : .light

    if rebuildItems, let labels = params["labels"] as? [String] {
      let existingCount = segmented.numberOfSegments
      var same = existingCount == labels.count
      if same {
        for i in 0..<labels.count {
          if segmented.titleForSegment(at: i) != labels[i] {
            same = false
            break
          }
        }
      }
      if !same {
        segmented.removeAllSegments()
        for (i, label) in labels.enumerated() {
          segmented.insertSegment(withTitle: label, at: i, animated: false)
        }
      }
    }

    if let index = (params["selectedIndex"] as? NSNumber)?.intValue,
      index >= 0 && index < segmented.numberOfSegments
    {
      segmented.selectedSegmentIndex = index
    }
  }
}

private final class NativeSegmentedControlViewFactory: NSObject,
  FlutterPlatformViewFactory
{
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeSegmentedControlPlatformView(
      frame: frame,
      viewIdentifier: viewId,
      arguments: args,
      messenger: messenger
    )
  }
}

// MARK: - Helpers

private extension UIColor {
  static func fromARGB(_ argb: Int) -> UIColor {
    let a = CGFloat((argb >> 24) & 0xFF) / 255.0
    let r = CGFloat((argb >> 16) & 0xFF) / 255.0
    let g = CGFloat((argb >> 8) & 0xFF) / 255.0
    let b = CGFloat(argb & 0xFF) / 255.0
    return UIColor(red: r, green: g, blue: b, alpha: a)
  }
}
