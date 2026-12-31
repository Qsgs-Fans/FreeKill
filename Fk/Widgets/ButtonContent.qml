// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Fk

AbstractButton {
  id: root
  horizontalPadding: 14
  implicitWidth: Math.max(88, contentRow.implicitWidth + horizontalPadding * 2)
  implicitHeight: 34
  hoverEnabled: true
  property color backgroundColor: Config.surfaceColor
  property bool plainButton: true

  contentItem: Item {
    RowLayout {
      id: contentRow
      anchors.centerIn: parent
      width: Math.min(implicitWidth, Math.max(0, parent.width))
      spacing: 6

      Image {
        source: root.icon.source
        visible: source.toString() !== ""
        Layout.preferredWidth: 16
        Layout.preferredHeight: 16
        Layout.alignment: Qt.AlignVCenter
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(64, 64)
        layer.enabled: true
        layer.effect: ColorOverlay {
          color: root.enabled ? Config.surfaceVarTextColor : Config.disabledTextColor
        }
      }

      Text {
        text: root.text
        color: root.enabled ? Config.surfaceTextColor : Config.disabledTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
        font.weight: Font.Medium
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
    implicitHeight: 34
    implicitWidth: 88
    radius: 8
    color: {
      if (!root.enabled) return Config.disabledBgColor;
      if (root.down) return Config.surface2Color;
      if (root.hovered) return Config.darkMode ? Qt.lighter(root.backgroundColor, 1.08) : "#FAF8F3";
      return root.backgroundColor;
    }
    border.width: 1
    border.color: !root.enabled ? "transparent"
                : (root.hovered ? Qt.darker(Config.outlineColor, Config.darkMode ? 0.85 : 1.12) : Config.outlineColor)

    Behavior on color {
      ColorAnimation { duration: 120 }
    }
  }
}
