// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Fk

Item {
  id: root

  property bool showBack: false
  property bool showBrand: false
  property string title: ""
  property string subtitle: ""
  property bool frosted: false
  property Item blurSource: null
  default property alias actions: actionsRow.data

  signal backClicked()

  height: 54
  anchors.left: parent ? parent.left : undefined
  anchors.right: parent ? parent.right : undefined

  Item {
    anchors.fill: parent
    clip: true
    visible: root.frosted && root.blurSource !== null

    ShaderEffectSource {
      id: effectSrc
      width: root.blurSource ? root.blurSource.width : root.width
      height: root.blurSource ? root.blurSource.height : root.height
      x: -root.x
      y: -root.y
      sourceItem: root.frosted ? root.blurSource : null
      live: true
    }

    MultiEffect {
      anchors.fill: effectSrc
      source: effectSrc
      blurEnabled: true
      blur: 1.0
      blurMax: 36
      saturation: 0.35
    }
  }

  Rectangle {
    anchors.fill: parent
    color: root.frosted ? Config.glassBarColor : Config.topBarBgColor
  }

  Rectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 1
    color: root.frosted ? Config.glassBarEdgeColor : Config.outlineVariantColor
  }

  Rectangle {
    visible: root.frosted
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 1
    height: 1
    color: Config.glassBarLineColor
  }

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    spacing: 10

    MIconButton {
      visible: root.showBack
      iconName: "arrowLeft"
      onClicked: root.backClicked()
    }

    RowLayout {
      visible: root.showBrand
      spacing: 8
      BrandSeal { size: 28 }
      Text {
        text: "新月杀"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(17)
        font.weight: Font.Bold
      }
    }

    Text {
      visible: root.title !== ""
      text: root.title
      color: Config.surfaceTextColor
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(17)
      font.weight: Font.DemiBold
      elide: Text.ElideRight
    }

    Text {
      visible: root.subtitle !== ""
      text: root.subtitle
      color: Config.surfaceFaintTextColor
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(12)
      elide: Text.ElideRight
      Layout.alignment: Qt.AlignVCenter
    }

    Item { Layout.fillWidth: true }

    RowLayout {
      id: actionsRow
      spacing: 8
      Layout.alignment: Qt.AlignVCenter
    }
  }
}
