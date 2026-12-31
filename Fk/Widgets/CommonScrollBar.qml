// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import Fk

ScrollBar {
  id: root
  width: 8
  anchors.right: parent ? parent.right : undefined
  hoverEnabled: true
  active: hovered || pressed
  orientation: Qt.Vertical
  policy: ScrollBar.AsNeeded

  property color scrollBarColor: Qt.alpha(Config.surfaceTextColor, Config.darkMode ? 0.28 : 0.20)

  contentItem: Rectangle {
    implicitWidth: 6
    implicitHeight: 64
    radius: 3
    color: root.pressed ? Qt.alpha(Config.surfaceTextColor, 0.42)
         : (root.hovered ? Qt.alpha(Config.surfaceTextColor, 0.34) : root.scrollBarColor)
    opacity: (root.policy === ScrollBar.AlwaysOn || root.active || root.size < 1.0) ? (root.active ? 1.0 : 0.55) : 0.0

    Behavior on opacity {
      OpacityAnimator { duration: 160 }
    }
  }

  background: Item {
    implicitWidth: 8
  }
}
