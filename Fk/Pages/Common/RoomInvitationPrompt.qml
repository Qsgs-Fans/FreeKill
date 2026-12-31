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
  readonly property real uiScale: Config.winScale
  anchors.centerIn: parent
  width: Math.min(Math.round(420 * uiScale), parent ? parent.width - 24 : 420)
  height: Math.min(content.implicitHeight + padding * 2, Math.round(380 * uiScale), parent ? parent.height - 24 : 380)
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

  contentItem: ColumnLayout {
    id: content
    spacing: Math.round(12 * root.uiScale)

    RowLayout {
      Layout.fillWidth: true
      spacing: Math.round(10 * root.uiScale)

      Rectangle {
        Layout.preferredWidth: Math.round(34 * root.uiScale)
        Layout.preferredHeight: Math.round(34 * root.uiScale)
        radius: Math.round(10 * root.uiScale)
        color: Config.primaryContainerColor
        border.width: 1
        border.color: Config.accentLineColor

        W.UiIcon {
          anchors.centerIn: parent
          name: "users"
          size: Math.round(17 * root.uiScale)
          iconColor: Config.primaryColor
        }
      }

      Text {
        objectName: "roomInvitationTitle"
        Layout.fillWidth: true
        text: root.tr("Room Invitation")
        font.family: Config.fontBody
        font.pixelSize: Math.round(18 * root.uiScale)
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
      implicitHeight: infoCol.implicitHeight + Math.round(20 * root.uiScale)
      radius: Math.round(12 * root.uiScale)
      color: Config.surface2Color
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        id: infoCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Math.round(14 * root.uiScale)
        anchors.rightMargin: Math.round(14 * root.uiScale)
        spacing: Math.round(8 * root.uiScale)

        Text {
          Layout.fillWidth: true
          text: root.tr("%1 invites you to a room").arg(RoomInvites.currentInvitation?.inviterName || "")
          textFormat: Text.PlainText
          font.family: Config.fontBody
          font.pixelSize: Math.round(15 * root.uiScale)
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
          font.pixelSize: Math.round(13 * root.uiScale)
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
          font.pixelSize: Math.round(13 * root.uiScale)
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
      font.pixelSize: Math.round(12 * root.uiScale)
      color: Config.surfaceFaintTextColor
      wrapMode: Text.Wrap
      lineHeight: 1.35
    }

    Item {
      objectName: "roomInvitationButtonGap"
      Layout.preferredHeight: Math.round(6 * root.uiScale)
      Layout.minimumHeight: 0
      Layout.fillHeight: true
      Layout.maximumHeight: Layout.preferredHeight
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: Math.round(10 * root.uiScale)

      Item { Layout.fillWidth: true }

      W.MButton {
        objectName: "declineRoomInvitation"
        variant: "ghost"
        Layout.minimumWidth: Math.round(92 * root.uiScale)
        text: root.tr("Decline")
        property string invitationToken: ""
        onPressedChanged: { if (pressed) invitationToken = RoomInvites.currentInvitation?.token || ""; }
        onClicked: RoomInvites.respond(false, invitationToken)
      }

      W.MButton {
        objectName: "acceptRoomInvitation"
        variant: "gold"
        Layout.minimumWidth: Math.round(96 * root.uiScale)
        text: root.tr("OK")
        property string invitationToken: ""
        onPressedChanged: { if (pressed) invitationToken = RoomInvites.currentInvitation?.token || ""; }
        onClicked: RoomInvites.respond(true, invitationToken)
      }
    }
  }
}
