//
//  EditorToolbarManager.swift
//  MarkEditMac
//

import AppKit
import MarkEditKit

@MainActor
final class EditorToolbarManager: NSObject, NSToolbarDelegate, NSToolbarItemValidation, NSSharingServicePickerToolbarItemDelegate {
  weak var editorViewController: EditorViewController?

  init(editorViewController: EditorViewController) {
    self.editorViewController = editorViewController
    super.init()
  }

  var tableOfContentsMenuButton: NSPopUpButton? {
    editorViewController?.view.window?.popUpButton(with: Constants.tableOfContentsMenuIdentifier)
  }

  var statisticsSourceView: NSView? {
    // Present the popover relative to the toolbar item
    editorViewController?.view.window?.toolbarButton(with: statisticsItem.itemIdentifier) ??
    // Present the popover relative to the document title view
    editorViewController?.view.window?.toolbarTitleView
  }

  private enum Constants {
    static let tableOfContentsMenuIdentifier = NSUserInterfaceItemIdentifier("tableOfContentsMenu")
    static let tableOfContentsMinimumWidth: Double = 160

    @MainActor static let normalizedButtonSize: Double? = {
      if AppDesign.modernStyle {
        // The issue seems fixed with the Liquid Glass design
        return nil
      }

      // "bold" icon looks bigger than expected, fix it
      return 15
    }()
  }

  func updateToolbarItemMenus(_ menu: NSMenu) {
    if menu.identifier == Constants.tableOfContentsMenuIdentifier {
      updateTableOfContentsMenu(menu)
    }
  }

  func showTableOfContentsMenu() {
    editorViewController?.bridge.core.handleFocusLost()
    editorViewController?.presentedPopover?.close()

    // Pop up the menu relative to the toolbar item
    if let tableOfContentsMenuButton {
      return RunLoop.main.perform(inModes: [.default, .eventTracking]) {
        tableOfContentsMenuButton.performClick(nil)
      }
    }

    // Pop up the menu relative to the document title view
    if let menu = (tableOfContentsItem as? NSMenuToolbarItem)?.menu,
       let sourceView = editorViewController?.view.window?.toolbarTitleView {
      menu.popUp(
        positioning: nil,
        at: CGPoint(x: sourceView.bounds.minX, y: sourceView.bounds.maxY + 15),
        in: sourceView
      )
      return
    }
  }

  func customItem(with identifier: NSToolbarItem.Identifier) -> CustomToolbarItem? {
    AppRuntimeConfig.customToolbarItems.first {
      $0.identifier.rawValue == identifier.rawValue
    }
  }

  // MARK: - NSToolbarDelegate

  func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier, willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
    let item: NSToolbarItem? = {
      switch itemIdentifier {
      case .tableOfContents: return tableOfContentsItem
      case .formatHeaders: return formatHeadersItem
      case .toggleBold: return toggleBoldItem
      case .toggleItalic: return toggleItalicItem
      case .toggleStrikethrough: return toggleStrikethroughItem
      case .insertLink: return insertLinkItem
      case .insertImage: return insertImageItem
      case .toggleList: return toggleListItem
      case .toggleBlockquote: return toggleBlockquoteItem
      case .horizontalRule: return horizontalRuleItem
      case .insertTable: return insertTableItem
      case .insertCode: return insertCodeItem
      case .textFormat: return textFormatItem
      case .statistics: return statisticsItem
      case .shareDocument: return shareDocumentItem
      case .copyPandocCommand: return copyPandocCommandItem
      case .writingTools: return writingToolsItem
      default:
        if let customItem = customItem(with: itemIdentifier) {
          return .with(identifier: itemIdentifier, customItem: customItem)
        }

        return nil
      }
    }()

    if let item, item.toolTip == nil {
      if let shortcutHint = item.shortcutHint {
        item.toolTip = "\(item.label) (\(shortcutHint))"
      } else {
        item.toolTip = item.label
      }
    }

    item?.isBordered = true
    return item
  }

  func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
    NSToolbarItem.Identifier.defaultItems
  }

  func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
    NSToolbarItem.Identifier.allItems + AppRuntimeConfig.customToolbarItems.map {
      $0.identifier
    }
  }

  // MARK: - NSToolbarItemValidation

  func validateToolbarItem(_ item: NSToolbarItem) -> Bool {
    true
  }

  // MARK: - NSSharingServicePickerToolbarItemDelegate

  func items(for pickerToolbarItem: NSSharingServicePickerToolbarItem) -> [Any] {
    guard let document = editorViewController?.document else {
      return []
    }

    return [document]
  }

  // MARK: - Private Toolbar Items

  private var tableOfContentsItem: NSToolbarItem {
    let menu = NSMenu()
    menu.delegate = editorViewController
    menu.identifier = Constants.tableOfContentsMenuIdentifier
    menu.minimumWidth = Constants.tableOfContentsMinimumWidth

    let label = NSMenuItem(title: Localized.Toolbar.tableOfContents, action: nil, keyEquivalent: "")
    label.isEnabled = false

    menu.items = [label, .separator()]
    menu.autoenablesItems = false

    return .with(identifier: .tableOfContents, menu: menu)
  }

  private var formatHeadersItem: NSToolbarItem {
    .with(identifier: .formatHeaders, menu: NSApp.appDelegate?.formatHeadersMenu?.copiedMenu)
  }

  private var toggleBoldItem: NSToolbarItem {
    .with(identifier: .toggleBold, iconSize: Constants.normalizedButtonSize) { [weak self] in
      self?.editorViewController?.toggleBold(nil)
    }
  }

  private var toggleItalicItem: NSToolbarItem {
    .with(identifier: .toggleItalic, iconSize: Constants.normalizedButtonSize) { [weak self] in
      self?.editorViewController?.toggleItalic(nil)
    }
  }

  private var toggleStrikethroughItem: NSToolbarItem {
    .with(identifier: .toggleStrikethrough, iconSize: Constants.normalizedButtonSize) { [weak self] in
      self?.editorViewController?.toggleStrikethrough(nil)
    }
  }

  private var insertLinkItem: NSToolbarItem {
    .with(identifier: .insertLink) { [weak self] in
      self?.editorViewController?.insertLink(nil)
    }
  }

  private var insertImageItem: NSToolbarItem {
    .with(identifier: .insertImage) { [weak self] in
      self?.editorViewController?.insertImage(nil)
    }
  }

  private var toggleListItem: NSToolbarItem {
    let menu = NSMenu()
    menu.items = [
      NSApp.appDelegate?.formatBulletItem,
      NSApp.appDelegate?.formatNumberingItem,
      NSApp.appDelegate?.formatTodoItem,
    ].compactMap { $0?.copiedItem }

    return .with(identifier: .toggleList, menu: menu)
  }

  private var toggleBlockquoteItem: NSToolbarItem {
    .with(identifier: .toggleBlockquote) { [weak self] in
      self?.editorViewController?.toggleBlockquote(nil)
    }
  }

  private var horizontalRuleItem: NSToolbarItem {
    .with(identifier: .horizontalRule) { [weak self] in
      self?.editorViewController?.insertHorizontalRule(nil)
    }
  }

  private var insertTableItem: NSToolbarItem {
    .with(identifier: .insertTable) { [weak self] in
      self?.editorViewController?.insertTable(nil)
    }
  }

  private var insertCodeItem: NSToolbarItem {
    let menu = NSMenu()
    menu.items = [
      NSApp.appDelegate?.formatCodeItem,
      NSApp.appDelegate?.formatCodeBlockItem,
      NSApp.appDelegate?.formatMathItem,
      NSApp.appDelegate?.formatMathBlockItem,
    ].compactMap { $0?.copiedItem }

    return .with(identifier: .insertCode, menu: menu)
  }

  private var textFormatItem: NSToolbarItem {
    .with(identifier: .textFormat, menu: NSApp.appDelegate?.textFormatMenu?.copiedMenu)
  }

  private var statisticsItem: NSToolbarItem {
    .with(identifier: .statistics) { [weak self] in
      self?.editorViewController?.toggleStatisticsPopover(sourceView: self?.statisticsSourceView)
    }
  }

  private var shareDocumentItem: NSToolbarItem {
    let item = NSSharingServicePickerToolbarItem(itemIdentifier: .shareDocument)
    item.toolTip = Localized.Toolbar.shareDocument
    item.image = NSImage(systemSymbolName: Icons.squareAndArrowUp, accessibilityDescription: Localized.Toolbar.shareDocument)
    item.delegate = self
    return item
  }

  private var copyPandocCommandItem: NSToolbarItem {
    .with(identifier: .copyPandocCommand, menu: NSApp.appDelegate?.copyPandocCommandMenu?.copiedMenu)
  }

  private var writingToolsItem: NSToolbarItem? {
    if #available(macOS 15.1, *), let menu = systemWritingToolsMenu {
      return .with(identifier: .writingTools, menu: menu.copiedMenu)
    } else {
      return nil
    }
  }

  private func updateTableOfContentsMenu(_ menu: NSMenu) {
    // Remove existing items, the first two are placeholders that we want to keep
    for (index, item) in menu.items.enumerated() where index > 1 {
      menu.removeItem(item)
    }

    Task { [weak self] in
      guard let self else { return }
      let tableOfContents = await self.editorViewController?.tableOfContents
      let baseLevel = tableOfContents?.map { $0.level }.min() ?? 1

      tableOfContents?.forEach { info in
        let title = String(repeating: " ", count: (info.level - baseLevel) * 2) + info.title
        let item = menu.addItem(withTitle: title, action: #selector(self.gotoHeader(_:)))
        item.target = self
        item.representedObject = info
        item.setAccessibilityLabel(title)
        item.setAccessibilityValue(info.level)

        if info.selected {
          item.setAccessibilityHelp(Localized.General.selected)
        }

        let fontSize = 15.0 - min(3, Double(info.level))
        let attributedTitle = NSMutableAttributedString()

        attributedTitle.append(NSAttributedString(string: info.selected ? "‣" : " ", attributes: [
          .font: NSFont.monospacedSystemFont(ofSize: fontSize, weight: .medium),
        ]))

        attributedTitle.append(NSAttributedString(string: " \(title)", attributes: [
          .font: NSFont.systemFont(ofSize: fontSize, weight: .medium),
        ]))

        item.attributedTitle = attributedTitle
        menu.addItem(.separator())
      }
    }
  }

  @objc private func gotoHeader(_ sender: NSMenuItem) {
    guard let headingInfo = sender.representedObject as? HeadingInfo else {
      Logger.assertFail("Failed to get HeadingInfo from sender: \(sender)")
      return
    }

    editorViewController?.startTextEditing()
    editorViewController?.bridge.toc.gotoHeader(headingInfo: headingInfo)
  }
}
