// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material
import Qt5Compat.GraphicalEffects
import QtQuick.Dialogs

import Fk
import Fk.Components.Common
import Fk.Components.GameCommon
import Fk.Widgets as W
import Fk.Pages.Lobby as L

import LunarLtk

Item {
  id: root

  readonly property alias gameContent: gameLoader.item
  property alias gameComponent: gameLoader.sourceComponent
  property bool replaySession: false
  property bool leavingReplay: false
  property real replayerSpeed: 1
  property int replayerElapsed
  property int replayerDuration
  property string surrenderNegotiationId: ""
  property bool surrenderNegotiationVisible: false
  property bool waitingForBP: false

  function refreshSurrenderNegotiationVisibility() {
    const self = Lua.selfPlayer;
    waitingForBP = !!(Lua.client.gameStarted && !Config.replaying && !replaySession &&
                      Lua.call("IsWaitingForBPSurrenderClock"));
    surrenderNegotiationVisible = !!(!Config.observing && !Config.replaying && !replaySession &&
      Lua.client.gameStarted && self && (!self.dead || self.rest > 0) && !self.surrendered);
  }

  function onNegotiationPlayerStateChanged(_, data) {
    const [playerId, propertyName] = data;
    if (playerId === Cpp.self.id && ["dead", "rest", "surrendered"].includes(propertyName)) {
      refreshSurrenderNegotiationVisibility();
    }
  }

  Rectangle {
    id: menuBackdrop
    anchors.fill: parent
    color: Config.panelColor
    visible: overlay.menuProgress > 0
  }

  Row {
    id: roomHeader
    visible: overlay.overlayOpened
    x: overlay.sceneLeft + 4
    y: Math.round((overlay.sceneTop - height) / 2)
    z: 3
    spacing: 12
    readonly property string number: root.gameContent?.objectName === "WaitingRoom" && root.gameContent.isOwner
                                     ? root.gameContent.currentRoomId : ""

    W.UiIcon {
      anchors.verticalCenter: parent.verticalCenter
      name: "home"
      size: 21
      iconColor: Config.primaryColor
    }

    Text {
      height: 32
      width: Math.min(implicitWidth, overlay.sceneWidth - 41 - (numberBadge.visible ? numberBadge.width + 12 : 0))
      text: Config.headerName ? Config.headerName.replace(/\[\d+\]$/, "") : Lua.tr("Room Info")
      textFormat: Text.PlainText
      verticalAlignment: Text.AlignVCenter
      color: Config.surfaceTextColor
      font.family: Config.fontBody
      font.pixelSize: 18
      font.weight: Font.DemiBold
      elide: Text.ElideRight
    }

    AbstractButton {
      id: numberBadge
      visible: roomHeader.number !== ""
      anchors.verticalCenter: parent.verticalCenter
      height: 32
      width: badgeLabel.implicitWidth + 10
      hoverEnabled: true
      text: "#" + roomHeader.number
      onClicked: root.gameContent?.copyRoomId()
      background: Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: 26
        radius: 8
        color: numberBadge.down || numberBadge.hovered ? Config.accentLineColor : Config.primaryContainerColor
      }
      contentItem: Row {
        id: badgeLabel
        leftPadding: 10
        spacing: 7
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: numberBadge.text
          font.family: Config.fontMono
          font.pixelSize: 14
          font.bold: true
          color: Config.primaryContainerTextColor
        }
        W.UiIcon {
          anchors.verticalCenter: parent.verticalCenter
          name: "copy"
          size: 14
          iconColor: Config.primaryColor
        }
      }
    }
  }

  component RoomMenuButton: AbstractButton {
    id: rmBtn
    property string iconName
    property bool danger: false
    property bool shortcut: false
    readonly property bool centered: danger || shortcut
    readonly property color tint: !enabled ? Config.surfaceFaintTextColor
                                : danger ? Config.errorColor : Config.primaryColor
    hoverEnabled: true
    padding: 0
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredHeight: 44
    Layout.preferredWidth: 1

    contentItem: RowLayout {
      spacing: 9
      Item {
        Layout.fillWidth: rmBtn.centered
        Layout.preferredWidth: rmBtn.centered ? 0 : 1
      }
      W.UiIcon {
        name: rmBtn.iconName
        size: 18
        iconColor: rmBtn.tint
      }
      Text {
        Layout.fillWidth: !rmBtn.centered
        Layout.minimumWidth: 0
        text: rmBtn.text
        color: !rmBtn.enabled || rmBtn.danger || rmBtn.hovered
               ? rmBtn.tint : Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(Config.touchUi ? 16 : 14)
        font.weight: rmBtn.danger ? Font.DemiBold : Font.Medium
        elide: Text.ElideRight
      }
      W.UiIcon {
        visible: !rmBtn.centered && rmBtn.enabled
        name: "chevRight"
        size: 14
        iconColor: Config.surfaceFaintTextColor
      }
      Item {
        Layout.fillWidth: rmBtn.centered
        Layout.preferredWidth: 0
      }
    }
    background: Rectangle {
      radius: 9
      color: rmBtn.danger ? Qt.alpha(Config.errorColor, rmBtn.down ? 0.2 : rmBtn.hovered ? 0.13 : 0.075)
           : rmBtn.down ? Config.primaryContainerColor
           : rmBtn.hovered && rmBtn.enabled ? Config.accentSoftColor : "transparent"
      Behavior on color { ColorAnimation { duration: 130 } }
    }
  }

  component MenuDivider: Rectangle {
    Layout.fillWidth: true
    Layout.preferredHeight: 1
    Layout.leftMargin: 8
    Layout.rightMargin: 8
    Layout.topMargin: 5
    Layout.bottomMargin: 5
    color: Config.outlineVariantColor
  }

  Rectangle {
    id: menuRail
    visible: overlay.overlayOpened
    anchors.right: parent.right
    anchors.rightMargin: overlay.inset
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.topMargin: 10
    anchors.bottomMargin: 10
    width: overlay.railWidth
    radius: 14
    color: Config.surfaceColor
    border.color: Config.outlineVariantColor
    z: 3

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: 12
      spacing: 4

      RoomMenuButton {
        id: quitButton
        iconName: "exit"
        danger: true
        text: root.replaySession ? Lua.tr("Quit") : Lua.tr("Leave Room")
        onClicked: root.tryQuitRoom()
      }

      MenuDivider {}

      RoomMenuButton {
        id: infoButton
        iconName: "info"
        text: Lua.tr("Room Info")
        onClicked: roomInfoDialog.open()
      }

      RoomMenuButton {
        id: volumeButton
        iconName: "settings"
        text: Lua.tr("Settings")
        onClicked: settingsDialog.open()
      }

      RoomMenuButton {
        id: surrenderButton
        iconName: "flag"
        enabled: overlay.overlayOpened && !root.replaySession && !Config.observing && !Config.replaying
                 && !root.waitingForBP && root.gameContent?.objectName !== "WaitingRoom" && Lua.client.gameStarted
        text: Lua.tr("Surrender")
        onClicked: {
          if (!Lua.client.gameStarted) return;
          const self = Lua.selfPlayer;
          if (self.dead && self.rest <= 0) return;
          const surrenderCheck = Lua.checkSurrenderAvailable();
          if (!surrenderCheck.length) {
            surrenderDialog.informativeText = Lua.tr('Surrender is disabled in this mode');
          } else {
            surrenderDialog.informativeText = surrenderCheck
              .map(str => `${Lua.tr(str.text)}（${str.passed ? '✓' : '✗'}）`)
              .join('<br>');
          }
          surrenderDialog.open();
        }
      }

      RoomMenuButton {
        id: surrenderNegotiationButton
        visible: root.surrenderNegotiationVisible
        iconName: "flag"
        enabled: !root.waitingForBP && !Config.observing && !Config.replaying
        text: Lua.tr("Surrender Negotiation")
        onClicked: {
          if (!Lua.client.gameStarted) return;
          const self = Lua.selfPlayer;
          if (self.dead && self.rest <= 0) return;
          const surrenderCheck = Lua.checkSurrenderNegotiationAvailable();
          if (!surrenderCheck.length) {
            surrenderNegotiationDialog.informativeText =
              Lua.tr('Surrender Negotiation is disabled in this mode');
          } else {
            surrenderNegotiationDialog.informativeText = surrenderCheck
              .map(str => `${Lua.tr(str.text)}（${str.passed ? '✓' : '✗'}）`)
              .join('<br>');
          }
          surrenderNegotiationDialog.open();
        }
      }

      MenuDivider {}

      RoomMenuButton {
        id: generalButton
        iconName: "users"
        text: Lua.tr("Generals Overview")
        onClicked: {
          overviewLoader.overviewSource = "LunarLtk.Pages";
          overviewLoader.overviewType = "Generals";
          overviewDialog.open();
        }
      }

      RoomMenuButton {
        id: cardslButton
        iconName: "cards"
        text: Lua.tr("Cards Overview")
        onClicked: {
          overviewLoader.overviewSource = "LunarLtk.Pages";
          overviewLoader.overviewType = "Cards";
          overviewDialog.open();
        }
      }

      RoomMenuButton {
        id: modesButton
        iconName: "book"
        text: Lua.tr("Modes Overview")
        onClicked: {
          overviewLoader.overviewSource = "Fk.Pages.Common";
          overviewLoader.overviewType = "Modes";
          overviewDialog.open();
        }
      }
    }
  }

  Rectangle {
    id: bottomRail
    visible: overlay.overlayOpened && !root.replaySession
    x: overlay.sceneLeft
    width: overlay.sceneWidth
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 10
    height: Math.min(54, overlay.sceneTop - 18)
    radius: 14
    color: Config.surfaceColor
    border.color: Config.outlineVariantColor
    z: 3

    RowLayout {
      anchors.fill: parent
      anchors.margins: 4
      spacing: 4

      RoomMenuButton {
        id: skinShortcut
        shortcut: true
        iconName: "image"
        text: Lua.tr("Skin Gallery")
        onClicked: {
          galleryDialog.fullScreen = true;
          galleryDialog.galleryComponent = Qt.createComponent("LunarLtk.Pages", "SkinGallery");
          galleryDialog.open();
        }
      }

      Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 18; color: Config.outlineVariantColor }

      RoomMenuButton {
        id: titleShortcut
        shortcut: true
        iconName: "crown"
        text: Lua.tr("称号图鉴")
        onClicked: {
          galleryDialog.fullScreen = true;
          galleryDialog.galleryComponent = Qt.createComponent("Fk.Pages.Lobby", "TitleGalleryPage");
          galleryDialog.open();
        }
      }

      Rectangle { visible: achievementShortcut.visible; Layout.preferredWidth: 1; Layout.preferredHeight: 18; color: Config.outlineVariantColor }

      RoomMenuButton {
        id: achievementShortcut
        shortcut: true
        visible: Backend.exists(Cpp.path + "/packages/player_achievements/qml/AchievementView.qml")
                 && Lua.ev("Fk.packages and Fk.packages.player_achievements ~= nil") === true
        iconName: "trophy"
        text: Lua.tr("player_achievements_page")
        onClicked: {
          galleryDialog.fullScreen = false;
          galleryDialog.galleryComponent = roomAchievements;
          galleryDialog.open();
        }
      }
    }
  }

  // Replay Controls Bar (visible when replaySession && overlayOpened)
  Rectangle {
    id: replayControls
    visible: root.replaySession && overlay.overlayOpened
    x: overlay.sceneLeft + (overlay.sceneWidth - width) / 2
    anchors.bottom: parent.bottom
    anchors.bottomMargin: (overlay.sceneTop - height) / 2
    z: 5
    height: 42
    width: replayRow.implicitWidth + 36
    radius: 21
    color: Config.surfaceColor
    border.width: 1
    border.color: Config.outlineVariantColor

    RowLayout {
      id: replayRow
      anchors.centerIn: parent
      spacing: 16

      Text {
        color: Config.surfaceTextColor
        font.family: Config.fontMono
        font.pixelSize: 14
        font.weight: Font.DemiBold
        text: {
          function pad(n) { return n < 10 ? ("0" + n) : String(n); }
          const elapsedMin = Math.floor(root.replayerElapsed / 60);
          const elapsedSec = pad(root.replayerElapsed % 60);
          const totalMin = Math.floor(root.replayerDuration / 60);
          const totalSec = pad(root.replayerDuration % 60);
          return elapsedMin + ":" + elapsedSec + " / " + totalMin + ":" + totalSec;
        }
      }

      Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 16
        color: Config.outlineVariantColor
      }

      RowLayout {
        spacing: 18

        W.MSwitch {
          text: Lua.tr("Show All Cards")
          checked: Config.replayingShowCards
          onToggled: Config.replayingShowCards = checked
        }

        W.MSwitch {
          text: Lua.tr("Speed Resume")
          checked: false
          onToggled: Backend.controlReplayer("uniform")
        }
      }

      Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 16
        color: Config.outlineVariantColor
      }

      RowLayout {
        spacing: 8

        W.MButton {
          size: "xs"
          iconName: "chevLeft"
          onClicked: Backend.controlReplayer("slowdown")
        }

        Text {
          Layout.minimumWidth: 32
          horizontalAlignment: Text.AlignHCenter
          color: Config.primaryColor
          font.family: Config.fontMono
          font.pixelSize: 13
          font.weight: Font.Bold
          text: "x" + root.replayerSpeed
        }

        W.MButton {
          size: "xs"
          iconName: "chevRight"
          onClicked: Backend.controlReplayer("speedup")
        }
      }

      Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 16
        color: Config.outlineVariantColor
      }

      RowLayout {
        spacing: 10

        W.MButton {
          id: pauseButton
          property bool running: true
          size: "xs"
          variant: "tonal"
          iconName: running ? "pause" : "play"
          onClicked: {
            running = !running;
            Backend.controlReplayer("toggle");
          }
        }

        W.MButton {
          size: "xs"
          variant: "danger"
          iconName: "exit"
          text: Lua.tr("Quit")
          onClicked: root.tryQuitRoom()
        }
      }
    }
  }

  MessageDialog {
    id: quitDialog
    title: Lua.tr("Quit")
    informativeText: Lua.tr("Are you sure to quit?")
    buttons: MessageDialog.Ok | MessageDialog.Cancel
    onButtonClicked: function (button) {
      if (button === MessageDialog.Ok) {
        Cpp.notifyServer("QuitRoom", "[]");
      } else {
        quitDialog.close();
      }
    }
  }

  MessageDialog {
    id: surrenderDialog
    title: Lua.tr("Surrender")
    informativeText: ''
    buttons: MessageDialog.Ok | MessageDialog.Cancel
    onButtonClicked: function (button) {
      if (button === MessageDialog.Ok) {
        const surrenderCheck = Lua.checkSurrenderAvailable();
        if (surrenderCheck.length && !surrenderCheck.find(check => !check.passed)) {
          Cpp.notifyServer("PushRequest", ["surrender", true].join(","));
        }
      }
      surrenderDialog.close();
    }
  }

  MessageDialog {
    id: surrenderNegotiationDialog
    title: Lua.tr("Surrender Negotiation")
    informativeText: ''
    buttons: MessageDialog.Ok | MessageDialog.Cancel
    onButtonClicked: function (button) {
      if (button === MessageDialog.Ok) {
        const surrenderCheck = Lua.checkSurrenderNegotiationAvailable();
        if (surrenderCheck.length && !surrenderCheck.find(check => !check.passed)) {
          Cpp.notifyServer("PushRequest", ["surrender_negotiation", true].join(","));
        }
      }
      surrenderNegotiationDialog.close();
    }
  }

  MessageDialog {
    id: surrenderNegotiationRequestDialog
    title: Lua.tr("Surrender Negotiation")
    informativeText: ""
    buttons: MessageDialog.Ok | MessageDialog.Cancel
    onButtonClicked: function (button) {
      const accepted = button === MessageDialog.Ok;
      if (root.surrenderNegotiationId !== "") {
        Cpp.notifyServer("PushRequest", [
          "reply_surrender_negotiation",
          root.surrenderNegotiationId,
          accepted
        ].join(","));
      }
      root.surrenderNegotiationId = "";
      surrenderNegotiationRequestDialog.close();
    }
  }

  // Room Info Modal
  W.PopupLoader {
    id: roomInfoDialog
    width: Math.min(Config.winWidth * 0.925, 1025 * Config.winScale)
    height: Math.min(Config.winHeight * 0.96, 550 * Config.winScale)
    anchors.centerIn: parent
    onOpened: item?.refreshRoomInfo()

    sourceComponent: ColumnLayout {
      id: roomInfoPage
      spacing: 0

      function refreshRoomInfo() {
        infoContainer.setDataList();
      }

      RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 48
        Layout.leftMargin: 18
        Layout.rightMargin: 14

        Text {
          text: Lua.tr("Room Info")
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: 16
          font.weight: Font.Bold
        }
        Item { Layout.fillWidth: true }
        W.MIconButton {
          small: true
          iconName: "close"
          onClicked: roomInfoDialog.close()
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Config.outlineVariantColor
      }

      RoomInfoContainer {
        id: infoContainer
        contentScale: 2
        Layout.fillWidth: true
        Layout.fillHeight: true
        scrollBarParent: roomInfoPage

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

  W.PopupLoader {
    id: overviewDialog
    width: Config.winWidth * 0.90
    height: Config.winHeight * 0.92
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

  Component {
    id: roomAchievements
    Loader {
      signal finish()
      // 房间内嵌视图只关闭弹窗，独立页面的返回操作会退出房间页。
      source: Cpp.path + "/packages/player_achievements/qml/AchievementView.qml"
      onLoaded: {
        item.backRequested.connect(finish);
        item.entries = Lua.ev("Fk.packages.player_achievements.achievements:snapshot()") || [];
      }
    }
  }

  W.PopupLoader {
    id: galleryDialog
    property bool fullScreen: false
    closePolicy: fullScreen ? Popup.CloseOnEscape : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)
    width: fullScreen ? Config.winWidth : Config.winWidth * 0.90
    height: fullScreen ? Config.winHeight : Config.winHeight * 0.92
    anchors.centerIn: parent
    property var galleryComponent: null
    sourceComponent: visible ? galleryComponent : null

    background: Rectangle {
      color: Config.surfaceColor
      radius: galleryDialog.fullScreen ? 0 : 16
      border.width: galleryDialog.fullScreen ? 0 : 1
      border.color: Config.outlineVariantColor
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: wheel => wheel.accepted = true
      }
    }
  }

  // Centered 900x444 Settings Dialog (in-room mode)
  W.PopupLoader {
    id: settingsDialog
    padding: 0
    width: Math.min(Config.winWidth * 0.96, 900 * Config.winScale)
    height: Math.min(Config.winHeight * 0.94, 444 * Config.winScale)
    anchors.centerIn: parent
    sourceComponent: L.EditProfile {
      inRoom: true
    }
  }

  Loader {
    id: gameLoader
    objectName: "roomGameLoader"
    readonly property bool inBoardGame: item !== null && item.objectName !== "WaitingRoom"
    Material.theme: inBoardGame ? Material.Light : (Config.darkMode ? Material.Dark : Material.Light)
    Material.accent: inBoardGame ? Material.Pink : Config.accentColor
    Material.primary: inBoardGame ? Material.Indigo : Config.accentColor
    Material.background: inBoardGame ? "#fffbfe" : Config.panelColor
    Material.foreground: inBoardGame ? "#dd000000" : Config.inkColor
    width: parent.width
    height: parent.height
    onItemChanged: if (inviteDialog) inviteDialog.close()
    clip: true

    scale: 1 - (1 - overlay.gameScale) * overlay.menuProgress
    x: (overlay.sceneLeft - (width - overlay.sceneWidth) / 2) * overlay.menuProgress

    BackgroundMedia {
      source: Config.roomBg
      fallbackSource: Cpp.path + "/image/gamebg"
      anchors.fill: parent
      onFailed: App.showToast("房间背景无法播放，已显示默认背景")
    }
  }

  // 用背景色覆盖画面四角，避免为对局创建全屏离屏纹理。
  Rectangle {
    visible: overlay.overlayOpened
    anchors.centerIn: gameLoader
    width: gameLoader.width * gameLoader.scale + 16
    height: gameLoader.height * gameLoader.scale + 16
    color: "transparent"
    radius: 22
    border.width: 8
    border.color: Config.panelColor
  }

  RoomOverlay {
    id: overlay
    anchors.fill: parent
    gameContent: gameLoader
    onOverlayOpenedChanged: if (overlayOpened) root.refreshSurrenderNegotiationVisibility()
  }

  RoomInviteDialog { id: inviteDialog }

  Connections {
    target: gameLoader.item
    ignoreUnknownSignals: true
    function onInvitePlayersRequested() { if (RoomInvites.canInvite) inviteDialog.open(); }
  }

  // Left Room Log / Chat / PlayerList Panel
  Drawer {
    id: roomDrawer
    parent: Overlay.overlay
    edge: Qt.LeftEdge
    dragMargin: 0
    modal: true
    focus: true
    padding: 0
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    width: parent ? Math.min(parent.width, Math.max(386 * Config.winScale,
        parent.width * (Config.touchUi ? 0.39 : 0.36))) : 432
    height: parent ? parent.height : 540
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    Overlay.modal: Rectangle { color: Config.scrimColor }
    enter: Transition {
      NumberAnimation { property: "position"; duration: 220; easing.type: Easing.OutCubic }
    }
    exit: Transition {
      NumberAnimation { property: "position"; duration: 180; easing.type: Easing.InCubic }
    }

    property bool loglessMode: false

    background: Rectangle { color: Config.surfaceColor }

    clip: true
    ColumnLayout {
      width: parent.width / scale
      height: parent.height / scale
      scale: Config.winScale || 1
      transformOrigin: Item.TopLeft
      spacing: 0

      RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Config.touchUi ? 60 : 48
        Layout.leftMargin: 12
        Layout.rightMargin: 10
        spacing: 8

        W.ViewSwitcher {
          id: drawerBar
          Layout.alignment: Qt.AlignVCenter
          model: roomDrawer.loglessMode ? [
            Lua.tr("Chat"),
            Lua.tr("PlayerList"),
          ] : [
            Lua.tr("Log"),
            Lua.tr("Chat"),
            Lua.tr("PlayerList"),
          ]
        }

        Item { Layout.fillWidth: true }

        W.MIconButton {
          small: true
          iconName: "close"
          onClicked: roomDrawer.close()
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Config.outlineVariantColor
      }

      // 等待房间隐藏战报标签，内容仍按战报、聊天、玩家列表排列。
      // 抽屉首次展开前宽度未定，直接按标签显示对应页，避免依赖滚动位置。
      StackLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        currentIndex: drawerBar.currentIndex + (roomDrawer.loglessMode ? 1 : 0)
        clip: true

        Item {
          RoomGameLogEdit {
            id: log
            anchors.fill: parent
          }
        }

        ColumnLayout {
          id: chatPage
          spacing: 0
          ChatChannels {
            id: roomChannels
            localLabel: "房内"
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 6
          }
          AvatarChatBox {
            id: chat
            Layout.fillWidth: true
            Layout.fillHeight: true
            globalChannel: GlobalChat.available && roomChannels.globalSelected
            channelActive: chatPage.StackLayout.isCurrentItem && roomDrawer.visible
          }
        }

        ListView {
          id: playerList
          clip: true
          topMargin: 8
          bottomMargin: 8
          spacing: 4
          ScrollBar.vertical: W.CommonScrollBar {}
          model: ListModel { id: playerListModel }

          delegate: Rectangle {
            id: playerRow
            readonly property bool canGift: observing && pid > 0 && !Config.observing &&
                !Config.replaying && !root.replaySession && pid !== Cpp.self.id
            readonly property int lineHeight: Config.touchUi ? Config.touchHeight + 8 : 38
            width: playerList.width - 20
            x: 10
            height: lineHeight * (canGift ? 2 : 1)
            radius: 8
            color: Config.surface2Color
            border.width: 1
            border.color: Config.outlineVariantColor

            RowLayout {
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              anchors.margins: 4
              height: playerRow.lineHeight - 8
              visible: playerRow.canGift
              W.MButton {
                Layout.fillWidth: true
                size: "xs"
                text: Lua.tr("Give Flower")
                onClicked: roomDrawer.sendGift(pid, "Flower")
              }
              W.MButton {
                Layout.fillWidth: true
                size: "xs"
                text: Lua.tr("Give Egg")
                onClicked: roomDrawer.sendGift(pid, Math.random() < 0.03 ? "GiantEgg" : "Egg")
              }
            }

            RowLayout {
              anchors.left: parent.left
              anchors.right: parent.right
              height: playerRow.lineHeight
              anchors.leftMargin: 10
              anchors.rightMargin: 8
              spacing: 6

              Text {
                Layout.fillWidth: true
                color: Config.surfaceTextColor
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(13)
                textFormat: Text.StyledText
                elide: Text.ElideRight
                text: {
                  let ret = screenName;
                  if (Config.hideScreenName) {
                    ret = seat !== -1 ? Lua.tr("seat#" + seat.toString()) : Lua.tr("Player") + (index + 1).toString();
                  }
                  if (observing) {
                    ret = '*' + Lua.tr('Observe') + '* ' + ret;
                  }
                  if (netState == 2) {
                    ret = '<font color="#3E5F8E">[' + Lua.tr('Trust') + ']</font> ' + ret;
                  } else if (netState == 3) {
                    ret = '<font color="#B3261E">[' + Lua.tr('Run Away') + ']</font> ' + ret;
                  } else if (netState == 5) {
                    ret = '<font color="#3E5F8E">[' + Lua.tr('Robot') + ']</font> ' + ret;
                  } else if (netState == 6) {
                    ret = '<font color="#8A857A">[' + Lua.tr('Offline') + ']</font> ' + ret;
                  }
                  return ret;
                }
              }

              W.MButton {
                id: viewButton
                size: "xs"
                text: Lua.tr("Observe")
                visible: Config.observing && !observing
                enabled: screenName != Self.screenName
                onClicked: {
                  Lua.client.changeSelf(pid);
                  ClientInstance.notifyServer("PushRequest", ["observe_player", pid].join(","));
                }
              }

              W.MButton {
                id: blockButton
                size: "xs"
                text: !Config.blockedUsers.includes(screenName)
                    ? Lua.tr("Block Chatter") : Lua.tr("Unblock Chatter")
                visible: !Config.replaying
                enabled: pid > 0 && pid != Self.id
                onClicked: {
                  const idx = Config.blockedUsers.indexOf(screenName);
                  if (idx === -1) {
                    if (screenName === "") return;
                    Config.blockedUsers.push(screenName);
                  } else {
                    Config.blockedUsers.splice(idx, 1);
                  }
                  Config.blockedUsersChanged();
                }
              }
            }
          }
        }
      }
    }

    function sendGift(pid, kind) {
      if (Config.observing || Config.replaying || root.replaySession || !Lua.call("IsRoomObserver", pid)) return;
      ClientInstance.notifyServer("Chat", { type: 2, msg: "$@" + kind + ":" + pid });
    }

    onAboutToShow: {
      roomChannels.globalSelected = false;
      drawerBar.currentIndex = loglessMode ? 0 : 1;
      playerListModel.clear();
      const ps = Lua.getPlayersAndObservers() || [];
      ps.forEach(p => {
        playerListModel.append({
          pid: p.id,
          screenName: p.name,
          general: p.general ?? "",
          deputyGeneral: p.deputy ?? "",
          observing: p.observing,
          netState: p.state,
          avatar: p.avatar,
          seat: p.seat,
        });
      });
    }
  }

  Danmu {
    id: danmu
    width: parent.width
  }

  Shortcut {
    sequence: "T"
    onActivated: root.openChat()
  }

  function canHandleCommand(cmd) {
    return gameContent?.canHandleCommand(cmd) || overlay.canHandleCommand(cmd);
  }

  function handleCommand(sender, cmd, data) {
    if (gameContent?.canHandleCommand(cmd)) {
      gameContent.handleCommand(sender, cmd, data);
    }
    if (overlay.canHandleCommand(cmd)) {
      overlay.handleCommand(sender, cmd, data);
    }
  }

  function enterLobby(sender, data) {
    App.quitPage();
    App.setBusy(false);
    Cpp.notifyServer("RefreshRoomList", "");
    Config.saveConf();
  }

  Item {
    id: observerGiftTarget
    x: 24
    y: parent.height / 2
  }

  function specialChat(pid, data, msg) {
    const room = gameLoader.item;

    if (msg.startsWith("@")) {
      if (Config.hidePresents) return true;

      const splited = msg.split(":");
      const type = splited[0].slice(1);
      switch (type) {
        case "Egg":
        case "GiantEgg":
        case "Shoe":
        case "Wine":
        case "Flower": {
          const fromId = pid;
          const toId = parseInt(splited[1]);
          const component = Qt.createComponent("LunarLtk.Components.ChatAnim", type);
          if (component.status !== Component.Ready) {
            console.warn(component.errorString());
            return false;
          }

          const fromGetter = room.getPhotoOrDashboard || room.getPhotoOrObserver || room.getPhoto || null;
          const toGetter = room.getPhotoOrObserver || room.getPhoto || null;
          if (!fromGetter || !toGetter) return false;
          const fromItem = fromGetter(fromId);
          let toItem = toGetter(toId);
          // 局内没有旁观席。抽屉展开时飞向对应行，否则飞向左侧聊天入口。
          if (!toItem && !room.getPhotoOrObserver && Number.isInteger(toId) && Lua.call("IsRoomObserver", toId)) {
            toItem = observerGiftTarget;
            if (roomDrawer.opened && playerList.visible) {
              for (let i = 0; i < playerListModel.count; i++) {
                if (playerListModel.get(i).pid !== toId) continue;
                const row = playerList.itemAtIndex(i);
                if (row && row.y + row.height > playerList.contentY &&
                    row.y < playerList.contentY + playerList.height) toItem = row;
                break;
              }
            }
          }
          // 旁观者可能刚离开，或当前场景没有对应立绘。
          if (!fromItem || !toItem) return true;
          // 武将框还包含左侧状态栏。等待席、旁观席等没有立绘的目标仍取控件中心。
          const center = item => room.mapFromItem(item, item.width / 2, item.height / 2);
          const fromPos = center(fromItem.photoMask ?? fromItem);
          const portrait = toItem.photoMask;
          const toPos = center(portrait ?? toItem);
          const egg = component.createObject(room, { start: fromPos, end: toPos });
          if (portrait) {
            egg.end = Qt.binding(() => {
              if (!toItem || !portrait) return toPos;
              // mapFromItem 不会自动跟踪换座或调整窗口时的位移动画。
              const deps = [toItem.x, toItem.y, toItem.scale, portrait.x, portrait.y];
              return center(portrait);
            });
          }
          egg.finished.connect(() => egg.destroy());
          egg.running = true;
          return true;
        }
        default:
          return false;
      }
    } else if (msg.startsWith("!") || msg.startsWith("~")) {
      const g = msg.slice(1);
      const extension = Ltk.getGeneralData(g).extension;
      if (!Config.disableMsgAudio) {
        const path = SkinBank.getAudio(g, extension, msg.startsWith("!") ? "win" : "death");
        Backend.playSound(path);
      }
      data.msg = Lua.tr(msg);
    } else {
      const split = msg.split(":");
      if (split.length < 2) return false;
      const skill = split[0];
      const idx = parseInt(split[1]);
      const gene = split[2];

      if (!Config.disableMsgAudio) {
        const tryPlaySound = (general) => {
          if (general) {
            const dat = Ltk.getGeneralData(general);
            const extension = dat.extension;
            const path = SkinBank.getAudio(skill + "_" + general, extension, "skill");
            if (path !== undefined) {
              Backend.playSound(path, idx);
              return true;
            }
          }
          return false;
        };

        if (!tryPlaySound(gene)) {
          const dat = Ltk.getSkillData(skill);
          const extension = dat.extension;
          const path = SkinBank.getAudio(skill, extension, "skill");
          Backend.playSound(path, idx);
        }
      }

      data.msg = Lua.tr("$" + skill + (gene ? "_" + gene : "") + (idx ? idx.toString() : ""));
    }
  }

  function addToChat(pid, raw, msg) {
    if (raw.type === 1) return;
    const room = gameLoader.item;

    const photo = typeof room.getPhoto === 'function' ? room.getPhoto(pid) : null;
    if (!photo && Config.hideObserverChatter) return;

    msg = msg.replace(/\{emoji([0-9]+)\}/g,
      `<img src="${Cpp.path}/image/emoji/$1.png" height="16" width="16" />`);
    raw.msg = raw.msg.replace(/\{emoji([0-9]+)\}/g,
      `<img src="${Cpp.path}/image/emoji/$1.png" height="16" width="16" />`);

    if (raw.msg.startsWith("$")) {
      if (specialChat(pid, raw, raw.msg.slice(1))) return;
    }

    chat.append(msg, raw);

    if (!photo) {
      danmu.sendLog(`${raw.userName}: ${raw.msg}`);
      return;
    } else if (photo.chat) {
      photo.chat(raw.msg);
    }
  }

  function sendDanmu(msg) {
    danmu.sendLog(msg);
    chat.append(null, {
      msg: msg,
      general: "__server",
      userName: "",
      time: "Server",
    });
  }

  function addToLog(_, msg) {
    log.append({ logText: msg });
  }

  function replyToServer(sender, data) {
    ClientInstance.replyToServer("", data);
    gameContent.state = "notactive";
  }

  function changeRoomPage(_, data) {
    gameLoader.sourceComponent = data;
  }

  function resetRoomPage() {
    surrenderNegotiationVisible = false;
    Lua.resetClientLua();
    gameLoader.sourceComponent = Qt.createComponent("Fk.Pages.Common", "WaitingRoom");
    log.clear();
    chat.clear();
    Mediator.notify(this, Command.BackToRoom);
  }

  function continueGame() {
    surrenderNegotiationVisible = false;
    Lua.resetClientLua();
    gameLoader.sourceComponent = Qt.createComponent("Fk.Pages.Common", "WaitingRoom");
    log.clear();
    chat.clear();
    Mediator.notify(this, Command.RestartGame);
  }

  function tryQuitRoom() {
    if (root.replaySession) {
      if (root.leavingReplay) return;
      root.leavingReplay = true;
      Backend.controlReplayer("shutdown");
      if (!pauseButton.running) Backend.controlReplayer("toggle");
      RoomInvites.setRoom(false);
      Config.replaying = false;
      Config.observing = false;
      App.quitPage();
    } else if (Config.observing || !Lua.client.gameStarted) {
      Cpp.notifyServer("QuitRoom", "");
    } else {
      quitDialog.open();
    }
  }

  function trySaveRecord() {
    Lua.saveRecord();
    App.showToast("OK.");
  }

  function tryBookmarkRecord() {
    Backend.saveBlobRecordToFile(ClientInstance.getMyGameData()[0].id);
    App.showToast("OK.");
  }

  function openChat() {
    roomDrawer.loglessMode = gameContent?.objectName === "WaitingRoom";
    roomDrawer.open();
  }

  function askForSurrenderNegotiation(sender, data) {
    if (Config.observing || Config.replaying) return;
    root.surrenderNegotiationId = data[0];
    let name = data[2];
    const room = gameLoader.item;
    const photo = typeof room.getPhoto === 'function' ? room.getPhoto(data[1]) : null;
    const roleShown = photo?.dataModel?.role_shown ?? photo?.role_shown ?? false;
    if (!roleShown) name = Lua.tr("A friend");
    surrenderNegotiationRequestDialog.informativeText =
      Lua.tr("%1 wants to surrender. Agree?").arg(name);
    surrenderNegotiationRequestDialog.open();
  }

  function closeSurrenderNegotiation(sender, data) {
    if (root.surrenderNegotiationId === data[0]) {
      root.surrenderNegotiationId = "";
      surrenderNegotiationRequestDialog.close();
    }
  }

  Component.onCompleted: {
    overlay.addCallback(Command.EnterLobby, enterLobby);
    overlay.addCallback(Command.GameLog, addToLog);
    overlay.addCallback(Command.ReplyToServer, replyToServer);
    overlay.addCallback(Command.ChangeRoomPage, changeRoomPage);
    overlay.addCallback(Command.ResetRoomPage, resetRoomPage);
    overlay.addCallback(Command.ContinueGame, continueGame);
    overlay.addCallback(Command.StartGame, refreshSurrenderNegotiationVisibility);
    overlay.addCallback("BPSurrenderClockChanged", refreshSurrenderNegotiationVisibility);
    overlay.addCallback(Command.PropertyUpdate, onNegotiationPlayerStateChanged);
    overlay.addCallback(Command.GameOver, () => surrenderNegotiationVisible = false);

    overlay.addCallback(Command.IWantToQuitRoom, tryQuitRoom);
    overlay.addCallback(Command.IWantToSaveRecord, trySaveRecord);
    overlay.addCallback(Command.IWantToBookmarkRecord, trySaveRecord);
    overlay.addCallback(Command.IWantToChat, openChat);
    overlay.addCallback("AskForSurrenderNegotiation", askForSurrenderNegotiation);
    overlay.addCallback("CloseSurrenderNegotiation", closeSurrenderNegotiation);

    refreshSurrenderNegotiationVisibility();

    overlay.addCallback(Command.ReplayerDurationSet, (_, j) => {
      root.replayerDuration = parseInt(j);
    });
    overlay.addCallback(Command.ReplayerElapsedChange, (_, j) => {
      root.replayerElapsed = parseInt(j);
    });
    overlay.addCallback(Command.ReplayerSpeedChange, (_, j) => {
      root.replayerSpeed = parseFloat(j);
    });

    overlay.addCallback("AddObserver", (_, d) => {
      const wr = gameLoader.item;
      if (wr && wr.addObserver) wr.addObserver(null, d);
    });
    overlay.addCallback("RemoveObserver", (_, d) => {
      const wr = gameLoader.item;
      if (wr && wr.removeObserver) wr.removeObserver(null, d);
    });
  }
}
