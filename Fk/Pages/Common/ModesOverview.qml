// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  W.SceneCanvas {
    anchors.fill: parent
  }

  RowLayout {
    anchors.fill: parent
    spacing: 0

    // Left 172px Mode Rail
    Rectangle {
      Layout.preferredWidth: 172
      Layout.fillHeight: true
      color: Config.surface2Color

      Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Config.outlineVariantColor
      }

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 6

        Text {
          Layout.leftMargin: 8
          Layout.topMargin: 4
          text: Lua.tr("Modes Overview")
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.DemiBold
        }

        ListView {
          id: listView
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          spacing: 2
          model: ListModel { id: modeList }

          delegate: Rectangle {
            id: modeDel
            required property string name
            required property string orig_name
            required property int index
            width: listView.width
            height: 48
            radius: 8
            readonly property bool active: listView.currentIndex === index
            color: modeHover.hovered && !active ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent"

            Rectangle {
              visible: modeDel.active
              x: 0
              anchors.verticalCenter: parent.verticalCenter
              width: 3
              height: 24
              radius: 1.5
              color: Config.primaryColor
            }

            HoverHandler { id: modeHover }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.leftMargin: 7
              anchors.rightMargin: 5
              text: modeDel.name
              color: modeDel.active ? Config.primaryColor : Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(15)
              font.weight: modeDel.active ? Font.DemiBold : Font.Normal
              elide: Text.ElideRight
            }

            W.TapHandler {
              onTapped: {
                listView.currentIndex = modeDel.index;
                detailFlickable.contentY = 0;
              }
            }
          }
        }
      }
    }

    // Right Reading Paper Pane
    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true

      Rectangle {
        id: paperCard
        anchors.fill: parent
        anchors.margins: 16
        radius: 14
        color: Config.surfaceColor
        border.width: 1
        border.color: Config.outlineVariantColor

        RowLayout {
          id: modeHeader
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.leftMargin: 28
          anchors.rightMargin: 16
          anchors.topMargin: 12
          spacing: 10

          Rectangle {
            width: 4
            height: 22
            radius: 2
            color: Config.primaryColor
          }

          Text {
            Layout.fillWidth: true
            text: (listView.currentIndex >= 0 && listView.currentIndex < modeList.count)
                ? (modeList.get(listView.currentIndex).name + "简介") : ""
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: 20
            font.weight: Font.Bold
            elide: Text.ElideRight
          }
          Item {
            visible: root.parent instanceof StackView
            Layout.preferredWidth: exitMode.implicitWidth * 1.5
            Layout.preferredHeight: exitMode.implicitHeight * 1.5
            W.MButton {
              id: exitMode
              transformOrigin: Item.TopLeft
              scale: 1.5
              size: "sm"
              variant: "gold"
              iconName: "exit"
              text: Lua.tr("Quit")
              onClicked: App.quitPage()
            }
          }
        }

        Rectangle {
          id: modeDivider
          anchors.left: modeHeader.left
          anchors.right: modeHeader.right
          anchors.top: modeHeader.bottom
          anchors.topMargin: 12
          height: 1
          color: Config.outlineVariantColor
        }

        Flickable {
          id: detailFlickable
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: modeDivider.bottom
          anchors.bottom: parent.bottom
          anchors.leftMargin: 28
          anchors.rightMargin: 20
          anchors.topMargin: 14
          anchors.bottomMargin: 20
          contentWidth: width
          contentHeight: docCol.implicitHeight + 12
          clip: true
          ScrollBar.vertical: W.CommonScrollBar {}

          ColumnLayout {
            id: docCol
            width: detailFlickable.width - 14
            spacing: 14

            Text {
              id: modeDesc
              Layout.fillWidth: true
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(14)
              lineHeight: 1.65
              wrapMode: Text.WordWrap
              textFormat: Text.MarkdownText
              text: (listView.currentIndex >= 0 && listView.currentIndex < modeList.count)
                  ? Lua.tr(":" + modeList.get(listView.currentIndex).orig_name) : ""
              onLinkActivated: link => Qt.openUrlExternally(link)
            }
          }
        }
      }
    }
  }

  Component.onCompleted: {
    const mode_data = Lua.getGameModes();
    for (const d of mode_data) {
      modeList.append(d);
    }
    if (modeList.count > 0) listView.currentIndex = 0;
  }
}
