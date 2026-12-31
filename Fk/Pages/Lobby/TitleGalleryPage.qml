// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

Rectangle {
  id: root
  anchors.fill: parent
  color: Config.surfaceColor
  radius: 0
  clip: true

  signal finish()

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    onWheel: wheel => wheel.accepted = true
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: 0

    RowLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: 48
      Layout.leftMargin: 18
      Layout.rightMargin: 12
      spacing: 8

      W.UiIcon {
        name: "crown"
        size: 17
        iconColor: Config.primaryColor
      }

      Text {
        text: "称号图鉴"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(16)
        font.weight: Font.Bold
      }

      Item { Layout.fillWidth: true }

      Item {
        Layout.preferredWidth: Math.ceil(closeBtn.implicitWidth * 4 / 3)
        Layout.preferredHeight: Math.ceil(closeBtn.implicitHeight * 4 / 3)
        W.MIconButton {
          id: closeBtn
          anchors.centerIn: parent
          scale: 4 / 3
          small: true
          iconName: "close"
          onClicked: root.finish()
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: 1
      color: Config.outlineVariantColor
    }

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true

      Loader {
        anchors.fill: parent
        anchors.margins: 12
        active: true
        onLoaded: if ("showHeading" in item) item.showHeading = false
        source: Backend.exists("packages/player_titles/qml/TitleGallery.qml")
          ? Cpp.path + "/packages/player_titles/qml/TitleGallery.qml" : ""

        Text {
          anchors.centerIn: parent
          visible: parent.active && (parent.status === Loader.Null || parent.status === Loader.Error)
          text: "请更新称号拓展包后查看称号图鉴"
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(14)
        }
      }
    }
  }
}
