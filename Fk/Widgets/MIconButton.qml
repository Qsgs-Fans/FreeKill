// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import Fk

AbstractButton {
  id: root

  property string iconName: "close"
  property bool small: false
  property bool active: false
  property bool copied: false
  property int iconSize: Config.touchUi ? 21 : small ? 15 : 17
  property color customColor: "transparent"

  hoverEnabled: true
  implicitWidth: Config.touchUi ? Config.touchHeight : small ? 28 : 34
  implicitHeight: implicitWidth

  contentItem: Item {
    UiIcon {
      anchors.centerIn: parent
      name: root.iconName
      size: root.iconSize
      iconColor: !root.enabled ? Config.disabledTextColor
               : root.copied ? Config.successColor
               : root.active ? Config.primaryColor
               : (root.customColor.a > 0 ? root.customColor
                  : (root.hovered ? Config.surfaceTextColor : Config.surfaceVarTextColor))
    }
  }

  background: Rectangle {
    radius: height / 2
    color: !root.enabled ? "transparent"
         : root.down ? Qt.alpha(Config.surfaceTextColor, 0.12)
         : root.active ? Config.accentSoftColor
         : (root.hovered ? Qt.alpha(Config.surfaceTextColor, 0.06) : "transparent")
    Behavior on color {
      ColorAnimation { duration: 120 }
    }
  }
}
