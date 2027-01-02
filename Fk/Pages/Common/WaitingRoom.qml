// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

import Fk
import Fk.Components.Common
import Fk.Components.WaitingRoom
import Fk.Widgets as W

W.PageBase {
  id: roomScene
  objectName: "WaitingRoom"

  property int playerNum: 0
  property bool isAllReady: false
  property bool canAddRobot: false
  property bool canChangeRoom: false
  property bool isOwner: false
  property int occupiedSeats: 0
  property int humanSeats: 0
  readonly property bool isFull: playerNum > 0 && occupiedSeats >= playerNum
  property bool isReady: false
  property bool canKickOwner: false
  property bool playersAltered: false
  readonly property bool isRoomObserver: Config.observing
  property bool roomIdCopied: false

  readonly property string currentRoomId: {
    if (serverRoomId) return serverRoomId;
    const rid = Lua.client?.settings?.roomId;
    if (rid !== undefined && rid !== null && String(rid) !== "") return String(rid);
    const m = String(Config.headerName || "").match(/\[(\d+)\]$/);
    return m ? m[1] : "";
  }

  property color bgColor: Config.surfaceColor
  property color borderColor: Config.outlineVariantColor

  property alias photoModel: photoModel
  property alias photos: photos
  property alias areaHandler: globalTapHandler
  property alias menuButton: menuButton
  signal menuButtonClicked()
  property alias roomInviteButton: roomInviteButton
  signal invitePlayersRequested()
  readonly property bool publicInvite: GlobalChat.available && GlobalChat.invitesSupported
                                       && !isRoomObserver && !Lua.client?.settings?.password
  function invitePlayers() {
    if (publicInvite) {
      if (!isFull) GlobalChat.sendInvite();
    } else if (RoomInvites.canInvite) {
      invitePlayersRequested();
    }
  }

  W.WallpaperVignette {
    anchors.fill: parent
  }

  onPlayersAlteredChanged: {
    if (playersAltered) {
      checkCanAddRobot();
      playersAltered = false;
    }
  }

  onIsOwnerChanged: {
    updateKickOwnerTimer(true);
    if (isOwner && !isFull && !isRoomObserver) {
      addInitComputers();
    }
  }

  onIsAllReadyChanged: {
    if (isAllReady) Backend.playSound("./audio/system/ready");
    updateKickOwnerTimer();
  }
  onIsFullChanged: updateKickOwnerTimer()
  onIsRoomObserverChanged: {
    if (isRoomObserver) { isOwner = false; isReady = false; }
    updateKickOwnerTimer(true);
  }

  function updateKickOwnerTimer(reset = false) {
    if (!kickOwnerTimer) return;
    if (reset || !isAllReady || !isFull || isOwner || isRoomObserver) {
      canKickOwner = false;
      kickOwnerTimer.stop();
    }
    if (isAllReady && isFull && !isOwner && !isRoomObserver
        && !canKickOwner && !kickOwnerTimer.running) kickOwnerTimer.start();
  }

  function copyRoomId() {
    if (currentRoomId === "") return;
    Backend.copyToClipboard(currentRoomId);
    roomIdCopied = true;
    copyResetTimer.restart();
    App.showToast("已复制房间编号 " + currentRoomId);
  }

  Timer {
    id: copyResetTimer
    interval: 1400
    onTriggered: roomScene.roomIdCopied = false
  }

  Timer {
    id: opTimer
    interval: 1000
  }

  Timer {
    id: kickOwnerTimer
    interval: 15000
    onTriggered: {
      if (roomScene.isRoomObserver || roomScene.isOwner || !roomScene.isFull || !roomScene.isAllReady) return;
      App.showToast(Lua.tr("$CanKickOwner"));
      roomScene.canKickOwner = true;
    }
  }

  ListModel { id: photoModel }
  ListModel { id: observerModel }

  // Full-canvas popup for changing room settings
  W.PopupLoader {
    id: room_drawer
    padding: 0
    closePolicy: Popup.CloseOnEscape
    width: Config.winWidth
    height: Config.winHeight
    anchors.centerIn: parent
    background: Rectangle {
      color: Config.surfaceColor
      radius: 0
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: wheel => wheel.accepted = true
      }
    }
  }

  // ==================== Three-Column Solid Layout (248 / flex / 168) ====================
  RowLayout {
    anchors.fill: parent
    anchors.margins: 16
    spacing: 14

    // 1. Left 248px Room Settings Panel
    Rectangle {
      id: roomSettings
      Layout.preferredWidth: 248
      Layout.fillHeight: true
      radius: 16
      color: roomScene.bgColor
      border.width: 1
      border.color: roomScene.borderColor
      clip: true

      ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // 46px Header + Copyable #roomId Capsule
        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: 46
          Layout.leftMargin: 16
          Layout.rightMargin: 14
          spacing: 6

          Text {
            text: Lua.tr("Room Settings")
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(15)
            font.weight: Font.Bold
          }

          Text {
            text: "由房主配置"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: 11
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Rectangle {
            id: roomIdCapsule
            objectName: "waitingRoomIdCapsule"
            visible: roomScene.currentRoomId !== ""
            Layout.preferredHeight: 24
            Layout.preferredWidth: idCapRow.implicitWidth + 15
            radius: 6
            color: roomScene.roomIdCopied ? Config.successContainerColor
                 : (idHover.hovered ? Config.primaryContainerColor : Config.surface2Color)
            border.width: 1
            border.color: roomScene.roomIdCopied ? Config.successColor
                        : (idHover.hovered ? Config.primaryColor : Config.outlineVariantColor)

            HoverHandler { id: idHover }
            W.TapHandler { onTapped: roomScene.copyRoomId() }

            RowLayout {
              id: idCapRow
              anchors.centerIn: parent
              spacing: 4

              Text {
                text: "#" + roomScene.currentRoomId
                color: roomScene.roomIdCopied ? Config.successColor
                     : (idHover.hovered ? Config.primaryColor : Config.surfaceTextColor)
                font.family: Config.fontMono
                font.pixelSize: Config.uiFontSize(12)
                font.weight: Font.DemiBold
              }

              W.UiIcon {
                name: roomScene.roomIdCopied ? "check" : "copy"
                size: 11
                strokeWidth: 2.0
                iconColor: roomScene.roomIdCopied ? Config.successColor
                         : (idHover.hovered ? Config.primaryColor : Config.surfaceFaintTextColor)
              }
            }
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        RoomInfoContainer {
          id: infoContainer
          itemHeightScale: 4 / 3
          Layout.fillWidth: true
          Layout.fillHeight: true
          showScrollBar: false
          switchBackgroundColor: Config.footerSurfaceColor

          onGeneralPoolRequested: {
            overviewLoader.overviewSource = "LunarLtk.Pages";
            overviewLoader.overviewType = "GeneralPool";
            overviewDialog.open();
          }
          onCardPoolRequested: {
            overviewLoader.overviewSource = "LunarLtk.Pages";
            overviewLoader.overviewType = "CardPool";
            overviewDialog.open();
          }
        }
      }
    }

    // 2. Center Adaptive Seat Area Panel
    Rectangle {
      id: roomArea
      Layout.fillWidth: true
      Layout.fillHeight: true
      radius: 16
      color: roomScene.bgColor
      border.width: 1
      border.color: roomScene.borderColor
      clip: true

      ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // 50px Center Header
        RowLayout {
          id: topArea
          Layout.fillWidth: true
          Layout.preferredHeight: Config.touchUi ? Config.touchHeight + 10 : 50
          Layout.leftMargin: 18
          Layout.rightMargin: 18
          spacing: 10

          Text {
            id: topAreaTitle
            text: Lua.tr(Lua.client.settings?.gameMode ?? "")
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(18)
            font.weight: Font.Bold
          }

          W.MTag {
            tone: "gold"
            mono: true
            text: roomScene.occupiedSeats + " / " + roomScene.playerNum
          }

          Text {
            text: roomScene.isFull ? "座位已满" : ((roomScene.playerNum - roomScene.occupiedSeats) + " 个空位")
            color: Config.surfaceVarTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }

          Item { Layout.fillWidth: true }

          RowLayout {
            spacing: 6

            Rectangle {
              width: 6
              height: 6
              radius: 3
              color: roomScene.isAllReady ? Config.successColor : Config.primaryColor

              Rectangle {
                anchors.centerIn: parent
                width: 12
                height: 12
                radius: 6
                color: Qt.alpha(parent.color, 0.20)
                z: -1
              }
            }

            Text {
              text: roomScene.isRoomObserver ? Lua.tr("Waiting for game to start")
                  : (roomScene.isAllReady ? "全员已准备就绪" : "等待玩家加入…")
              color: Config.surfaceFaintTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
            }
          }

          W.MButton {
            id: menuButton
            size: "sm"
            variant: "outline-gold"
            iconName: "list"
            text: Lua.tr("Menu")
            onClicked: roomScene.menuButtonClicked()
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        Flickable {
          id: playerArea
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          contentWidth: width
          contentHeight: Math.max(height, seatGrid.height + 20)
          boundsBehavior: Flickable.StopAtBounds
          flickableDirection: Flickable.VerticalFlick
          Controls.ScrollBar.vertical: W.CommonScrollBar {}

          Grid {
            id: seatGrid
            columns: 4
            x: 10
            y: 10
            width: Math.max(0, playerArea.width - 20)
            spacing: 10

            Repeater {
              id: photos
              model: photoModel

              AvatarCardItem {
                width: Math.max(0, Math.floor((seatGrid.width - (seatGrid.columns - 1) * seatGrid.spacing) / seatGrid.columns))
                visible: !model.sealed
                playerid: model.id
                avatar: model.avatar
                screenName: Config.hideScreenName
                          ? (model.screenName ? (Lua.tr("Player") + (index + 1)) : "")
                          : model.screenName
                isOwner: model.isOwner
                ready: model.ready
                winGame: model.win
                runGame: model.run
                totalGame: model.total
                gameTime: model.gameTime
                onEmptySeatClicked: {
                  if (roomScene.publicInvite || RoomInvites.canInvite) {
                    roomScene.invitePlayers();
                  } else if (roomScene.isOwner && !roomScene.isFull
                             && Config.serverFeatures.includes("AddRobot") && roomScene.canAddRobot) {
                    Cpp.notifyServer("AddRobot", "");
                  }
                }
              }
            }
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        // Bottom Action Bar (.rc-foot)
        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: Config.touchUi ? Config.touchHeight + 12 : 56
          Layout.leftMargin: 18
          Layout.rightMargin: 18
          spacing: 8

          Item { Layout.fillWidth: true }

          W.MButton {
            visible: Cpp.quickStartMode !== ""
            text: "添加旁观者"
            onClicked: roomScene.addObserver(null, [-observerModel.count - 11, "test", "huanggai"])
          }

          W.MButton {
            visible: roomScene.isRoomObserver && !roomScene.isFull
            iconName: "user"
            text: Lua.tr("Take Seat")
            enabled: !roomScene.isFull
            onClicked: Cpp.notifyServer("SwitchToPlayer", "")
          }

          W.MButton {
            iconName: "chat"
            text: Lua.tr("Chat")
            onClicked: Mediator.notify(roomScene, Command.IWantToChat)
          }

          W.MButton {
            visible: roomScene.isOwner && roomScene.canChangeRoom
            iconName: "sliders"
            text: Lua.tr("Change Room Config")
            onClicked: {
              room_drawer.sourceComponent = Qt.createComponent("../Lobby/CreateRoom.qml");
              if (room_drawer.item) room_drawer.item.isChangeRoom = true;
              room_drawer.open();
              Config.observing = false;
              Config.replaying = false;
            }
          }

          W.MButton {
            id: kickOwner
            objectName: "waitingKickOwner"
            variant: "danger"
            text: Lua.tr("Kick Owner")
            visible: roomScene.canKickOwner && roomScene.isFull && !roomScene.isOwner && !roomScene.isRoomObserver
            onClicked: {
              if (!visible || !enabled || roomScene.isRoomObserver || roomScene.isOwner || !roomScene.isAllReady) return;
              for (let i = 0; i < roomScene.playerNum; i++) {
                const item = photoModel.get(i);
                if (item.isOwner) {
                  roomScene.sendDanmu(Lua.tr("Owner %1 Kicked by %2").arg(item.screenName).arg(Self.screenName));
                  Cpp.notifyServer("KickPlayer", Math.floor(item.id));
                }
              }
            }
          }

          W.MButton {
            id: roomInviteButton
            objectName: "waitingRoomInviteButton"
            visible: roomScene.publicInvite || RoomInvites.canInvite
            enabled: !roomScene.publicInvite || (!roomScene.isFull && GlobalChat.remaining === 0)
            variant: roomScene.isOwner ? "default" : "gold"
            iconName: "users"
            text: roomScene.publicInvite
                  ? (GlobalChat.remaining > 0 ? "邀请 " + GlobalChat.remaining + "s" : "全服邀请")
                  : Lua.tr("Invite Players")
            onClicked: roomScene.invitePlayers()
          }

          W.MButton {
            visible: !roomScene.isOwner && !roomScene.isRoomObserver
            variant: roomScene.isReady ? "default" : "gold"
            iconName: roomScene.isReady ? "close" : "check"
            text: roomScene.isReady ? Lua.tr("Cancel Ready") : Lua.tr("Ready")
            enabled: !opTimer.running
            onClicked: {
              opTimer.start();
              Cpp.notifyServer("Ready", "");
            }
          }

          W.MButton {
            id: ownerAction
            objectName: roomScene.isFull ? "waitingStartGame" : "waitingAddRobot"
            visible: roomScene.isOwner && !roomScene.isRoomObserver && roomScene.playerNum > 0
            variant: "gold"
            Layout.preferredWidth: Config.touchUi ? 156 : 136
            Layout.minimumWidth: Layout.preferredWidth
            Layout.maximumWidth: Layout.preferredWidth
            iconName: roomScene.isFull ? "play" : "gamepad"
            text: Lua.tr(roomScene.isFull ? "Start Game" : "Add Robot")
            enabled: roomScene.isFull ? roomScene.isAllReady
                                      : Config.serverFeatures.includes("AddRobot") && roomScene.canAddRobot
            // 加入最后一名玩家时，手指松开不能意外开局。
            property bool fullOnPress: false
            onPressed: fullOnPress = roomScene.isFull
            onClicked: {
              if (!visible || !enabled || fullOnPress !== roomScene.isFull) return;
              Cpp.notifyServer(roomScene.isFull ? "StartGame" : "AddRobot", "");
            }
            MouseArea {
              anchors.fill: parent
              acceptedButtons: Qt.RightButton
              enabled: ownerAction.enabled && !roomScene.isFull
              onClicked: {
                const free = roomScene.playerNum - roomScene.occupiedSeats;
                for (let i = 0; i < free && roomScene.canAddRobot; i++)
                  Cpp.notifyServer("AddRobot", "");
              }
            }
          }
        }
      }
    }

    // 3. Right 168px Spectators Panel
    Rectangle {
      id: observeArea
      Layout.preferredWidth: 168
      Layout.fillHeight: true
      radius: 16
      color: roomScene.bgColor
      border.width: 1
      border.color: roomScene.borderColor
      clip: true

      ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: 46
          Layout.leftMargin: 16
          Layout.rightMargin: 14
          spacing: 8

          Text {
            text: "旁观席"
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(15)
            font.weight: Font.Bold
          }

          Item { Layout.fillWidth: true }

          W.MTag {
            tone: "gold"
            mono: true
            text: String(observerModel.count)
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        Item {
          visible: observerModel.count === 0
          Layout.fillWidth: true
          Layout.fillHeight: true

          Column {
            anchors.centerIn: parent
            width: parent.width
            spacing: 8
            Rectangle {
              anchors.horizontalCenter: parent.horizontalCenter
              width: 44
              height: 44
              radius: 22
              color: Config.surface2Color

              W.UiIcon {
                anchors.centerIn: parent
                name: "eye"
                size: 18
                iconColor: Config.surfaceFaintTextColor
              }
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: "暂无旁观玩家"
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: "旁观者不占用座位"
              color: Config.surfaceFaintTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
            }
          }
        }

        // Observer list
        ListView {
          id: observerListView
          visible: observerModel.count > 0
          Layout.fillWidth: true
          Layout.fillHeight: true
          Layout.margins: 10
          clip: true
          spacing: 8
          model: observerModel
          Controls.ScrollBar.vertical: W.CommonScrollBar {}

          delegate: Item {
            width: observerListView.width
            height: observerAvatar.height + observerName.implicitHeight + 5
            visible: model.screenName !== ""

            PlayerActions {
              id: observerActions
              observer: true
              playerid: model.id
              screenName: model.screenName
              x: -width - 6
            }
            MouseArea {
              anchors.fill: parent
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              onClicked: if (observerActions.hasPlayer) roomScene.areaHandler.show(observerActions)
            }

            Avatar {
              id: observerAvatar
              anchors.horizontalCenter: parent.horizontalCenter
              width: 54
              height: 54
              general: model.avatar
            }

            Text {
              id: observerName
              anchors.top: observerAvatar.bottom
              anchors.topMargin: 5
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              text: Config.hideScreenName ? "旁观者" : model.screenName
              textFormat: Text.PlainText
              color: Config.surfaceTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
              elide: Text.ElideRight
            }
          }
        }

        Rectangle {
          visible: !roomScene.isRoomObserver
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        Item {
          visible: !roomScene.isRoomObserver
          Layout.fillWidth: true
          Layout.minimumHeight: observeButton.implicitHeight + 12

          W.MButton {
            id: observeButton
            anchors.centerIn: parent
            size: "sm"
            iconName: "eye"
            text: "转为旁观"
            onClicked: {
              if (roomScene.isOwner && roomScene.humanSeats < 2) {
                App.showToast("需要另一名真人玩家入座接任房主，才能转为旁观");
                return;
              }
              Cpp.notifyServer("SwitchToObserver", "");
            }
          }
        }
      }
    }
  }

  // General / Card Pool Dialog
  W.PopupLoader {
    id: overviewDialog
    width: Config.winWidth * 0.88
    height: Config.winHeight * 0.90
    anchors.centerIn: parent
    Loader {
      id: overviewLoader
      property string overviewSource: "LunarLtk.Pages"
      property string overviewType: "GeneralPool"
      active: overviewDialog.visible
      anchors.centerIn: parent
      width: parent.width / Config.winScale
      height: parent.height / Config.winScale
      scale: Config.winScale
      sourceComponent: active ? Qt.createComponent(overviewSource, overviewType + "Overview") : null
    }
  }

  // Global tap catcher for closing AvatarCardItem popover
  MouseArea {
    id: globalTapHandler
    anchors.fill: parent
    visible: false
    z: 20
    property var tmpItem
    property var tmpZ
    property var tmpParent
    property var tmpX
    property var tmpY
    onClicked: closeItem()
    function show(item) {
      if (tmpItem) closeItem();
      item?.show();
      tmpItem = item;
      tmpZ = item.z;
      tmpParent = item.parent;
      tmpX = item.x;
      tmpY = item.y;
      const newPos = item.parent.mapToItem(roomScene, item.x, item.y);
      item.parent = roomScene;
      item.x = Qt.binding(() => Math.min(roomScene.width - item.width - 12, Math.max(12, newPos.x)));
      item.y = Qt.binding(() => Math.min(roomScene.height - item.height - 12, Math.max(12, newPos.y)));
      item.z = z + 1;
      visible = true;
    }
    function closeItem() {
      if (tmpItem) {
        tmpItem.parent = tmpParent;
        tmpItem.x = tmpX;
        tmpItem.y = tmpY;
        tmpItem.z = tmpZ;
        tmpItem?.close();
        tmpItem = null;
        tmpZ = null;
        tmpParent = null;
        tmpX = null;
        tmpY = null;
      }
      visible = false;
    }
  }

  Danmu {
    id: danmu
    width: parent.width
  }

  function sendDanmu(msg) {
    danmu.sendLog(msg);
    ClientInstance.notifyServer("Chat", {
      type: 2,
      msg: msg,
    });
  }

  function givePresent(tp, pid) {
    ClientInstance.notifyServer("Chat", {
      type: 2,
      msg: "$@" + tp + ":" + pid
    });
  }

  function getPhotoModel(id) {
    for (let i = 0; i < playerNum; i++) {
      const item = photoModel.get(i);
      if (item?.id === id && item.screenName) {
        return item;
      }
    }
    return undefined;
  }

  function getPhoto(id) {
    for (let i = 0; i < playerNum; i++) {
      const item = photoModel.get(i);
      if (item?.id === id && item.screenName) {
        return photos.itemAt(i);
      }
    }
    return undefined;
  }

  function getPhotoOrObserver(id) {
    const seat = getPhoto(id);
    if (seat) return seat;
    for (let i = 0; i < observerModel.count; i++) {
      if (observerModel.get(i).id === id) {
        const row = observerListView.itemAtIndex(i);
        return row && row.y + row.height > observerListView.contentY &&
            row.y < observerListView.contentY + observerListView.height ? row : observeArea;
      }
    }
    return undefined;
  }

  function checkCanAddRobot() {
    if (Config.serverFeatures.includes("AddRobot")) {
      const num = Lua.getCompNum();
      canAddRobot = num.maxComp > num.curComp;
    }
  }

  function addInitComputers() {
    const num = Lua.getCompNum();
    const min = num.minComp;
    const cur = num.curComp;
    const robotsToAdd = Math.max(0, min - cur);
    for (let i = 0; i < robotsToAdd; i++) {
      Cpp.notifyServer("AddRobot", "");
    }
  }

  function checkAllReady() {
    let occupied = 0;
    let humans = 0;
    let allReady = playerNum > 0;
    for (let i = 0; i < playerNum; i++) {
      const item = photoModel.get(i);
      if (!item.screenName) continue;
      occupied++;
      if (item.id > 0) humans++;
      if (!item.isOwner && !item.ready) allReady = false;
    }
    roomScene.occupiedSeats = occupied;
    roomScene.humanSeats = humans;
    allReady = allReady && occupied === playerNum;
    roomScene.isAllReady = allReady;

    if (allReady && roomScene.isOwner && !isRoomObserver && Cpp.quickStartMode) {
      Cpp.notifyServer("StartGame", "");
    }
  }

  function updateGameData(sender, data) {
    const id = data[0];
    const total = data[1];
    const win = data[2];
    const run = data[3];
    const photo = getPhotoModel(id);
    if (photo) {
      photo.total = total;
      photo.win = win;
      photo.run = run;
    }
  }

  property string serverRoomId: ""

  function setRoomOwner(sender, data) {
    if (Number.isSafeInteger(data[1]) && data[1] > 0) roomScene.serverRoomId = String(data[1]);
    const uid = data[0];
    roomScene.isOwner = !isRoomObserver && (Self.id === uid);
    for (let i = 0; i < photoModel.count; i++) {
      const model = photoModel.get(i);
      model.isOwner = model.id === uid;
    }
    checkAllReady();
    updateKickOwnerTimer(true);
  }

  function readyChanged(sender, data) {
    const id = data[0];
    const ready = data[1];
    if (id === Self.id) {
      roomScene.isReady = !!ready;
    }
    const model = getPhotoModel(id);
    if (typeof(model) !== "undefined") {
      model.ready = ready ? true : false;
      checkAllReady();
    }
  }

  function addPlayer(sender, data) {
    for (let i = 0; i < playerNum; i++) {
      const item = photoModel.get(i);
      if (!item.screenName) {
        const uid = data[0];
        const name = data[1];
        const avatar = data[2];
        const ready = data[3];
        const gameTime = data[4];

        item.id = uid;
        item.screenName = name;
        item.general = avatar;
        item.avatar = avatar;
        item.ready = ready;
        item.sealed = false;
        item.gameTime = gameTime ?? 0;
        item.total = item.win = item.run = 0;

        checkAllReady();
        roomScene.playersAltered = true;
        return;
      }
    }
  }

  function removePlayer(sender, data) {
    const uid = data[0];
    const model = getPhotoModel(uid);
    if (typeof(model) !== "undefined") {
      model.id = -1;
      model.screenName = "";
      model.avatar = "";
      model.general = "";
      model.isOwner = false;
      model.ready = false;
      checkAllReady();
      roomScene.playersAltered = true;
    }
  }

  function resetPhotos() {
    photoModel.clear();
    if (roomScene.isRoomObserver) {
      for (let i = 0; i < 10; i++) {
        photoModel.append({
          id: -1,
          avatar: "",
          screenName: "",
          seatNumber: i + 1,
          kingdom: "unknown",
          isOwner: false,
          ready: false,
          sealed: i > playerNum - 1,
          win: 0,
          run: 0,
          total: 0,
          gameTime: 0
        });
      }
      addObserver(null, [Self.id, Self.screenName, Self.avatar]);
    } else {
      const gt = Lua.evaluate(`Self.player:getTotalGameTime()`);
      for (let i = 0; i < 10; i++) {
        photoModel.append({
          id: i ? -1 : Self.id,
          avatar: i ? "" : Self.avatar,
          screenName: i ? "" : Self.screenName,
          seatNumber: i + 1,
          kingdom: "unknown",
          isOwner: false,
          ready: false,
          sealed: i >= playerNum,
          win: 0,
          run: 0,
          total: 0,
          gameTime: i ? 0 : gt
        });
      }
    }

    checkCanAddRobot();
    checkAllReady();
  }

  function loadPlayerData(sender) {
    roomScene.isOwner = false;
    roomScene.isReady = false;
    const datalist = Lua.evaluate(`table.map(ClientInstance.players, function(p)
    local cp = p.player
    local gameData = cp:getGameData()
    return {
      id = p.id,
      name = cp:getScreenName(),
      avatar = cp:getAvatar(),
      ready = p.ready,
      isOwner = p.owner,
      gameTime = cp:getTotalGameTime(),
      total = gameData:at(0),
      win = gameData:at(1),
      run = gameData:at(2),
    }
    end)`);

    const obdatalist = Lua.evaluate(`table.map(ClientInstance.observers, function(t)
    local cp = t[2]
    return {
      id = cp:getId(),
      name = cp:getScreenName(),
      avatar = cp:getAvatar(),
    }
    end)`);

    resetPhotos();

    for (const d of datalist) {
      if (d.id === Self.id && !isRoomObserver) {
        roomScene.isOwner = d.isOwner;
      } else {
        addPlayer(null, [d.id, d.name, d.avatar, d.ready, d.gameTime]);
      }
      const model = getPhotoModel(d.id);
      model.ready = d.ready;
      model.isOwner = d.isOwner;
      model.total = d.total;
      model.win = d.win;
      model.run = d.run;
      model.gameTime = d.gameTime;
    }

    for (const d of obdatalist) {
      addObserver(null, [d.id, d.name, d.avatar]);
    }

    checkAllReady();
  }

  function restartGame(sender) {
    loadPlayerData(sender);
    Cpp.notifyServer("StartGame", "");
  }

  function startGame() {
    canKickOwner = false;
    kickOwnerTimer.stop();
    Backend.playSound("./audio/system/gamestart");

    let data;
    const boardgame = Lua.evaluate(`Fk:getBoardGame(ClientInstance.settings.gameMode).name`);
    const ui_config = Config.enabledUIPackages[boardgame];
    const hasUIPackage = Lua.fn(`function(name)
      return Fk:getUIPackage(name) ~= nil
    end`);
    const getUIPackagePage = Lua.fn(`function(name)
      return Fk.ui_packages[name].page
    end`);
    if (ui_config !== undefined && ui_config !== "default" && hasUIPackage(ui_config)) {
      data = getUIPackagePage(ui_config);
    } else {
      data = Lua.evaluate(`Fk:getBoardGame(ClientInstance.settings.gameMode).page`);
    }
    App.changeRoomPage(data);
  }

  function resizeSeats(capacity) {
    if (capacity < playerNum) {
      let next = 0;
      for (let i = 0; i < photoModel.count; i++) {
        if (!photoModel.get(i).screenName) continue;
        if (next !== i) photoModel.move(i, next, 1);
        next++;
      }
    }
    for (let i = 0; i < photoModel.count; i++) {
      const item = photoModel.get(i);
      item.seatNumber = i + 1;
      item.sealed = i >= capacity;
      item.ready = false;
    }
    roomScene.isReady = false;
    playerNum = capacity;
  }

  function changeRoomConfig(_, data) {
    App.setBusy(false);

    Config.roomCapacity = data[0];
    Config.roomTimeout = data[1] - 1;
    const roomSettings = data[2];
    Config.heg = roomSettings.gameMode.includes('heg_mode');

    let displayName = roomSettings.roomName;
    if (roomSettings.roomId !== undefined) {
      displayName += "[{id}]".replace("{id}", roomSettings.roomId);
    }
    Config.headerName = displayName;

    resizeSeats(Config.roomCapacity);
    infoContainer.setDataList();

    checkAllReady();
    checkCanAddRobot();
    updateKickOwnerTimer(true);

    App.showToast(Lua.tr("$RoomConfigChanged"));
  }

  function autoAddRobot() {
    const robotNum = playerNum - 1;
    if (Cpp.quickStartMode !== "") {
      for (let i = 0; i < robotNum; i++) Cpp.notifyServer("AddRobot", "");
    }
  }

  function addObserver(sender, data) {
    const [id, name, avatar] = data;
    for (let i = 0; i < observerModel.count; i++) {
      if (observerModel.get(i).id === id) return;
    }
    observerModel.append({ id, screenName: name, avatar });
  }

  function removeObserver(sender, data) {
    const uid = data[0];
    if (globalTapHandler.tmpItem?.playerid === uid) globalTapHandler.closeItem();
    for (let i = 0; i < observerModel.count; i++) {
      if (observerModel.get(i).id === uid) {
        observerModel.remove(i);
        return;
      }
    }
  }

  function handleSwitchToPlayer(_, data) {
    const uid = data[0];
    const dat = { id: uid };
    if (globalTapHandler.tmpItem?.playerid === uid) globalTapHandler.closeItem();
    for (let i = 0; i < observerModel.count; i++) {
      const model = observerModel.get(i);
      if (model.id === uid) {
        dat.screenName = model.screenName;
        dat.avatar = model.avatar;
        observerModel.remove(i);
        break;
      }
    }

    addPlayer(_, [dat.id, dat.screenName, dat.avatar, false]);

    if (uid == Cpp.self.id) {
      Config.observing = false;
    }
  }

  function handleSwitchToObserver(_, data) {
    const uid = data[0];
    const model = getPhotoModel(uid);
    if (typeof(model) !== "undefined") {
      addObserver(_, [model.id, model.screenName, model.avatar]);

      model.id = -1;
      model.screenName = "";
      model.avatar = "";
      model.general = "";
      model.isOwner = false;
      model.ready = false;
      checkAllReady();
      roomScene.playersAltered = true;
    }

    if (uid == Cpp.self.id) {
      Config.observing = true;
    }
  }

  Component.onCompleted: {
    addCallback(Command.UpdateGameData, updateGameData);
    addCallback(Command.RoomOwner, setRoomOwner);
    addCallback(Command.ReadyChanged, readyChanged);
    addCallback(Command.AddPlayer, addPlayer);
    addCallback(Command.RemovePlayer, removePlayer);
    addCallback(Command.StartGame, startGame);
    addCallback(Command.BackToRoom, loadPlayerData);
    addCallback(Command.RestartGame, restartGame);
    addCallback(Command.ChangeRoom, changeRoomConfig);
    addCallback("SwitchToPlayer", handleSwitchToPlayer);
    addCallback("SwitchToObserver", handleSwitchToObserver);

    playerNum = Config.roomCapacity;
    canChangeRoom = Config.serverFeatures.includes("ChangeRoom");
    resetPhotos();
    autoAddRobot();

    if (roomScene.isRoomObserver) {
      App.showToast(Lua.tr("$EnterRoomObserve"));
      const playerList = Lua.client.settings._players;
      if (playerList) {
        for (const p of playerList) {
          addPlayer(null, [p[0], p[1], p[2], !!p[3], p[4]]);
          if (p[5]) setRoomOwner(null, [p[0]]);
        }
      }
      const observerList = Lua.client.settings._observers;
      if (observerList) {
        for (const o of observerList) {
          addObserver(null, [o[0], o[1], o[2]]);
        }
      }
    } else {
      App.showToast(Lua.tr("$EnterRoom"));
    }
  }
}
