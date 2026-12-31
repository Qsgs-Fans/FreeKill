// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk

AbstractButton {
  id: root

  property string title
  property string subTitle
  property Component suffixComponent: null
  property alias suffixLoader: suffixLoader
  property real suffixMaximumWidth: Math.max(160, width * 0.46)
  property alias backgroundColor: bg.color
  property alias borderColor: bg.border.color

  hoverEnabled: true
  implicitHeight: Math.max(48, contentRoot.implicitHeight)

  contentItem: Item {
    id: contentRoot

    property real txtPadding: 14
    property real textWidth: Math.max(40, width - txtPadding * 2 - suffixContainer.width - 14)
    implicitHeight: titleLayout.implicitHeight + 16

    ColumnLayout {
      id: titleLayout
      anchors.left: parent.left
      anchors.leftMargin: contentRoot.txtPadding
      anchors.verticalCenter: parent.verticalCenter
      width: contentRoot.textWidth
      spacing: 2

      Text {
        text: root.title
        color: root.enabled ? Config.surfaceTextColor : Config.disabledTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(14)
        font.weight: Font.Medium
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
      }

      Text {
        text: root.subTitle
        visible: root.subTitle !== ""
        color: root.enabled ? Config.surfaceFaintTextColor : Config.disabledTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.WordWrap
        lineHeight: 1.25
      }
    }

    Item {
      id: suffixContainer
      property real naturalWidth: suffixLoader.item ? Math.max(42, suffixLoader.item.implicitWidth) : 0
      width: Math.min(naturalWidth, root.suffixMaximumWidth)
      height: suffixLoader.item ? suffixLoader.item.implicitHeight : 32
      anchors.right: parent.right
      anchors.rightMargin: contentRoot.txtPadding
      anchors.verticalCenter: parent.verticalCenter

      Loader {
        id: suffixLoader
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        sourceComponent: root.suffixComponent
      }
    }
  }

  background: Rectangle {
    id: bg
    implicitHeight: root.implicitHeight
    radius: 10
    color: !root.enabled ? Qt.alpha(Config.surface2Color, 0.5)
         : root.down ? Config.surface2Color
         : (root.hovered ? (Config.darkMode ? Qt.lighter(Config.surfaceColor, 1.05) : "#FCFBF8") : Config.surfaceColor)
    border.width: 1
    border.color: root.visualFocus ? Config.primaryColor : Config.outlineVariantColor

    Behavior on color {
      ColorAnimation { duration: 120 }
    }
  }
}
