import Flutter
import UIKit

/// Native iOS 26/27 Liquid Glass UIKit bridge for PiliPlus.
///
/// Registers:
/// - `piliplus/native_glass_view`         -> Real `UIVisualEffectView(effect: UIGlassEffect)` passthrough backdrop with unclipped shadow bleed
/// - `piliplus/native_tab_bar`            -> Real iOS 26/27 dual-`UITabBar` (left main tabs + right circular Search orb) with genuine Apple press-magnify-drag liquid-droplet physics
/// - `piliplus/native_glass_tab_strip`    -> Real iOS 26/27 horizontal scrollable category capsule (`UIGlassEffect` + crisp accent indicator)
/// - `piliplus/native_glass_button`       -> Real `UIButton.Configuration.glass()` / `.clearGlass()` / `.prominentGlass()` (+ long-press & optional `UIMenu`)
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
      NativeGlassTabStripViewFactory(messenger: messenger),
      withId: "piliplus/native_glass_tab_strip"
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
      UISelectionFeedbackGenerator().selectionChanged()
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
      UIImpactFeedbackGenerator(style: style).impactOccurred()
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
  private var bleedInsets: UIEdgeInsets = .zero

  private var effectLeading: NSLayoutConstraint!
  private var effectTrailing: NSLayoutConstraint!
  private var effectTop: NSLayoutConstraint!
  private var effectBottom: NSLayoutConstraint!

  private var fallbackLeading: NSLayoutConstraint!
  private var fallbackTrailing: NSLayoutConstraint!
  private var fallbackTop: NSLayoutConstraint!
  private var fallbackBottom: NSLayoutConstraint!

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    clipsToBounds = false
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

    effectLeading = effectView.leadingAnchor.constraint(equalTo: leadingAnchor)
    effectTrailing = effectView.trailingAnchor.constraint(equalTo: trailingAnchor)
    effectTop = effectView.topAnchor.constraint(equalTo: topAnchor)
    effectBottom = effectView.bottomAnchor.constraint(equalTo: bottomAnchor)

    fallbackLeading = fallbackFillView.leadingAnchor.constraint(equalTo: leadingAnchor)
    fallbackTrailing = fallbackFillView.trailingAnchor.constraint(equalTo: trailingAnchor)
    fallbackTop = fallbackFillView.topAnchor.constraint(equalTo: topAnchor)
    fallbackBottom = fallbackFillView.bottomAnchor.constraint(equalTo: bottomAnchor)

    NSLayoutConstraint.activate([
      effectLeading, effectTrailing, effectTop, effectBottom,
      fallbackLeading, fallbackTrailing, fallbackTop, fallbackBottom,
    ])
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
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

    let bleedTop = (args["bleedTop"] as? NSNumber)?.doubleValue ?? 0.0
    let bleedBottom = (args["bleedBottom"] as? NSNumber)?.doubleValue ?? 0.0
    let bleedHorizontal = (args["bleedHorizontal"] as? NSNumber)?.doubleValue ?? 0.0
    let newInsets = UIEdgeInsets(
      top: bleedTop,
      left: bleedHorizontal,
      bottom: bleedBottom,
      right: bleedHorizontal
    )
    if newInsets != bleedInsets {
      bleedInsets = newInsets
      effectLeading.constant = newInsets.left
      effectTrailing.constant = -newInsets.right
      effectTop.constant = newInsets.top
      effectBottom.constant = -newInsets.bottom
      fallbackLeading.constant = newInsets.left
      fallbackTrailing.constant = -newInsets.right
      fallbackTop.constant = newInsets.top
      fallbackBottom.constant = -newInsets.bottom
    }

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
        glass.tintColor = UIColor(white: 0.05, alpha: 0.24)
      }
      effectView.effect = glass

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
      let blurStyle: UIBlurEffect.Style =
        (variant == "clear")
        ? .systemUltraThinMaterialDark
        : (isDark ? .systemChromeMaterialDark : .systemChromeMaterialLight)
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
      let h = max(bounds.height - bleedInsets.top - bleedInsets.bottom, 40.0)
      target.layer.cornerRadius = h / 2.0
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
      let h = max(bounds.height - bleedInsets.top - bleedInsets.bottom, 40.0)
      fallbackFillView.layer.cornerRadius = h / 2.0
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

  func view() -> UIView { container }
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

// MARK: - 2. Native iOS 26/27 Dual-UITabBar PlatformView (Genuine Apple Magnifying Liquid-Droplet Drag + Search Orb)

/// Container view hosting Apple's real `UITabBar` (left main tabs) + real
/// single-item `UITabBar` (right circular Search orb), following Serverpod's
/// `cupertino_native` dual-UITabBar architecture for 100% authentic iOS 26/27
/// interactive liquid-droplet magnification, stretch, wobble, and slide physics.
private final class DualNativeTabBarContainerView: UIView {
  let tabBarLeft = UITabBar(frame: .zero)
  let tabBarRight = UITabBar(frame: .zero)
  var showSearchOrb = true

  private var leftLeading: NSLayoutConstraint!
  private var leftTrailing: NSLayoutConstraint!
  private var leftWidth: NSLayoutConstraint?

  private var rightTrailing: NSLayoutConstraint!
  private var rightWidth: NSLayoutConstraint!

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    clipsToBounds = false

    tabBarLeft.translatesAutoresizingMaskIntoConstraints = false
    tabBarRight.translatesAutoresizingMaskIntoConstraints = false
    addSubview(tabBarLeft)
    addSubview(tabBarRight)

    let appearance = UITabBarAppearance()
    appearance.configureWithDefaultBackground()
    tabBarLeft.standardAppearance = appearance
    tabBarRight.standardAppearance = appearance
    if #available(iOS 15.0, *) {
      tabBarLeft.scrollEdgeAppearance = appearance
      tabBarRight.scrollEdgeAppearance = appearance
    }

    leftLeading = tabBarLeft.leadingAnchor.constraint(equalTo: leadingAnchor)
    leftTrailing = tabBarLeft.trailingAnchor.constraint(equalTo: tabBarRight.leadingAnchor, constant: 30)

    rightTrailing = tabBarRight.trailingAnchor.constraint(equalTo: trailingAnchor)
    rightWidth = tabBarRight.widthAnchor.constraint(equalToConstant: 104)

    NSLayoutConstraint.activate([
      leftLeading,
      leftTrailing,
      tabBarLeft.topAnchor.constraint(equalTo: topAnchor),
      tabBarLeft.bottomAnchor.constraint(equalTo: bottomAnchor),
      rightTrailing,
      tabBarRight.topAnchor.constraint(equalTo: topAnchor),
      tabBarRight.bottomAnchor.constraint(equalTo: bottomAnchor),
      rightWidth,
    ])
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func updateLayout(showSearch: Bool) {
    showSearchOrb = showSearch
    tabBarRight.isHidden = !showSearch

    if showSearch {
      leftTrailing.isActive = true
      leftWidth?.isActive = false
    } else {
      leftTrailing.isActive = false
      if leftWidth == nil {
        leftWidth = tabBarLeft.trailingAnchor.constraint(equalTo: trailingAnchor)
      }
      leftWidth?.isActive = true
    }
  }

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard isUserInteractionEnabled, !isHidden, alpha > 0.01 else {
      return nil
    }
    if showSearchOrb {
      // Split hit-test cleanly at the midpoint of the 12pt visual gap between the two glass capsules
      let splitX = tabBarRight.frame.minX + 15.0
      if point.x >= splitX {
        let rightPt = convert(point, to: tabBarRight)
        return tabBarRight.hitTest(rightPt, with: event)
      }
    }
    let leftPt = convert(point, to: tabBarLeft)
    return tabBarLeft.hitTest(leftPt, with: event)
  }
}

private final class NativeTabBarPlatformView: NSObject, FlutterPlatformView,
  UITabBarDelegate
{
  private let container: DualNativeTabBarContainerView
  private let channel: FlutterMethodChannel
  private var lastItemsSignature = ""

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.container = DualNativeTabBarContainerView(frame: frame)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_tab_bar/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    container.tabBarLeft.delegate = self
    container.tabBarRight.delegate = self

    // Configure right circular floating Search orb as a real single-item UITabBar
    let searchItem = UITabBarItem(
      title: nil,
      image: UIImage(systemName: "magnifyingglass"),
      selectedImage: UIImage(systemName: "magnifyingglass")
    )
    searchItem.tag = -1
    container.tabBarRight.items = [searchItem]
    container.tabBarRight.selectedItem = nil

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

  func view() -> UIView { container }

  private func apply(params: [String: Any]) {
    let isDark = params["isDark"] as? Bool ?? false
    let style: UIUserInterfaceStyle = isDark ? .dark : .light
    container.overrideUserInterfaceStyle = style
    container.tabBarLeft.overrideUserInterfaceStyle = style
    container.tabBarRight.overrideUserInterfaceStyle = style

    if let tintArgb = (params["tintColor"] as? NSNumber)?.intValue {
      let tint = UIColor.fromARGB(tintArgb)
      container.tabBarLeft.tintColor = tint
      container.tabBarRight.tintColor = tint
    }

    let showSearch = params["showSearchOrb"] as? Bool ?? true
    container.updateLayout(showSearch: showSearch)

    if let rawItems = params["items"] as? [[String: Any]] {
      let sig = rawItems.map {
        "\($0["title"] ?? "")|\($0["symbol"] ?? "")|\($0["selectedSymbol"] ?? "")|\($0["badge"] ?? "")"
      }.joined(separator: ";")

      if sig != lastItemsSignature {
        lastItemsSignature = sig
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
        container.tabBarLeft.items = barItems
      }
    }

    if let selectedIndex = (params["selectedIndex"] as? NSNumber)?.intValue,
      let items = container.tabBarLeft.items,
      selectedIndex >= 0 && selectedIndex < items.count
    {
      container.tabBarLeft.selectedItem = items[selectedIndex]
      container.tabBarRight.selectedItem = nil
    }
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    if tabBar === container.tabBarRight {
      // Deselect search orb immediately so it stays an action orb
      DispatchQueue.main.async {
        tabBar.selectedItem = nil
      }
      channel.invokeMethod("onSearch", arguments: nil)
      return
    }
    if let items = container.tabBarLeft.items, let idx = items.firstIndex(of: item) {
      channel.invokeMethod("onSelect", arguments: idx)
    }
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

// MARK: - 3. Native iOS 26/27 Floating Liquid Glass Category Capsule Strip (Pure Single-Layer UIGlassEffect + Crisp Accent Indicator)

private final class NativeGlassTabStripView: UIView, UIScrollViewDelegate {
  private let outerGlassView = UIVisualEffectView(effect: nil)
  private let fadeMaskContainer = UIView()
  private let fadeMaskLayer = CAGradientLayer()
  private let scrollView = UIScrollView()
  private let contentHolder = UIView()
  private let underlineView = UIView()
  private let buttonsStack = UIStackView()

  private var buttons: [UIButton] = []
  private var labels: [String] = []
  private var selectedIndex: Int = 0
  private var isDark: Bool = false
  private var glassAppliedForDark: Bool? = nil
  private var accentColor: UIColor = .systemPink

  var onSelect: ((Int) -> Void)?

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    clipsToBounds = false

    outerGlassView.backgroundColor = .clear
    outerGlassView.isOpaque = false
    outerGlassView.translatesAutoresizingMaskIntoConstraints = false
    addSubview(outerGlassView)

    fadeMaskContainer.backgroundColor = .clear
    fadeMaskContainer.isOpaque = false
    fadeMaskContainer.translatesAutoresizingMaskIntoConstraints = false
    outerGlassView.contentView.addSubview(fadeMaskContainer)

    fadeMaskLayer.startPoint = CGPoint(x: 0.0, y: 0.5)
    fadeMaskLayer.endPoint = CGPoint(x: 1.0, y: 0.5)
    fadeMaskContainer.layer.mask = fadeMaskLayer

    scrollView.showsHorizontalScrollIndicator = false
    scrollView.showsVerticalScrollIndicator = false
    scrollView.alwaysBounceHorizontal = false
    scrollView.backgroundColor = .clear
    scrollView.delegate = self
    scrollView.translatesAutoresizingMaskIntoConstraints = false
    fadeMaskContainer.addSubview(scrollView)

    contentHolder.backgroundColor = .clear
    contentHolder.translatesAutoresizingMaskIntoConstraints = false
    scrollView.addSubview(contentHolder)

    buttonsStack.axis = .horizontal
    buttonsStack.spacing = 2
    buttonsStack.alignment = .center
    buttonsStack.translatesAutoresizingMaskIntoConstraints = false
    contentHolder.addSubview(buttonsStack)

    underlineView.isUserInteractionEnabled = false
    underlineView.layer.cornerCurve = .continuous
    contentHolder.insertSubview(underlineView, belowSubview: buttonsStack)

    NSLayoutConstraint.activate([
      outerGlassView.leadingAnchor.constraint(equalTo: leadingAnchor),
      outerGlassView.trailingAnchor.constraint(equalTo: trailingAnchor),
      outerGlassView.topAnchor.constraint(equalTo: topAnchor),
      outerGlassView.bottomAnchor.constraint(equalTo: bottomAnchor),

      fadeMaskContainer.leadingAnchor.constraint(equalTo: outerGlassView.contentView.leadingAnchor),
      fadeMaskContainer.trailingAnchor.constraint(equalTo: outerGlassView.contentView.trailingAnchor),
      fadeMaskContainer.topAnchor.constraint(equalTo: outerGlassView.contentView.topAnchor),
      fadeMaskContainer.bottomAnchor.constraint(equalTo: outerGlassView.contentView.bottomAnchor),

      scrollView.leadingAnchor.constraint(equalTo: fadeMaskContainer.leadingAnchor),
      scrollView.trailingAnchor.constraint(equalTo: fadeMaskContainer.trailingAnchor),
      scrollView.topAnchor.constraint(equalTo: fadeMaskContainer.topAnchor),
      scrollView.bottomAnchor.constraint(equalTo: fadeMaskContainer.bottomAnchor),

      contentHolder.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
      contentHolder.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
      contentHolder.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
      contentHolder.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
      contentHolder.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),

      buttonsStack.leadingAnchor.constraint(equalTo: contentHolder.leadingAnchor, constant: 8),
      buttonsStack.trailingAnchor.constraint(equalTo: contentHolder.trailingAnchor, constant: -8),
      buttonsStack.topAnchor.constraint(equalTo: contentHolder.topAnchor),
      buttonsStack.bottomAnchor.constraint(equalTo: contentHolder.bottomAnchor),
    ])

    applyGlassEffect()
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    outerGlassView.layoutIfNeeded()
    fadeMaskContainer.layoutIfNeeded()
    scrollView.layoutIfNeeded()
    contentHolder.layoutIfNeeded()
    positionUnderline(animated: false)
    updateEdgeFadeMask()
  }

  func scrollViewDidScroll(_ scrollView: UIScrollView) {
    updateEdgeFadeMask()
  }

  private func updateEdgeFadeMask() {
    let bounds = fadeMaskContainer.bounds
    guard bounds.width > 1, bounds.height > 1 else { return }

    CATransaction.begin()
    CATransaction.setDisableActions(true)
    fadeMaskLayer.frame = bounds

    let contentW = scrollView.contentSize.width
    let maxOffset = max(0, contentW - bounds.width)
    let offsetX = scrollView.contentOffset.x

    let fadeLeft = maxOffset > 2 && offsetX > 1.5
    let fadeRight = maxOffset > 2 && offsetX < (maxOffset - 1.5)

    if !fadeLeft && !fadeRight {
      fadeMaskLayer.colors = [UIColor.black.cgColor, UIColor.black.cgColor]
      fadeMaskLayer.locations = [0.0, 1.0]
    } else {
      let leftStop = fadeLeft ? min(20.0 / bounds.width, 0.18) : 0.0
      let rightStop = fadeRight ? max(1.0 - (24.0 / bounds.width), 0.80) : 1.0
      fadeMaskLayer.colors = [
        (fadeLeft ? UIColor.clear : UIColor.black).cgColor,
        UIColor.black.cgColor,
        UIColor.black.cgColor,
        (fadeRight ? UIColor.clear : UIColor.black).cgColor,
      ]
      fadeMaskLayer.locations = [
        0.0,
        NSNumber(value: Double(leftStop)),
        NSNumber(value: Double(rightStop)),
        1.0,
      ]
    }
    CATransaction.commit()
  }

  func apply(params: [String: Any]) {
    isDark = params["isDark"] as? Bool ?? false
    if let tintArgb = (params["tintColor"] as? NSNumber)?.intValue {
      accentColor = UIColor.fromARGB(tintArgb)
    }

    let style: UIUserInterfaceStyle = isDark ? .dark : .light
    overrideUserInterfaceStyle = style
    outerGlassView.overrideUserInterfaceStyle = style
    if glassAppliedForDark != isDark {
      applyGlassEffect()
    }

    if let newLabels = params["labels"] as? [String], newLabels != labels {
      labels = newLabels
      rebuildButtons()
    }

    if let idx = (params["selectedIndex"] as? NSNumber)?.intValue,
      idx >= 0 && idx < max(labels.count, 1)
    {
      let changed = selectedIndex != idx
      selectedIndex = idx
      updateButtonStyles()
      positionUnderline(animated: changed)
    } else {
      updateButtonStyles()
    }
  }

  private func applyGlassEffect() {
    glassAppliedForDark = isDark
    if #available(iOS 26.0, *) {
      let glass = UIGlassEffect(style: .regular)
      glass.isInteractive = true
      outerGlassView.effect = glass
      outerGlassView.cornerConfiguration = .capsule()
    } else {
      outerGlassView.effect = UIBlurEffect(
        style: isDark ? .systemChromeMaterialDark : .systemChromeMaterialLight
      )
      outerGlassView.clipsToBounds = true
      outerGlassView.layer.cornerCurve = .continuous
      outerGlassView.layer.cornerRadius = 21
    }
    underlineView.backgroundColor = isDark
      ? UIColor.white.withAlphaComponent(0.14)
      : UIColor.black.withAlphaComponent(0.075)
  }

  private func rebuildButtons() {
    buttons.forEach { $0.removeFromSuperview() }
    buttons.removeAll()

    for (idx, text) in labels.enumerated() {
      let btn = UIButton(type: .system)
      var cfg = UIButton.Configuration.plain()
      cfg.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: 13, bottom: 7, trailing: 13)
      cfg.title = text
      btn.configuration = cfg
      btn.tag = idx
      btn.addTarget(self, action: #selector(handleTap(_:)), for: .touchUpInside)
      buttonsStack.addArrangedSubview(btn)
      buttons.append(btn)
    }
    setNeedsLayout()
    layoutIfNeeded()
    updateButtonStyles()
    positionUnderline(animated: false)
  }

  private func updateButtonStyles() {
    let activeColor = isDark ? UIColor.white : accentColor
    let inactive = isDark
      ? UIColor.white.withAlphaComponent(0.76)
      : UIColor.label.withAlphaComponent(0.76)
    for (idx, btn) in buttons.enumerated() {
      let active = idx == selectedIndex
      var cfg = btn.configuration ?? UIButton.Configuration.plain()
      cfg.baseForegroundColor = active ? activeColor : inactive
      var attr = AttributedString(labels[idx])
      attr.font = .systemFont(ofSize: 15.0, weight: active ? .semibold : .medium)
      cfg.attributedTitle = attr
      btn.configuration = cfg
    }
  }

  private func positionUnderline(animated: Bool) {
    guard selectedIndex >= 0 && selectedIndex < buttons.count else { return }
    let btn = buttons[selectedIndex]
    let btnFrame = btn.convert(btn.bounds, to: contentHolder)
    guard btnFrame.width > 1, btnFrame.height > 1 else { return }

    let pillH = max(contentHolder.bounds.height - 8.0, 28.0)
    let target = CGRect(
      x: btnFrame.minX + 1.0,
      y: (contentHolder.bounds.height - pillH) / 2.0,
      width: max(btnFrame.width - 2.0, 36.0),
      height: pillH
    )

    let updates = {
      self.underlineView.frame = target
      self.underlineView.layer.cornerRadius = pillH / 2.0
    }
    if animated {
      UIView.animate(
        withDuration: 0.28,
        delay: 0,
        usingSpringWithDamping: 0.80,
        initialSpringVelocity: 0.5,
        options: [.allowUserInteraction, .beginFromCurrentState],
        animations: updates
      )
      scrollView.scrollRectToVisible(btnFrame.insetBy(dx: -24, dy: 0), animated: true)
    } else {
      updates()
    }
  }

  func setProgress(_ rawProgress: CGFloat) {
    guard !buttons.isEmpty else { return }
    let maxIdx = CGFloat(buttons.count - 1)
    let p = min(max(rawProgress, 0.0), maxIdx)
    let lo = Int(floor(p))
    let hi = min(lo + 1, buttons.count - 1)
    let frac = p - CGFloat(lo)

    let fLo = buttons[lo].convert(buttons[lo].bounds, to: contentHolder)
    let fHi = buttons[hi].convert(buttons[hi].bounds, to: contentHolder)
    guard fLo.width > 1, fHi.width > 1 else { return }

    let x = fLo.minX + (fHi.minX - fLo.minX) * frac
    let w = fLo.width + (fHi.width - fLo.width) * frac
    let pillH = max(contentHolder.bounds.height - 8.0, 28.0)

    CATransaction.begin()
    CATransaction.setDisableActions(true)
    underlineView.frame = CGRect(
      x: x + 1.0,
      y: (contentHolder.bounds.height - pillH) / 2.0,
      width: max(w - 2.0, 36.0),
      height: pillH
    )
    underlineView.layer.cornerRadius = pillH / 2.0
    CATransaction.commit()

    let nearest = Int(round(p))
    if nearest != selectedIndex && nearest >= 0 && nearest < buttons.count {
      selectedIndex = nearest
      updateButtonStyles()
      let nearFrame = buttons[nearest].convert(buttons[nearest].bounds, to: contentHolder)
      scrollView.scrollRectToVisible(nearFrame.insetBy(dx: -24, dy: 0), animated: true)
    }
  }

  @objc private func handleTap(_ sender: UIButton) {
    let idx = sender.tag
    selectedIndex = idx
    UISelectionFeedbackGenerator().selectionChanged()
    updateButtonStyles()
    positionUnderline(animated: true)
    onSelect?(idx)
  }
}

private final class NativeGlassTabStripPlatformView: NSObject, FlutterPlatformView {
  private let stripView: NativeGlassTabStripView
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.stripView = NativeGlassTabStripView(frame: frame)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_glass_tab_strip/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    stripView.onSelect = { [weak self] index in
      self?.channel.invokeMethod("onSelect", arguments: index)
    }

    if let params = args as? [String: Any] {
      stripView.apply(params: params)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update", let params = call.arguments as? [String: Any] {
        DispatchQueue.main.async {
          self?.stripView.apply(params: params)
        }
        result(nil)
      } else if call.method == "setProgress",
        let num = call.arguments as? NSNumber
      {
        let progress = CGFloat(num.doubleValue)
        DispatchQueue.main.async {
          self?.stripView.setProgress(progress)
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { stripView }
}

private final class NativeGlassTabStripViewFactory: NSObject, FlutterPlatformViewFactory {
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
    NativeGlassTabStripPlatformView(
      frame: frame,
      viewIdentifier: viewId,
      arguments: args,
      messenger: messenger
    )
  }
}

// MARK: - 4. Native iOS 26/27 UIButton.Configuration.glass() PlatformView (with Unclipped Bleed + Long Press)

private final class NativeGlassButtonContainerView: UIView {
  let button = UIButton(type: .system)
  private var bleed: CGFloat = 0.0
  private var leadC: NSLayoutConstraint!
  private var trailC: NSLayoutConstraint!
  private var topC: NSLayoutConstraint!
  private var botC: NSLayoutConstraint!

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    clipsToBounds = false

    button.translatesAutoresizingMaskIntoConstraints = false
    addSubview(button)

    leadC = button.leadingAnchor.constraint(equalTo: leadingAnchor)
    trailC = button.trailingAnchor.constraint(equalTo: trailingAnchor)
    topC = button.topAnchor.constraint(equalTo: topAnchor)
    botC = button.bottomAnchor.constraint(equalTo: bottomAnchor)
    NSLayoutConstraint.activate([leadC, trailC, topC, botC])
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func setBleed(_ value: CGFloat) {
    guard bleed != value else { return }
    bleed = value
    leadC.constant = value
    trailC.constant = -value
    topC.constant = value
    botC.constant = -value
  }

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard button.frame.insetBy(dx: -4, dy: -4).contains(point) else {
      return nil
    }
    return button
  }
}

private final class NativeGlassButtonPlatformView: NSObject, FlutterPlatformView {
  private let container: NativeGlassButtonContainerView
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.container = NativeGlassButtonContainerView(frame: frame)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_glass_button/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    container.button.addTarget(
      self,
      action: #selector(handleTap),
      for: .touchUpInside
    )
    let lp = UILongPressGestureRecognizer(
      target: self,
      action: #selector(handleLongPress(_:))
    )
    container.button.addGestureRecognizer(lp)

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

  func view() -> UIView { container }

  @objc private func handleTap() {
    channel.invokeMethod("onTap", arguments: nil)
  }

  @objc private func handleLongPress(_ recognizer: UILongPressGestureRecognizer) {
    if recognizer.state == .began {
      UIImpactFeedbackGenerator(style: .medium).impactOccurred()
      channel.invokeMethod("onLongPress", arguments: nil)
    }
  }

  private func apply(params: [String: Any]) {
    let style = params["style"] as? String ?? "glass"
    let isDark = params["isDark"] as? Bool ?? false
    let title = params["title"] as? String
    let symbol = params["symbol"] as? String
    let symbolSize = (params["symbolSize"] as? NSNumber)?.doubleValue ?? 17.0
    let enabled = params["enabled"] as? Bool ?? true
    let bleed = (params["bleed"] as? NSNumber)?.doubleValue ?? 0.0

    container.setBleed(CGFloat(bleed))
    container.overrideUserInterfaceStyle = isDark ? .dark : .light
    container.button.overrideUserInterfaceStyle = isDark ? .dark : .light
    container.button.isEnabled = enabled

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
      var attr = AttributedString(title)
      attr.font = .systemFont(ofSize: 13.0, weight: .medium)
      config.attributedTitle = attr
    }
    if let symbol, !symbol.isEmpty {
      let symConfig = UIImage.SymbolConfiguration(
        pointSize: symbolSize,
        weight: .medium
      )
      config.image = UIImage(systemName: symbol, withConfiguration: symConfig)
      config.imagePadding = (title != nil && !title!.isEmpty) ? 5 : 0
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
      leading: (title != nil && !title!.isEmpty) ? 10 : 4,
      bottom: 4,
      trailing: (title != nil && !title!.isEmpty) ? 10 : 4
    )

    container.button.configuration = config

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
      container.button.menu = UIMenu(children: actions)
      container.button.showsMenuAsPrimaryAction = true
    } else {
      container.button.menu = nil
      container.button.showsMenuAsPrimaryAction = false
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

// MARK: - 5. Native iOS 26/27 UISegmentedControl PlatformView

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

  func view() -> UIView { container }

  @objc private func handleChanged() {
    channel.invokeMethod("onChanged", arguments: segmented.selectedSegmentIndex)
  }

  private func apply(params: [String: Any], rebuildItems: Bool) {
    let isDark = params["isDark"] as? Bool ?? false
    container.overrideUserInterfaceStyle = isDark ? .dark : .light
    segmented.overrideUserInterfaceStyle = isDark ? .dark : .light

    if rebuildItems, let labels = params["labels"] as? [String] {
      let existingCount = segmented.numberOfSegments
      if existingCount == labels.count {
        for i in 0..<labels.count {
          if segmented.titleForSegment(at: i) != labels[i] {
            segmented.setTitle(labels[i], forSegmentAt: i)
          }
        }
      } else {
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
