// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Templates as T

import Fk

Item {
  id: root
  clip: true

  readonly property bool cloudAvailable: Config.cloudBanSupported || Config.consoleStartRequested
  readonly property bool cloud: Config.usingCloudScheme
  readonly property bool compact: width < 550
  readonly property bool shortView: height < 340
  readonly property color ink: Config.inkColor
  readonly property color jade: Config.accentColor
  readonly property color muted: Config.mutedColor
  readonly property color line: Config.lineColor
  readonly property var groups: [
    { title: Lua.tr("Ban_Generals"), icon: "ban", accent: (Config.darkMode ? "#ffafa5" : "#a44e47"),
      items: [].concat(...Object.values(Config.curScheme?.normalPkg || {})) },
    { title: Lua.tr("Ban_Packages"), icon: "pack", accent: (Config.darkMode ? "#f2ca83" : "#89622b"),
      items: Object.keys(Config.curScheme?.banPkg || {}).concat(Config.curScheme?.banCardPkg || []) },
    { title: Lua.tr("Whitelist_Generals"), icon: "allow", accent: jade,
      items: [].concat(...Object.values(Config.curScheme?.banPkg || {})) }
  ]

  function localSchemeDisplayName(idx, scheme) {
    return scheme?.name || (Lua.tr("List") + (idx + 1));
  }

  function cloudName(slot) {
    return Lua.tr("Cloud Slot") + " " + slot;
  }

  // 云端名称上限按 UTF-8 字节数计算。保留本地方案原有的字符长度限制。
  function cloudNameTooLong(name) {
    let bytes = 0;
    for (const ch of name) {
      const code = ch.codePointAt(0);
      bytes += code < 0x80 ? 1 : code < 0x800 ? 2 : code < 0x10000 ? 3 : 4;
    }
    return bytes > 64;
  }

  function saveToSlot(slot) {
    const payload = Config.cloneBanScheme(Config.curScheme);
    if (!payload.name) {
      payload.name = cloud ? cloudName(slot) : localSchemeDisplayName(Config.currentDisableIdx, payload);
    }
    if (cloudNameTooLong(payload.name)) {
      App.showToast(Lua.tr("Cloud name too long"));
      return;
    }
    if (Config.saveCloudBanScheme(slot, payload) && cloud && !Config.curScheme.name) {
      Config.curScheme.name = payload.name;
      Config.curSchemeChanged();
    }
  }

  function copyToLocal() {
    const copied = Config.cloneBanScheme(Config.curScheme);
    if (!copied.name) copied.name = cloudName(Config.currentCloudSlot);
    Config.disableSchemes = Config.disableSchemes.concat([copied]);
    Config.saveConf();
    App.showToast(Lua.tr("Copied Cloud Scheme to Local"));
  }

  function updateScheme(scheme) {
    if (Config.usingCloudScheme) {
      const next = Object.assign({}, Config.cloudWorkingSchemes);
      next[String(Config.currentCloudSlot)] = Config.cloneBanScheme(scheme);
      Config.cloudWorkingSchemes = next;
    } else {
      const local = Config.disableSchemes.slice();
      local[Config.currentDisableIdx] = scheme;
      Config.disableSchemes = local;
      Config.saveConf();
    }
  }

  function exportScheme() {
    Backend.copyToClipboard(JSON.stringify(Config.curScheme));
    App.showToast(Lua.tr("Export Success"));
  }

  function importFromClipboard() {
    const str = Backend.readClipboard();
    let data;
    try {
      data = JSON.parse(str);
    } catch (e) {
      App.showToast(Lua.tr("Not Legal"));
      return;
    }
    if (!(data instanceof Object) || Array.isArray(data)
        || typeof data.banPkg !== "object" || data.banPkg === null || Array.isArray(data.banPkg)
        || typeof data.normalPkg !== "object" || data.normalPkg === null || Array.isArray(data.normalPkg)
        || !Array.isArray(data.banCardPkg)) {
      App.showToast(Lua.tr("Not JSON"));
      return;
    }
    updateScheme(Config.cloneBanScheme(data));
    App.showToast(Lua.tr("Import Success"));
  }

  // 统一采用 24 像素线框，避免不同平台的符号字体和按钮默认样式影响排版。
  readonly property var paths: ({
    local: "M3 4H21V17H3Z M8 21H16 M12 17V21",
    cloud: "M7 19H17A5 5 0 0 0 18 9A7 7 0 0 0 4.5 10A4.7 4.7 0 0 0 7 19Z",
    upload: "M3 15V20H21V15 M12 15V3 M7 8L12 3L17 8",
    download: "M3 15V20H21V15 M12 3V15 M7 10L12 15L17 10",
    edit: "M4 16L17 3L21 7L8 20L3 21Z M14 6L18 10 M13 20H21",
    copy: "M8 8H20V21H8Z M4 16V3H15",
    plus: "M12 4V20 M4 12H20",
    more: "M4 12H5 M11.5 12H12.5 M19 12H20",
    tick: "M4 12L9 17L20 6",
    arrow: "M6 9L12 15L18 9",
    ban: "M21 12A9 9 0 1 1 3 12A9 9 0 1 1 21 12Z M6 6L18 18",
    pack: "M2 7L12 2L22 7L12 12Z M2 12L12 17L22 12 M2 17L12 22L22 17",
    allow: "M12 2L20 5V11Q20 18 12 22Q4 18 4 11V5Z M8.5 11.5L11 14L16 9"
  })

  component Glyph: Item {
    id: glyph
    required property string kind
    property color tint: root.jade
    implicitWidth: 18
    implicitHeight: 18
    Shape {
      width: 24
      height: 24
      transformOrigin: Item.TopLeft
      scale: glyph.width / 24
      ShapePath {
        strokeColor: glyph.tint
        strokeWidth: glyph.kind === "more" ? 3.2 : 1.8
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: root.paths[glyph.kind] || "" }
      }
    }
  }

  component ActionButton: T.Button {
    id: btn
    property string symbol: ""
    property bool primary: false
    property bool flatStyle: false
    property bool iconOnly: false
    implicitHeight: 36
    implicitWidth: iconOnly ? 36 : label.implicitWidth + (symbol ? 22 : 0) + 24
    opacity: enabled ? 1 : 0.45
    hoverEnabled: true
    ToolTip.visible: (iconOnly || label.truncated) && (hovered || down) && !actions.visible && !upload.visible
    ToolTip.delay: 450
    ToolTip.text: text
    background: Rectangle {
      radius: 8
      color: btn.primary ? (btn.down ? Config.primaryPressColor : btn.hovered ? Config.primaryHoverColor : Config.primaryColor)
        : btn.down ? Config.surface2Color : btn.hovered ? Config.accentSoftColor : btn.flatStyle ? "transparent" : Config.surfaceColor
      border.color: btn.visualFocus ? root.jade : btn.primary || btn.flatStyle ? "transparent" : Config.outlineColor
      Behavior on color { ColorAnimation { duration: 130 } }
    }
    contentItem: RowLayout {
      spacing: 6
      Item { Layout.fillWidth: true }
      Glyph {
        visible: btn.symbol !== ""
        kind: btn.symbol
        tint: label.color
        implicitWidth: 16
        implicitHeight: 16
      }
      Text {
        id: label
        visible: !btn.iconOnly
        text: btn.text
        color: btn.primary ? Config.primaryTextColor : root.ink
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
        font.weight: btn.primary ? Font.DemiBold : Font.Medium
        elide: Text.ElideRight
        Layout.minimumWidth: 0
      }
      Item { Layout.fillWidth: true }
    }
  }

  component SourceTab: T.Button {
    id: tab
    required property bool isCloud
    readonly property bool active: root.cloud === isCloud
    text: isCloud ? Lua.tr("Cloud Ban Schemes") : Lua.tr("Local Ban Schemes")
    enabled: !isCloud || root.cloudAvailable
    hoverEnabled: true
    Layout.fillWidth: true
    Layout.maximumWidth: implicitWidth
    implicitWidth: contentItem.implicitWidth + 20
    implicitHeight: 42
    opacity: enabled ? 1 : 0.5
    onClicked: {
      if (active) return;
      if (isCloud) Config.selectCloudBanSlot(Config.currentCloudSlot);
      else Config.selectLocalBanScheme(Config.currentDisableIdx);
    }
    background: Rectangle {
      color: tab.hovered || tab.visualFocus ? Config.selectedColor : "transparent"
      Rectangle {
        width: parent.width
        height: 3
        anchors.bottom: parent.bottom
        color: tab.active ? root.jade : "transparent"
        radius: 1
      }
    }
    contentItem: RowLayout {
      spacing: 7
      Item { Layout.fillWidth: true }
      Glyph {
        visible: root.width >= 360
        kind: tab.isCloud ? "cloud" : "local"
        tint: tabText.color
      }
      Text {
        id: tabText
        color: tab.active ? root.jade : root.muted
        text: root.compact ? Lua.tr(tab.isCloud ? "Cloud Slot" : "Local Ban List") : tab.text
        font.pixelSize: Config.uiFontSize(15)
        font.bold: tab.active
        elide: Text.ElideRight
        Layout.minimumWidth: 0
      }
      Rectangle {
        implicitWidth: count.implicitWidth + 14
        implicitHeight: 20
        radius: 10
        color: tab.active ? Config.selectedColor : Config.panelColor
        Text {
          id: count
          anchors.centerIn: parent
          text: tab.isCloud ? Config.cloudSavedCount() + "/" + Config.maxCloudBanSlots
                            : Config.disableSchemes.length
          color: tabText.color
          font.pixelSize: Config.uiFontSize(12)
          font.bold: true
        }
      }
      Item { Layout.fillWidth: true }
    }
  }

  component MenuSurface: Rectangle {
    color: Config.surfaceColor
    radius: 8
    border.color: Config.lineColor
  }

  component SchemeMenu: Menu {
    dim: false
    x: parent.width - width
    y: parent.height + 4
    padding: 5
    background: MenuSurface {}
  }

  component SchemeAction: MenuItem {
    id: action
    property bool destructive: false
    height: visible ? 38 : 0
    contentItem: Text {
      text: action.text
      textFormat: Text.PlainText
      verticalAlignment: Text.AlignVCenter
      elide: Text.ElideRight
      font.pixelSize: Config.uiFontSize(14)
      color: !action.enabled ? Config.mutedColor : action.destructive ? (Config.darkMode ? "#ffafa5" : "#ad453d") : root.ink
    }
    background: Rectangle {
      radius: 5
      color: !action.highlighted ? "transparent" : action.destructive ? Config.selectedColor : Config.selectedColor
    }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.rightMargin: 12
    anchors.bottomMargin: 4
    spacing: root.shortView ? 6 : 12

    RowLayout {
      Layout.fillWidth: true
      spacing: root.compact ? 2 : 8
      SourceTab { isCloud: false; Layout.minimumWidth: 0 }
      SourceTab { isCloud: true; Layout.minimumWidth: 0 }
      Item { Layout.fillWidth: true; Layout.preferredWidth: 0 }
      ActionButton {
        symbol: "download"
        text: Lua.tr("Import")
        flatStyle: true
        iconOnly: root.width < 650
        visible: root.width >= 445
        enabled: !root.cloud || !Config.cloudBanPending
        onClicked: root.importFromClipboard()
      }
      ActionButton {
        symbol: "upload"
        text: Lua.tr("Export")
        flatStyle: true
        iconOnly: root.width < 650
        visible: root.width >= 445
        onClicked: root.exportScheme()
      }
      ActionButton {
        id: more
        iconOnly: true
        flatStyle: true
        symbol: "more"
        text: Lua.tr("More")
        onClicked: actions.open()
        SchemeMenu {
          id: actions
          width: Math.min(root.width, 188)
          SchemeAction {
            visible: root.width < 445
            text: Lua.tr("Import")
            enabled: !root.cloud || !Config.cloudBanPending
            onTriggered: root.importFromClipboard()
          }
          SchemeAction {
            visible: root.width < 445
            text: Lua.tr("Export")
            onTriggered: root.exportScheme()
          }
          SchemeAction {
            destructive: true
            text: Lua.tr("Clear")
            enabled: (!root.cloud || !Config.cloudBanPending) && root.groups.some(g => g.items.length)
            onTriggered: confirmation.ask(false)
          }
          SchemeAction {
            destructive: true
            visible: root.cloud
            text: Lua.tr("Delete Cloud Slot")
            enabled: !Config.cloudBanPending && Config.cloudSlotInfo(Config.currentCloudSlot).saved
            onTriggered: confirmation.ask(true)
          }
        }
      }
    }

    RowLayout {
      visible: root.cloud
      spacing: root.compact ? 6 : 10
      Layout.fillWidth: true
      Repeater {
        model: Config.maxCloudBanSlots
        T.Button {
          id: slot
          required property int index
          readonly property int number: index + 1
          readonly property bool active: number === Config.currentCloudSlot
          readonly property var info: Config.cloudSlotInfo(number)
          readonly property var scheme: active ? Config.curScheme : Config.cloudWorkingSchemes[String(number)]
          readonly property bool dirty: active ? Config.isCurrentCloudSlotDirty()
            : JSON.stringify(scheme) !== JSON.stringify(info.scheme || Config.emptyBanScheme(""))
          text: scheme?.name || (info.saved || dirty ? root.cloudName(number) : Lua.tr("Empty Slot"))
          Layout.fillWidth: true
          Layout.preferredWidth: 1
          Layout.minimumWidth: 0
          implicitHeight: root.shortView ? 38 : 50
          hoverEnabled: true
          onClicked: if (!active) Config.selectCloudBanSlot(number)
          ToolTip.visible: (name.truncated || dirty) && (hovered || down)
          ToolTip.delay: 450
          ToolTip.text: dirty ? text + "  " + Lua.tr("Unsaved Cloud Changes") : text
          background: Rectangle {
            radius: 8
            color: slot.active ? Config.primaryContainerColor : slot.hovered ? Config.surface2Color : Config.surfaceColor
            border.width: slot.active ? 1.5 : 1
            border.color: slot.visualFocus || slot.hovered || slot.active ? root.jade : root.line
            Behavior on color { ColorAnimation { duration: 130 } }
          }
          contentItem: RowLayout {
            spacing: root.compact ? 5 : 10
            Item { implicitWidth: root.compact ? 1 : 5 }
            Text {
              text: "0" + slot.number
              font.family: Config.fontMono
              font.pixelSize: Config.uiFontSize(14)
              font.bold: true
              color: slot.active ? Config.primaryColor : root.muted
            }
            Rectangle {
              implicitWidth: 1
              implicitHeight: 16
              color: slot.active ? Config.accentLineColor : root.line
            }
            Text {
              id: name
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              elide: Text.ElideRight
              textFormat: Text.PlainText
              text: slot.text
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(14)
              font.bold: slot.active
              color: slot.active ? Config.primaryContainerTextColor : slot.info.saved || slot.dirty ? root.ink : root.muted
            }
            Rectangle {
              visible: slot.dirty
              implicitWidth: 7
              implicitHeight: 7
              radius: 4
              color: Config.warnColor
            }
            Glyph {
              visible: slot.active && !root.compact
              kind: "tick"
              tint: Config.primaryColor
            }
            Item { implicitWidth: root.compact ? 1 : 5 }
          }
        }
      }
    }

    ComboBox {
      id: localList
      visible: !root.cloud
      Layout.fillWidth: true
      Layout.minimumWidth: 0
      Layout.preferredHeight: root.shortView ? 38 : 50
      model: Config.disableSchemes
      currentIndex: Config.currentDisableIdx
      onActivated: index => Config.selectLocalBanScheme(index)
      displayText: root.localSchemeDisplayName(currentIndex, Config.curScheme)
      leftPadding: 14
      rightPadding: 40
      topInset: 0
      bottomInset: 0
      contentItem: Text {
        text: localList.displayText
        textFormat: Text.PlainText
        color: root.ink
        font.pixelSize: Config.uiFontSize(15)
        font.bold: true
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
      }
      background: Rectangle {
        radius: 8
        color: Config.surfaceColor
        border.color: localList.hovered || localList.visualFocus ? root.jade : root.line
      }
      indicator: Glyph {
        x: localList.width - width - 14
        y: (localList.height - height) / 2
        kind: "arrow"
      }
      popup: Popup {
        y: localList.height + 4
        width: localList.width
        padding: 5
        implicitHeight: Math.min(root.height * 0.55, contentHeight + 2 * padding)
        background: MenuSurface {}
        contentItem: ListView {
          clip: true
          implicitHeight: contentHeight
          model: localList.delegateModel
          currentIndex: localList.highlightedIndex
          ScrollBar.vertical: ScrollBar {}
        }
      }
      delegate: ItemDelegate {
        id: option
        required property int index
        required property var modelData
        width: ListView.view.width
        height: 38
        highlighted: index === localList.highlightedIndex
        background: Rectangle {
          radius: 5
          color: option.highlighted || option.hovered ? Config.selectedColor : "transparent"
        }
        contentItem: Text {
          text: root.localSchemeDisplayName(index, modelData)
          textFormat: Text.PlainText
          verticalAlignment: Text.AlignVCenter
          elide: Text.ElideRight
          color: root.ink
          font.pixelSize: Config.uiFontSize(14)
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: root.compact ? 4 : 8
      Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: 0
        elide: Text.ElideRight
        font.pixelSize: Config.uiFontSize(13)
        readonly property bool dirty: root.cloud && Config.isCurrentCloudSlotDirty()
        color: dirty ? (Config.darkMode ? "#f2ca83" : "#945611") : root.muted
        text: Config.cloudBanPending ? Lua.tr("Syncing schemes")
          : dirty ? Lua.tr("Unsaved Cloud Changes")
          : !root.cloudAvailable ? Lua.tr("Cloud unavailable")
          : root.compact ? "" : Lua.tr("Edit bans in Generals Overview")
        ToolTip.visible: truncated && (hintHover.hovered || hintTap.pressed)
        ToolTip.text: text
        HoverHandler { id: hintHover }
        MouseArea { id: hintTap; anchors.fill: parent }
      }
      ActionButton {
        symbol: "edit"
        text: Lua.tr("Rename")
        iconOnly: root.compact
        flatStyle: true
        enabled: !root.cloud || !Config.cloudBanPending
        onClicked: {
          word.text = Config.curScheme?.name || "";
          rename.open();
          word.forceActiveFocus();
          word.selectAll();
        }
      }
      ActionButton {
        id: transfer
        symbol: root.cloud ? "copy" : "cloud"
        text: Lua.tr(root.cloud ? "Copy to Local" : "Upload to Cloud")
        enabled: root.cloud || (root.cloudAvailable && !Config.cloudBanPending)
        iconOnly: root.width < 440
        onClicked: if (root.cloud) root.copyToLocal(); else upload.open()
        SchemeMenu {
          id: upload
          width: Math.min(root.width - 16, 240)
          Repeater {
            model: Config.maxCloudBanSlots
            SchemeAction {
              required property int index
              readonly property var info: Config.cloudSlotInfo(index + 1)
              text: root.cloudName(index + 1) + "   " + (info.saved
                ? info.scheme?.name || Lua.tr("Cloud Saved") : Lua.tr("Empty Slot"))
              onTriggered: root.saveToSlot(index + 1)
            }
          }
        }
      }
      ActionButton {
        primary: true
        symbol: root.cloud ? "upload" : "plus"
        text: Lua.tr(root.cloud ? "Save to Cloud" : "New")
        enabled: !root.cloud || (root.cloudAvailable && !Config.cloudBanPending)
        onClicked: {
          if (root.cloud) {
            root.saveToSlot(Config.currentCloudSlot);
          } else {
            const idx = Config.disableSchemes.length;
            Config.disableSchemes = Config.disableSchemes.concat([Config.emptyBanScheme("")]);
            Config.selectLocalBanScheme(idx);
            Config.saveConf();
          }
        }
      }
    }

    Rectangle {
      id: lists
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: 0
      radius: 10
      color: Config.surfaceColor
      border.color: root.line
      property int category: 0

      // 只在整套方案为空时显示远山，避免文字与底纹重叠。
      Canvas {
        opacity: Config.darkMode ? 0.13 : 1
        visible: !root.groups.some(g => g.items.length) && lists.height > 150
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: Math.max(0, parent.width - 8)
        height: Math.min(parent.height * 0.32, 104)
        onPaint: {
          const c = getContext("2d");
          c.reset();
          c.scale(width / 800, height / 100);
          c.fillStyle = "#fbf0d9";
          c.beginPath();
          c.arc(654, 40, 16, 0, 2 * Math.PI);
          c.fill();
          function ridge(color, points) {
            c.fillStyle = color;
            c.beginPath();
            c.moveTo(0, 100);
            for (const p of points) c.lineTo(p[0], p[1]);
            c.lineTo(800, 100);
            c.fill();
          }
          ridge("#eff6f4", [[0,35],[32,46],[74,26],[89,31],[111,16],[135,33],[148,34],
            [176,58],[217,67],[249,54],[298,72],[354,64],[405,79],[450,68],[465,71],
            [515,45],[560,62],[596,56],[617,40],[676,64],[754,17],[800,44]]);
          ridge("#e4f0ed", [[0,24],[36,37],[59,56],[92,48],[153,81],[196,75],[248,86],
            [290,78],[371,96],[430,88],[502,90],[553,66],[592,78],[639,63],[687,49],
            [719,55],[753,38],[800,26]]);
          ridge("#d4e8e4", [[0,54],[33,62],[51,57],[107,78],[152,86],[224,99],[471,100],
            [564,93],[628,81],[658,85],[706,72],[732,56],[751,62],[800,41]]);
        }
      }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 1
        spacing: 0
        Repeater {
          model: 3
          Item {
            id: pane
            required property int index
            readonly property var group: root.groups[index]
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Rectangle {
              visible: pane.index > 0
              width: 1
              height: root.compact ? head.height : parent.height - 24
              y: root.compact ? 0 : 12
              color: root.line
            }
            T.Button {
              id: head
              width: parent.width
              height: root.shortView ? 36 : 46
              enabled: root.compact
              onClicked: lists.category = pane.index
              contentItem: RowLayout {
                spacing: root.compact ? 4 : 8
                Item { implicitWidth: root.compact ? 1 : 8 }
                Glyph {
                  kind: pane.group.icon
                  tint: pane.group.accent
                  visible: !root.compact
                }
                Text {
                  Layout.fillWidth: true
                  Layout.minimumWidth: 0
                  text: pane.group.title
                  color: root.compact && pane.index !== lists.category ? root.muted : root.ink
                  horizontalAlignment: root.compact ? Text.AlignHCenter : Text.AlignLeft
                  font.pixelSize: root.compact ? 13 : 15
                  font.bold: true
                  elide: Text.ElideRight
                }
                Text {
                  text: pane.group.items.length
                  font.pixelSize: Config.uiFontSize(14)
                  font.bold: true
                  color: pane.group.accent
                }
                Item { implicitWidth: root.compact ? 2 : 10 }
              }
              background: Rectangle {
                width: parent.width - 24
                x: 12
                y: parent.height - height
                height: root.compact && pane.index === lists.category ? 2 : 1
                color: height === 2 ? root.jade : root.line
              }
            }

            GridView {
              id: entries
              visible: !root.compact || lists.category === pane.index
              x: (root.compact ? -pane.x : 0) + 10
              y: head.height + 4
              width: Math.max(1, (root.compact ? lists.width - 2 : pane.width) - 20)
              height: Math.max(0, pane.height - y - 6)
              clip: true
              cellWidth: width / Math.max(1, Math.floor(width / (pane.index === 1 ? 136 : 106)))
              cellHeight: 32
              model: pane.group.items
              ScrollBar.vertical: ScrollBar {}
              delegate: Text {
                required property string modelData
                width: entries.cellWidth - 6
                height: entries.cellHeight
                leftPadding: 6
                text: {
                  const prefix = modelData.split("__")[0];
                  const suffix = pane.index !== 1 && prefix !== modelData ? " (" + Lua.tr(prefix) + ")" : "";
                  return Lua.tr(modelData) + suffix;
                }
                textFormat: Text.PlainText
                font.pixelSize: Config.uiFontSize(14)
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 12
                color: root.ink
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                ToolTip.visible: truncated && (hover.hovered || press.pressed)
                ToolTip.text: text
                HoverHandler { id: hover }
                MouseArea { id: press; anchors.fill: parent }
              }
              Column {
                visible: entries.count === 0
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Math.min(14, parent.height * 0.07)
                spacing: 10
                Rectangle {
                  visible: entries.height >= 110
                  width: 52
                  height: 52
                  radius: 26
                  anchors.horizontalCenter: parent.horizontalCenter
                  color: Qt.alpha(pane.group.accent, 0.065)
                  Glyph {
                    anchors.centerIn: parent
                    implicitWidth: 26
                    implicitHeight: 26
                    kind: pane.group.icon
                    tint: Qt.alpha(pane.group.accent, 0.67)
                  }
                }
                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  color: root.muted
                  font.pixelSize: Config.uiFontSize(13)
                  text: Lua.tr(["No banned generals", "No banned packages", "No exceptions"][pane.index])
                }
              }
            }
          }
        }
      }
    }
  }

  component SchemePopup: Popup {
    anchors.centerIn: parent
    modal: true
    focus: true
    width: Math.min(root.width - 12, 342)
    padding: 18
    background: Rectangle { radius: 12; color: Config.surfaceColor; border.color: root.line }
  }

  SchemePopup {
    id: rename
    function apply() {
      const scheme = Object.assign({}, Config.curScheme);
      scheme.name = word.text.trim();
      root.updateScheme(scheme);
      close();
    }
    ColumnLayout {
      width: parent.width
      spacing: 12
      Text {
        text: Lua.tr(root.cloud ? "Cloud Scheme Name" : "Scheme Name")
        color: root.ink
        font.pixelSize: Config.uiFontSize(15)
        font.bold: true
      }
      TextField {
        id: word
        readonly property bool tooLong: root.cloud && root.cloudNameTooLong(text.trim())
        Layout.fillWidth: true
        font.pixelSize: Config.uiFontSize(14)
        maximumLength: 64
        color: root.ink
        selectionColor: root.jade
        topInset: 0
        bottomInset: 0
        padding: 10
        background: Rectangle {
          radius: 6
          border.color: word.tooLong ? (Config.darkMode ? "#ffafa5" : "#ad453d") : word.activeFocus ? root.jade : root.line
        }
        onAccepted: if (applyName.enabled) rename.apply()
      }
      Text {
        visible: word.tooLong
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: (Config.darkMode ? "#ffafa5" : "#ad453d")
        text: Lua.tr("Cloud name too long")
        font.pixelSize: Config.uiFontSize(13)
      }
      RowLayout {
        Layout.alignment: Qt.AlignRight
        ActionButton { text: Lua.tr("Cancel"); onClicked: rename.close() }
        ActionButton {
          id: applyName
          primary: true
          text: Lua.tr("Rename")
          enabled: word.text.trim() !== "" && !word.tooLong && !(root.cloud && Config.cloudBanPending)
          onClicked: rename.apply()
        }
      }
    }
  }

  SchemePopup {
    id: confirmation
    property bool deleting
    function ask(removeSlot) {
      deleting = removeSlot;
      open();
    }
    ColumnLayout {
      width: parent.width
      spacing: 18
      Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: Lua.tr(confirmation.deleting ? "Delete this cloud scheme?" : "Clear this scheme?")
        color: root.ink
        font.pixelSize: Config.uiFontSize(15)
      }
      RowLayout {
        Layout.alignment: Qt.AlignRight
        ActionButton { text: Lua.tr("Cancel"); onClicked: confirmation.close() }
        ActionButton {
          text: Lua.tr(confirmation.deleting ? "Delete Cloud Slot" : "Clear")
          primary: true
          enabled: !root.cloud || !Config.cloudBanPending
          onClicked: {
            if (confirmation.deleting) Config.deleteCloudBanScheme(Config.currentCloudSlot);
            else root.updateScheme(Config.emptyBanScheme(Config.curScheme.name));
            confirmation.close();
          }
        }
      }
    }
  }

  Component.onCompleted: {
    if (root.cloudAvailable && Config.cloudSavedCount() === 0 && !Config.cloudBanPending) {
      Config.requestCloudBanSchemes();
    }
  }
}
