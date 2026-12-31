// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Fk

ActionRow {
  id: root

  property var model: []
  property string value

  onValueChanged: {
    setCurrentIndex(model.indexOf(value));
  }

  suffixComponent: ComboBox {
    id: combo
    model: root.model
    editable: false
    displayText: Lua.tr(currentText)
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
          text: Lua.tr(modelData)

          contentItem: Text {
            text: itemDel.text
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
                 : (itemDel.hovered ? Config.surface2Color : "transparent")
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
      if (model && model.length > 0) {
        root.value = model[currentIndex] ?? model[0];
      }
    }
  }

  function setCurrentIndex(idx) {
    if (suffixLoader.item && idx >= 0) {
      suffixLoader.item.currentIndex = idx;
    }
  }

  onClicked: {
    const cbox = root.suffixLoader.item;
    if (cbox) cbox.popup.open();
  }
}
