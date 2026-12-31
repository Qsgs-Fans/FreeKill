// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk

AbstractButton {
  id: root

  property bool selected: checked
  property bool showCheck: true
  property string iconName: ""

  checkable: true
  hoverEnabled: true
  horizontalPadding: 11
  implicitHeight: 28
  implicitWidth: chipRow.implicitWidth + horizontalPadding * 2

  contentItem: Item {
    RowLayout {
      id: chipRow
      anchors.centerIn: parent
      width: Math.min(implicitWidth, Math.max(0, parent.width))
      spacing: 5

      UiIcon {
        visible: (root.selected && root.showCheck) || root.iconName !== ""
        name: (root.selected && root.showCheck) ? "check" : root.iconName
        size: 13
        strokeWidth: 2.2
        iconColor: root.selected ? Config.primaryColor : Config.surfaceVarTextColor
        Layout.alignment: Qt.AlignVCenter
      }

      Text {
        text: root.text
        color: !root.enabled ? Config.disabledTextColor
             : (root.selected ? Config.primaryContainerTextColor : Config.surfaceVarTextColor)
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        font.weight: root.selected ? Font.DemiBold : Font.Medium
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
      }
    }
  }

  background: Rectangle {
    radius: 8
    color: !root.enabled ? Config.disabledBgColor
         : root.selected ? Config.primaryContainerColor
         : (root.hovered ? Config.surface2Color : Config.surfaceColor)
    border.width: 1
    border.color: root.selected ? Config.accentLineColor : Config.outlineVariantColor
    Behavior on color { ColorAnimation { duration: 110 } }
  }
}
