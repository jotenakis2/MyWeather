import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.jotenakis2.myweather"

  // ---- panes ------------------------------------------------------------
  // The data panel and the settings menu are separate panels: only one is
  // open at a time, and both anchor under this widget.

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = root
    if ("hostWidget" in target) target.hostWidget = root
  }

  function injectSettings() {
    var target = settingsLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = root
    if ("hostWidget" in target) target.hostWidget = root
  }

  function refresh() {
    if (panelLoader.item && panelLoader.item.refresh) panelLoader.item.refresh()
  }

  function togglePanel() {
    if (settingsOpen) closeSettings()
    if (panelLoader.item && panelLoader.item.toggle) panelLoader.item.toggle()
  }

  // Shape contract for shell.summon/hide/toggle routing (Bar.findPanelWidget
  // requires open/close/opened on the bar-widget root). Open maps to the
  // panel's hotkey path so summoning suppresses the center hover reveal,
  // matching what the old per-plugin IpcHandler did.
  readonly property bool opened: (panelLoader.item && panelLoader.item.opened === true)
    || (settingsLoader.item && settingsLoader.item.opened === true)

  function open() {
    if (settingsOpen) closeSettings()
    if (panelLoader.item && panelLoader.item.openFromHotkey) panelLoader.item.openFromHotkey()
  }

  function close() {
    if (settingsOpen) {
      closeSettings()
      return
    }
    if (panelLoader.item && panelLoader.item.close) panelLoader.item.close()
  }

  // ---- settings menu (right click) --------------------------------------

  readonly property bool settingsOpen: settingsLoader.item ? settingsLoader.item.opened === true : false
  // A click that arrives before the lazily built menu exists asks for it to
  // open as soon as it is loaded; without this the first click was a no-op.
  property bool settingsPending: false

  function openSettings() {
    if (!settingsLoader.active) {
      settingsPending = true
      settingsLoader.active = true
      return
    }
    var menu = settingsLoader.item
    if (!menu) {
      settingsPending = true
      return
    }
    settingsPending = false
    if (panelLoader.item && panelLoader.item.opened) panelLoader.item.close()
    menu.open()
  }

  function closeSettings() {
    if (settingsLoader.item && settingsLoader.item.close) settingsLoader.item.close()
  }

  function toggleSettings() {
    if (settingsOpen) closeSettings()
    else openSettings()
  }

  // Persist one option into this widget's shell.json layout entry, locally
  // first so the bar and the popup redraw on the click itself.
  function setOption(name, value) {
    // Keep at least one of the two bar readings on, or the pill would have
    // nothing to show and no way back from the bar.
    if (name === "showIcon" && value === false && !showTemperature) return
    if (name === "showTemperature" && value === false && !showIcon) return

    var entry = { id: root.moduleName }
    for (var existing in root.settings) if (existing !== "id") entry[existing] = root.settings[existing]
    entry[name] = value

    root.settings = entry
    if (panelLoader.item && "settings" in panelLoader.item) panelLoader.item.settings = entry
    if (settingsLoader.item && "settings" in settingsLoader.item) settingsLoader.item.settings = entry
    if (bar && bar.shell && typeof bar.shell.updateEntryInline === "function")
      bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function option(name, fallback) {
    return setting(name, fallback)
  }

  // Forwarded so this widget can stand in for the panel as the bar's popout
  // identity: Bar.requestPopout prefers closeForPopoutSwitch over close, and
  // KeyboardPanel reads popoutSwitchClosing back off its owner.
  readonly property bool popoutSwitchClosing: (panelLoader.item && panelLoader.item.popoutSwitchClosing === true)
    || (settingsLoader.item && settingsLoader.item.popoutSwitchClosing === true)

  function closeForPopoutSwitch() {
    if (settingsLoader.item && settingsLoader.item.closeForPopoutSwitch) settingsLoader.item.closeForPopoutSwitch()
    if (panelLoader.item && panelLoader.item.closeForPopoutSwitch) panelLoader.item.closeForPopoutSwitch()
  }

  // ---- bar pill ---------------------------------------------------------

  // The panel resolves the current conditions (the fast open-meteo reading
  // first, wttr.in as fallback). Show the condition icon and that temperature;
  // leave the temperature out in a vertical bar where a label would not fit.
  readonly property bool showIcon: setting("showIcon", true) !== false
  readonly property bool showTemperature: setting("showTemperature", true) !== false
  readonly property bool iconVisible: root.showIcon && panelLoader.item !== null && panelLoader.item.label !== ""

  // The frame around the pill, drawn like yassm's module boxes: rounded
  // corners, a fill measured as a percentage of the bar foreground, and a
  // border whose width defaults to the theme's. Off, the pill keeps the plain
  // icon + temperature layout.
  readonly property bool showFrame: setting("showFrame", true) !== false
  readonly property int frameOpacity: {
    var value = Math.round(Number(setting("frameOpacity", 3)))
    return Number.isFinite(value) ? Math.max(0, Math.min(30, value)) : 3
  }
  readonly property int frameBorder: {
    var value = Math.round(Number(setting("frameBorder", -1)))
    if (!Number.isFinite(value) || value < 1) return Math.max(1, Math.min(4, Style.normalBorderWidth))
    return Math.max(1, Math.min(4, value))
  }
  readonly property int frameRadius: {
    var value = Math.round(Number(setting("frameRadius", 4)))
    return Number.isFinite(value) ? Math.max(0, Math.min(12, value)) : 4
  }
  // The frame hugs the content the way yassm's boxes do: the icon canvas plus
  // a hairline of padding, not the bar's full thickness. The icon button keeps
  // a couple of blank pixels around its glyph inside its slot, so the frame
  // takes a smaller margin on that side to leave the same visual gap.
  readonly property int framePaddingLeft: root.showFrame
    ? (root.iconVisible ? Style.space(2) : Style.space(4)) : 0
  readonly property int framePaddingRight: root.showFrame ? Style.space(4) : 0
  readonly property int framePaddingY: root.showFrame ? Style.space(2) : 0
  readonly property int frameHeight: Math.round(button.canvasSize) + root.framePaddingY * 2
  readonly property color frameColor: root.bar ? root.bar.barForeground : Commons.Color.foreground
  readonly property string temperatureText: {
    if (!root.showTemperature || vertical) return ""
    var panel = panelLoader.item
    if (!panel || !panel.reportTempNum) return ""
    return panel.reportTempNum + panel.tempUnit
  }

  function handlePress(button) {
    if (!root.bar) return
    // The pressed panel takes the pointer; a tooltip left up would sit over it.
    root.closeTooltip()
    if (button === Qt.RightButton) root.toggleSettings()
    else if (button === Qt.MiddleButton) root.refresh()
    else root.togglePanel()
  }

  // The bar's press overlay hit-tests registered click targets, then falls
  // back to the slot's widget. Exposing triggerPress keeps a press on the
  // temperature label (which sits outside the icon button) working.
  function triggerPress(button) {
    root.handlePress(button)
  }

  // Set by the bar's press overlay while it holds this widget down.
  property int heldButtons: Qt.NoButton

  // Hover card: the place centered on top, the readings in two columns
  // (labels at the left edge, values at the right edge), then the update time
  // small and dim at the bottom right. A PopupWindow of our own rather than
  // the bar's text tooltip, which centers every line and styles them alike.
  property bool tipOpen: false
  readonly property var tipRows: panelLoader.item && panelLoader.item.tooltipRows
    ? panelLoader.item.tooltipRows() : []
  readonly property string tipLocation: panelLoader.item && panelLoader.item.tooltipLocation
    ? panelLoader.item.tooltipLocation() : ""
  readonly property string tipUpdated: panelLoader.item && panelLoader.item.tooltipUpdated
    ? panelLoader.item.tooltipUpdated() : ""

  function closeTooltip() {
    tipDelay.stop()
    tipOpen = false
  }


  Timer {
    id: tipDelay
    interval: 250
    onTriggered: if (hoverArea.containsMouse) root.tipOpen = true
  }

  visible: root.iconVisible || root.temperatureText !== ""
  implicitWidth: root.framePaddingLeft
    + (root.iconVisible ? button.implicitWidth : 0)
    + (temperatureLabel.visible ? Style.space(2) + temperatureLabel.implicitWidth : 0)
    + root.framePaddingRight
  implicitHeight: button.implicitHeight

  onBarChanged: {
    injectPanel()
    injectSettings()
  }
  onSettingsChanged: {
    injectPanel()
    injectSettings()
  }

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  // Built on first right click: the settings menu is not needed at startup.
  Loader {
    id: settingsLoader
    active: false
    source: Qt.resolvedUrl("SettingsMenu.qml")
    visible: false
    onLoaded: {
      root.injectSettings()
      Qt.callLater(root.injectSettings)
      if (root.settingsPending) Qt.callLater(root.openSettings)
    }
  }

  // The frame spans the whole pill box: the padding the width reserves is
  // inside it, so the temperature keeps the same gap to the right edge as to
  // the icon on the left.
  Rectangle {
    id: pillFrame
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.vertical ? Style.space(1) : 0
    anchors.rightMargin: root.vertical ? Style.space(1) : 0
    anchors.verticalCenter: parent.verticalCenter
    height: root.frameHeight
    visible: root.showFrame
    radius: Style.space(root.frameRadius)
    color: Qt.rgba(root.frameColor.r, root.frameColor.g, root.frameColor.b, root.frameOpacity / 100)
    border.width: root.frameBorder
    border.color: Qt.rgba(root.frameColor.r, root.frameColor.g, root.frameColor.b, 0.20)
  }

  BarIconButton {
    id: button
    anchors.left: parent.left
    anchors.leftMargin: root.framePaddingLeft
    anchors.verticalCenter: parent.verticalCenter
    bar: root.bar
    visible: root.iconVisible
    text: panelLoader.item ? panelLoader.item.label : ""
    slotSize: Style.bar.statusSlot
    // Tooltip suppressed because the panel is the detail view.
    tooltipText: ""

    onPressed: function(b) {
      root.handlePress(b)
    }
  }

  Text {
    id: temperatureLabel
    anchors.left: root.iconVisible ? button.right : parent.left
    anchors.leftMargin: root.iconVisible ? Style.space(2) : root.framePaddingLeft
    anchors.verticalCenter: parent.verticalCenter
    // Center the figure height rather than the line box, as the bar icons do.
    anchors.verticalCenterOffset: (temperatureMetrics.descent - temperatureMetrics.ascent
      + temperatureMetrics.tightBoundingRect("0").height) / 2
    visible: root.temperatureText !== ""
    textFormat: Text.PlainText
    text: root.temperatureText
    color: root.bar ? root.bar.barForeground : Commons.Color.foreground
    font.family: root.bar ? root.bar.fontFamily : Style.font.family
    // Same size as the readings yassm draws in its boxes (WidgetButton's own
    // font token), so the pill's temperature reads as part of the same row.
    font.pixelSize: Style.font.body
    renderType: Text.NativeRendering
    scale: (root.heldButtons & Qt.LeftButton) ? 0.9 : 1
  }

  FontMetrics {
    id: temperatureMetrics
    font: temperatureLabel.font
  }

  // The bar's press overlay only takes the left button; keep the weather
  // widget's right-click (settings) and middle-click (refresh) shortcuts
  // working across the label too.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.RightButton | Qt.MiddleButton
    onClicked: function(mouse) {
      root.handlePress(mouse.button)
    }
  }

  // Hover anywhere on the pill — icon or temperature — opens the full
  // read-out. Passive: left clicks still reach the bar's press overlay.
  MouseArea {
    id: hoverArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    onEntered: tipDelay.restart()
    onExited: root.closeTooltip()
  }

  PopupWindow {
    id: tipWindow
    visible: root.tipOpen && root.tipRows.length > 0
    color: "transparent"
    implicitWidth: tipBubble.implicitWidth
    implicitHeight: tipBubble.implicitHeight

    anchor {
      id: tipAnchor
      window: root.QsWindow.window
      adjustment: PopupAdjustment.Slide
      edges: Edges.Top | Edges.Left
      gravity: Edges.Bottom | Edges.Right
      rect.width: 1
      rect.height: 1

      onAnchoring: {
        var barWindow = root.QsWindow.window
        if (!barWindow) return
        var position = root.bar ? root.bar.position : "top"
        var popupWidth = tipWindow.implicitWidth
        var popupHeight = tipWindow.implicitHeight
        var localX = root.width / 2 - popupWidth / 2
        var localY = root.height + Style.space(6)
        if (position === "bottom") {
          localY = -popupHeight - Style.space(6)
        } else if (position === "left") {
          localX = root.width + Style.space(6)
          localY = root.height / 2 - popupHeight / 2
        } else if (position === "right") {
          localX = -popupWidth - Style.space(6)
          localY = root.height / 2 - popupHeight / 2
        }
        var point = barWindow.contentItem.mapFromItem(root, localX, localY)
        tipAnchor.rect.x = Math.round(point.x)
        tipAnchor.rect.y = Math.round(point.y)
      }
    }

    BorderSurface {
      id: tipBubble
      implicitWidth: Math.ceil(tipColumn.implicitWidth + Style.space(24)) + 2
      implicitHeight: Math.ceil(tipColumn.implicitHeight + Style.space(16)) + 2
      color: Commons.Color.tooltip.background
      borderSpec: Border.surfaceSpec("tooltip", "border", Commons.Color.tooltip.border, 1)
      radius: Style.cornerRadius

      Column {
        id: tipColumn
        width: Style.space(240)
        anchors.centerIn: parent
        spacing: Style.space(3)

        Text {
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          textFormat: Text.PlainText
          elide: Text.ElideRight
          text: root.tipLocation
          color: Commons.Color.tooltip.text
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Repeater {
          model: root.tipRows

          Item {
            required property var modelData
            width: tipColumn.width
            height: Math.max(tipLabel.implicitHeight, tipValue.implicitHeight)

            Text {
              id: tipLabel
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: modelData.label
              color: Qt.darker(Commons.Color.tooltip.text, 1.35)
              font.family: root.bar ? root.bar.fontFamily : Style.font.family
              font.pixelSize: Style.font.body
            }

            Text {
              id: tipValue
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: modelData.value
              color: Commons.Color.tooltip.text
              font.family: root.bar ? root.bar.fontFamily : Style.font.family
              font.pixelSize: Style.font.body
            }
          }
        }

        Text {
          width: parent.width
          horizontalAlignment: Text.AlignRight
          textFormat: Text.PlainText
          visible: text !== ""
          text: root.tipUpdated
          color: Qt.rgba(Commons.Color.tooltip.text.r, Commons.Color.tooltip.text.g,
            Commons.Color.tooltip.text.b, 0.5)
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
