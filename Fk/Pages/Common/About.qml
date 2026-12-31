// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  W.SceneCanvas {
    anchors.fill: parent
  }

  ListModel {
    id: aboutModel
    ListElement { dest: "freekill" }
    ListElement { dest: "qt" }
    ListElement { dest: "lua" }
    ListElement { dest: "gplv3" }
    ListElement { dest: "sqlite" }
    ListElement { dest: "ossl" }
    ListElement { dest: "git2" }
  }

  W.TopAppBar {
    id: topBar
    showBack: true
    showBrand: true
    title: Lua.tr("About")
    subtitle: "v" + Cpp.version + " · 开源组件与致谢"
    onBackClicked: {
      swipe.opacity = 0;
      App.quitPage();
    }
  }

  ColumnLayout {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: topBar.bottom
    anchors.bottom: parent.bottom
    anchors.margins: 16
    spacing: 12

    SwipeView {
      id: swipe
      Layout.fillWidth: true
      Layout.fillHeight: true
      clip: true
      currentIndex: indicator.currentIndex

      Repeater {
        model: aboutModel
        Item {
          Rectangle {
            anchors.centerIn: parent
            color: Config.surfaceColor
            border.width: 1
            border.color: Config.outlineVariantColor
            radius: 16
            width: Math.min(860, parent.width - 20)
            height: Math.min(360, parent.height - 8)

            RowLayout {
              anchors.fill: parent
              anchors.margins: 28
              spacing: 28

              Image {
                id: logo
                Layout.preferredWidth: parent.width * 0.26
                Layout.fillHeight: true
                source: Cpp.path + "/image/logo/" + dest
                fillMode: Image.PreserveAspectFit
              }

              Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: descTxt.implicitHeight
                clip: true
                ScrollBar.vertical: W.CommonScrollBar {}

                Text {
                  id: descTxt
                  width: parent.width - 8
                  color: Config.surfaceTextColor
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(14)
                  lineHeight: 1.65
                  text: Lua.tr("about_" + dest + "_description")
                  wrapMode: Text.WordWrap
                  textFormat: Text.MarkdownText
                  onLinkActivated: (link) => Qt.openUrlExternally(link)
                }
              }
            }
          }
        }
      }
    }

    RowLayout {
      Layout.alignment: Qt.AlignHCenter
      spacing: 12

      W.MIconButton {
        small: true
        iconName: "chevLeft"
        enabled: swipe.currentIndex > 0
        onClicked: swipe.currentIndex--
      }

      PageIndicator {
        id: indicator
        count: swipe.count
        currentIndex: swipe.currentIndex
        interactive: true
        delegate: Rectangle {
          implicitWidth: index === swipe.currentIndex ? 18 : 7
          implicitHeight: 7
          radius: 3.5
          color: index === swipe.currentIndex ? Config.primaryColor : Config.outlineColor
          Behavior on implicitWidth { NumberAnimation { duration: 130 } }
        }
      }

      W.MIconButton {
        small: true
        iconName: "chevRight"
        enabled: swipe.currentIndex + 1 < swipe.count
        onClicked: swipe.currentIndex++
      }
    }
  }
}
