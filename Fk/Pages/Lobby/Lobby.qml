// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Window
import QtQuick.Layouts

import Fk
import Fk.Components.Lobby
import Fk.Components.Common
import Fk.Widgets as W

W.PageBase {
  id: root
  property alias roomModel: roomModel
  property var roomInfoCache: ({})

  property string password

  property int lobbyPlayerNum: 0
  property int serverPlayerNum: 0

  property bool filtering: false // 筛选状态，用于刷新房间按钮

  ListModel {
    id: roomModel
  }

  property int unreadChat: 0
  Timer { id: opTimer; interval: 1000 }

  component LobbyAction: ToolButton {
    id: control
    property bool primary: false
    Layout.preferredHeight: 34
    leftPadding: 15
    rightPadding: 15
    font.pixelSize: Config.uiFontSize(14)
    contentItem: Text {
      text: control.text
      font: control.font
      color: control.primary ? "white" : Config.inkColor
      opacity: control.enabled ? 1 : 0.6
      verticalAlignment: Text.AlignVCenter
      horizontalAlignment: Text.AlignHCenter
    }
    background: Rectangle {
      radius: 9
      color: control.primary ? Config.themeRow[1] : control.hovered || control.down ? Config.selectedColor : Config.surfaceColor
      border.color: control.visualFocus ? Config.accentColor : Config.lineColor
    }
  }

  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: "#750a0e18" }
      GradientStop { position: 0.11; color: "#1f0a0e18" }
      GradientStop { position: 0.45; color: "#0f0a0e18" }
      GradientStop { position: 1; color: "#420a0e18" }
    }
  }

  Rectangle {
    width: parent.width
    height: 54
    color: Config.glassColor
    PersonalSettings {
      x: 16
      width: Math.max(0, headerActions.x - 26)
      height: 54
    }
    RowLayout {
      id: headerActions
      anchors.right: parent.right
      anchors.rightMargin: 16
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8
      CheckBox {
        id: autoFilterRoomCheck
        checked: true
        text: Lua.tr("Automatically Filter Room List")
      }
      LobbyAction {
        Layout.alignment: Qt.AlignRight
        text: Lua.tr("Refresh Room List").arg(roomModel.count)
        enabled: !opTimer.running
        onClicked: { // 刷新，筛选
          opTimer.start();
          root.filtering = autoFilterRoomCheck.checked;
          Cpp.notifyServer("RefreshRoomList", "");
        }
        // onPressAndHold: { // 取消筛选，刷新，但不清除筛选
        //   opTimer.start();
        //   ClientInstance.notifyServer("RefreshRoomList", "");
        // }

      }
      LobbyAction {
        text: Lua.tr("Filter")
        onClicked: { // 打开筛选框，在框内完成筛选，不刷新
          lobby_drawer.sourceComponent = Qt.createComponent("FilterRoom.qml"); //roomFilterDialog;
          lobby_drawer.open();
        }
      }
      LobbyAction {
        primary: true
        text: Lua.tr("Create Room")
        onClicked: {
          lobby_drawer.sourceComponent =
            Qt.createComponent("CreateRoom.qml");
          lobby_drawer.open();
          Config.observing = false;
          Config.replaying = false;
        }
      }
      LobbyAction {
        id: exitButton
        text: Lua.tr("Exit Lobby")
        onClicked: {
          App.showToast("Goodbye.");
          Config.saveConf();
          Cpp.quitLobby();
          // 清空页面栈回到主界面(Init)，防止栈内残留的旧 Lobby/房间页导致退回旧页面
          App.backToStart();
        }
      }
    }
  }

  GridView {
    id: roomList
    x: 16; y: 66
    width: serverInfoLayout.x - x - 6
    height: parent.height - 120
    cellWidth: Math.floor(width / Math.max(4, Math.floor(width / 210)))
    cellHeight: 68
    ScrollBar.vertical: ScrollBar {}
    delegate: RoomDelegate { timer: opTimer }
    clip: true
    model: roomModel
  }

  Rectangle {
    id: serverInfoLayout
    y: 66
    width: 300
    height: parent.height - 120
    anchors.right: parent.right
    anchors.rightMargin: 16
    radius: 16
    color: Qt.alpha(Config.surfaceColor, 0.84)
    border.color: Config.lineColor
    Label {
      x: 16; y: 12
      text: "服务器公告"
      font.pixelSize: Config.uiFontSize(16)
      font.bold: true
    }
    Rectangle { y: 44; height: 1; width: parent.width; color: Config.lineColor }
    Flickable {
      ScrollBar.vertical: ScrollBar {}
      x: 16; y: 52
      width: parent.width - 26
      height: parent.height - 64
      contentHeight: bulletin_info.height
      clip: true
      Label {
        id: bulletin_info
        width: parent.width - 6
        wrapMode: Text.Wrap
        textFormat: Text.MarkdownText
        text: Config.serverMotd + "\n\n___\n\n" + Lua.tr("Bulletin Info")
        onLinkActivated: link => Qt.openUrlExternally(link)
      }
    }
  }

  Popup {
    id: chatPanel
    parent: Overlay.overlay
    readonly property real uiScale: Config.winScale || 1
    transformOrigin: Popup.BottomLeft
    width: Math.min(344 * uiScale, parent.width - 32 * uiScale)
    height: Math.min(304 * uiScale, parent.height - 120 * uiScale)
    x: 16 * uiScale
    y: parent.height - height - 54 * uiScale
    padding: 10 * uiScale
    onOpened: root.unreadChat = 0
    background: Rectangle { color: Config.surfaceColor; radius: 16 * chatPanel.uiScale; border.color: Config.lineColor }
    contentItem: Item {
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
      }

      ChatBox {
        id: lobbyChat
        transformOrigin: Item.TopLeft
        scale: chatPanel.uiScale
        width: parent.width / scale
        height: parent.height / scale
        isLobby: true
        color: Config.surfaceColor
        clip: true
      }
    }
  }

  Rectangle { width: parent.width; height: 42; anchors.bottom: parent.bottom; color: Config.glassColor }
  RowLayout {
    id: buttonRow
    x: 16; width: parent.width - 32; height: 42
    anchors.bottom: parent.bottom
    ToolButton {
      text: "大厅聊天  " + root.lobbyPlayerNum
      onClicked: chatPanel.visible ? chatPanel.close() : chatPanel.open()
      background: Rectangle { radius: 16; color: Config.selectedColor }
      Layout.preferredHeight: 32
      Rectangle {
        visible: root.unreadChat > 0
        anchors.right: parent.right
        width: 9; height: 9; radius: 5; color: "#e5484d"
      }
    }
    Label { text: "总在线  " + root.serverPlayerNum; font.pixelSize: Config.uiFontSize(13); color: Config.mutedColor }
    Item { Layout.fillWidth: true }

    Repeater {
      Layout.alignment: Qt.AlignVCenter
      model: ListModel {
        id: preferredButtonsModel
      }
      delegate: W.ButtonContent {
        text: Lua.tr(name)
        font.bold: true
        icon.source: iconUrl
        plainButton: true
        Layout.preferredHeight: 34
        backgroundColor: "transparent"

        onClicked: root.handleClickButton(model)
      }
    }

    W.ButtonContent {
      Layout.alignment: Qt.AlignVCenter
      plainButton: true
        Layout.preferredHeight: 34
        backgroundColor: "transparent"
      text: "更多"
      font.bold: true
      icon.source: Cpp.path + "/image/symbolic/categories/emoji-symbols-symbolic.svg"
      onClicked: {
        morePagesDrawer.open();
      }
    }

    Item { Layout.preferredWidth: 2 }
  }

  Drawer {
    id: morePagesDrawer
    width: 0.6 * Config.winWidth
    height: Config.winHeight
    interactive: mainStack.currentItem === root
    edge: Qt.RightEdge

    dim: false

    background: Rectangle {
      color: Config.glassColor
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: "transparent" }
        GradientStop { position: 0.2; color: Config.glassColor }
      }
    }

    Item {
      // 经典Popup要套壳个Item 烂QML
      id: moreManager
      property bool isManageMode: false

      width: parent.width / Config.winScale
      height: parent.height / Config.winScale
      scale: Config.winScale
      anchors.centerIn: parent

      ColumnLayout {
        height: parent.height - 20
        width: parent.width * 0.8 - 80//- 40 - 40
        anchors.right: parent.right
        anchors.rightMargin: 40

        ListView {
          id: morePagesListView
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true

          spacing: 16

          model: ListModel {
            id: morePagesModel
          }

          delegate: ColumnLayout {
            id: morePagesItem
            width: morePagesListView.width

            Label {
              text: Lua.tr(pkname)
              font.pixelSize: Config.uiFontSize(18)
              // font.bold: true
              textFormat: Text.RichText
              wrapMode: Text.WrapAnywhere
              Layout.fillWidth: true
            }

            Rectangle {
              Layout.fillWidth: true
              Layout.preferredHeight: 2
              color: Config.lineColor
              gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.4; color: Config.lineColor }
                GradientStop { position: 0.6; color: "transparent" }
              }
            }

            Item {
              Layout.preferredHeight: 4
            }

            Grid {
              rowSpacing: 8
              columnSpacing: 8
              columns: 3
              Layout.leftMargin: 2

              Repeater {
                model: pages
                delegate: W.ButtonContent {
                  text: Lua.tr(name)
                  font.bold: true
                  icon.source: iconUrl
                  width: morePagesItem.width / 3 - 8
                  plainButton: false

                  onClicked: {
                    if (moreManager.isManageMode) {
                      const idx = Config.preferredButtons.indexOf(name);
                      if (idx !== -1) {
                        Config.preferredButtons.splice(idx, 1);
                      } else {
                        Config.preferredButtons.unshift(name);
                        if (Config.preferredButtons.length > 5) {
                          Config.preferredButtons.pop();
                        }
                      }
                      Config.saveConf();
                      root.rearrangePreferred();
                    } else {
                      morePagesDrawer.close();
                      root.handleClickButton(model);
                    }
                  }

                  backgroundColor: {
                    if (moreManager.isManageMode && Config.preferredButtons.includes(name)) {
                      return "gold";
                    }
                    return "#E6E6E7";
                  }

                  Behavior on backgroundColor {
                    ColorAnimation { duration: 200 } }
                }
              }
            }
          }
        }

        Rectangle {
          Layout.fillWidth: true
          Layout.preferredHeight: 2
          color: Config.lineColor
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.4; color: "transparent" }
            GradientStop { position: 0.6; color: Config.lineColor }
          }
        }

        Item {
          Layout.preferredHeight: 4
        }

        W.ButtonContent {
          Layout.alignment: Qt.AlignRight
          Layout.preferredWidth: parent.width / 3 - 4
          text: moreManager.isManageMode ? "完成修改" : "添加到下方"
          font.bold: true
          icon.source: Cpp.path + "/image/symbolic/places/user-bookmarks-symbolic.svg"
          plainButton: false
          onClicked: {
            moreManager.isManageMode = !moreManager.isManageMode;
          }
        }
      }
    }
  }

  W.PopupLoader {
    id: lobby_drawer
    modal: true
    padding: 0
    width: Config.winWidth * 0.80
    height: Config.winHeight * 0.95
    anchors.centerIn: parent
  }

  function enterRoom(roomId, playerNum, capacity, pw) {
    Config.replaying = false;
    if (playerNum < capacity) {
      Config.observing = false;
      App.setBusy(true);
      Cpp.notifyServer("EnterRoom", [roomId, pw]);
    } else {
      Config.observing = true;
      App.setBusy(true);
      Cpp.notifyServer("ObserveRoom", [roomId, pw]);
    }
  }

  function observeRoomOnly(roomId, pw) {
    Config.replaying = false;
    Config.observing = true;
    App.setBusy(true);
    Cpp.notifyServer("ObserveRoom", [roomId, pw]);
  }

  Danmu {
    id: danmu
    width: parent.width
  }

  function addToChat(pid, raw: var, msg: var) {
    if (raw.type !== 1) return;
    msg = msg.replace(/\{emoji([0-9]+)\}/g,
      `<img src="${Cpp.path}/image/emoji/$1.png" height="24" width="24" />`);
    raw.msg = raw.msg.replace(/\{emoji([0-9]+)\}/g,
      `<img src="${Cpp.path}/image/emoji/$1.png" height="24" width="24" />`);
    if (!chatPanel.visible) root.unreadChat++;
    lobbyChat.append(msg);
    danmu.sendLog("<b>" + raw.userName + "</b>: " + raw.msg);
  }

  function sendDanmu(msg) {
    danmu.sendLog(msg);
    lobbyChat.append(msg);
  }

  function updateRoomList(sender, data: var) {
    roomModel.clear();
    data.forEach(room => {
      const [roomId, roomName, gameMode, playerNum, capacity, hasPassword,
        outdated] = room;
      if (filtering) { // 筛选
        const f = Config.preferredFilter;
        if ((f.name !== '' && !roomName.includes(f.name))
          || (f.id !== '' && !roomId.toString().includes(f.id))
          || (f.modes.length > 0 && !f.modes.includes(Lua.tr(gameMode)))
          || (f.full !== 2 &&
            (f.full === 0 ? playerNum < capacity : playerNum >= capacity))
          || (f.hasPassword !== 2 &&
            (f.hasPassword === 0 ? !hasPassword : hasPassword))
          // || (capacityList.length > 0 && !capacityList.includes(capacity))
        ) return;
      }
      roomModel.append({
        roomId, roomName, gameMode, playerNum, capacity,
        hasPassword, outdated,
      });
    });
    filtering = false;
  }

  function updatePlayerNum(sender, data) {
    const l = data[0];
    const s = data[1];
    lobbyPlayerNum = l;
    serverPlayerNum = s;
  }

  function handleEnterRoom(sender, data) {
    // jsonData: int capacity, int timeout, settings
    Config.roomCapacity = data[0];
    Config.roomTimeout = data[1] - 1;
    const roomSettings = data[2];
    Config.heg = String(roomSettings.gameMode || "").includes('heg_mode');

    let displayName = roomSettings.roomName;
    if (roomSettings.roomId !== undefined) {
      displayName += "[{id}]".replace("{id}", roomSettings.roomId);
    }
    Config.headerName = Lua.tr("Current room: %1").arg(displayName);
    Config.observing = !!roomSettings.isObserver;
    App.enterNewPage(Qt.createComponent("Fk.Pages.Common", "RoomPage"), {
      gameComponent: Qt.createComponent("Fk.Pages.Common", "WaitingRoom"),
    });
    App.setBusy(false);
  }

  Timer {
    id: quickAddRobotTimer
    interval: 500
    repeat: false
    onTriggered: {
      const num = Lua.call("GetCompNum") ?? {};
      const cur = num.curComp ?? 0;
      const needRobots = Math.max(1, num.minComp ?? 0) - cur;
      if (needRobots > 0) {
        for (let i = 0; i < needRobots; i++) {
          Cpp.notifyServer("AddRobot", "");
        }
      }
    }
  }

  function handleClickButton(data) {
    const { popup, qml } = data;
    const comp = Lua.createComponent(qml);
    if (!popup) {
      App.enterNewPage(comp);
    } else {
      lobby_drawer.sourceComponent = comp;
      lobby_drawer.open();
    }
  }

  function rearrangePreferred(){
    const preferredOrder = [];
    preferredButtonsModel.clear();
    for (let i = 0; i < morePagesModel.count; i++) {
      const v = morePagesModel.get(i);
      for (let j = 0; j < v.pages.count; j++) {
        const vp = v.pages.get(j);
        const vi = Config.preferredButtons.indexOf(vp.name)
        if (vi !== -1) {
          preferredOrder[vi] = vp;
        }
      }
    }
    for (const vp of preferredOrder) {
      preferredButtonsModel.append(vp);
    }
  }

  Component.onCompleted: {
    Lua.client = Lua.createProxy("ClientInstance");
    Lua.selfPlayer = Lua.createProxy("Self");
    Lua.fk = Lua.createProxy("Fk");

    addCallback(Command.UpdateRoomList, updateRoomList);
    addCallback(Command.UpdatePlayerNum, updatePlayerNum);

    addCallback(Command.EnterRoom, handleEnterRoom);

    const customPagesSpecs = Lua.fn(`function()
      local pkgs = table.map(table.filter(Fk.package_names, function(name)
        return Fk.packages[name].customPages ~= nil
      end), function(name)
        return {
          name = name,
          pages = Fk.packages[name].customPages
        }
      end)

      return pkgs
    end`)();

    customPagesSpecs.unshift({
      name: "default",
      pages: [
        {
          name: "Modes Overview",
          iconUrl: Cpp.path + "/image/symbolic/categories/applications-games-symbolic.svg",
          qml: {
            uri: "Fk.Pages.Common",
            name: "ModesOverview",
          }
        },
        {
          name: "Replay",
          iconUrl: Cpp.path + "/image/symbolic/categories/emoji-recent-symbolic.svg",
          qml: {
            uri: "Fk.Pages.Replay",
            name: "Replay",
          }
        },
        {
          name: "Settings",
          iconUrl: Cpp.path + "/image/symbolic/categories/applications-system-symbolic.svg",
          popup: true,
          qml: {
            uri: "Fk.Pages.Lobby",
            name: "EditProfile",
          }
        },
        {
          name: "About",
          iconUrl: Cpp.path + "/image/symbolic/actions/help-about-symbolic.svg",
          qml: {
            uri: "Fk.Pages.Common",
            name: "About",
          }
        },
      ],
    })

    for (const v of customPagesSpecs) {
      morePagesModel.append({
        pkname: v.name,
        pages: v.pages,
      });
    }
    rearrangePreferred();

    Db.tryInitModeSettings();

    Config.observing = false;
    Config.replaying = false;
    App.showToast(Lua.tr("$WelcomeToLobby"));
  }
}
