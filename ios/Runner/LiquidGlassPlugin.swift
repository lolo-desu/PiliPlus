import Flutter
import UIKit

/// Native iOS 26/27 Liquid Glass UIKit bridge for PiliPlus.
///
/// Registers:
/// - `piliplus/native_glass_view`         -> Real `UIVisualEffectView(effect: UIGlassEffect)` passthrough backdrop with unclipped shadow bleed
/// - `piliplus/native_tab_bar`            -> Real iOS 26/27 floating `UIGlassContainerEffect` + `UIGlassEffect` tab bar & liquid glass active lens (icon-only idle, press/drag label reveal)
/// - `piliplus/native_glass_tab_strip`    -> Real iOS 26/27 horizontal scrollable category tab bar with genuine sliding `UIGlassEffect` capsule pill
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

// MARK: - 2. Native iOS 26/27 Floating Liquid Glass Tab Bar (True UIGlassContainerEffect + UIGlassEffect Lens)

private struct NativeTabSlotSpec {
  let title: String
  let symbol: String
  let selectedSymbol: String
  let badge: String?
}

private final class NativeGlassTabSlotView: UIView {
  let iconView = UIImageView()
  let label = UILabel()
  let badgePill = UILabel()

  private var iconCenterYConstraint: NSLayoutConstraint!
  private var isShowingLabel = false

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isUserInteractionEnabled = false

    iconView.contentMode = .scaleAspectFit
    iconView.translatesAutoresizingMaskIntoConstraints = false
    addSubview(iconView)

    label.font = .systemFont(ofSize: 10.0, weight: .semibold)
    label.textAlignment = .center
    label.alpha = 0.0
    label.translatesAutoresizingMaskIntoConstraints = false
    addSubview(label)

    badgePill.font = .systemFont(ofSize: 9.5, weight: .bold)
    badgePill.textColor = .white
    badgePill.backgroundColor = .systemRed
    badgePill.textAlignment = .center
    badgePill.clipsToBounds = true
    badgePill.layer.cornerCurve = .continuous
    badgePill.isHidden = true
    badgePill.translatesAutoresizingMaskIntoConstraints = false
    addSubview(badgePill)

    iconCenterYConstraint = iconView.centerYAnchor.constraint(
      equalTo: centerYAnchor,
      constant: 0
    )

    NSLayoutConstraint.activate([
      iconView.centerXAnchor.constraint(equalTo: centerXAnchor),
      iconCenterYConstraint,
      iconView.widthAnchor.constraint(equalToConstant: 24),
      iconView.heightAnchor.constraint(equalToConstant: 24),

      label.centerXAnchor.constraint(equalTo: centerXAnchor),
      label.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 1.5),
      label.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 4),
      label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -4),

      badgePill.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: -6),
      badgePill.topAnchor.constraint(equalTo: iconView.topAnchor, constant: -4),
      badgePill.heightAnchor.constraint(greaterThanOrEqualToConstant: 14),
    ])
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func configure(
    spec: NativeTabSlotSpec,
    selected: Bool,
    accentColor: UIColor,
    isDark: Bool
  ) {
    let symbolName = selected ? spec.selectedSymbol : spec.symbol
    let cfg = UIImage.SymbolConfiguration(
      pointSize: 20.5,
      weight: selected ? .semibold : .medium
    )
    iconView.image = UIImage(systemName: symbolName, withConfiguration: cfg)
    let inactiveColor = isDark
      ? UIColor.white.withAlphaComponent(0.78)
      : UIColor.label.withAlphaComponent(0.74)
    iconView.tintColor = selected ? accentColor : inactiveColor

    label.text = spec.title
    label.textColor = selected ? accentColor : inactiveColor

    if let badge = spec.badge, !badge.isEmpty {
      badgePill.isHidden = false
      if badge == "•" {
        badgePill.text = ""
        badgePill.layer.cornerRadius = 4
        badgePill.bounds.size = CGSize(width: 8, height: 8)
      } else {
        badgePill.text = " \(badge) "
        badgePill.layer.cornerRadius = 7
      }
    } else {
      badgePill.isHidden = true
    }
  }

  func setLabelVisible(_ visible: Bool, animated: Bool) {
    guard isShowingLabel != visible else { return }
    isShowingLabel = visible
    let updates = {
      self.iconCenterYConstraint.constant = visible ? -6.5 : 0.0
      self.iconView.transform = visible
        ? CGAffineTransform(scaleX: 0.84, y: 0.84)
        : .identity
      self.label.alpha = visible ? 1.0 : 0.0
      self.label.transform = visible
        ? .identity
        : CGAffineTransform(translationX: 0, y: 4)
      self.layoutIfNeeded()
    }
    if animated {
      UIView.animate(
        withDuration: 0.28,
        delay: 0,
        usingSpringWithDamping: 0.78,
        initialSpringVelocity: 0.5,
        options: [.allowUserInteraction, .beginFromCurrentState],
        animations: updates
      )
    } else {
      updates()
    }
  }
}

private final class FloatingNativeGlassTabBarView: UIView {
  private static let barHeight: CGFloat = 54.0
  private static let slotWidth: CGFloat = 74.0
  private static let barHorizontalPadding: CGFloat = 6.0
  private static let lensInset: CGFloat = 4.5

  private let containerEffectView = UIVisualEffectView(effect: nil)
  private let outerGlassView = UIVisualEffectView(effect: nil)
  private let lensGlassView = UIVisualEffectView(effect: nil)
  private let slotsStack = UIStackView()
  private let searchButton = UIButton(type: .system)

  private var slotViews: [NativeGlassTabSlotView] = []
  private var specs: [NativeTabSlotSpec] = []
  private var selectedIndex: Int = 0
  private var hoveredIndex: Int?
  private var isDark: Bool = false
  private var accentColor: UIColor = .systemGreen
  private var bottomInset: CGFloat = 0.0
  private var showSearchOrb: Bool = true

  private var pillWidthConstraint: NSLayoutConstraint!
  private var totalWidthConstraint: NSLayoutConstraint!
  private var barBottomConstraint: NSLayoutConstraint!
  private let selectionFeedback = UISelectionFeedbackGenerator()

  var onSelect: ((Int) -> Void)?
  var onSearch: (() -> Void)?

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    clipsToBounds = false

    containerEffectView.backgroundColor = .clear
    containerEffectView.isOpaque = false
    containerEffectView.translatesAutoresizingMaskIntoConstraints = false
    addSubview(containerEffectView)

    outerGlassView.backgroundColor = .clear
    outerGlassView.isOpaque = false
    outerGlassView.isUserInteractionEnabled = false
    outerGlassView.translatesAutoresizingMaskIntoConstraints = false
    containerEffectView.contentView.addSubview(outerGlassView)

    lensGlassView.backgroundColor = .clear
    lensGlassView.isOpaque = false
    lensGlassView.isUserInteractionEnabled = false
    containerEffectView.contentView.addSubview(lensGlassView)

    slotsStack.axis = .horizontal
    slotsStack.distribution = .fillEqually
    slotsStack.alignment = .fill
    slotsStack.isUserInteractionEnabled = false
    slotsStack.translatesAutoresizingMaskIntoConstraints = false
    containerEffectView.contentView.addSubview(slotsStack)

    searchButton.translatesAutoresizingMaskIntoConstraints = false
    searchButton.addTarget(
      self,
      action: #selector(handleSearchTap),
      for: .touchUpInside
    )
    containerEffectView.contentView.addSubview(searchButton)

    pillWidthConstraint = outerGlassView.widthAnchor.constraint(equalToConstant: 234)
    totalWidthConstraint = containerEffectView.widthAnchor.constraint(equalToConstant: 300)
    barBottomConstraint = containerEffectView.bottomAnchor.constraint(
      equalTo: bottomAnchor,
      constant: -10
    )

    NSLayoutConstraint.activate([
      containerEffectView.centerXAnchor.constraint(equalTo: centerXAnchor),
      barBottomConstraint,
      containerEffectView.heightAnchor.constraint(equalToConstant: Self.barHeight),
      totalWidthConstraint,

      outerGlassView.leadingAnchor.constraint(equalTo: containerEffectView.contentView.leadingAnchor),
      outerGlassView.topAnchor.constraint(equalTo: containerEffectView.contentView.topAnchor),
      outerGlassView.bottomAnchor.constraint(equalTo: containerEffectView.contentView.bottomAnchor),
      pillWidthConstraint,

      slotsStack.leadingAnchor.constraint(
        equalTo: outerGlassView.leadingAnchor,
        constant: Self.barHorizontalPadding
      ),
      slotsStack.trailingAnchor.constraint(
        equalTo: outerGlassView.trailingAnchor,
        constant: -Self.barHorizontalPadding
      ),
      slotsStack.topAnchor.constraint(equalTo: outerGlassView.topAnchor),
      slotsStack.bottomAnchor.constraint(equalTo: outerGlassView.bottomAnchor),

      searchButton.trailingAnchor.constraint(equalTo: containerEffectView.contentView.trailingAnchor),
      searchButton.centerYAnchor.constraint(equalTo: containerEffectView.contentView.centerYAnchor),
      searchButton.widthAnchor.constraint(equalToConstant: Self.barHeight),
      searchButton.heightAnchor.constraint(equalToConstant: Self.barHeight),
    ])

    applyGlassEffect()
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  @objc private func handleSearchTap() {
    UISelectionFeedbackGenerator().selectionChanged()
    onSearch?()
  }

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    let ptInContainer = convert(point, to: containerEffectView.contentView)
    if showSearchOrb && searchButton.frame.insetBy(dx: -4, dy: -4).contains(ptInContainer) {
      return searchButton
    }
    if outerGlassView.frame.insetBy(dx: -4, dy: -4).contains(ptInContainer) {
      return self
    }
    return nil
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    positionLens(for: hoveredIndex ?? selectedIndex, pressed: hoveredIndex != nil, animated: false)
  }

  func apply(params: [String: Any]) {
    isDark = params["isDark"] as? Bool ?? false
    if let tintArgb = (params["tintColor"] as? NSNumber)?.intValue {
      accentColor = UIColor.fromARGB(tintArgb)
    }
    if let inset = (params["bottomInset"] as? NSNumber)?.doubleValue {
      bottomInset = CGFloat(inset)
      barBottomConstraint.constant = -(max(bottomInset, 8.0) + 4.0)
    }

    let style: UIUserInterfaceStyle = isDark ? .dark : .light
    overrideUserInterfaceStyle = style
    containerEffectView.overrideUserInterfaceStyle = style
    outerGlassView.overrideUserInterfaceStyle = style
    lensGlassView.overrideUserInterfaceStyle = style
    searchButton.overrideUserInterfaceStyle = style
    if let showSearch = params["showSearchOrb"] as? Bool {
      showSearchOrb = showSearch
      searchButton.isHidden = !showSearch
    }
    applyGlassEffect()

    if let rawItems = params["items"] as? [[String: Any]] {
      let newSpecs = rawItems.map { item in
        NativeTabSlotSpec(
          title: item["title"] as? String ?? "",
          symbol: item["symbol"] as? String ?? "circle",
          selectedSymbol: item["selectedSymbol"] as? String
            ?? (item["symbol"] as? String ?? "circle"),
          badge: item["badge"] as? String
        )
      }
      let countChanged = newSpecs.count != specs.count
      specs = newSpecs
      if countChanged {
        rebuildSlots()
      }
    }

    if let idx = (params["selectedIndex"] as? NSNumber)?.intValue,
      idx >= 0 && idx < max(specs.count, 1)
    {
      let changed = selectedIndex != idx
      selectedIndex = idx
      refreshSlotAppearance()
      positionLens(for: hoveredIndex ?? selectedIndex, pressed: hoveredIndex != nil, animated: changed)
    } else {
      refreshSlotAppearance()
    }
  }

  private func applyGlassEffect() {
    if #available(iOS 26.0, *) {
      let containerEffect = UIGlassContainerEffect()
      containerEffect.spacing = 8.0
      containerEffectView.effect = containerEffect

      let outerGlass = UIGlassEffect(style: .regular)
      outerGlass.isInteractive = true
      outerGlassView.effect = outerGlass
      outerGlassView.cornerConfiguration = .capsule()

      let lensGlass = UIGlassEffect(style: .regular)
      lensGlass.isInteractive = true
      lensGlass.tintColor = accentColor.withAlphaComponent(isDark ? 0.24 : 0.14)
      lensGlassView.effect = lensGlass
      lensGlassView.cornerConfiguration = .capsule()

      var sCfg = UIButton.Configuration.glass()
      let sym = UIImage.SymbolConfiguration(pointSize: 19, weight: .medium)
      sCfg.image = UIImage(systemName: "magnifyingglass", withConfiguration: sym)
      sCfg.baseForegroundColor = isDark ? .white : .label
      sCfg.cornerStyle = .capsule
      searchButton.configuration = sCfg
    } else {
      outerGlassView.effect = UIBlurEffect(
        style: isDark ? .systemChromeMaterialDark : .systemChromeMaterialLight
      )
      outerGlassView.clipsToBounds = true
      outerGlassView.layer.cornerCurve = .continuous
      outerGlassView.layer.cornerRadius = Self.barHeight / 2.0

      lensGlassView.effect = UIBlurEffect(
        style: isDark ? .systemThinMaterialLight : .systemThinMaterialDark
      )
      lensGlassView.clipsToBounds = true
      lensGlassView.layer.cornerCurve = .continuous
      lensGlassView.layer.cornerRadius = (Self.barHeight - Self.lensInset * 2) / 2.0

      var sCfg = UIButton.Configuration.tinted()
      sCfg.image = UIImage(systemName: "magnifyingglass")
      sCfg.cornerStyle = .capsule
      searchButton.configuration = sCfg
    }
  }

  private func rebuildSlots() {
    slotViews.forEach { $0.removeFromSuperview() }
    slotViews.removeAll()

    for _ in specs {
      let slot = NativeGlassTabSlotView()
      slotsStack.addArrangedSubview(slot)
      slotViews.append(slot)
    }
    let count = max(specs.count, 2)
    let pillWidth = CGFloat(count) * Self.slotWidth + Self.barHorizontalPadding * 2
    pillWidthConstraint.constant = pillWidth
    totalWidthConstraint.constant = showSearchOrb
      ? (pillWidth + 12.0 + Self.barHeight)
      : pillWidth
    setNeedsLayout()
    layoutIfNeeded()
    refreshSlotAppearance()
    positionLens(for: selectedIndex, pressed: false, animated: false)
  }

  private func refreshSlotAppearance() {
    let activeIdx = hoveredIndex ?? selectedIndex
    for (i, slot) in slotViews.enumerated() where i < specs.count {
      slot.configure(
        spec: specs[i],
        selected: i == activeIdx,
        accentColor: accentColor,
        isDark: isDark
      )
    }
  }

  private func positionLens(for index: Int, pressed: Bool, animated: Bool) {
    guard !specs.isEmpty else { return }
    let clamped = max(0, min(index, specs.count - 1))
    let totalInnerWidth = max(outerGlassView.bounds.width - Self.barHorizontalPadding * 2, 1)
    let slotW = totalInnerWidth / CGFloat(specs.count)
    let lensH = Self.barHeight - Self.lensInset * 2
    let lensW = max(slotW - 4.0, 44.0)
    let x = Self.barHorizontalPadding + CGFloat(clamped) * slotW + (slotW - lensW) / 2.0
    let y = Self.lensInset

    let targetFrame = CGRect(x: x, y: y, width: lensW, height: lensH)
    let updates = {
      self.lensGlassView.transform = .identity
      self.lensGlassView.frame = targetFrame
      if pressed {
        self.lensGlassView.transform = CGAffineTransform(scaleX: 1.09, y: 1.08)
      }
    }

    if animated {
      UIView.animate(
        withDuration: 0.34,
        delay: 0,
        usingSpringWithDamping: 0.74,
        initialSpringVelocity: 0.65,
        options: [.allowUserInteraction, .beginFromCurrentState],
        animations: updates
      )
    } else {
      updates()
    }
  }

  private func indexForTouch(_ touch: UITouch) -> Int {
    guard !specs.isEmpty else { return 0 }
    let local = touch.location(in: slotsStack)
    let ratio = max(0.0, min(0.9999, local.x / max(slotsStack.bounds.width, 1.0)))
    return Int(ratio * CGFloat(specs.count))
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let touch = touches.first else { return }
    selectionFeedback.prepare()
    let idx = indexForTouch(touch)
    hoveredIndex = idx
    refreshSlotAppearance()
    for (i, slot) in slotViews.enumerated() {
      slot.setLabelVisible(i == idx, animated: true)
    }
    positionLens(for: idx, pressed: true, animated: true)
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let touch = touches.first else { return }
    let idx = indexForTouch(touch)
    if hoveredIndex != idx {
      hoveredIndex = idx
      selectionFeedback.selectionChanged()
      refreshSlotAppearance()
      for (i, slot) in slotViews.enumerated() {
        slot.setLabelVisible(i == idx, animated: true)
      }
      positionLens(for: idx, pressed: true, animated: true)
    }
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    let target = hoveredIndex ?? selectedIndex
    hoveredIndex = nil
    selectedIndex = target
    for slot in slotViews {
      slot.setLabelVisible(false, animated: true)
    }
    refreshSlotAppearance()
    positionLens(for: selectedIndex, pressed: false, animated: true)
    onSelect?(target)
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
    hoveredIndex = nil
    for slot in slotViews {
      slot.setLabelVisible(false, animated: true)
    }
    refreshSlotAppearance()
    positionLens(for: selectedIndex, pressed: false, animated: true)
  }
}

private final class NativeTabBarPlatformView: NSObject, FlutterPlatformView {
  private let tabBarView: FloatingNativeGlassTabBarView
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?,
    messenger: FlutterBinaryMessenger
  ) {
    self.tabBarView = FloatingNativeGlassTabBarView(frame: frame)
    self.channel = FlutterMethodChannel(
      name: "piliplus/native_tab_bar/\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    tabBarView.onSelect = { [weak self] index in
      self?.channel.invokeMethod("onSelect", arguments: index)
    }
    tabBarView.onSearch = { [weak self] in
      self?.channel.invokeMethod("onSearch", arguments: nil)
    }

    if let params = args as? [String: Any] {
      tabBarView.apply(params: params)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update", let params = call.arguments as? [String: Any] {
        DispatchQueue.main.async {
          self?.tabBarView.apply(params: params)
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { tabBarView }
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

// MARK: - 3. Native iOS 26/27 Floating Liquid Glass Category Capsule Strip (MiniBili / iOS 26 Style)

private final class NativeGlassTabStripView: UIView {
  private let outerGlassView = UIVisualEffectView(effect: nil)
  private let scrollView = UIScrollView()
  private let contentHolder = UIView()
  private let activePillView = UIView()
  private let buttonsStack = UIStackView()

  private var buttons: [UIButton] = []
  private var labels: [String] = []
  private var selectedIndex: Int = 0
  private var isDark: Bool = false
  private var accentColor: UIColor = .systemGreen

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

    scrollView.showsHorizontalScrollIndicator = false
    scrollView.showsVerticalScrollIndicator = false
    scrollView.alwaysBounceHorizontal = false
    scrollView.backgroundColor = .clear
    scrollView.translatesAutoresizingMaskIntoConstraints = false
    outerGlassView.contentView.addSubview(scrollView)

    contentHolder.backgroundColor = .clear
    contentHolder.translatesAutoresizingMaskIntoConstraints = false
    scrollView.addSubview(contentHolder)

    activePillView.isUserInteractionEnabled = false
    activePillView.layer.cornerCurve = .continuous
    activePillView.layer.cornerRadius = 15.5
    contentHolder.addSubview(activePillView)

    buttonsStack.axis = .horizontal
    buttonsStack.spacing = 2
    buttonsStack.alignment = .center
    buttonsStack.translatesAutoresizingMaskIntoConstraints = false
    contentHolder.addSubview(buttonsStack)

    NSLayoutConstraint.activate([
      outerGlassView.leadingAnchor.constraint(equalTo: leadingAnchor),
      outerGlassView.trailingAnchor.constraint(equalTo: trailingAnchor),
      outerGlassView.topAnchor.constraint(equalTo: topAnchor),
      outerGlassView.bottomAnchor.constraint(equalTo: bottomAnchor),

      scrollView.leadingAnchor.constraint(equalTo: outerGlassView.contentView.leadingAnchor),
      scrollView.trailingAnchor.constraint(equalTo: outerGlassView.contentView.trailingAnchor),
      scrollView.topAnchor.constraint(equalTo: outerGlassView.contentView.topAnchor),
      scrollView.bottomAnchor.constraint(equalTo: outerGlassView.contentView.bottomAnchor),

      contentHolder.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
      contentHolder.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
      contentHolder.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
      contentHolder.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
      contentHolder.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),

      buttonsStack.leadingAnchor.constraint(equalTo: contentHolder.leadingAnchor, constant: 5),
      buttonsStack.trailingAnchor.constraint(equalTo: contentHolder.trailingAnchor, constant: -5),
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
    positionPill(animated: false)
  }

  func apply(params: [String: Any]) {
    isDark = params["isDark"] as? Bool ?? false
    if let tintArgb = (params["tintColor"] as? NSNumber)?.intValue {
      accentColor = UIColor.fromARGB(tintArgb)
    }

    let style: UIUserInterfaceStyle = isDark ? .dark : .light
    overrideUserInterfaceStyle = style
    outerGlassView.overrideUserInterfaceStyle = style
    applyGlassEffect()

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
      positionPill(animated: changed)
    } else {
      updateButtonStyles()
    }
  }

  private func applyGlassEffect() {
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
      outerGlassView.layer.cornerRadius = 20
    }
    activePillView.backgroundColor = isDark
      ? UIColor.white.withAlphaComponent(0.14)
      : UIColor.black.withAlphaComponent(0.07)
  }

  private func rebuildButtons() {
    buttons.forEach { $0.removeFromSuperview() }
    buttons.removeAll()

    for (idx, text) in labels.enumerated() {
      let btn = UIButton(type: .system)
      var cfg = UIButton.Configuration.plain()
      cfg.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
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
    positionPill(animated: false)
  }

  private func updateButtonStyles() {
    let inactive = isDark
      ? UIColor.white.withAlphaComponent(0.76)
      : UIColor.label.withAlphaComponent(0.76)
    for (idx, btn) in buttons.enumerated() {
      let active = idx == selectedIndex
      var cfg = btn.configuration ?? UIButton.Configuration.plain()
      cfg.baseForegroundColor = active ? accentColor : inactive
      var attr = AttributedString(labels[idx])
      attr.font = .systemFont(ofSize: 14.5, weight: active ? .semibold : .medium)
      cfg.attributedTitle = attr
      btn.configuration = cfg
    }
  }

  private func positionPill(animated: Bool) {
    guard selectedIndex >= 0 && selectedIndex < buttons.count else { return }
    let btn = buttons[selectedIndex]
    let btnFrame = btn.convert(btn.bounds, to: contentHolder)
    guard btnFrame.width > 1, btnFrame.height > 1 else { return }

    let pillH: CGFloat = 31.0
    let target = CGRect(
      x: btnFrame.minX,
      y: btnFrame.midY - pillH / 2.0,
      width: btnFrame.width,
      height: pillH
    )

    let updates = {
      self.activePillView.frame = target
      self.activePillView.layer.cornerRadius = pillH / 2.0
    }
    if animated {
      UIView.animate(
        withDuration: 0.30,
        delay: 0,
        usingSpringWithDamping: 0.78,
        initialSpringVelocity: 0.6,
        options: [.allowUserInteraction, .beginFromCurrentState],
        animations: updates
      )
      scrollView.scrollRectToVisible(target.insetBy(dx: -20, dy: 0), animated: true)
    } else {
      updates()
    }
  }

  @objc private func handleTap(_ sender: UIButton) {
    let idx = sender.tag
    selectedIndex = idx
    UISelectionFeedbackGenerator().selectionChanged()
    updateButtonStyles()
    positionPill(animated: true)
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
