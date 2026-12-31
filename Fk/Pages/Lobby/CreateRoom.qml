// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W
import LunarLtk

Item {
  id: root
  anchors.fill: parent
  property bool isChangeRoom: false
  property var config: ({})

  signal finish()

  readonly property var navItems: [
    { name: "General Settings", icon: "sliders" },
    { name: "Game Mode Select", icon: "gamepad" },
    { name: "Game Settings", icon: "settings" },
    { name: "Mode Settings", icon: "flag" },
    { name: "Package Settings", icon: "box" },
    { name: "Ban General Settings", icon: "ban" },
    { name: "Ban Card Settings", icon: "shield" }
  ]

  property int currentTab: 0
  readonly property bool lunarMode: boardgameSettings.configName === "lunarltk"
  readonly property bool hasGenerals: lunarMode && Ltk.getAllGeneralPack().some(
    name => !Config.serverHiddenPacks.includes(name))
  readonly property bool hasBannableCards: lunarMode && Ltk.getAllCardPack().some(
    name => !Config.serverHiddenPacks.includes(name))

  // 仅顺序翻页跳过空分类，左侧导航保留全部入口。
  readonly property int nextTab: {
    const available = [
      true, true, boardgameSettings.hasOptions, gameModeSettings.hasOptions,
      lunarMode && packageSettings.hasPacks, hasGenerals, hasBannableCards
    ];
    return available.findIndex((enabled, index) => index > currentTab && enabled);
  }

  W.SceneCanvas {
    anchors.fill: parent
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    hoverEnabled: true
    onWheel: wheel => wheel.accepted = true
  }

  W.TopAppBar {
    id: topBar
    showBack: true
    title: root.isChangeRoom ? "房间配置" : Lua.tr("Create Room")
    subtitle: root.isChangeRoom ? "调整当前房间规则" : "新房间 · 未保存"
    onBackClicked: root.finish()

    W.MTag {
      tone: "mute"
      iconName: "info"
      text: "设置将同步给房间内所有玩家"
    }
  }

  RowLayout {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: topBar.bottom
    anchors.bottom: parent.bottom
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    anchors.topMargin: 8
    anchors.bottomMargin: 14
    spacing: 12

    // Left 176px Navigation Rail
    Rectangle {
      Layout.preferredWidth: 176
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 2

        Repeater {
          model: root.navItems
          delegate: Rectangle {
            id: railBtn
            required property int index
            required property var modelData
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: 18
            readonly property bool active: root.currentTab === index
            color: active ? Config.primaryContainerColor
                 : (railHover.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

            HoverHandler { id: railHover }
            W.TapHandler { onTapped: root.currentTab = railBtn.index }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 12
              anchors.rightMargin: 12
              spacing: 8

              W.UiIcon {
                name: railBtn.modelData.icon
                size: 15
                iconColor: railBtn.active ? Config.primaryColor : Config.surfaceVarTextColor
              }

              Text {
                Layout.fillWidth: true
                text: Lua.tr(railBtn.modelData.name)
                color: railBtn.active ? Config.primaryContainerTextColor : Config.surfaceVarTextColor
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(13)
                font.weight: railBtn.active ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
              }
            }
          }
        }

        Item { Layout.fillHeight: true }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        Text {
          Layout.fillWidth: true
          Layout.margins: 8
          text: "所有设置会随房间同步给加入的玩家，创建后仍可在房间内调整。"
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: 11
          lineHeight: 1.5
          wrapMode: Text.WordWrap
        }
      }
    }

    // Right Main Content Card + Sticky Bottom Action Bar
    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor
      clip: true

      ColumnLayout {
        anchors.fill: parent
        spacing: 0

        SwipeView {
          id: contentSwipe
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          interactive: false
          orientation: Qt.Vertical
          currentIndex: root.currentTab

          RoomGeneralSettings {
            id: roomGeneralSettings
            config: root.config
            isChangeRoom: root.isChangeRoom
            onSettingsUpdated: {
              boardgameSettings.updateSettingsUI();
              gameModeSettings.updateSettingsUI();
              root.updateFeasible();
            }
          }

          GameModeSelectPage {
            id: gameModeSelectPage
            onGameModeChanged: {
              roomGeneralSettings.refreshGameMode(gameMode);
              const getUIData = Lua.fn("GetUIDataOfSettings");
              const boardgameName = Lua.fn(`function(modeName)
                local bg = Fk:getBoardGame(modeName)
                return bg and bg.name or "lunarltk"
              end`)(gameMode);

              const boardgameConf = Db.getModeSettings(boardgameName);
              const gameModeConf = Db.getModeSettings(boardgameName + ':' + gameMode);
              const config = {
                playerNum: roomGeneralSettings.playerNum,
                timeout: Config.preferredTimeout,
                gameMode,
                _game: boardgameConf,
                _mode: gameModeConf,
              };
              root.config = config;

              let needcopy = false;
              const boardgameSettingsData = getUIData(gameMode, config, true);
              const gameSettingsData = getUIData(gameMode, config, false);
              needcopy = needcopy || !!boardgameSettingsData.find(v => v["_needcopy"])
                || !!gameSettingsData.find(v => v["_needcopy"]);

              boardgameSettings.configName = boardgameName;
              boardgameSettings.gameModeName = gameMode;
              boardgameSettings.needcopy = needcopy;
              boardgameSettings.loadSettingsUI(boardgameSettingsData);

              gameModeSettings.configName = `${boardgameName}:${gameMode}`;
              gameModeSettings.gameModeName = gameMode;
              gameModeSettings.needcopy = needcopy;
              gameModeSettings.loadSettingsUI(gameSettingsData);

              root.updateFeasible();
            }
          }

          LuaSettingsPage {
            id: boardgameSettings
            isBoardgame: true
            config: root.config
            onSettingsUpdated: {
              boardgameSettings.updateSettingsUI();
              gameModeSettings.updateSettingsUI();
              root.updateFeasible();
            }
          }

          LuaSettingsPage {
            id: gameModeSettings
            isBoardgame: false
            config: root.config
            onSettingsUpdated: {
              boardgameSettings.updateSettingsUI();
              gameModeSettings.updateSettingsUI();
              root.updateFeasible();
            }
          }

          Item {
            RoomPackageSettings {
              id: packageSettings
              anchors.fill: parent
            }
          }

          Item {
            BanGeneralSetting {
              anchors.fill: parent
              anchors.margins: 14
            }
          }

          Loader {
            active: SwipeView.isCurrentItem
            sourceComponent: active ? Qt.createComponent("LunarLtk.Pages", "CardBanOverview") : null
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        Rectangle {
          id: buttonBar
          Layout.fillWidth: true
          Layout.preferredHeight: Math.max(54, okButton.implicitHeight + 16)
          color: Config.footerSurfaceColor

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Config.touchUi ? 12 : 18
            anchors.rightMargin: Config.touchUi ? 12 : 18
            spacing: Config.touchUi ? 8 : 10

            W.UiIcon {
              visible: buttonBar.width >= 440
              name: "info"
              size: 13
              iconColor: Config.surfaceFaintTextColor
            }

            Text {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              text: (buttonBar.width >= 540 ? "当前模式：" : "")
                  + Lua.tr(Config.preferedMode) + "  " + roomGeneralSettings.playerNum + "人局"
              color: Config.surfaceFaintTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              elide: Text.ElideRight
            }

            W.MButton {
              Layout.minimumWidth: Math.max(Config.touchUi ? 72 : 80, implicitWidth)
              variant: "ghost"
              text: Lua.tr("Cancel")
              onClicked: root.finish()
            }

            W.MButton {
              Layout.minimumWidth: Math.max(Config.touchUi ? 96 : 104, implicitWidth)
              variant: "gold"
              text: "下一步"
              iconName: "chevRight"
              LayoutMirroring.enabled: true
              LayoutMirroring.childrenInherit: true
              enabled: root.nextTab >= 0
              onClicked: {
                if (root.nextTab >= 0) root.currentTab = root.nextTab;
              }
            }

            W.MButton {
              id: okButton
              // 与「下一步」拉开额外间距，降低横屏连续翻页时误点建房的概率
              Layout.leftMargin: Config.touchUi ? 14 : 10
              Layout.minimumWidth: Math.max(Config.touchUi ? 104 : 112, implicitWidth)
              variant: "gold"
              text: root.isChangeRoom ? "保存修改" : Lua.tr("Create Room")
              onClicked: root.submitRoom()
            }
          }
        }
      }
    }
  }

  function submitRoom() {
    Config.saveConf();
    if (Config.usingCloudScheme && Config.isCurrentCloudSlotDirty()) {
      const cloudPayload = Config.cloneBanScheme(Config.curScheme);
      if (!cloudPayload.name) {
        cloudPayload.name = Lua.tr("Cloud Slot") + " " + Config.currentCloudSlot;
      }
      Config.saveCloudBanScheme(Config.currentCloudSlot, cloudPayload);
    }
    root.finish();
    App.setBusy(true);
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

    const gameMode = Config.preferedMode;
    const isValidMode = Lua.fn(`function(modeName)
      return Fk.game_modes[modeName] ~= nil
    end`)(gameMode);
    if (!isValidMode) {
      App.setBusy(false);
      App.showToast(Lua.tr("Invalid game mode"));
      return;
    }

    const boardgameName = Lua.fn(`function(modeName)
      local bg = Fk:getBoardGame(modeName)
      return bg and bg.name or "lunarltk"
    end`)(gameMode);
    const boardgameConf = Db.getModeSettings(boardgameName);
    const gameModeConf = Db.getModeSettings(boardgameName + ":" + gameMode);

    const filteredRoomName = Db.sanitizeRoomName(roomGeneralSettings.roomName);

    ClientInstance.notifyServer(root.isChangeRoom ? "ChangeRoom" : "CreateRoom", [
      filteredRoomName, roomGeneralSettings.playerNum,
      Config.preferredTimeout, {
        gameMode,
        roomName: filteredRoomName,
        password: roomGeneralSettings.roomPassword,
        _game: boardgameConf,
        _mode: gameModeConf,
        disabledPack: boardgameName === "lunarltk" ? disabledPack : [],
        disabledGenerals: boardgameName === "lunarltk" ? disabledGenerals : [],
        disabledCards: boardgameName === "lunarltk" ? Config.disabledCards.slice() : [],
        generalWhitelistPacks: boardgameName === "lunarltk"
          ? Object.keys(Config.curScheme.banPkg).filter(p => Config.curScheme.banPkg[p].length > 0) : [],
      }
    ]);
  }

  function updateFeasible() {
    okButton.enabled = !!Lua.fn(`function(modeName, settings)
      local mode = Fk.game_modes[modeName]
      return mode and mode:feasible(settings)
    end`)(gameModeSelectPage.gameMode, boardgameSettings.config);
  }
}
