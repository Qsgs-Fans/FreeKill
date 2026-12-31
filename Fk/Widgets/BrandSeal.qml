// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Fk

Rectangle {
  id: root

  property int size: 34
  property string label: "殺"

  implicitWidth: size
  implicitHeight: size
  width: size
  height: size
  radius: Math.max(6, Math.round(size * 0.25))

  readonly property color baseTone: Config.themeRow[1]

  gradient: Gradient {
    GradientStop { position: 0.0; color: Qt.lighter(root.baseTone, 1.14) }
    GradientStop { position: 1.0; color: Qt.darker(root.baseTone, 1.06) }
  }

  border.width: 1
  border.color: Qt.alpha("#FFFFFF", 0.16)

  Text {
    anchors.centerIn: parent
    text: root.label
    color: "#FFFFFF"
    font.family: Config.fontBody
    font.pixelSize: Math.round(root.size * 0.52)
    font.weight: Font.Bold
  }
}
