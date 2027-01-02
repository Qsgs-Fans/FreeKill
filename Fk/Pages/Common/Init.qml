// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Widgets as W
import LunarLtk

W.PageBase {
  id: root

  property alias serverDialog: serverDialogLoader
  property bool localPortInUse: false

  enabled: ready
  property bool ready: false
  focus: true

  W.SceneCanvas {
    anchors.fill: parent
  }

  Timer {
    id: enableTimer
    interval: 600
    repeat: false
    running: true
    onTriggered: root.ready = true
  }

  Keys.onPressed: (event) => {
    if (!root.ready) return;
    if (!serverDialog.visible && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
      Config.consoleStartRequested = false;
      serverDialog.show();
      event.accepted = true;
    } else if (event.key === Qt.Key_Escape) {
      if (serverDialog.visible) {
        serverDialog.hide();
        event.accepted = true;
      }
    }
  }

  component HomeMenuButton: AbstractButton {
    id: menuBtn
    property bool primary: false
    property string iconName: "dot"
    property string badgeText: ""
    property string keyHint: ""

    hoverEnabled: true
    Layout.fillWidth: true
    Layout.preferredHeight: 46

    contentItem: RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 14
      anchors.rightMargin: 14
      spacing: 10

      W.UiIcon {
        name: menuBtn.iconName
        size: 18
        iconColor: !menuBtn.enabled ? Config.disabledTextColor : Config.primaryColor
      }

      Text {
        text: menuBtn.text
        color: !menuBtn.enabled ? Config.disabledTextColor : Config.primaryColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(14)
        font.weight: Font.Medium
        Layout.fillWidth: true
        elide: Text.ElideRight
      }

      Rectangle {
        visible: menuBtn.badgeText !== ""
        radius: 6
        implicitHeight: 20
        implicitWidth: badgeTxt.implicitWidth + 14
        color: Qt.alpha(Config.surfaceTextColor, Config.darkMode ? 0.12 : 0.07)

        Text {
          id: badgeTxt
          anchors.centerIn: parent
          text: menuBtn.badgeText
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: 11
          font.weight: Font.Medium
        }
      }

      Text {
        visible: menuBtn.keyHint !== ""
        text: menuBtn.keyHint
        color: Config.surfaceFaintTextColor
        font.family: Config.fontMono
        font.pixelSize: 11
      }
    }

    background: Rectangle {
      radius: 8
      color: {
        if (!menuBtn.enabled) return "transparent";
        if (menuBtn.down) return Qt.alpha(Config.primaryColor, Config.darkMode ? 0.24 : 0.16);
        if (menuBtn.hovered) return Config.accentSoftColor;
        return "transparent";
      }
      border.width: 1
      border.color: menuBtn.visualFocus ? Config.primaryColor : "transparent"
      y: menuBtn.down && menuBtn.enabled ? 1 : 0

      Behavior on color { ColorAnimation { duration: 120 } }
    }
  }

  // Left brand hero
  ColumnLayout {
    anchors.left: parent.left
    anchors.leftMargin: 60
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(540, parent.width - 490)
    spacing: 0

    RowLayout {
      spacing: 20

      Image {
        Layout.preferredWidth: 88
        Layout.preferredHeight: 88
        source: Cpp.path + "/image/icon.png"
        fillMode: Image.PreserveAspectFit
        mipmap: true
      }

      Text {
        text: "新月杀"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: 60
        font.weight: Font.Bold
        font.letterSpacing: 5
      }
    }

    Text {
      Layout.topMargin: 20
      Layout.leftMargin: 2
      text: "自由 · 开放 · 可拓展"
      color: Config.primaryColor
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(15)
      font.weight: Font.Medium
      font.letterSpacing: 6
    }

    Text {
      Layout.topMargin: 24
      Layout.preferredWidth: Math.min(396, parent.width)
      textFormat: Text.RichText
      wrapMode: Text.WordWrap
      lineHeight: 1.85
      color: Config.surfaceVarTextColor
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(13)
      text: "开源的三国杀联机平台。<b>自由</b>组合武将、卡牌与模式，<b>开放</b>的扩展包与界面包生态，<b>可拓展</b>的每一局对局。"
    }
  }

  // Bottom-left engine signature
  Text {
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    anchors.leftMargin: 20
    anchors.bottomMargin: 16
    text: "Powered by FreeKill " + Cpp.version
    color: Config.surfaceFaintTextColor
    font.family: Config.fontBody
    font.pixelSize: 11
  }

  // Right welcome menu card
  Rectangle {
    id: homePanel
    anchors.right: parent.right
    anchors.rightMargin: 52
    anchors.verticalCenter: parent.verticalCenter
    width: 360
    height: panelCol.implicitHeight + 42
    radius: 16
    color: Config.surfaceColor
    border.width: 1
    border.color: Config.outlineVariantColor

    ColumnLayout {
      id: panelCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.leftMargin: 26
      anchors.rightMargin: 26
      anchors.topMargin: 26
      spacing: 0

      Text {
        text: "欢迎回来"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: 24
        font.weight: Font.Bold
      }

      Text {
        Layout.topMargin: 6
        text: (Config.screenName ? (Config.screenName + "，") : "") + "今夜月色正好。"
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
        elide: Text.ElideRight
        Layout.fillWidth: true
      }

      ColumnLayout {
        Layout.fillWidth: true
        Layout.topMargin: 20
        spacing: 8

        HomeMenuButton {
          iconName: "gamepad"
          text: qsTr("Console start")
          badgeText: "不推荐"
          enabled: !root.localPortInUse
          onClicked: root.startConsoleSession()
        }

        HomeMenuButton {
          primary: true
          iconName: "server"
          text: qsTr("Join Server")
          keyHint: "Enter"
          onClicked: {
            Config.consoleStartRequested = false;
            serverDialog.show();
          }
        }

        HomeMenuButton {
          iconName: "box"
          text: qsTr("PackageManage")
          onClicked: App.enterNewPage(Qt.createComponent("Fk.Pages.Common", "PackageManage"))
        }

        HomeMenuButton {
          iconName: "palette"
          text: qsTr("ResourcePackManage")
          onClicked: App.enterNewPage(Qt.createComponent("Fk.Pages.Common", "ResourcePackManage"))
        }

        HomeMenuButton {
          iconName: "exit"
          text: qsTr("Quit Game")
          keyHint: "Esc"
          onClicked: {
            Config.saveConf();
            Qt.quit();
          }
        }
      }

      Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 16
        height: 1
        color: Config.outlineVariantColor
      }

      RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 10
        spacing: 12

        Text {
          text: "新月杀 v" + Cpp.version
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
        }

        Item { Layout.fillWidth: true }

        Text {
          visible: OS === "Android"
          text: qsTr("ResFix")
          color: Config.primaryColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.Medium

          W.TapHandler {
            onTapped: Backend.askFixResource()
          }
        }

        Text {
          text: qsTr("FAQ")
          color: Config.primaryColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.Medium

          W.TapHandler {
            onTapped: Mediator.notify(root, Command.PushPage, Qt.createComponent("Fk.Pages.Common", "Tutorial"))
          }
        }
      }
    }
  }

  function startConsoleSession() {
    Config.serverAddr = "127.0.0.1";
    Config.serverPort = 9527;
    const serverCfg = Config.findFavorite("127.0.0.1", 9527);
    Config.screenName = serverCfg?.username ?? "player";
    Config.password = serverCfg?.password ?? "1234";
    App.setBusy(true);
    Config.addFavorite(Config.serverAddr, Config.serverPort, "",
      Config.screenName, Config.password);
    Config.consoleStartRequested = true;
    Backend.startServer(9527);
    Backend.joinServer("127.0.0.1", 9527);
    ClientInstance.setLoginInfo(Config.screenName, Config.password);
  }

  // Full-canvas JoinServer page view (keeps callbacks wired on Init)
  Item {
    id: serverDialog
    anchors.fill: parent
    visible: false
    z: 10

    MouseArea {
      anchors.fill: parent
    }

    Loader {
      id: serverDialogLoader
      anchors.fill: parent
      source: "JoinServer.qml"
    }

    PropertyAnimation on opacity {
      id: showAnim
      from: 0
      to: 1
      duration: 160
      easing.type: Easing.OutCubic
      running: false
      onStarted: {
        if (serverDialogLoader.item) {
          serverDialogLoader.item.loadConfig();
        }
      }
    }

    PropertyAnimation on opacity {
      id: hideAnim
      from: 1
      to: 0
      duration: 130
      easing.type: Easing.InCubic
      running: false
      onFinished: {
        serverDialog.visible = false;
        root.forceActiveFocus();
      }
    }

    function show() {
      visible = true;
      showAnim.start();
    }

    function hide() {
      hideAnim.start();
    }
  }

  function downloadComplete() {
    App.showToast(qsTr("updated packages for md5"));
  }

  function enterLobby(sender, data) {
    Config.lastLoginServer = Config.serverAddr;
    App.backToStart(true);
    const guide = Mediator.newAccountGuidePending && Cpp.quickStartMode === "";
    Mediator.newAccountGuidePending = false;
    App.enterNewPage(Qt.createComponent("Fk.Pages.Lobby", "Lobby"), {
      openGuideOnLogin: guide,
    });
    App.setBusy(false);
    if (Cpp.quickStartMode !== "") {
      quickStartTimer.start();
    } else {
      Cpp.notifyServer("RefreshRoomList", "");
    }
    Config.saveConf();
  }

  Timer {
    id: quickStartTimer
    interval: 20
    repeat: false
    onTriggered: {
      const gameMode = Cpp.quickStartMode;
      if (!gameMode) return;

      App.setBusy(true);
      Config.quickStartMode = gameMode;
      const boardgameName = Lua.fn(`function(modeName)
        local bg = Fk:getBoardGame(modeName)
        return bg and bg.name or "lunarltk"
      end`)(gameMode);
      const boardgameConf = Db.getModeSettings(boardgameName);
      const gameModeConf = Db.getModeSettings(boardgameName + ':' + gameMode);
      let k, arr;

      let disabledGenerals = [];
      for (k in Config.curScheme.banPkg) {
        arr = Config.curScheme.banPkg[k];
        if (arr.length !== 0) {
          const generals = Ltk.getGenerals(k);
          if (generals.length !== 0) {
            disabledGenerals.push(...generals.filter(g => !arr.includes(g)));
          }
        }
      }
      for (k in Config.curScheme.normalPkg) {
        arr = Config.curScheme.normalPkg[k] ?? [];
        if (arr.length !== 0)
          disabledGenerals.push(...arr);
      }

      let disabledPack = Config.curScheme.banCardPkg.slice();
      for (k in Config.curScheme.banPkg) {
        if (Config.curScheme.banPkg[k].length === 0)
          disabledPack.push(k);
      }
      Config.serverHiddenPacks.forEach(p => {
        if (!disabledPack.includes(p)) {
          disabledPack.push(p);
        }
      });

      const data = Cpp.quickStartConfig;
      let playerNum = data["playerNum"] ?? 2;

      ClientInstance.notifyServer("CreateRoom", [
        Lua.tr("Quick Start"),
        playerNum,
        data.timeout ?? Config.preferredTimeout,
        {
          gameMode,
          roomName: Lua.tr("Quick Start"),
          password: "",
          _game: data.boardgameConf ?? boardgameConf,
          _mode: data.gameModeConf ?? gameModeConf,
          disabledPack: boardgameName === "lunarltk" ? disabledPack : [],
          disabledGenerals: boardgameName === "lunarltk" ? disabledGenerals : [],
          disabledCards: boardgameName === "lunarltk" ? Config.disabledCards.slice() : [],
          generalWhitelistPacks: boardgameName === "lunarltk"
            ? Object.keys(Config.curScheme.banPkg).filter(p => Config.curScheme.banPkg[p].length > 0) : [],
          _quickStart: Cpp.quickStartConfig,
        }
      ]);
    }
  }

  function setDetectedServer(sender, data) {
    const item = serverDialogLoader.item;
    if (item) {
      item.addLANServer(data.slice(7));
    }
  }

  function getServerDetail(sender, data) {
    const [ver, icon, desc, capacity, count, addr] = JSON.parse(data);
    const item = serverDialogLoader.item;
    if (!addr) return;
    let [_addr, port] = addr.split(',');
    port = parseInt(port);
    if (item) {
      item.updateServerDetail(_addr, port, [ver, icon, desc, capacity, count]);
    }
    if (_addr === "127.0.0.1" && port === 9527) {
      root.localPortInUse = true;
    }
  }

  Timer {
    id: autoStartTimer
    interval: 100
    repeat: false
    onTriggered: {
      if (Cpp.quickStartMode === "") return;
      root.startConsoleSession();
    }
  }

  Component.onCompleted: {
    addCallback(Command.EnterLobby, enterLobby);
    addCallback(Command.ServerDetected, setDetectedServer);
    addCallback(Command.GetServerDetail, getServerDetail);

    Backend.getServerInfo("127.0.0.1", 9527);

    if (Cpp.quickStartMode !== "") {
      autoStartTimer.start();
    }
  }
}
