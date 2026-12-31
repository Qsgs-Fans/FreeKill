// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk

ActionRow {
  id: root

  property real from: 0
  property real to: 100
  property real value: 0

  suffixMaximumWidth: 220

  suffixComponent: RowLayout {
    implicitWidth: 200
    implicitHeight: 30
    spacing: 10

    Slider {
      id: slider
      Layout.fillWidth: true
      from: root.from
      to: root.to
      value: root.value
      onMoved: root.value = value

      background: Rectangle {
        x: slider.leftPadding
        y: slider.topPadding + slider.availableHeight / 2 - height / 2
        implicitWidth: 140
        implicitHeight: 4
        width: slider.availableWidth
        height: implicitHeight
        radius: 2
        color: Config.surface3Color

        Rectangle {
          width: slider.visualPosition * parent.width
          height: parent.height
          radius: 2
          color: slider.enabled ? Config.primaryColor : Config.disabledTextColor
        }
      }

      handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: slider.topPadding + slider.availableHeight / 2 - height / 2
        implicitWidth: 16
        implicitHeight: 16
        radius: 8
        color: slider.enabled ? Config.primaryColor : Config.disabledTextColor
        border.width: 2
        border.color: Config.surfaceColor
      }
    }

    Text {
      Layout.preferredWidth: 38
      horizontalAlignment: Text.AlignRight
      text: Math.round(root.value) + (root.to === 100 && root.from === 0 ? "%" : "")
      color: Config.surfaceVarTextColor
      font.family: Config.fontMono
      font.pixelSize: Config.uiFontSize(12)
      font.weight: Font.Medium
    }
  }
}
