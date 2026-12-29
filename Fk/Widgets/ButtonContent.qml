import QtQuick
import Fk
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

AbstractButton {
  id: root
  implicitWidth: 120
  implicitHeight: 40
  property color backgroundColor: Config.surfaceColor
  property bool plainButton: true

  contentItem: RowLayout {
    anchors.fill: parent
    spacing: 8
    Item { Layout.fillWidth: true }
    Image {
      source: root.icon.source
      visible: source.toString() !== ""
      Layout.preferredWidth: 24
      Layout.preferredHeight: 24
      fillMode: Image.PreserveAspectFit
      sourceSize: Qt.size(240, 240)
      layer.enabled: !root.enabled || Config.darkMode
      layer.effect: ColorOverlay {
        color: root.enabled ? Config.inkColor : Config.mutedColor
      }
    }
    Text {
      text: root.text
      color: root.enabled ? Config.inkColor : Config.mutedColor
      font {
        family: root.font.family
        pixelSize: 16 // root.font.pixelSize ?? 16
        bold: root.font.bold ?? true
      }
      Layout.preferredHeight: 18
      opacity: enabled ? 1.0 : 0.3
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      elide: Text.ElideRight
    }
    Item { Layout.fillWidth: true }
  }

  background: Rectangle {
    implicitHeight: 40
    implicitWidth: 120
    radius: 8
    color: {
      if (!root.enabled) return Config.panelColor;
      if (root.down) return Config.lineColor;
      if (root.hovered) return Config.selectedColor;
      return root.backgroundColor;
    }
    Behavior on color {
      ColorAnimation {
        duration: 200
        easing.type: Easing.OutQuad
      }
    }

    layer.enabled: !root.plainButton
    layer.effect: DropShadow {
      opacity: 0.8
    }
  }
}

