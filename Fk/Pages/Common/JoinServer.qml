// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Widgets as W

Item {
  id: root

  Rectangle { anchors.fill: parent; z: -10; color: Config.panelColor }
  anchors.fill: parent
  property var selectedServer: serverModel.get(serverList.currentIndex)

  readonly property string serverListUrl:
    "https://cdn.jsdelivr.net/gh/Qsgs-Fans/freekill-server-list@master/server-list.json"

  readonly property string hashApiUrl:
    "https://data.jsdelivr.com/v1/package/gh/Qsgs-Fans/freekill-server-list@master/flat"

  property var lastHashCheck: 0

  Timer {
    id: opTimer
    interval: 5000
  }

  Component {
    id: serverDelegate

    Rectangle {
      height: 82
      width: serverList.width / 2 - 8
      radius: 12
      color: GridView.isCurrentItem ? Config.selectedColor : Config.surfaceColor
      border.width: GridView.isCurrentItem ? 2 : 1
      border.color: GridView.isCurrentItem ? Config.accentColor : Config.lineColor

      RowLayout {
        anchors.fill: parent
        spacing: 16

        Item {}

        Image {
          id: serverIcon
          Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
          Layout.preferredHeight: 56
          Layout.preferredWidth: 56
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          source: {
            if (!favicon) return SkinBank.miscDir + "server_icon";
            if (favicon === "default") return AppPath + "/image/icon.png";
            return favicon;
          }
          onStatusChanged: {
            if (status === Image.Error) {
              source = SkinBank.miscDir + "server_icon";
            }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignLeft
            text: {
              if (name) return name;
              let a = addr;
              let p = port;
              if (p === 9527) p = 0;
              if (a.includes(":") && p) { // IPv6
                a = `[${a}]`;
              }
              if (p) {
                p = `:${p}`;
              } else {
                p = "";
              }
              return `${a}${p}`;
            }
            font.bold: true
            color: favicon ? Config.inkColor : Config.mutedColor
          }

          Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignLeft
            text: delay + " ms " + misMatchMsg
            textFormat: TextEdit.RichText
            color: {
              if (delay < 0) {
                return "gray";
              } else if (delay >= 0 && delay < 100) {
                return "green";
              } else if (delay >= 100 && delay < 500) {
                return "orange";
              } else {
                return "red";
              }
            }
          }
        }

        Text {
          text: online + "/<font size='1'>" + capacity + "</font>"
          font.pixelSize: 26
          color: favicon ? Config.inkColor : Config.mutedColor
        }

        Item {}
      }

      W.TapHandler {
        onTapped: {
          if (serverList.currentIndex === index) {
            serverList.currentIndex = -1;
          } else {
            serverList.currentIndex = index;
          }
        }
      }

      ToolButton {
        x: parent.width - 32
        y: parent.height / 2 - 8
        Layout.preferredWidth: 32
        Layout.preferredHeight: 32
        visible: !!favorite
        text: "⋮"
        onClicked: {
          if (menu.visible){
            menu.close();
          } else {
            menu.open();
          }
        }

        Menu {
          id: menu
          MenuItem {
            text: qsTr("Remove from Favorites")
            onTriggered: {
              removeFavorite(addr, port);
            }
          }
        }
      }

      ColumnLayout {
        x: 6
        height: parent.height
        Item { Layout.fillHeight: true }
        Image {
          Layout.preferredWidth: 24; Layout.preferredHeight: 23
          source: SkinBank.miscDir + "network_local"
          visible: lan
        }
        Image {
          Layout.preferredWidth: 24; Layout.preferredHeight: 23
          source: SkinBank.miscDir + "favorite"
          visible: favorite
        }
      }
    }
  }

  RowLayout {
    id: serverListBar
    height: childrenRect.height
    width: serverList.width
    Text {
      color: Config.inkColor
      text: qsTr("List of Favorites and Public Servers")
      font.pixelSize: 18
      x: 32; y: 8
    }
    Item { Layout.fillWidth: true }
    Button {
      text: qsTr("Refresh List")
      enabled: !opTimer.running
      onClicked: {
        opTimer.start();
        fetchPublicServerList();
        for (let i = 0; i < serverModel.count; i++) {
          const item = serverModel.get(i);
          if (!item.favorite && !item.lan) break;
          item.delayBegin = (new Date).getTime();
          Backend.getServerInfo(item.addr, item.port);
        }
      }
    }

    Button {
      text: qsTr("Detect LAN")
      enabled: !opTimer.running
      onClicked: {
        opTimer.start();
        Backend.detectServer();
      }
    }

    Button {
      text: qsTr("Go Back")
      onClicked: serverDialog.hide();
    }
  }

  Rectangle {
    anchors.fill: serverPanel
    anchors.margins: -10
    radius: 16
    color: Config.surfaceColor
    border.color: Config.lineColor
  }

  ColumnLayout {
    id: serverPanel
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 20
    height: parent.height - 40
    width: 364
    TextField {
      id: addressEdit
      maximumLength: 64
      Layout.fillWidth: true
      placeholderText: qsTr("Server Address")
      text: selectedServer?.addr ?? ""
    }
    TextField {
      id: portEdit
      maximumLength: 6
      Layout.fillWidth: true
      placeholderText: qsTr("Port")
      text: selectedServer?.port ?? ""
    }
    Flickable {
      Layout.fillHeight: true
      Layout.fillWidth: true
      contentHeight: descText.height
      clip: true
      Text {
        id: descText
        color: Config.inkColor
        width: parent.width
        text: selectedServer?.description ?? ""
        wrapMode: Text.WrapAnywhere
        font.pixelSize: 18
      }
    }
    RowLayout {
      Layout.fillWidth: true
      TextField {
        id: usernameEdit
        maximumLength: 32
        Layout.fillWidth: true
        placeholderText: qsTr("Username")
        text: selectedServer?.username ?? ""
      }
      TextField {
        id: passwordEdit
        maximumLength: 32
        Layout.fillWidth: true
        placeholderText: qsTr("Password")
        passwordCharacter: "*"
        echoMode: TextInput.Password
        text: selectedServer?.password ?? ""
      }
    }
    Button {
      text: qsTr("LOGIN (Auto-registration)")
      Layout.fillWidth: true
      enabled: !!(addressEdit.text && portEdit.text &&
        usernameEdit.text && passwordEdit.text)
      onClicked: {
        const _addr = addressEdit.text;
        const _port = parseInt(portEdit.text);
        const _username = usernameEdit.text;
        const _password = passwordEdit.text;
        Config.screenName = _username;
        Config.password = _password;
        App.setBusy(true);
        Config.serverAddr = _addr;
        Config.serverPort = _port;
        let name = selectedServer?.name;
        if (_addr !== selectedServer?.addr || _port !== selectedServer?.port) {
          name = "";
        }
        addFavorite(Config.serverAddr, Config.serverPort, name,
          Config.screenName, Config.password);

        Backend.joinServer(_addr, _port);
        ClientInstance.setLoginInfo(Config.screenName, Config.password);
      }
    }
    Button {
      text: qsTr("Remove from Favorites")
      Layout.fillWidth: true
      visible: false // !!(selectedServer?.favorite) // 暂时禁用
      onClicked: {
        removeFavorite(selectedServer.addr, selectedServer.port);
      }
    }
  }

  GridView {
    id: serverList
    height: parent.height - 16 - serverListBar.height
    width: parent.width - 48 - serverPanel.width
    anchors.top: serverListBar.bottom
    anchors.left: parent.left
    anchors.margins: 8
    model: ListModel { id: serverModel }
    delegate: serverDelegate
    cellHeight: 82 + 8
    cellWidth: serverList.width / 2
    clip: true
    highlight: Rectangle {
      color: Config.selectedColor; radius: 5
      // border.color: "black"; border.width: 2
    }
    currentIndex: -1
  }

  function addFavorite(addr, port, name, username, password) {
    const newItem = Config.addFavorite(addr, port, name, username, password);
    if (!newItem) {
      for (let i = 0; i < serverModel.count; i++) {
        const s = serverModel.get(i);
        if (s.addr === addr && s.port === port && s.favorite) {
          s.name = name;
          s.username = username;
          s.password = password;
          return;
        }
      }
    }
    serverModel.insert(0, {
      addr, port, name, username, password,
      misMatchMsg: "",
      description: qsTr("Server not up"),
      online: "?",
      capacity: "??",
      favicon: "",
      delayBegin: (new Date).getTime(),
      delay: -1,
      favorite: true,
      lan: false,
    });
    Backend.getServerInfo(addr, port);
  }

  function removeFavorite(addr, port) {
    Config.removeFavorite(addr, port);
    for (let i = 0; i < serverModel.count; i++) {
      const s = serverModel.get(i);
      if (s.addr === addr && s.port === port && s.favorite) {
        serverModel.remove(i);
        serverList.currentIndex = -1;
        return;
      }
    }
  }

  function addLANServer(addr) {
    const port = 9527;
    if (Config.findFavorite(addr, port)) return;
    for (let i = 0; i < serverModel.count; i++) {
      const s = serverModel.get(i);
      if (s.addr === addr && s.port === port && s.lan) {
        s.delayBegin = (new Date).getTime();
        Backend.getServerInfo(addr, port);
        return;
      }
      if (!s.lan && !s.favorite) break;
    }
    serverModel.insert(0, {
      addr, port,
      name: "",
      username: "",
      password: "",
      misMatchMsg: "",
      description: qsTr("Server not up"),
      online: "?",
      capacity: "??",
      favicon: "",
      delayBegin: (new Date).getTime(),
      delay: -1,
      favorite: false,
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
        if (ver.endsWith("+")) {
          const [x, y, z] = FkVersion.split('.').map(Number);
          const requiredVersionClean = ver.slice(0, -1);
          const [x2, y2, z2] = requiredVersionClean.split('.').map(Number);

          // 离散数学这一块
          let ok = ((x > x2) || (x == x2 && y > y2) || (x == x2 && y == y2 && z >= z2));

          if (ok) {
            item.misMatchMsg = qsTr("@VersionMatch").arg(ver);
          } else {
            item.misMatchMsg = qsTr("@VersionMismatch").arg(ver);
          }
        } else if (FkVersion !== ver) {
          item.misMatchMsg = qsTr("@VersionMismatch").arg(ver);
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
        description: qsTr("Server not up"),
        online: "?",
        capacity: "??",
        favicon: "",
        delayBegin: (new Date).getTime(),
        delay: -1,
        favorite: !!server.password,
        lan: false,
      });
      Backend.getServerInfo(addr, port);
    }
  }

  function applyPublicServerList(list) {
    let selAddr, selPort;
    if (serverList.currentIndex >= 0) {
      const sel = serverModel.get(serverList.currentIndex);
      if (sel) { selAddr = sel.addr; selPort = sel.port; }
    }
    for (let i = serverModel.count - 1; i >= 0; i--) {
      const s = serverModel.get(i);
      if (!s.favorite && !s.lan) serverModel.remove(i);
    }
    appendServers(list);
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

  function fetchRemoteHash(callback) {
    const xhr = new XMLHttpRequest();
    xhr.open("GET", hashApiUrl);
    xhr.onreadystatechange = function() {
      if (xhr.readyState !== XMLHttpRequest.DONE) return;
      if (xhr.status !== 200) { callback(null); return; }
      try {
        const data = JSON.parse(xhr.responseText);
        for (const f of (data.files ?? [])) {
          if (f.name === "/server-list.json") { callback(f.hash ?? null); return; }
        }
      } catch (e) {}
      callback(null);
    };
    xhr.send();
  }

  function checkServerListUpdate() {
    const now = Date.now();
    if (now - lastHashCheck < 1200000) return;
    lastHashCheck = now;
    fetchRemoteHash(function(remoteHash) {
      if (!remoteHash) return;
      if (remoteHash === readCache("hash")) return;
      fetchPublicServerList(remoteHash);
    });
  }

  function fetchPublicServerList(remoteHash) {
    if (remoteHash === undefined) {
      fetchRemoteHash(function(h) { fetchPublicServerList(h ?? ""); });
      return;
    }
    const xhr = new XMLHttpRequest();
    xhr.open("GET", serverListUrl + "?t=" + Date.now());
    xhr.onreadystatechange = function() {
      if (xhr.readyState !== XMLHttpRequest.DONE) return;
      if (xhr.status !== 200) return;
      let list;
      try {
        list = JSON.parse(xhr.responseText);
      } catch (e) {
        return;
      }
      if (list instanceof Array) {
        applyPublicServerList(list);
        writeCache("json", xhr.responseText);
        if (remoteHash) writeCache("hash", remoteHash);
        Config.saveConf();
      }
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
    checkServerListUpdate();
  }
}
