// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as T
import Fk

Item {
  id: root
  readonly property var scheme: Config.cardBanSchemes[Config.cardBanIndex]
  readonly property bool compact: width < 570
  readonly property color jade: Config.accentColor
  readonly property color ink: Config.inkColor

  function exportScheme() {
    Backend.copyToClipboard(JSON.stringify(root.scheme));
    App.showToast(Lua.tr("Card ban exported"));
  }

  function importScheme() {
    let data;
    try {
      data = JSON.parse(Backend.readClipboard());
    } catch (e) {
      App.showToast(Lua.tr("Invalid card scheme"));
      return;
    }
    const cards = data?.disabledCards;
    if (!Array.isArray(cards) || (data.name !== undefined && typeof data.name !== "string")
        || cards.some(n => typeof n !== "string" || !n.length)) {
      App.showToast(Lua.tr("Invalid card scheme"));
      return;
    }
    const available = Lua.fn(`function()
      local names = {}
      for _, card in ipairs(Fk.cards) do
        if card.can_disable then table.insert(names, card.name) end
      end
      return names
    end`)();
    const allowed = new Set(Array.isArray(available) ? available : []);
    if (cards.some(n => !allowed.has(n))) {
      App.showToast(Lua.tr("Unavailable card"));
      return;
    }
    Config.saveCardBanScheme(cards, (data.name || "").trim().slice(0, 32), true);
    App.showToast(Lua.tr("Card ban imported"));
  }

  component ActionButton: T.Button {
    id: btn
    property bool primary: false
    implicitHeight: 36
    implicitWidth: Math.max(58, contentItem.implicitWidth + 20)
    opacity: enabled ? 1 : 0.45
    hoverEnabled: true
    background: Rectangle {
      radius: 8
      color: btn.primary ? (btn.down ? Config.primaryPressColor : btn.hovered ? Config.primaryHoverColor : Config.primaryColor)
        : btn.down ? Config.surface2Color : btn.hovered ? Config.accentSoftColor : Config.surfaceColor
      border.color: btn.visualFocus || btn.primary ? root.jade : Config.outlineColor
      Behavior on color { ColorAnimation { duration: 130 } }
    }
    contentItem: Text {
      text: btn.text
      color: btn.primary ? Config.primaryTextColor : root.ink
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(13)
      font.weight: btn.primary ? Font.DemiBold : Font.Medium
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
    }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 8
    spacing: 0

    GridLayout {
      Layout.fillWidth: true
      columns: root.compact ? 1 : 2
      columnSpacing: 8
      rowSpacing: 6
      ComboBox {
        id: schemes
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: 36
        model: Config.cardBanSchemes.map((s, i) => s.name || Lua.tr("List") + (i + 1))
        currentIndex: Config.cardBanIndex
        onActivated: index => Config.selectCardBanScheme(index)
        topInset: 0
        bottomInset: 0
        leftPadding: 12
        rightPadding: 32
        background: Rectangle {
          radius: 7
          color: Config.surfaceColor
          border.color: schemes.hovered || schemes.visualFocus ? root.jade : Config.lineColor
        }
        contentItem: Text {
          text: schemes.displayText
          textFormat: Text.PlainText
          color: root.ink
          font.pixelSize: Config.uiFontSize(15)
          font.bold: true
          elide: Text.ElideRight
          verticalAlignment: Text.AlignVCenter
        }
        delegate: ItemDelegate {
          required property string modelData
          required property int index
          width: schemes.width
          highlighted: index === schemes.highlightedIndex
          contentItem: Text {
            text: parent.modelData
            textFormat: Text.PlainText
            color: root.ink
            font.pixelSize: Config.uiFontSize(14)
            elide: Text.ElideRight
          }
        }
      }
      GridLayout {
        columns: root.width < 440 ? 3 : 6
        columnSpacing: 6
        rowSpacing: 6
        ActionButton { text: Lua.tr("New"); primary: true; onClicked: editor.show("new") }
        ActionButton { text: Lua.tr("Rename"); onClicked: editor.show("rename") }
        ActionButton { text: Lua.tr("Import"); onClicked: root.importScheme() }
        ActionButton { text: Lua.tr("Export"); onClicked: root.exportScheme() }
        ActionButton {
          text: Lua.tr("Clear")
          enabled: Config.disabledCards.length > 0
          onClicked: editor.show("clear")
        }
        ActionButton {
          text: Lua.tr("Delete card scheme")
          enabled: Config.cardBanSchemes.length > 1
          onClicked: editor.show("delete")
        }
      }
    }

    CardsOverview {
      Layout.fillWidth: true
      Layout.fillHeight: true
      banOnly: true
    }
  }

  Popup {
    id: editor
    property string action
    readonly property bool naming: action === "new" || action === "rename"
    anchors.centerIn: parent
    width: Math.min(340, root.width - 16)
    modal: true
    padding: 16
    background: Rectangle { color: Config.surfaceColor; radius: 10; border.color: Config.lineColor }
    function show(kind) {
      action = kind;
      field.text = kind === "rename" ? root.scheme.name : "";
      open();
      if (naming) field.forceActiveFocus();
    }
    function apply() {
      if (naming) Config.saveCardBanScheme(action === "new" ? [] : Config.disabledCards, field.text.trim(), action === "new");
      else if (action === "clear") Config.saveCardBanScheme([]);
      else Config.removeCardBanScheme();
      close();
    }
    contentItem: ColumnLayout {
      spacing: 12
      Label {
        text: Lua.tr(editor.naming ? "Card scheme name" :
          editor.action === "clear" ? "Clear card scheme?" : "Delete card scheme?")
        font.pixelSize: Config.uiFontSize(15)
        color: root.ink
      }
      TextField {
        id: field
        visible: editor.naming
        Layout.fillWidth: true
        maximumLength: 32
        placeholderText: Lua.tr("List") + (Config.cardBanSchemes.length + 1)
        onAccepted: editor.apply()
      }
      RowLayout {
        Layout.alignment: Qt.AlignRight
        ActionButton { text: Lua.tr("Cancel"); onClicked: editor.close() }
        ActionButton { text: Lua.tr("OK"); primary: true; onClicked: editor.apply() }
      }
    }
  }
}
