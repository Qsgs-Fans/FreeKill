// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk
import Fk.Widgets as W

Popup {
  id: root
  objectName: "roomInvitationPrompt"
  parent: Overlay.overlay
  readonly property real uiScale: Config.winScale || 1
  anchors.centerIn: parent
  width: Math.min(Math.round(420 * uiScale), parent ? parent.width - 24 : 420)
  height: Math.min(Math.round(content.implicitHeight * uiScale) + padding * 2, Math.round(420 * uiScale), parent ? parent.height - 24 : 420)
  padding: Math.round(20 * uiScale)
  // RootPage creates this popup before ClientInstance exists. Translate again when opened.
  function tr(key) { return visible ? Lua.tr(key) : key; }
  modal: true
  closePolicy: Popup.NoAutoClose

  Overlay.modal: Rectangle {
    color: Config.scrimColor
  }

  background: Rectangle {
    radius: Math.round(16 * root.uiScale)
    color: Config.surfaceColor
    border.color: Config.outlineVariantColor
    border.width: 1
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      hoverEnabled: true
      onWheel: wheel => wheel.accepted = true
    }
  }

  Connections {
    target: RoomInvites
    function onCurrentInvitationChanged() {
      if (RoomInvites.currentInvitation) root.open(); else root.close();
    }
  }
  Component.onCompleted: { if (RoomInvites.currentInvitation) open(); }

  contentItem: Item {
    implicitWidth: Math.round(content.implicitWidth * root.uiScale)
    implicitHeight: Math.round(content.implicitHeight * root.uiScale)

    ColumnLayout {
      id: content
      anchors.centerIn: parent
      width: parent.width / root.uiScale
      height: parent.height / root.uiScale
      scale: root.uiScale
      spacing: 12

      RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
          Layout.preferredWidth: 34
          Layout.preferredHeight: 34
          radius: 10
          color: Config.primaryContainerColor
          border.width: 1
          border.color: Config.accentLineColor

          W.UiIcon {
            anchors.centerIn: parent
            name: "users"
            size: 17
            iconColor: Config.primaryColor
          }
        }

        Text {
          objectName: "roomInvitationTitle"
          Layout.fillWidth: true
          text: root.tr("Room Invitation")
          font.family: Config.fontBody
          font.pixelSize: 18
          font.weight: Font.Bold
          color: Config.surfaceTextColor
          elide: Text.ElideRight
        }
      }

      Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: Config.outlineVariantColor
      }

      Rectangle {
        Layout.fillWidth: true
        implicitHeight: infoCol.implicitHeight + 20
        radius: 12
        color: Config.surface2Color
        border.width: 1
        border.color: Config.outlineVariantColor

        ColumnLayout {
          id: infoCol
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.leftMargin: 14
          anchors.rightMargin: 14
          spacing: 8

          Text {
            Layout.fillWidth: true
            text: root.tr("%1 invites you to a room").arg(RoomInvites.currentInvitation?.inviterName || "")
            textFormat: Text.PlainText
            font.family: Config.fontBody
            font.pixelSize: 15
            font.weight: Font.DemiBold
            color: Config.surfaceTextColor
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
          }

          Text {
            Layout.fillWidth: true
            text: root.tr("Room: %1").arg(RoomInvites.currentInvitation?.roomName || "")
            textFormat: Text.PlainText
            font.family: Config.fontBody
            font.pixelSize: 13
            color: Config.surfaceVarTextColor
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
          }

          Text {
            Layout.fillWidth: true
            text: root.tr("Mode: %1").arg(root.tr(RoomInvites.currentInvitation?.mode || ""))
            textFormat: Text.PlainText
            font.family: Config.fontBody
            font.pixelSize: 13
            color: Config.surfaceVarTextColor
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
          }
        }
      }

      Text {
        objectName: "roomInvitationHint"
        Layout.fillWidth: true
        text: root.tr("Accept to join; no password needed. Spectate if full or started.")
        font.family: Config.fontBody
        font.pixelSize: 12
        color: Config.surfaceFaintTextColor
        wrapMode: Text.Wrap
        lineHeight: 1.35
      }

      Item {
        objectName: "roomInvitationButtonGap"
        Layout.preferredHeight: 14
        Layout.minimumHeight: 0
        Layout.fillHeight: true
        Layout.maximumHeight: Layout.preferredHeight
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Item { Layout.fillWidth: true }

        W.MButton {
          objectName: "declineRoomInvitation"
          variant: "ghost"
          Layout.minimumWidth: 92
          text: root.tr("Decline")
          property string invitationToken: ""
          onPressedChanged: { if (pressed) invitationToken = RoomInvites.currentInvitation?.token || ""; }
          onClicked: RoomInvites.respond(false, invitationToken)
        }

        W.MButton {
          objectName: "acceptRoomInvitation"
          variant: "gold"
          Layout.minimumWidth: 96
          text: root.tr("OK")
          property string invitationToken: ""
          onPressedChanged: { if (pressed) invitationToken = RoomInvites.currentInvitation?.token || ""; }
          onClicked: RoomInvites.respond(true, invitationToken)
        }
      }
    }
  }
}
