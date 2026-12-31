// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  property int total: 7

  W.SceneCanvas {
    anchors.fill: parent
  }

  W.TopAppBar {
    id: topBar
    showBack: true
    showBrand: true
    title: qsTr("FAQ")
    subtitle: "新手引导与常见疑问 (" + (view.currentIndex + 1) + " / " + root.total + ")"
    onBackClicked: App.quitPage()

    W.MButton {
      size: "sm"
      variant: "ghost"
      text: qsTr("Skip")
      onClicked: App.quitPage()
    }
  }

  ColumnLayout {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: topBar.bottom
    anchors.bottom: parent.bottom
    anchors.margins: 20
    spacing: 16

    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.maximumWidth: 880
      Layout.alignment: Qt.AlignHCenter
      radius: 16
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor
      clip: true

      SwipeView {
        id: view
        anchors.fill: parent

        Repeater {
          model: root.total
          Item {
            Text {
              color: Config.surfaceTextColor
              text: qsTr("tutor_msg_" + (modelData + 1))
              font.family: Config.fontBody
              font.pixelSize: 20
              lineHeight: 1.6
              wrapMode: Text.WordWrap
              anchors.centerIn: parent
              width: parent.width * 0.78
              horizontalAlignment: Text.AlignHCenter
              textFormat: Text.RichText
              onLinkActivated: link => Qt.openUrlExternally(link)
            }
          }
        }
      }
    }

    RowLayout {
      Layout.alignment: Qt.AlignHCenter
      spacing: 10

      W.MButton {
        iconName: "arrowLeft"
        text: qsTr("Prev")
        enabled: view.currentIndex > 0
        onClicked: view.currentIndex--
      }

      W.MTag {
        tone: "gold"
        mono: true
        text: (view.currentIndex + 1) + " / " + root.total
      }

      W.MButton {
        variant: "gold"
        iconName: view.currentIndex + 1 === root.total ? "check" : "arrowRight"
        text: view.currentIndex + 1 === root.total ? qsTr("OK!") : qsTr("Next")
        onClicked: {
          if (view.currentIndex + 1 === root.total) {
            App.quitPage();
          } else {
            view.currentIndex++;
          }
        }
      }
    }
  }
}
