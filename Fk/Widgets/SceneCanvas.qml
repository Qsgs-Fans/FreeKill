// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import Fk

Rectangle {
  id: root
  anchors.fill: parent

  gradient: Gradient {
    GradientStop {
      position: 0.0
      color: Config.darkMode ? Qt.lighter(Config.bgColor, 1.06) : Qt.lighter(Config.bgColor, 1.012)
    }
    GradientStop {
      position: 1.0
      color: Config.bgColor
    }
  }

  Shape {
    anchors.fill: parent
    opacity: Config.darkMode ? 0.9 : 1.0

    ShapePath {
      strokeWidth: 0
      strokeColor: "transparent"
      fillGradient: RadialGradient {
        centerX: root.width
        centerY: 0
        centerRadius: Math.max(root.width, root.height) * 0.55
        focalX: centerX
        focalY: centerY
        GradientStop { position: 0.0; color: Qt.alpha(Config.primaryColor, Config.darkMode ? 0.11 : 0.07) }
        GradientStop { position: 1.0; color: "transparent" }
      }
      startX: 0; startY: 0
      PathLine { x: root.width; y: 0 }
      PathLine { x: root.width; y: root.height }
      PathLine { x: 0; y: root.height }
      PathLine { x: 0; y: 0 }
    }

    ShapePath {
      strokeWidth: 0
      strokeColor: "transparent"
      fillGradient: RadialGradient {
        centerX: 0
        centerY: root.height
        centerRadius: Math.max(root.width, root.height) * 0.48
        focalX: centerX
        focalY: centerY
        GradientStop { position: 0.0; color: Qt.alpha(Config.infoColor, Config.darkMode ? 0.09 : 0.055) }
        GradientStop { position: 1.0; color: "transparent" }
      }
      startX: 0; startY: 0
      PathLine { x: root.width; y: 0 }
      PathLine { x: root.width; y: root.height }
      PathLine { x: 0; y: root.height }
      PathLine { x: 0; y: 0 }
    }
  }
}
