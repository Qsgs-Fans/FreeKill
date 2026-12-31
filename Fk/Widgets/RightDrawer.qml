// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk

Drawer {
  id: root

  property real drawerWidth: 438
  property string title: ""
  property string subtitle: ""
  property bool hasFooter: false
  default property alias bodyData: bodyArea.data
  property alias footerData: footerRow.data

  parent: Overlay.overlay
  edge: Qt.RightEdge
  // 保留遮罩点击关闭，禁止从屏幕边缘误触打开。
  interactive: true
  dragMargin: 0
  width: parent ? parent.width * drawerWidth / 1200 : drawerWidth
  height: parent ? parent.height : 540
  modal: true
  focus: true
  topPadding: 0
  bottomPadding: 0
  leftPadding: 0
  rightPadding: 0
  closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

  Overlay.modal: Rectangle {
    color: Config.scrimColor
    Behavior on opacity { NumberAnimation { duration: 150 } }
  }

  enter: Transition {
    NumberAnimation { property: "position"; duration: 220; easing.type: Easing.OutCubic }
  }
  exit: Transition {
    NumberAnimation { property: "position"; duration: 180; easing.type: Easing.InCubic }
  }

  background: Item {
    clip: true
    Rectangle {
      x: 0
      y: 0
      width: parent.width + 16
      height: parent.height
      radius: 16
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor
    }
  }

  contentItem: Item {
    ColumnLayout {
      readonly property real unit: Config.winScale || 1
      transformOrigin: Item.TopLeft
      scale: unit
      width: parent.width / unit
      height: parent.height / unit
      spacing: 0

      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 56

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: 18
          anchors.rightMargin: 14
          spacing: 8

          Text {
            text: root.title
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(16)
            font.weight: Font.DemiBold
          }

          Text {
            visible: root.subtitle !== ""
            text: root.subtitle
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }

          Item { Layout.fillWidth: true }

          MIconButton {
            iconName: "close"
            onClicked: root.close()
          }
        }

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          height: 1
          color: Config.outlineVariantColor
        }
      }

      Item {
        id: bodyArea
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
      }

      Item {
        visible: root.hasFooter
        Layout.fillWidth: true
        Layout.preferredHeight: 60

        Rectangle {
          anchors.fill: parent
          color: Config.footerSurfaceColor
        }

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          height: 1
          color: Config.outlineVariantColor
        }

        RowLayout {
          id: footerRow
          anchors.fill: parent
          anchors.leftMargin: 18
          anchors.rightMargin: 18
          spacing: 8
        }
      }
    }
  }
}
