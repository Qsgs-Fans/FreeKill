// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

import Fk
import Fk.Widgets as W
import Fk.Components.GameCommon as GameCommon
import Fk.Pages.Common as Common
import "Logic.js" as Logic

W.PageBase {
  id: root

  property list<string> tipList: []

  property bool busy: false
  property string busyText: ""
  property bool closing: false

  property var sheduledDownload

  signal confLoaded

  onBusyChanged: busyText = "";

  Connections {
    target: Backend
    ignoreUnknownSignals: true
    function onBackgroundSelectionCanceled() {
      Config.importingBackground = false;
    }
    function onBackgroundImported(key, url, error) {
      Config.importingBackground = false;
      if (!url || (key !== "lobbyBg" && key !== "roomBg")) {
        App.showToast(error ? ("背景导入失败：" + error) : "背景导入失败，请检查文件格式和存储空间");
        return;
      }
      Config[key] = url;
      Config.saveConf();
    }
  }

  W.SceneCanvas {
    anchors.fill: parent
  }

  Item {
    id: lobbyWallpaperLayer
    anchors.fill: parent
    visible: !root.busy && mainStack.currentItem !== null
             && mainStack.currentItem.usesLobbyWallpaper === true

    GameCommon.BackgroundMedia {
      source: Config.lobbyBg
      fallbackSource: Cpp.path + "/image/background"
      anchors.fill: parent
      onFailed: App.showToast("大厅背景无法播放，已显示默认背景")
    }

    W.WallpaperVignette {
      anchors.fill: parent
    }
  }

  FontLoader {
    id: fontLibian
    source: Cpp.path + "/fonts/FZLBGBK.ttf"
  }

  FontLoader {
    id: fontLi2
    source: Cpp.path + "/fonts/FZLE.ttf"
  }

  FontLoader {
    id: fontLiSu
    source: Cpp.path + "/fonts/simli.ttf"
  }

  StackView {
    id: mainStack
    property alias wallpaperLayer: lobbyWallpaperLayer
    visible: !root.busy
    anchors.fill: parent
  }

  Rectangle {
    id: busyCard
    visible: root.busy === true
    anchors.centerIn: parent
    width: Math.min(720, parent.width * 0.92)
    height: busyCol.implicitHeight + 59
    radius: 21
    color: Config.surfaceColor
    border.width: 1
    border.color: Config.outlineVariantColor

    ColumnLayout {
      id: busyCol
      anchors.centerIn: parent
      width: parent.width - 64
      spacing: 16

      RowLayout {
        Layout.fillWidth: true
        spacing: 13

        Item { Layout.fillWidth: true }
        W.BrandSeal { size: 43 }

        Text {
          Layout.maximumWidth: busyCol.width - 69
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.Wrap
          text: root.busyText !== "" ? root.busyText : "正在加载…"
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: 20
          font.weight: Font.DemiBold
        }
        Item { Layout.fillWidth: true }
      }

      Text {
        id: tipText
        property int idx: 0
        visible: root.tipList.length > 0
        text: root.tipList[idx] ?? ""
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: 17
        textFormat: Text.RichText
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        lineHeight: 1.4

        onVisibleChanged: {
          if (visible && root.tipList.length > 0) {
            idx = Math.floor(Math.random() * root.tipList.length);
          }
        }

        Timer {
          running: tipText.visible && root.tipList.length > 1
          interval: 3600
          repeat: true
          onTriggered: {
            const count = root.tipList.length;
            tipText.idx = (tipText.idx + 1 + Math.floor(Math.random() * (count - 1))) % count;
          }
        }
      }

      Rectangle {
        id: track
        Layout.fillWidth: true
        implicitHeight: 8
        radius: height / 2
        color: Config.selectedColor
        clip: true

        Rectangle {
          width: track.width * 0.32
          height: track.height
          radius: track.radius
          color: Config.accentColor
          NumberAnimation on x {
            running: root.busy
            loops: Animation.Infinite
            from: -track.width * 0.32
            to: track.width
            duration: 1350
            easing.type: Easing.InOutSine
          }
        }
      }
    }
  }

  Popup {
    id: errDialog
    property var messages: []
    property string txt: messages.join("\n\n--------------------\n\n")
    modal: true
    anchors.centerIn: parent
    width: Math.min(Math.max(errText.implicitWidth + 48, 380), Config.winWidth * 0.88)
    height: Math.min(Math.max(errText.implicitHeight + 110, 180), Config.winHeight * 0.86)
    closePolicy: Popup.NoAutoClose
    padding: 0
    onClosed: messages = []

    Overlay.modal: Rectangle {
      color: Config.scrimColor
    }

    background: Rectangle {
      radius: 16
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor
    }

    contentItem: ColumnLayout {
      spacing: 0

      RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 46
        Layout.leftMargin: 18
        Layout.rightMargin: 14
        spacing: 8

        W.UiIcon {
          name: "info"
          size: 17
          iconColor: Config.errorColor
        }

        Text {
          text: "错误详情"
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: 15
          font.weight: Font.DemiBold
        }

        Item { Layout.fillWidth: true }

        W.MIconButton {
          iconName: "close"
          onClicked: errDialog.close()
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Config.outlineVariantColor
      }

      Flickable {
        id: errFlick
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.margins: 16
        contentWidth: width
        contentHeight: errText.implicitHeight
        clip: true
        ScrollBar.vertical: W.CommonScrollBar {}

        Text {
          id: errText
          color: Config.surfaceTextColor
          font.family: Config.fontMono
          font.pixelSize: 13
          width: errFlick.width - 8
          text: errDialog.txt
          wrapMode: Text.WordWrap
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Config.outlineVariantColor
      }

      RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 50
        Layout.leftMargin: 16
        Layout.rightMargin: 16

        Item { Layout.fillWidth: true }

        W.MButton {
          id: errCloseBtn
          variant: "gold"
          text: qsTr("Close")
          onClicked: errDialog.close()
        }
      }
    }
  }

  readonly property bool inBoardGame: (mainStack.currentItem instanceof Common.RoomPage
    && mainStack.currentItem.gameContent !== null
    && mainStack.currentItem.gameContent.objectName !== "WaitingRoom") || Config.replaying

  ToastManager {
    id: toast
    classicStyle: root.inBoardGame
    parent: Overlay.overlay ?? root
    anchors.fill: parent
    anchors.bottomMargin: Math.round((classicStyle ? 10 : 14) * toastScale)
  }

  Common.RoomInvitationPrompt {}

  // 在大厅空闲时显示称号 Toast，不打断对局或回放。
  Common.TitleGrantCard {
    canShow: !root.busy && !root.closing && mainStack.depth >= 2 && !RoomInvites.inRoom
             && !Config.replaying && Config.pendingTitleGrants.length > 0
  }

  Loader {
    id: splashLoader
    anchors.fill: parent
  }

  Connections {
    target: Mediator
    function onCommandGot(sender, command, data) {
      let error = !["TitleProfile", "PlayerTitle", "PlayerTitlesSnapshot", "AchievementProfile", "TitleGranted", "CloudBanSchemes", "CloudBanSchemeLimits", "RoomInviteSettings", "RoomInvitePlayers", "RoomInviteResult", "RoomInvitation", "RoomInvitationClosed"].includes(command);
      if (root.canHandleCommand(command)) {
        root.handleCommand(sender, command, data);
        error = false;
      }

      for (let i = mainStack.depth; i >= 0; i--) {
        const page = mainStack.get(i, StackView.DontLoad);
        if (!page) continue;
        if (page.canHandleCommand(command)) {
          error = false;
          page.handleCommand(sender, command, data);
          break;
        }
      }
    }
  }

  function pushPage(sender, data) {
    const { component, prop } = data;
    mainStack.push(component, prop);
  }

  function popPage(sender, data) {
    mainStack.pop();
  }

  function showToast(sender, data) {
    toast.show(data);
  }

  function errorMessage(sender, data) {
    let log = Logic.translateErrorMsg(data, Config.language);
    console.log("ERROR: " + log);
    App.showToast(log, 5000);
    busy = false;
  }

  function errorDialog(sender, data) {
    let log = Logic.translateErrorMsg(data, Config.language);
    // 中文白名单提示已包含完整引导，跳过客户端内置的旧 help 副文案
    const orig = (Config.language && Config.language.startsWith("zh_") && data === "user name not in whitelist")
      ? ""
      : data;
    Cpp.showDialog("warning", log, orig);
    busy = false;
  }

  function errorPopup(sender, data) {
    if (data !== "" && !errDialog.messages.includes(data)) {
      errDialog.messages = errDialog.messages.concat([data]);
    }
    if (!errDialog.opened) {
      errDialog.open();
    }
  }

  function updateAvatar(sender, data) {
    App.setBusy(false);
    Self.avatar = data;
    App.showToast(Lua.tr("Update avatar done."));
  }

  function updatePassword(sender, data) {
    App.setBusy(false);
    if (data === "1")
      App.showToast(Lua.tr("Update password done."));
    else
      App.showToast(Lua.tr("Old password wrong!"), 5000);
  }

  function setServerSettings(sender, data) {
    const [ motd, hiddenPacks, enabledFeatures ] = data;
    Config.serverMotd = motd;
    Config.serverHiddenPacks = hiddenPacks;

    if (typeof enabledFeatures !== "object") {
      const enableBots = enabledFeatures;
      const features = [];
      if (enableBots) features.push("AddRobot");
      if (data[3]) features.push("ChangeRoom");
      Config.serverFeatures = features;
    } else if (enabledFeatures instanceof Array) {
      Config.serverFeatures = enabledFeatures;
    }
  }

  function setBusy(sender, data) {
    busy = data;
  }

  function addTotalGameTime(sender, data) {
    Config.totalTime++;
  }

  function backToStart() {
    while (mainStack.depth > 1) {
      App.quitPage();
    }
    tryUpdatePackage();
  }

  function setDownloadData(sender, data) {
    sheduledDownload = data;
  }

  function tryUpdatePackage() {
    if (sheduledDownload) {
      mainStack.push(Qt.createComponent("Fk.Pages.Common", "PackageDownload"));
      const downloadPage = mainStack.currentItem;
      downloadPage.setPackages(sheduledDownload);
      Pacman.loadSummary(JSON.stringify(sheduledDownload), true);
      sheduledDownload = null;
    }
  }

  function chat(sender, data) {
    const current = mainStack.currentItem;
    const pid = data.sender;
    let userName = data.userName;
    const general = Lua.tr(data.general);
    const time = data.time;
    const msg = data.msg;

    if (Config.blockedUsers.indexOf(userName) !== -1) {
      return;
    }

    if (Config.hideScreenName) {
      userName = "";
      data.userName = "Player";
    }

    const nameTone = Config.darkMode ? "#94C8FF" : "#245D98";
    let text;
    if (general === "") {
      text = `<font color="${nameTone}">[${time}] ${userName}:</font> ${msg}`;
    } else {
      text = `<font color="${nameTone}">[${time}] ${userName}(${general}):</font> ${msg}`;
    }

    current.addToChat(pid, data, text);
  }

  function makeServerMessage(sender, data) {
    const current = mainStack.currentItem;
    current.sendDanmu('<font color="grey"><b>[Server] </b></font>' + data);
  }

  Component.onCompleted: {
    Config.loadConf();
    confLoaded();

    tipList = Cpp.loadTips();

    addCallback(Command.PushPage, pushPage);
    addCallback(Command.PopPage, popPage);
    addCallback(Command.ShowToast, showToast);
    addCallback(Command.SetBusyUI, setBusy);

    addCallback(Command.ErrorMsg, errorMessage);
    addCallback(Command.ErrorDlg, errorDialog);
    addCallback("ErrorDialog", errorPopup);

    addCallback(Command.UpdateAvatar, updateAvatar);
    addCallback(Command.UpdatePassword, updatePassword);
    addCallback(Command.SetServerSettings, setServerSettings);
    addCallback(Command.AddTotalGameTime, addTotalGameTime);

    addCallback(Command.UpdatePackage, setDownloadData);
    addCallback(Command.BackToStart, backToStart);

    addCallback(Command.Chat, chat);
    addCallback(Command.ServerMessage, makeServerMessage);

    mainStack.push(Qt.createComponent("Fk.Pages.Common", "Init"));
    if (Config.firstRun) {
      Config.firstRun = false;
      mainStack.push(Qt.createComponent("Tutorial.qml").createObject());
    }
    if (!Cpp.debug) {
      splashLoader.source = "Splash.qml";
      splashLoader.item.disappeared.connect(() => {
        splashLoader.source = "";
      });
    }

    const tips = Backend.loadTips();
    tipList = tips.trim().split("\n");
  }
}
