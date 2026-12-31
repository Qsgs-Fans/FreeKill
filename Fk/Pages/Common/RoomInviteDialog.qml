// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk
import Fk.Widgets as W

Popup {
  id: root
  objectName: "roomInviteDialog"
  parent: Overlay.overlay
  readonly property real uiScale: Config.winScale
  width: Math.min(Math.round(420 * uiScale), parent ? parent.width - 24 : 420)
  height: Math.min(Math.round(470 * uiScale), parent ? parent.height - 24 : 470)
  x: parent ? Math.max(0, Math.round((parent.width - width) / 2)) : 0
  y: parent ? Math.max(0, Math.round((parent.height - height) / 2)) : 0
  padding: Math.round(18 * uiScale)

  function tr(key) { return visible ? Lua.tr(key) : key; }

  function centerInOverlay() {
    if (!parent) return;
    x = Math.max(0, Math.round((parent.width - width) / 2));
    y = Math.max(0, Math.round((parent.height - height) / 2));
  }

  modal: false
  closePolicy: Popup.CloseOnEscape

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

  onOpened: {
    centerInOverlay();
    RoomInvites.subscribe(true);
    list.syncPlayers();
  }
  onClosed: {
    RoomInvites.subscribe(false);
    playerModel.clear();
  }

  Connections {
    target: RoomInvites
    function onCanInviteChanged() { if (!RoomInvites.canInvite) root.close(); }
    function onPlayersChanged() { list.syncPlayers(); }
  }

  contentItem: ColumnLayout {
    spacing: Math.round(10 * root.uiScale)

    Item {
      Layout.fillWidth: true
      Layout.preferredHeight: Math.round(36 * root.uiScale)

      MouseArea {
        objectName: "roomInviteDragArea"
        anchors.fill: parent
        anchors.rightMargin: Math.round(42 * root.uiScale)
        cursorShape: Qt.SizeAllCursor
        property point origin
        onPressed: mouse => { origin = mapToItem(root.parent, mouse.x, mouse.y); }
        onPositionChanged: mouse => {
          if (!pressed || !root.parent) return;
          const point = mapToItem(root.parent, mouse.x, mouse.y);
          root.x = Math.max(0, Math.min(root.parent.width - root.width, root.x + point.x - origin.x));
          root.y = Math.max(0, Math.min(root.parent.height - root.height, root.y + point.y - origin.y));
          origin = point;
        }
      }

      RowLayout {
        anchors.left: parent.left
        anchors.right: closeBtn.left
        anchors.rightMargin: Math.round(8 * root.uiScale)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(8 * root.uiScale)

        Rectangle {
          Layout.preferredWidth: Math.round(28 * root.uiScale)
          Layout.preferredHeight: Math.round(28 * root.uiScale)
          radius: Math.round(8 * root.uiScale)
          color: Config.primaryContainerColor
          border.width: 1
          border.color: Config.accentLineColor

          W.UiIcon {
            anchors.centerIn: parent
            name: "users"
            size: Math.round(15 * root.uiScale)
            iconColor: Config.primaryColor
          }
        }

        Text {
          objectName: "roomInviteDialogTitle"
          Layout.fillWidth: true
          text: root.tr("Invite Players")
          font.family: Config.fontBody
          font.pixelSize: Math.round(17 * root.uiScale)
          font.weight: Font.Bold
          color: Config.surfaceTextColor
          elide: Text.ElideRight
        }
      }

      W.MIconButton {
        id: closeBtn
        objectName: "roomInviteCloseButton"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        small: true
        iconName: "close"
        onClicked: root.close()
      }
    }

    Text {
      Layout.fillWidth: true
      text: root.tr("Online players in the lobby · updates automatically")
      font.family: Config.fontBody
      font.pixelSize: Math.round(12 * root.uiScale)
      color: Config.surfaceFaintTextColor
      wrapMode: Text.Wrap
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 1
      color: Config.outlineVariantColor
    }

    ListView {
      id: list
      objectName: "roomInvitePlayerList"
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: 0
      model: ListModel { id: playerModel }
      currentIndex: -1
      clip: true
      spacing: Math.round(8 * root.uiScale)
      footer: Item { height: Math.round(8 * root.uiScale) }
      ScrollBar.vertical: W.CommonScrollBar { id: scrollBar }

      // Apply only the latest snapshot after a drag, flick or rebound.
      readonly property bool scrolling: moving || scrollBar.pressed
      property bool refreshPending: false
      onScrollingChanged: if (!scrolling && refreshPending) syncPlayers()

      function syncPlayers() {
        refreshPending = root.visible && scrolling;
        if (!root.visible || refreshPending) return;

        const next = RoomInvites.players;
        const atTop = atYBeginning;
        const atBottom = atYEnd && !atTop;
        // The server sorts by player ID. Keep unchanged delegates and their button state.
        for (let i = 0; i < next.length; ++i) {
          const p = next[i];
          while (i < playerModel.count && playerModel.get(i).playerId < p.id)
            playerModel.remove(i);
          if (i === playerModel.count || playerModel.get(i).playerId !== p.id)
            playerModel.insert(i, { playerId: p.id, playerName: p.name });
          else if (playerModel.get(i).playerName !== p.name)
            playerModel.setProperty(i, "playerName", p.name);
        }
        if (playerModel.count > next.length)
          playerModel.remove(next.length, playerModel.count - next.length);
        forceLayout();
        if (atBottom) positionViewAtEnd();
        else if (atTop) positionViewAtBeginning();
      }

      delegate: Rectangle {
        id: row
        required property int playerId
        required property string playerName
        width: list.width - (scrollBar.visible ? Math.round(10 * root.uiScale) : 0)
        height: Math.round(48 * root.uiScale)
        radius: Math.round(10 * root.uiScale)
        color: Config.surface2Color
        border.width: 1
        border.color: Config.outlineVariantColor

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: Math.round(12 * root.uiScale)
          anchors.rightMargin: Math.round(8 * root.uiScale)
          spacing: Math.round(8 * root.uiScale)

          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: row.playerName
            textFormat: Text.PlainText
            font.family: Config.fontBody
            font.pixelSize: Math.round(14 * root.uiScale)
            font.weight: Font.Medium
            color: Config.surfaceTextColor
            elide: Text.ElideRight
          }

          W.MButton {
            id: inviteButton
            objectName: "invitePlayer_" + row.playerId
            size: "sm"
            variant: "gold"
            Layout.minimumWidth: Math.round(92 * root.uiScale)
            property int remaining: RoomInvites.remaining(row.playerId)
            property bool pending: !!RoomInvites.pendingPlayers[String(row.playerId)]
            enabled: !pending && remaining === 0
            text: pending ? root.tr("Inviting...") : remaining ? root.tr("Invited (%1s)").arg(remaining) : root.tr("Invite")
            onClicked: RoomInvites.invite(row.playerId)
          }
        }
      }

      Text {
        anchors.centerIn: parent
        width: parent.width - Math.round(24 * root.uiScale)
        visible: list.count === 0
        text: RoomInvites.listError || root.tr("No players available to invite")
        textFormat: Text.PlainText
        font.family: Config.fontBody
        font.pixelSize: Math.round(13 * root.uiScale)
        color: Config.surfaceFaintTextColor
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
      }
    }

    Text {
      Layout.fillWidth: true
      text: root.tr("Drag the header to move · invite again after 5 seconds")
      font.family: Config.fontBody
      font.pixelSize: Math.round(11 * root.uiScale)
      color: Config.surfaceFaintTextColor
      wrapMode: Text.Wrap
    }
  }
}
