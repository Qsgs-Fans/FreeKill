// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Fk

ActionRow {
  id: root

  property var model
  property var currentValue
  property alias value: root.currentValue
  property string textRole

  suffixComponent: ComboBox {
    id: combo
    model: root.model
    editable: false
    textRole: root.textRole
    implicitWidth: 156
    implicitHeight: 32
    leftPadding: 10
    rightPadding: 28

    contentItem: Text {
      text: combo.displayText
      color: combo.enabled ? Config.surfaceTextColor : Config.disabledTextColor
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(13)
      font.weight: Font.Medium
      verticalAlignment: Text.AlignVCenter
      elide: Text.ElideRight
    }

    indicator: UiIcon {
      x: combo.width - width - 8
      y: (combo.height - height) / 2
      name: "chevDown"
      size: 14
      iconColor: Config.surfaceVarTextColor
    }

    background: Rectangle {
      implicitWidth: 156
      implicitHeight: 32
      radius: 8
      color: combo.enabled ? Config.surfaceColor : Config.disabledBgColor
      border.width: 1
      border.color: combo.popup.visible ? Config.primaryColor : Config.outlineColor
    }

    popup: Popup {
      y: combo.height + 4
      width: Math.max(combo.width, 160)
      height: Math.min(contentItem.implicitHeight + 8, 240)
      padding: 4

      contentItem: ListView {
        clip: true
        implicitHeight: contentHeight
        model: combo.popup.visible ? combo.delegateModel : null
        currentIndex: combo.highlightedIndex

        delegate: ItemDelegate {
          id: itemDel
          required property var modelData
          required property int index
          width: ListView.view.width
          height: 32
          highlighted: combo.highlightedIndex === index

          contentItem: Text {
            text: root.textRole && itemDel.modelData && typeof itemDel.modelData === "object"
                ? (itemDel.modelData[root.textRole] ?? "") : String(itemDel.modelData ?? "")
            color: combo.currentIndex === itemDel.index ? Config.primaryContainerTextColor : Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            font.weight: combo.currentIndex === itemDel.index ? Font.DemiBold : Font.Normal
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
          }

          background: Rectangle {
            radius: 6
            color: combo.currentIndex === itemDel.index ? Config.primaryContainerColor
                 : (itemDel.hovered || itemDel.highlighted ? Config.surface2Color : "transparent")
          }
        }
      }

      background: Rectangle {
        color: Config.surfaceColor
        border.width: 1
        border.color: Config.outlineVariantColor
        radius: 10
      }
    }

    onCurrentIndexChanged: {
      if (!model) return;
      if (model instanceof ListModel) {
        if (currentIndex >= 0 && currentIndex < model.count) {
          root.currentValue = model.get(currentIndex);
        }
      } else if (currentIndex >= 0 && currentIndex < model.length) {
        root.currentValue = model[currentIndex];
      }
    }
  }

  function setCurrentIndex(idx) {
    if (suffixLoader.item) suffixLoader.item.currentIndex = idx;
  }

  onClicked: {
    const cbox = root.suffixLoader.item;
    if (cbox) cbox.popup.open();
  }
}
