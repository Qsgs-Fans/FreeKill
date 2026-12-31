// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Widgets as W

Item {
  id: root

  anchors.fill: parent
  property var selectedServer: serverList.currentIndex >= 0 ? serverModel.get(serverList.currentIndex) : undefined
  property string editorServerKey: ""
  property bool refreshingServerList: false

  readonly property var emblemPalettes: [
    ["#3E5E8E", "#1B2C48"],
    ["#B06A8A", "#4A2B45"],
    ["#3D7A6E", "#173A36"],
    ["#8A6A3E", "#3C2C18"],
    ["#5A7FB0", "#22344F"],
    ["#7A8A3E", "#333C18"],
    ["#A05A8A", "#40243A"],
    ["#9A5A4A", "#3C221C"]
  ]

  onSelectedServerChanged: if (!refreshingServerList) updateServerEditor()

  function finishInput() {
    Qt.inputMethod.commit();
    root.forceActiveFocus(Qt.OtherFocusReason);
    Qt.inputMethod.hide();
  }

  function updateServerEditor() {
    const server = selectedServer;
    const key = server ? JSON.stringify([server.addr, server.port]) : "";
    if (key === editorServerKey) return;
    finishInput();
    editorServerKey = key;
    addressEdit.text = server?.addr ?? "";
    portEdit.text = server ? String(server.port) : "9527";
    usernameEdit.text = server?.username || Config.screenName || "";
    passwordEdit.text = server?.password || "";
  }

  function formatServerTitle(name, addr, port) {
    if (name && name.length > 0) return name;
    if (!addr) return "自定义服务器";
    let a = addr;
    let p = Number(port) || 0;
    if (p === 9527) p = 0;
    if (a.includes(":") && p) a = "[" + a + "]";
    return p ? (a + ":" + p) : a;
  }

  function emblemPair(seedStr) {
    const str = String(seedStr || "");
    let hash = 0;
    for (let i = 0; i < str.length; i++) {
      hash = ((hash << 5) - hash + str.charCodeAt(i)) | 0;
    }
    return emblemPalettes[Math.abs(hash) % emblemPalettes.length];
  }

  function emblemChar(name, addr) {
    const s = String(name || "").trim();
    for (const ch of s) {
      if (!/[\s【】\[\]()（）·\-_]/.test(ch)) return ch.toUpperCase();
    }
    return addr ? String(addr).charAt(0).toUpperCase() : "服";
  }

  function doLogin() {
    if (!(addressEdit.text && portEdit.text && usernameEdit.text && passwordEdit.text)) return;
    root.finishInput();
    const _addr = addressEdit.text.trim();
    const _port = parseInt(portEdit.text);
    if (!_addr || isNaN(_port) || _port <= 0) return;
    const _username = usernameEdit.text;
    const _password = passwordEdit.text;
    Config.screenName = _username;
    Config.password = _password;
    App.setBusy(true);
    Config.serverAddr = _addr;
    Config.serverPort = _port;
    Config.consoleStartRequested = false;
    let name = selectedServer?.name ?? "";
    if (_addr !== selectedServer?.addr || _port !== selectedServer?.port) {
      name = "";
    }
    addFavorite(Config.serverAddr, Config.serverPort, name,
      Config.screenName, Config.password);

    Backend.joinServer(_addr, _port);
    ClientInstance.setLoginInfo(Config.screenName, Config.password);
  }

  readonly property string serverListUrl:
    "https://cnb.cool/chenshuzhiyi/freekill-server-list/-/git/raw/master/server-list.json"

  Timer {
    id: opTimer
    interval: 4000
  }

  W.SceneCanvas {
    anchors.fill: parent
  }

  W.TopAppBar {
    id: topBar
    showBack: true
    title: qsTr("Join Server")
    subtitle: "选择服务器并登录"
    onBackClicked: {
      root.finishInput();
      if (typeof serverDialog !== "undefined" && serverDialog && serverDialog.hide) {
        serverDialog.hide();
      } else {
        App.quitPage();
      }
    }

    W.MButton {
      size: "sm"
      variant: "ghost"
      iconName: "refresh"
      text: qsTr("Refresh List")
      enabled: !opTimer.running
      onClicked: {
        opTimer.start();
        root.fetchPublicServerList();
        for (let i = 0; i < serverModel.count; i++) {
          const item = serverModel.get(i);
          item.delayBegin = (new Date).getTime();
          Backend.getServerInfo(item.addr, item.port);
        }
      }
    }

    W.MButton {
      size: "sm"
      variant: "ghost"
      iconName: "wifi"
      text: qsTr("Detect LAN")
      enabled: !opTimer.running
      onClicked: {
        opTimer.start();
        Backend.detectServer();
      }
    }
  }

  RowLayout {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: topBar.bottom
    anchors.bottom: parent.bottom
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    anchors.topMargin: 10
    anchors.bottomMargin: 14
    spacing: 12

    // Left: Server 2-column grid panel
    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
          Layout.fillWidth: true
          Layout.topMargin: 12
          Layout.leftMargin: 14
          Layout.rightMargin: 14
          Layout.bottomMargin: 8
          spacing: 8

          Text {
            text: qsTr("List of Favorites and Public Servers")
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(15)
            font.weight: Font.DemiBold
          }

          Text {
            text: "共 " + serverModel.count + " 个 · 绿色为版本兼容"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }

          Item { Layout.fillWidth: true }
        }

        GridView {
          id: serverList
          Layout.fillWidth: true
          Layout.fillHeight: true
          Layout.leftMargin: 14
          Layout.rightMargin: 8
          Layout.bottomMargin: 10
          clip: true
          model: ListModel { id: serverModel }
          cellWidth: Math.floor((width - 6) / 2)
          cellHeight: 90
          currentIndex: serverModel.count > 0 ? 0 : -1
          ScrollBar.vertical: W.CommonScrollBar {}

          delegate: Item {
            id: cardWrap
            required property int index
            required property string addr
            required property int port
            required property string name
            required property string username
            required property string password
            required property string misMatchMsg
            required property string verStr
            required property int verState
            required property string description
            required property string online
            required property string capacity
            required property string favicon
            required property int delay
            required property bool favorite
            required property bool lan

            width: serverList.cellWidth
            height: serverList.cellHeight

            readonly property bool selected: serverList.currentIndex === index
            readonly property var pair: root.emblemPair(name || addr)
            readonly property int onlineNum: parseInt(online) || 0
            readonly property int capNum: parseInt(capacity) || 0
            readonly property real pct: capNum > 0 ? Math.min(1.0, Math.max(0, onlineNum / capNum)) : 0

            Rectangle {
              id: srvCard
              anchors.fill: parent
              anchors.rightMargin: 8
              anchors.bottomMargin: 8
              radius: 12
              color: cardWrap.selected
                   ? (Config.darkMode ? Qt.tint(Config.surfaceColor, Qt.alpha(Config.primaryColor, 0.14)) : "#FFFDF8")
                   : (cardHover.hovered ? (Config.darkMode ? Qt.lighter(Config.surfaceColor, 1.05) : "#FCFBF8") : Config.surfaceColor)
              border.width: cardWrap.selected ? 1.5 : 1
              border.color: cardWrap.selected ? Config.primaryColor
                          : (cardHover.hovered ? Config.outlineColor : Config.outlineVariantColor)

              HoverHandler { id: cardHover }

              W.TapHandler {
                onTapped: serverList.currentIndex = cardWrap.index
              }

              RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                // Server emblem / custom favicon
                Rectangle {
                  Layout.preferredWidth: 44
                  Layout.preferredHeight: 44
                  radius: 12
                  clip: true
                  gradient: Gradient {
                    GradientStop { position: 0.0; color: cardWrap.pair[0] }
                    GradientStop { position: 1.0; color: cardWrap.pair[1] }
                  }

                  Text {
                    anchors.centerIn: parent
                    visible: !favImg.visible || favImg.status !== Image.Ready
                    text: root.emblemChar(cardWrap.name, cardWrap.addr)
                    color: "#FFFFFF"
                    font.family: Config.fontBody
                    font.pixelSize: Config.uiFontSize(18)
                    font.weight: Font.Bold
                  }

                  Image {
                    id: favImg
                    anchors.fill: parent
                    anchors.margins: 2
                    visible: cardWrap.favicon !== "" && cardWrap.favicon !== "default"
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    source: visible ? cardWrap.favicon : ""
                  }
                }

                // Server name + ping & version row
                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: 4

                  RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Text {
                      Layout.fillWidth: true
                      text: root.formatServerTitle(cardWrap.name, cardWrap.addr, cardWrap.port)
                      color: Config.surfaceTextColor
                      font.family: Config.fontBody
                      font.pixelSize: Config.uiFontSize(14)
                      font.weight: Font.DemiBold
                      elide: Text.ElideRight
                    }

                    W.MTag {
                      visible: cardWrap.lan
                      tone: "sky"
                      text: "LAN"
                    }
                  }

                  RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                      text: cardWrap.delay >= 0 ? (cardWrap.delay + " ms") : "离线"
                      color: cardWrap.delay < 0 ? Config.surfaceFaintTextColor
                           : (cardWrap.delay < 120 ? Config.successColor
                              : (cardWrap.delay < 380 ? Config.warnColor : Config.errorColor))
                      font.family: Config.fontMono
                      font.pixelSize: Config.uiFontSize(12)
                    }

                    Text {
                      visible: cardWrap.verStr !== ""
                      text: (cardWrap.verState === 1 ? "✔ " : (cardWrap.verState === 2 ? "!! " : "")) + "v" + cardWrap.verStr
                      color: cardWrap.verState === 1 ? Config.successColor
                           : (cardWrap.verState === 2 ? Config.errorColor : Config.surfaceFaintTextColor)
                      font.family: Config.fontMono
                      font.pixelSize: Config.uiFontSize(12)
                      font.weight: Font.Medium
                      elide: Text.ElideRight
                      Layout.fillWidth: true
                    }
                  }
                }

                // Right online count + capacity bar
                ColumnLayout {
                  Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                  Layout.topMargin: 8
                  spacing: 6

                  RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 1

                    Text {
                      text: cardWrap.online
                      color: Config.surfaceTextColor
                      font.family: Config.fontMono
                      font.pixelSize: Config.uiFontSize(16)
                      font.weight: Font.DemiBold
                    }

                    Text {
                      text: "/" + cardWrap.capacity
                      color: Config.surfaceFaintTextColor
                      font.family: Config.fontMono
                      font.pixelSize: 11
                    }
                  }

                  Rectangle {
                    Layout.alignment: Qt.AlignRight
                    width: 54
                    height: 4
                    radius: 2
                    color: Qt.alpha(Config.surfaceTextColor, 0.10)

                    Rectangle {
                      width: parent.width * cardWrap.pct
                      height: parent.height
                      radius: 2
                      color: cardWrap.pct >= 0.98 ? Config.errorColor : Config.primaryColor
                    }
                  }
                }
              }

              // Top-right favorite star toggle
              Item {
                width: 24
                height: 24
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 3
                anchors.rightMargin: 4

                W.UiIcon {
                  anchors.centerIn: parent
                  name: cardWrap.favorite ? "starFill" : "star"
                  size: 13
                  iconColor: cardWrap.favorite ? Config.primaryColor : Config.surfaceFaintTextColor
                  opacity: cardWrap.favorite || favMouse.containsMouse ? 1.0 : 0.45
                }

                MouseArea {
                  id: favMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: {
                    if (cardWrap.favorite) {
                      root.removeFavorite(cardWrap.addr, cardWrap.port);
                    } else {
                      root.addFavorite(cardWrap.addr, cardWrap.port, cardWrap.name,
                        cardWrap.username || Config.screenName, cardWrap.password || "");
                    }
                  }
                }
              }
            }
          }
        }
      }
    }

    // Right: 388px selected server detail & login card
    Rectangle {
      Layout.preferredWidth: 388
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16
        anchors.bottomMargin: 14
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 10

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.selectedServer
                ? root.formatServerTitle(root.selectedServer.name, root.selectedServer.addr, root.selectedServer.port)
                : (addressEdit.text ? root.formatServerTitle("", addressEdit.text, portEdit.text) : "连接服务器")
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: 19
            font.weight: Font.Bold
            elide: Text.ElideRight
          }

          W.MButton {
            visible: !!root.selectedServer
            size: "xs"
            variant: root.selectedServer?.favorite ? "outline-gold" : "default"
            iconName: root.selectedServer?.favorite ? "starFill" : "star"
            text: root.selectedServer?.favorite ? "已收藏" : "收藏"
            onClicked: {
              const s = root.selectedServer;
              if (!s) return;
              if (s.favorite) {
                root.removeFavorite(s.addr, s.port);
              } else {
                root.addFavorite(s.addr, s.port, s.name, usernameEdit.text, passwordEdit.text);
              }
            }
          }
        }

        RowLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: 10

          Text {
            Layout.minimumWidth: 0
            elide: Text.ElideRight
            readonly property int d: root.selectedServer?.delay ?? -1
            text: d >= 0 ? (d + " ms") : "直连模式"
            color: d >= 0 ? (d < 120 ? Config.successColor : Config.warnColor) : Config.surfaceFaintTextColor
            font.family: Config.fontMono
            font.pixelSize: Config.uiFontSize(12)
            font.weight: Font.DemiBold
          }

          Text {
            Layout.minimumWidth: 0
            elide: Text.ElideRight
            visible: !!root.selectedServer
            text: (root.selectedServer?.online ?? "?") + " / " + (root.selectedServer?.capacity ?? "??") + " 在线"
            color: Config.surfaceVarTextColor
            font.family: Config.fontMono
            font.pixelSize: Config.uiFontSize(12)
          }

          Text {
            Layout.minimumWidth: 0
            elide: Text.ElideRight
            visible: !!(root.selectedServer && root.selectedServer.verStr)
            Layout.fillWidth: true
            text: "v" + (root.selectedServer?.verStr ?? "") +
                  ((root.selectedServer?.verState ?? 0) === 1 ? " 兼容" : ((root.selectedServer?.verState ?? 0) === 2 ? " 不匹配" : ""))
            color: (root.selectedServer?.verState ?? 0) === 1 ? Config.successColor
                 : ((root.selectedServer?.verState ?? 0) === 2 ? Config.errorColor : Config.surfaceFaintTextColor)
            font.family: Config.fontMono
            font.pixelSize: Config.uiFontSize(12)
            font.weight: Font.DemiBold
          }
        }

        // Scrollable MOTD box
        Rectangle {
          Layout.fillWidth: true
          Layout.fillHeight: true
          radius: 8
          color: Config.surface2Color
          border.width: 1
          border.color: Config.outlineVariantColor

          Flickable {
            id: motdFlick
            anchors.fill: parent
            anchors.margins: 10
            contentWidth: width
            contentHeight: descText.implicitHeight
            clip: true
            ScrollBar.vertical: W.CommonScrollBar {}

            Text {
              id: descText
              width: motdFlick.width - 6
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              lineHeight: 1.65
              wrapMode: Text.WrapAnywhere
              text: (root.selectedServer && root.selectedServer.description)
                  ? root.selectedServer.description
                  : "输入服务器地址、端口以及账号密码即可登录。\n首次进入新服务器时将自动使用所填用户名与密码完成注册。"
            }
          }
        }

        // Form fields (Address + 92px Port, Username + Password)
        GridLayout {
          Layout.fillWidth: true
          columns: 2
          columnSpacing: 8
          rowSpacing: 8

          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 3
            Text {
              text: qsTr("Server Address")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
            }
            W.MTextField {
              id: addressEdit
              objectName: "serverAddressInput"
              small: true
              maximumLength: 64
              Layout.minimumWidth: 0
              Layout.fillWidth: true
              placeholderText: "例如 127.0.0.1"
              EnterKey.type: Qt.EnterKeyDone
              onAccepted: root.finishInput()
            }
          }

          ColumnLayout {
            Layout.preferredWidth: 92
            spacing: 3
            Text {
              text: qsTr("Port")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
            }
            W.MTextField {
              id: portEdit
              objectName: "serverPortInput"
              small: true
              mono: true
              maximumLength: 6
              Layout.preferredWidth: 92
              placeholderText: "9527"
              EnterKey.type: Qt.EnterKeyDone
              onAccepted: root.finishInput()
            }
          }
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 3
            Text {
              text: qsTr("Username")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
            }
            W.MTextField {
              id: usernameEdit
              objectName: "serverUsernameInput"
              small: true
              maximumLength: 32
              Layout.minimumWidth: 0
              Layout.fillWidth: true
              placeholderText: qsTr("Username")
              EnterKey.type: Qt.EnterKeyDone
              onAccepted: root.finishInput()
            }
          }

          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 3
            Text {
              text: qsTr("Password")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
            }
            W.MTextField {
              id: passwordEdit
              objectName: "serverPasswordInput"
              small: true
              maximumLength: 32
              Layout.minimumWidth: 0
              Layout.fillWidth: true
              placeholderText: qsTr("Password")
              passwordCharacter: "•"
              echoMode: TextInput.Password
              EnterKey.type: Qt.EnterKeyGo
              onAccepted: root.doLogin()
            }
          }
        }

        W.MButton {
          Layout.fillWidth: true
          Layout.topMargin: 2
          size: "lg"
          variant: "gold"
          iconName: "server"
          text: "登录"
          trailingHint: "首次登录自动注册"
          enabled: !!(addressEdit.text && portEdit.text && usernameEdit.text && passwordEdit.text)
          onClicked: root.doLogin()
        }
      }
    }
  }

  function addFavorite(addr, port, name, username, password) {
    Config.addFavorite(addr, port, name, username, password);
    for (let i = 0; i < serverModel.count; i++) {
      const s = serverModel.get(i);
      if (s.addr === addr && s.port === port) {
        if (name) s.name = name;
        s.username = username;
        s.password = password;
        s.favorite = true;
        if (i !== 0) {
          serverModel.move(i, 0, 1);
          serverList.currentIndex = 0;
        }
        return;
      }
    }
    serverModel.insert(0, {
      addr, port,
      name: name || "",
      username: username || "",
      password: password || "",
      misMatchMsg: "",
      verStr: "",
      verState: 0,
      description: qsTr("Server not up"),
      online: "?",
      capacity: "??",
      favicon: "",
      delayBegin: (new Date).getTime(),
      delay: -1,
      favorite: true,
      keepInList: false,
      lan: false,
    });
    serverList.currentIndex = 0;
    Backend.getServerInfo(addr, port);
  }

  function favoriteCount() {
    let count = 0;
    while (count < serverModel.count && serverModel.get(count).favorite) ++count;
    return count;
  }

  function removeFavorite(addr, port) {
    Config.removeFavorite(addr, port);
    for (let i = 0; i < serverModel.count; i++) {
      const s = serverModel.get(i);
      if (s.addr === addr && s.port === port && s.favorite) {
        const dest = favoriteCount() - 1;
        // 保留卡片和当前选中项，清除收藏保存的登录信息。
        s.favorite = false;
        s.username = "";
        s.password = "";
        s.keepInList = true;
        if (i !== dest) serverModel.move(i, dest, 1);
        return;
      }
    }
  }

  function addLANServer(addr) {
    const port = 9527;
    if (Config.findFavorite(addr, port)) return;
    for (let i = 0; i < serverModel.count; i++) {
      const s = serverModel.get(i);
      if (s.addr === addr && s.port === port) {
        s.lan = true;
        s.delayBegin = (new Date).getTime();
        Backend.getServerInfo(addr, port);
        return;
      }
    }
    serverModel.insert(favoriteCount(), {
      addr, port,
      name: "",
      username: "",
      password: "",
      misMatchMsg: "",
      verStr: "",
      verState: 0,
      description: qsTr("Server not up"),
      online: "?",
      capacity: "??",
      favicon: "",
      delayBegin: (new Date).getTime(),
      delay: -1,
      favorite: false,
      keepInList: false,
      lan: true,
    });
    Backend.getServerInfo(addr, port);
  }

  function updateServerDetail(addr, port, data) {
    const [ver, icon, desc, capacity, count] = data;
    for (let i = 0; i < serverModel.count; i++) {
      const item = serverModel.get(i);
      const ip = item.addr;
      const itemPort = item.port;
      if (addr === ip && port == itemPort) {
        const ms = (new Date).getTime();
        item.misMatchMsg = "";
        item.verStr = String(ver || "");
        item.verState = 1;
        if (ver.endsWith("+")) {
          const [x, y, z] = FkVersion.split('.').map(Number);
          const requiredVersionClean = ver.slice(0, -1);
          const [x2, y2, z2] = requiredVersionClean.split('.').map(Number);
          const ok = ((x > x2) || (x == x2 && y > y2) || (x == x2 && y == y2 && z >= z2));
          if (ok) {
            item.misMatchMsg = qsTr("@VersionMatch").arg(ver);
            item.verState = 1;
          } else {
            item.misMatchMsg = qsTr("@VersionMismatch").arg(ver);
            item.verState = 2;
          }
        } else if (FkVersion !== ver) {
          item.misMatchMsg = qsTr("@VersionMismatch").arg(ver);
          item.verState = 2;
        }

        item.delay = ms - item.delayBegin;
        item.description = desc;
        item.favicon = icon;
        item.online = count.toString();
        item.capacity = capacity.toString();
        return;
      }
    }
  }

  function appendServers(list) {
    if (!(list instanceof Array)) return;
    for (const server of list) {
      const addr = server.addr ?? "";
      const port = server.port ?? 0;
      if (!addr || port <= 0) continue;
      let exists = false;
      for (let i = 0; i < serverModel.count; i++) {
        const s = serverModel.get(i);
        if (s.addr === addr && s.port === port) {
          exists = true;
          break;
        }
      }
      if (exists) continue;
      serverModel.append({
        addr, port,
        name: server.name ?? "",
        username: server.username ?? "",
        password: server.password ?? "",
        misMatchMsg: "",
        verStr: "",
        verState: 0,
        description: qsTr("Server not up"),
        online: "?",
        capacity: "??",
        favicon: "",
        delayBegin: (new Date).getTime(),
        delay: -1,
        favorite: !!Config.findFavorite(addr, port),
        keepInList: false,
        lan: false,
      });
      Backend.getServerInfo(addr, port);
    }
  }

  function dedupeServers() {
    const seen = new Set();
    for (let i = serverModel.count - 1; i >= 0; i--) {
      const s = serverModel.get(i);
      const key = s.addr + "/" + s.port;
      if (seen.has(key)) {
        serverModel.remove(i);
      } else {
        seen.add(key);
      }
    }
  }

  function applyPublicServerList(list) {
    let selAddr, selPort;
    if (serverList.currentIndex >= 0) {
      const sel = serverModel.get(serverList.currentIndex);
      if (sel) { selAddr = sel.addr; selPort = sel.port; }
    }
    refreshingServerList = true;
    try {
      for (let i = serverModel.count - 1; i >= 0; i--) {
        const s = serverModel.get(i);
        if (!s.favorite && !s.lan && !s.keepInList) serverModel.remove(i);
      }
      appendServers(list);
      dedupeServers();
      if (selAddr !== undefined) {
        serverList.currentIndex = -1;
        for (let i = 0; i < serverModel.count; i++) {
          const s = serverModel.get(i);
          if (s.addr === selAddr && s.port === selPort) {
            serverList.currentIndex = i;
            break;
          }
        }
      }
      if (serverList.currentIndex < 0 && serverModel.count > 0) {
        serverList.currentIndex = 0;
      }
    } finally {
      refreshingServerList = false;
      updateServerEditor();
    }
  }

  function readCache(key) {
    const c = Config.conf?.serverListCache;
    return (c && c[key] !== undefined) ? c[key] : null;
  }

  function writeCache(key, value) {
    if (!Config.conf) return;
    if (!Config.conf.serverListCache) Config.conf.serverListCache = {};
    Config.conf.serverListCache[key] = value;
  }

  function fetchPublicServerList() {
    const etag = readCache("etag");
    const xhr = new XMLHttpRequest();
    xhr.open("GET", serverListUrl);
    if (etag) xhr.setRequestHeader("If-None-Match", etag);
    xhr.onreadystatechange = function() {
      if (xhr.readyState !== XMLHttpRequest.DONE) return;
      const status = xhr.status;
      const cachedJson = readCache("json");
      if (status !== 200 || cachedJson === xhr.responseText) {
        if (cachedJson) {
          try { applyPublicServerList(JSON.parse(cachedJson)); } catch (e) {}
        }
        return;
      }
      let list;
      try {
        list = JSON.parse(xhr.responseText);
      } catch (e) {
        return;
      }
      if (!(list instanceof Array)) return;
      applyPublicServerList(list);
      writeCache("json", xhr.responseText);
      let newEtag = "";
      try {
        const headers = xhr.getAllResponseHeaders();
        for (const line of headers.split("\n")) {
          const idx = line.indexOf(":");
          if (idx < 0) continue;
          const name = line.slice(0, idx).trim().toLowerCase();
          if (name === "etag") {
            newEtag = line.slice(idx + 1).trim();
            break;
          }
        }
      } catch (e) {}
      if (newEtag) writeCache("etag", newEtag);
      Config.saveConf();
    };
    xhr.send();
  }

  function loadConfig() {
    if (serverModel.count === 0) {
      appendServers(Config.favoriteServers);
      let list = null;
      const cachedJson = readCache("json");
      if (cachedJson) {
        try { list = JSON.parse(cachedJson); } catch (e) {}
      }
      if (!(list instanceof Array)) {
        try {
          list = JSON.parse(Backend.getPublicServerList());
        } catch (e) {
          list = [];
        }
        if (!(list instanceof Array)) list = [];
      }
      appendServers(list);
    }
    dedupeServers();
    if (serverList.currentIndex < 0 && serverModel.count > 0) {
      serverList.currentIndex = 0;
    }
    updateServerEditor();
    fetchPublicServerList();
  }
}
