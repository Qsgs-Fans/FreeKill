// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Effects

import Fk
import Fk.Components.Lobby
import Fk.Components.Common
import Fk.Widgets as W

W.PageBase {
  id: root

  readonly property bool usesLobbyWallpaper: true
  property alias roomModel: roomModel
  property var roomInfoCache: ({})

  property string password
  property int lobbyPlayerNum: 0
  property int serverPlayerNum: 0
  property bool filtering: false
  property bool unreadChat: false
  property bool moreManageMode: false
  property bool openGuideOnLogin: false
  property bool showNotesAfterClose: false

  function startLoginGuide() {
    if (!openGuideOnLogin || root.StackView.status !== StackView.Active) return;
    openGuideOnLogin = false;
    guide.startAll();
  }

  property bool barsHidden: false
  StackView.onActivated: startLoginGuide()
  StackView.onDeactivating: guide.close()
  property bool _bulletinLinkTapped: false
  property double _lastBarToggleMs: 0
  clip: true

  function toggleBars() {
    const now = Date.now();
    if (now - _lastBarToggleMs < 120) return;
    _lastBarToggleMs = now;
    barsHidden = !barsHidden;
    if (barsHidden && chatPanel.visible) chatPanel.close();
  }

  readonly property Item wallpaperBlurSource: StackView.view ? (StackView.view.wallpaperLayer ?? null) : null

  ListModel { id: roomModel }
  Timer { id: opTimer; interval: 1000 }

  component UpdateDot: Rectangle {
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 2
    width: 8
    height: 8
    radius: 4
    color: Config.errorColor
    border.width: 1.5
    border.color: Config.surfaceColor
    z: 2
  }

  function iconNameForPage(pageName) {
    switch (pageName) {
    case "Generals Overview": return "users";
    case "Cards Overview": return "cards";
    case "Modes Overview": return "book";
    case "Replay": return "video";
    case "Settings": return "settings";
    case "About": return "info";
    case "Ban List": return "ban";
    case "Card Ban List": return "shield";
    case "称号图鉴": return "crown";
    case "Skin Settings": return "palette";
    case "Skin Gallery": return "image";
    case "player_achievements_page": return "trophy";
    default: return "spark";
    }
  }

  function openSettingsDialog() {
    lobby_drawer.popupKind = "settings";
    lobby_drawer.sourceComponent = Qt.createComponent("Fk.Pages.Lobby", "EditProfile");
    lobby_drawer.open();
  }

  function openCreateRoomDialog() {
    Config.observing = false;
    Config.replaying = false;
    lobby_drawer.popupKind = "full";
    lobby_drawer.sourceComponent = Qt.createComponent("CreateRoom.qml");
    lobby_drawer.open();
  }

  // 沿用 0.5.27 的上下栏高度，触屏设备额外留出按钮热区。
  readonly property real barScale: Math.min(1.32, Math.max(1.16, height / 540))
  readonly property real touchBarHeight: Config.touchUi ? Math.ceil(Config.touchHeight * barScale) + 10 : 0

  // 液态玻璃材质层：轻模糊微放大折射 + 极透微主题色渐变 + 弧面镜面高光 + 双层晶边与外投影
  component LiquidGlassBarBg: Item {
    id: lgBg
    property bool isTop: true
    property Item barItem: parent
    anchors.fill: parent

    // 1. 轻模糊 + 1.03x 微透镜折射层
    Item {
      anchors.fill: parent
      clip: true
      visible: root.wallpaperBlurSource !== null

      ShaderEffectSource {
        id: lgBlurSrc
        width: root.wallpaperBlurSource ? root.wallpaperBlurSource.width : lgBg.width
        height: root.wallpaperBlurSource ? root.wallpaperBlurSource.height : lgBg.height
        x: 0
        y: lgBg.barItem ? -lgBg.barItem.y : 0
        transformOrigin: Item.Center
        scale: 1.03
        sourceItem: root.wallpaperBlurSource
        live: true
      }

      MultiEffect {
        anchors.fill: lgBlurSrc
        source: lgBlurSrc
        blurEnabled: true
        blur: 0.72
        blurMax: 24
        saturation: 0.45
        brightness: Config.darkMode ? 0.04 : 0.06
      }
    }

    // 2. 极透微主题色液态玻璃底膜
    Rectangle {
      anchors.fill: parent
      gradient: Gradient {
        GradientStop {
          position: 0.0
          color: Config.darkMode
              ? Qt.alpha("#FFFFFF", 0.14)
              : Qt.alpha("#FFFFFF", 0.50)
        }
        GradientStop {
          position: 0.40
          color: Config.darkMode
              ? Qt.alpha(Qt.tint(Config.bgColor, Qt.alpha(Config.primaryContainerColor, 0.30)), 0.34)
              : Qt.alpha(Qt.tint("#FFFFFF", Qt.alpha(Config.primaryContainerColor, 0.34)), 0.26)
        }
        GradientStop {
          position: 1.0
          color: Config.darkMode
              ? Qt.alpha(Qt.tint(Config.bgColor, Qt.alpha(Config.primaryContainerColor, 0.42)), 0.46)
              : Qt.alpha(Qt.tint("#FAF9F6", Qt.alpha(Config.primaryContainerColor, 0.44)), 0.38)
        }
      }
    }

    // 3. 弧面镜面高光带（模拟液态玻璃受光反光）
    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      height: Math.round(parent.height * 0.46)
      gradient: Gradient {
        GradientStop {
          position: 0.0
          color: Qt.alpha("#FFFFFF", Config.darkMode ? 0.14 : 0.36)
        }
        GradientStop {
          position: 1.0
          color: "transparent"
        }
      }
    }

    // 4. 内侧亮白折射棱线 + 外侧主题色晶边
    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: lgBg.isTop ? parent.bottom : undefined
      anchors.top: lgBg.isTop ? undefined : parent.top
      anchors.bottomMargin: lgBg.isTop ? 1 : 0
      anchors.topMargin: lgBg.isTop ? 0 : 1
      height: 1
      color: Qt.alpha("#FFFFFF", Config.darkMode ? 0.26 : 0.78)
    }

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: lgBg.isTop ? parent.bottom : undefined
      anchors.top: lgBg.isTop ? undefined : parent.top
      height: 1
      color: Qt.alpha(Config.primaryColor, Config.darkMode ? 0.34 : 0.24)
    }

    // 5. 外侧柔和悬浮投影
    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: lgBg.isTop ? parent.bottom : undefined
      anchors.bottom: lgBg.isTop ? undefined : parent.top
      height: 7
      gradient: Gradient {
        GradientStop {
          position: lgBg.isTop ? 0.0 : 1.0
          color: Qt.alpha("#000000", Config.darkMode ? 0.26 : 0.10)
        }
        GradientStop {
          position: lgBg.isTop ? 1.0 : 0.0
          color: "transparent"
        }
      }
    }
  }

  // ==================== Liquid Glass Top Bar ====================
  Item {
    id: lobbyTopBar
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.topMargin: root.barsHidden ? -height : 0
    height: Math.max(56, root.touchBarHeight)
    z: 10
    enabled: !root.barsHidden
    visible: y + height > 0.5

    Behavior on anchors.topMargin {
      NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }

    LiquidGlassBarBg {
      isTop: true
      barItem: lobbyTopBar
    }

    PersonalSettings {
      x: 16
      width: Math.max(120, headerActions.x - headerActions.width * (headerActions.scale - 1) - 28)
      height: lobbyTopBar.height
    }

    RowLayout {
      id: headerActions
      transformOrigin: Item.Right
      scale: Math.min(root.barScale, Math.max(1, parent.width - 340) / Math.max(1, implicitWidth))
      anchors.right: parent.right
      anchors.rightMargin: 16
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8

      // Material compact checkbox: 刷新时自动筛选房间
      RowLayout {
        id: autoFilterRow
        property bool checked: true
        Layout.preferredHeight: Config.touchUi ? Config.touchHeight : implicitHeight
        spacing: 6

        Rectangle {
          width: Config.touchUi ? 23 : 16
          height: width
          radius: 4
          color: autoFilterRow.checked ? Config.primaryColor : Config.surfaceColor
          border.width: 1
          border.color: autoFilterRow.checked ? Config.primaryColor : Config.outlineColor

          W.UiIcon {
            visible: autoFilterRow.checked
            anchors.centerIn: parent
            name: "check"
            size: 11
            strokeWidth: 2.6
            iconColor: Config.primaryTextColor
          }
        }

        Text {
          text: Lua.tr("Automatically Filter Room List")
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
        }

        W.TapHandler {
          onTapped: autoFilterRow.checked = !autoFilterRow.checked
        }
      }

      Rectangle {
        width: 1
        height: 16
        color: Config.outlineVariantColor
      }

      W.MButton {
        size: "sm"
        variant: "ghost"
        id: refreshButton
        iconName: "refresh"
        text: "刷新"
        trailingHint: String(roomModel.count)
        enabled: !opTimer.running
        onClicked: {
          opTimer.start();
          root.filtering = autoFilterRow.checked;
          Cpp.notifyServer("RefreshRoomList", "");
        }
      }

      W.MButton {
        size: "sm"
        variant: "ghost"
        id: filterButton
        iconName: "filter"
        text: Lua.tr("Filter")
        onClicked: filterDrawer.open()
      }

      W.MButton {
        size: "sm"
        variant: "gold"
        id: createButton
        iconName: "plus"
        text: Lua.tr("Create Room")
        onClicked: root.openCreateRoomDialog()
      }

      W.MButton {
        id: exitButton
        size: "sm"
        variant: "ghost"
        iconName: "exit"
        text: Lua.tr("Exit Lobby")
        onClicked: {
          App.showToast("Goodbye.");
          Config.saveConf();
          Cpp.quitLobby();
          App.backToStart();
        }
      }
    }
  }

  // 中间区域空白/非交互区点击热区：抽屉式隐藏/展开顶栏与底栏
  Item {
    id: lobbyMiddleBackdrop
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: lobbyTopBar.bottom
    anchors.bottom: lobbyBottomBar.top
    z: 0

    TapHandler {
      acceptedButtons: Qt.LeftButton | Qt.NoButton
      gesturePolicy: TapHandler.ReleaseWithinBounds
      onTapped: {
        if (root._bulletinLinkTapped) {
          root._bulletinLinkTapped = false;
          return;
        }
        root.toggleBars();
      }
    }
  }

  // ==================== Room Grid and Announcement ====================
  Item {
    id: lobbyMainArea
    readonly property color cardColor: Config.darkMode ? Config.surfaceColor
        : Qt.tint(Config.bgColor, Qt.alpha(Config.primaryContainerColor, 0.6))
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.leftMargin: Math.round(parent.width * 0.03)
    anchors.rightMargin: 16
    anchors.topMargin: lobbyTopBar.height + 12
    anchors.bottomMargin: lobbyBottomBar.height + 12
    z: 1

    GridView {
      id: roomList
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      anchors.right: serverInfoLayout.left
      anchors.rightMargin: 6
      // 以 280 为基准分列，余宽均分到各列，行高适配三行卡片布局。
      readonly property int columns: Math.max(1, Math.floor(width / 280))
      readonly property real cardScale: Math.max(1, (cellWidth - 8) / (280 - 8))
      cellWidth: Math.max(1, Math.floor(width / columns))
      cellHeight: Math.round((Config.touchUi ? 118 : 98) * cardScale) + 8
      clip: true
      model: roomModel
      delegate: RoomDelegate {
        timer: opTimer
        contentScale: roomList.cardScale
        cardColor: lobbyMainArea.cardColor
      }
      ScrollBar.vertical: W.CommonScrollBar {}

      TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.NoButton
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: (eventPoint) => {
          const hit = roomList.itemAt(eventPoint.position.x + roomList.contentX,
                                      eventPoint.position.y + roomList.contentY);
          if (!hit) {
            root.toggleBars();
          }
        }
      }

      // Empty room list hint pill
      Rectangle {
        visible: roomModel.count === 0
        anchors.centerIn: parent
        width: Math.min(roomList.width - 24, Math.max(280, emptyMessage.implicitWidth + 48))
        height: Math.max(86, emptyMessage.implicitHeight + 32)
        radius: 14
        color: Qt.alpha(Config.surfaceColor, 0.88)
        border.width: 1
        border.color: Config.outlineVariantColor

        ColumnLayout {
          id: emptyMessage
          width: Math.max(0, parent.width - 48)
          anchors.centerIn: parent
          spacing: 5
          Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "当前暂无可显示的房间"
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(14)
            font.weight: Font.DemiBold
          }
          Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "点击右上角「刷新」或「创建房间」开始对局"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }
        }
      }
    }

    Rectangle {
      id: serverInfoLayout
      width: Config.touchUi ? Math.min(300, parent.width * 0.245) : 300
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      radius: 16
      color: Config.darkMode ? Qt.alpha(Config.surfaceColor, 0.86) : Qt.alpha(Config.primaryContainerColor, 0.93)
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: 46
          Layout.leftMargin: 16
          Layout.rightMargin: 16
          spacing: 8

          Text {
            text: "公告"
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(15)
            font.weight: Font.Bold
          }

          W.MTag {
            tone: "gold"
            text: "服务器"
          }

          Item { Layout.fillWidth: true }

          Text {
            text: "更新日志"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: 11
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        Flickable {
          id: bulletinFlick
          Layout.fillWidth: true
          Layout.fillHeight: true
          Layout.leftMargin: 16
          Layout.rightMargin: 10
          Layout.topMargin: 10
          Layout.bottomMargin: 12
          contentWidth: width
          contentHeight: bulletinCol.implicitHeight
          clip: true
          ScrollBar.vertical: W.CommonScrollBar {}

          TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.NoButton
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: {
              if (root._bulletinLinkTapped) {
                root._bulletinLinkTapped = false;
                return;
              }
              root.toggleBars();
            }
          }

          ColumnLayout {
            id: bulletinCol
            width: bulletinFlick.width - 6
            spacing: 12

            Rectangle {
              visible: Config.serverMotd.trim().length > 0
              Layout.fillWidth: true
              implicitHeight: motdLbl.implicitHeight + 18
              radius: 10
              color: Config.darkMode ? Qt.alpha(Config.surface2Color, 0.78) : lobbyMainArea.cardColor
              border.width: 1
              border.color: Config.outlineVariantColor

              Text {
                id: motdLbl
                anchors.fill: parent
                anchors.margins: 9
                wrapMode: Text.Wrap
                textFormat: Text.MarkdownText
                color: Config.surfaceTextColor
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(12)
                lineHeight: 1.45
                text: Config.serverMotd
                onLinkActivated: link => {
                  root._bulletinLinkTapped = true;
                  Qt.openUrlExternally(link);
                }
              }
            }

            Text {
              id: bulletin_info
              Layout.fillWidth: true
              wrapMode: Text.Wrap
              textFormat: Text.MarkdownText
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              lineHeight: 1.5
              text: Lua.tr("Bulletin Info")
              onLinkActivated: link => {
                root._bulletinLinkTapped = true;
                Qt.openUrlExternally(link);
              }
            }
          }
        }
      }
    }
  }

  // ==================== Bottom-Left Lobby Chat Popup (344x304) ====================
  Popup {
    id: chatPanel
    parent: Overlay.overlay
    readonly property real uiScale: Config.winScale || 1
    transformOrigin: Popup.BottomLeft
    width: Math.min((Config.touchUi ? 420 : 344) * uiScale, parent.width - 32 * uiScale)
    height: Math.min((Config.touchUi ? 370 : 304) * uiScale, parent.height - (lobbyTopBar.height + lobbyBottomBar.height + 24) * uiScale)
    x: 16 * uiScale
    y: parent.height - height - (lobbyBottomBar.height + 12) * uiScale
    padding: 0
    onAboutToShow: {
      lobbyChannels.globalSelected = false;
      if (!guide.visible) root.unreadChat = false;
    }

    background: Rectangle {
      color: Config.surfaceColor
      radius: 16 * chatPanel.uiScale
      border.width: 1
      border.color: Config.outlineVariantColor
    }

    contentItem: Item {
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
      }

      ColumnLayout {
        transformOrigin: Item.TopLeft
        scale: chatPanel.uiScale
        width: parent.width / scale
        height: parent.height / scale
        spacing: 0

        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: Config.touchUi ? Config.touchHeight + 10 : 46
          Layout.leftMargin: 12
          Layout.rightMargin: 8
          spacing: 5

          Text {
            text: GlobalChat.available ? "聊天" : "大厅聊天"
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(15)
            font.weight: Font.Bold
          }

          RowLayout {
            visible: !GlobalChat.available || chatPanel.width / chatPanel.uiScale >= 334
            spacing: 5
            Rectangle {
              width: 6
              height: 6
              radius: 3
              color: Config.successColor
            }
            Text {
              text: (lobbyChat.globalChannel ? root.serverPlayerNum : root.lobbyPlayerNum) + " 人在线"
              color: Config.surfaceFaintTextColor
              font.family: Config.fontBody
              font.pixelSize: 11
            }
          }

          Item { Layout.fillWidth: true }

          ChatChannels {
            id: lobbyChannels
            localLabel: "大厅"
            localUnread: root.unreadChat
          }
          W.MIconButton {
            small: true
            iconName: "chevDown"
            onClicked: chatPanel.close()
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        ChatBox {
          id: lobbyChat
          globalChannel: GlobalChat.available && lobbyChannels.globalSelected
          channelActive: chatPanel.visible && !guide.visible
          onGlobalChannelChanged: if (!globalChannel && channelActive) root.unreadChat = false
          Layout.fillWidth: true
          Layout.fillHeight: true
          isLobby: true
          clip: true
        }
      }
    }
  }

  // ==================== Frosted Bottom Bar ====================
  Item {
    id: lobbyBottomBar
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.bottomMargin: root.barsHidden ? -height : 0
    height: Math.max(54, root.touchBarHeight)
    z: 10
    enabled: !root.barsHidden
    visible: y < root.height - 0.5

    Behavior on anchors.bottomMargin {
      NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }

    LiquidGlassBarBg {
      isTop: false
      barItem: lobbyBottomBar
    }

    RowLayout {
      id: buttonRow
      anchors.left: parent.left
      anchors.leftMargin: 16
      anchors.verticalCenter: parent.verticalCenter
      transformOrigin: Item.Left
      readonly property real available: Math.max(1, parent.width - 32)
      scale: Math.min(root.barScale, available / Math.max(1, implicitWidth))
      width: available / scale
      spacing: 12

      // Bottom-left Chat Capsule
      Rectangle {
        id: chatEntryCapsule
        Layout.preferredHeight: Config.touchUi ? Config.touchHeight : 28
        Layout.preferredWidth: chatCapRow.implicitWidth + (Config.touchUi ? 28 : 18)
        radius: height / 2
        readonly property bool active: chatPanel.visible || chatCapHover.hovered
        color: active ? Config.accentSoftColor : Config.surface2Color
        border.width: 1
        border.color: active ? Config.primaryColor : Config.outlineVariantColor

        HoverHandler { id: chatCapHover }

        W.TapHandler {
          onTapped: chatPanel.visible ? chatPanel.close() : chatPanel.open()
        }

        RowLayout {
          id: chatCapRow
          anchors.centerIn: parent
          spacing: 6

          W.UiIcon {
            name: "chat"
            size: 14
            iconColor: Config.primaryColor
          }

          Text {
            text: "大厅聊天"
            color: chatEntryCapsule.active ? Config.primaryColor : Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(Config.touchUi ? 15 : 12)
            font.weight: Font.DemiBold
          }

          RowLayout {
            spacing: 4
            Rectangle {
              width: 5
              height: 5
              radius: 2.5
              color: Config.successColor
            }
            Text {
              text: String(root.lobbyPlayerNum)
              color: Config.surfaceFaintTextColor
              font.family: Config.fontMono
              font.pixelSize: 11
            }
          }
        }

        UpdateDot {
          visible: (root.unreadChat || GlobalChat.unread) && !chatPanel.visible
          anchors.margins: 0
          width: Config.touchUi ? 12 : 9
          height: width
          radius: width / 2
        }
      }

      RowLayout {
        spacing: 4
        Text {
          text: "总在线"
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
        }
        Text {
          text: String(root.serverPlayerNum)
          color: Config.surfaceTextColor
          font.family: Config.fontMono
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.DemiBold
        }
      }

      Item { Layout.fillWidth: true }

      Repeater {
        model: ListModel { id: preferredButtonsModel }
        delegate: W.MButton {
          size: "sm"
          variant: "ghost"
          iconName: root.iconNameForPage(name)
          text: Lua.tr(name)
          showDot: name === "Generals Overview" && Config.hasGeneralUpdates
          onClicked: root.handleClickButton(model)
        }
      }

      W.MButton {
        size: "sm"
        variant: "ghost"
        id: moreButton
        iconName: "more"
        text: "更多"
        showDot: Config.hasGeneralUpdates && !Config.preferredButtons.includes("Generals Overview")
        onClicked: morePagesDrawer.open()
      }
    }
  }

  // ==================== Filter Room Right Drawer (438px) ====================
  W.RightDrawer {
    id: filterDrawer
    drawerWidth: 438
    title: "筛选房间"
    hasFooter: false

    Loader {
      id: filterLoader
      anchors.fill: parent
      active: filterDrawer.visible
      source: "FilterRoom.qml"
      onLoaded: {
        if (item) {
          item.finished.connect(() => filterDrawer.close());
        }
      }
    }
  }

  // ==================== More Entries Right Drawer (318px) ====================
  W.RightDrawer {
    id: morePagesDrawer
    drawerWidth: Config.touchUi ? 438 : 364
    title: "更多"
    subtitle: root.moreManageMode ? "点击条目固定或取消" : ""
    hasFooter: true

    onClosed: {
      root.moreManageMode = false;
      if (root.showNotesAfterClose && root.StackView.status === StackView.Active)
        guide.showNotes();
      root.showNotesAfterClose = false;
    }

    ListView {
      id: morePagesListView
      anchors.fill: parent
      anchors.leftMargin: 16
      anchors.rightMargin: 10
      topMargin: 8
      bottomMargin: 12
      clip: true
      spacing: 12
      model: ListModel { id: morePagesModel }
      ScrollBar.vertical: W.CommonScrollBar {}

      delegate: ColumnLayout {
        id: morePagesItem
        width: morePagesListView.width - 6
        readonly property real buttonWidth: Math.max(0, Math.floor((width - 8) / 2))
        spacing: 6

        W.SectionEyebrow {
          Layout.fillWidth: true
          text: Lua.tr(pkname)
        }

        GridLayout {
          Layout.fillWidth: true
          columns: 2
          columnSpacing: 8
          rowSpacing: 6

          Repeater {
            model: pages
            delegate: Rectangle {
              id: moreRow
              Layout.preferredWidth: morePagesItem.buttonWidth
              Layout.minimumWidth: morePagesItem.buttonWidth
              Layout.maximumWidth: morePagesItem.buttonWidth
              Layout.preferredHeight: Config.touchUi ? Config.touchHeight : 38
              radius: 8
              readonly property string pageName: name
              readonly property bool pinned: Config.preferredButtons.includes(pageName)
              color: root.moreManageMode && pinned ? Config.primaryContainerColor
                   : (moreHover.hovered ? Config.surface3Color : Config.surface2Color)
              border.width: 1
              border.color: root.moreManageMode && pinned ? Config.accentLineColor : Config.outlineVariantColor

              HoverHandler { id: moreHover }

              W.TapHandler {
                onTapped: {
                  if (root.moreManageMode) {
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
              }

              Item {
                anchors.fill: parent
                anchors.margins: 7
                readonly property int sideWidth: moreRow.pinned ? pinBadge.implicitWidth : 16

                W.UiIcon {
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  name: root.iconNameForPage(moreRow.pageName)
                  size: 15
                  iconColor: Config.primaryColor

                  Rectangle {
                    visible: moreRow.pageName === "Generals Overview" && Config.hasGeneralUpdates
                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: 6
                    height: 6
                    radius: 3
                    color: Config.errorColor
                  }
                }

                Text {
                  anchors.centerIn: parent
                  width: Math.max(0, parent.width - (parent.sideWidth + 3) * 2)
                  horizontalAlignment: Text.AlignHCenter
                  verticalAlignment: Text.AlignVCenter
                  text: Lua.tr(moreRow.pageName)
                  color: moreRow.pinned && root.moreManageMode
                       ? Config.primaryContainerTextColor : Config.surfaceTextColor
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(12.5)
                  font.weight: moreRow.pinned && root.moreManageMode ? Font.DemiBold : Font.Medium
                  elide: Text.ElideRight
                }

                Rectangle {
                  id: pinBadge
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  visible: moreRow.pinned
                  radius: 4
                  implicitHeight: 18
                  implicitWidth: pinTxt.implicitWidth + 6
                  color: Config.primaryContainerColor

                  Text {
                    id: pinTxt
                    anchors.centerIn: parent
                    text: "固定"
                    color: Config.primaryContainerTextColor
                    font.family: Config.fontBody
                    font.pixelSize: 12
                    font.weight: Font.Medium
                  }
                }

                W.UiIcon {
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  visible: !root.moreManageMode && !moreRow.pinned
                  name: "chevRight"
                  size: 12
                  iconColor: Config.surfaceFaintTextColor
                }
              }
            }
          }
        }
      }
    }

    footerData: [
      W.MButton {
        id: notesButton
        size: "sm"
        variant: "tonal"
        iconName: "book"
        text: "新手引导"
        onClicked: {
          root.showNotesAfterClose = true;
          morePagesDrawer.close();
        }
      },
      Item { Layout.fillWidth: true },
      W.MButton {
        size: "sm"
        variant: root.moreManageMode ? "gold" : "default"
        iconName: root.moreManageMode ? "check" : "plus"
        text: root.moreManageMode ? "完成" : "固定"
        onClicked: root.moreManageMode = !root.moreManageMode
      }
    ]
  }

  LobbyGuide {
    id: guide
    wallpaper: root.wallpaperBlurSource
    topics: [
      { title: "查找房间", icon: "home", note: "房间人数显示为已入座人数和总座位数，旁观不占座。", steps: [
        { target: refreshButton, text: "点击高亮区域或「下一步」继续。刷新按钮旁的数字是当前房间数。" },
        { target: roomList.count ? roomList : emptyMessage.parent, roomCard: roomList.count > 0,
          text: roomList.count ? "看人数就能知道有没有空位。点「进入」入座，也可以点「旁观」先看看。" :
                                 "现在没有可显示的房间。可以换一组筛选条件，或自己创建房间。" }
      ] },
      { title: "筛选房间", icon: "filter", note: "输入房间号找朋友，或只看指定玩法中有空位的房间。", steps: [
        { target: filterButton, text: "想和朋友会合？点击高亮的「筛选」，看看在哪里输入房间号。" },
        { preview: filterDrawer, text: "输入房间号，或选好玩法和人数条件，再点「确定」。想看全部房间时先清空条件。" }
      ] },
      { title: "创建房间", icon: "plus", note: "选好玩法和人数，建房后把房间号发给朋友。", steps: [
        { target: createButton, text: "点「创建房间」选择玩法和人数。建好后，把房间号发给朋友，或添加机器人一起玩。" }
      ] },
      { title: "大厅聊天", icon: "chat", note: "左下角可以找队友。聊天按钮上的红点表示有新消息。", steps: [
        { target: chatEntryCapsule, text: "点左下角的「大厅聊天」，看看大家在聊什么。" },
        { preview: chatPanel, text: GlobalChat.available ? "「大厅」发给大厅里的玩家。「全服」也能发给房间里的玩家，每 15 秒可发一条。" : "在底部输入消息，点发送和大厅里的玩家交流。右上角可以收起聊天框。" }
      ] },
      { title: "查看公告", icon: "info", note: "服务器公告里可以查维护通知和版本更新。", steps: [
        { target: serverInfoLayout, text: "大厅右侧是服务器公告和版本更新，向下滑动可以查看完整内容。" }
      ] },
      { title: "更多功能", icon: "more", note: "点「固定」后选择图鉴或录像，下次从底栏直接打开。", steps: [
        { target: moreButton, text: "点右下角的「更多」，找到武将、卡牌、玩法、录像和个人设置。" },
        { preview: morePagesDrawer, text: "点「固定」可以调整底栏快捷入口。以后想单独练习某项功能，在这里打开「新手引导」即可。" }
      ] }
    ]
  }

  // ==================== Modal Host (Settings 900x444 / Full-canvas CreateRoom / Generic) ====================
  W.PopupLoader {
    id: lobby_drawer
    property string popupKind: "default"
    padding: 0
    closePolicy: popupKind === "full" ? Popup.CloseOnEscape : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)
    width: popupKind === "full" ? Config.winWidth
         : (popupKind === "settings" ? Math.min(Config.winWidth * 0.96, 900 * Config.winScale)
            : Math.min(Config.winWidth * 0.92, 980 * Config.winScale))
    height: popupKind === "full" ? Config.winHeight
          : (popupKind === "settings" ? Math.min(Config.winHeight * 0.94, 444 * Config.winScale)
             : Math.min(Config.winHeight * 0.92, 486 * Config.winScale))
    anchors.centerIn: parent

    background: Rectangle {
      color: Config.surfaceColor
      radius: lobby_drawer.popupKind === "full" ? 0 : 16
      border.width: lobby_drawer.popupKind === "full" ? 0 : 1
      border.color: Config.outlineVariantColor
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: wheel => wheel.accepted = true
      }
    }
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
    if (!lobbyChat.channelActive || lobbyChat.globalChannel) root.unreadChat = true;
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
      if (filtering) {
        const f = Config.preferredFilter;
        if ((f.name !== '' && !roomName.includes(f.name))
          || (f.id !== '' && !roomId.toString().includes(f.id))
          || (f.modes.length > 0 && !f.modes.includes(Lua.tr(gameMode)))
          || (f.full !== 2 &&
            (f.full === 0 ? playerNum < capacity : playerNum >= capacity))
          || (f.hasPassword !== 2 &&
            (f.hasPassword === 0 ? !hasPassword : hasPassword))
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
    lobbyPlayerNum = data[0];
    serverPlayerNum = data[1];
  }

  function handleEnterRoom(sender, data) {
    Config.roomCapacity = data[0];
    Config.roomTimeout = data[1] - 1;
    const roomSettings = data[2];
    Config.heg = String(roomSettings.gameMode || "").includes('heg_mode');

    let displayName = roomSettings.roomName;
    if (roomSettings.roomId !== undefined) {
      displayName += "[{id}]".replace("{id}", roomSettings.roomId);
    }
    Config.headerName = displayName;
    Config.observing = !!roomSettings.isObserver;
    App.enterNewPage(Qt.createComponent("Fk.Pages.Common", "RoomPage"), {
      replaySession: Config.replaying,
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
    const { name, popup, qml } = data;
    const comp = Lua.createComponent(qml);
    if (!popup) {
      App.enterNewPage(comp);
    } else {
      lobby_drawer.popupKind = (name === "Settings") ? "settings"
                             : ((name === "Skin Gallery" || name === "称号图鉴") ? "full" : "default");
      lobby_drawer.sourceComponent = comp;
      lobby_drawer.open();
    }
  }

  function rearrangePreferred() {
    const preferredOrder = [];
    preferredButtonsModel.clear();
    for (let i = 0; i < morePagesModel.count; i++) {
      const v = morePagesModel.get(i);
      for (let j = 0; j < v.pages.count; j++) {
        const vp = v.pages.get(j);
        const vi = Config.preferredButtons.indexOf(vp.name);
        if (vi !== -1) {
          preferredOrder[vi] = vp;
        }
      }
    }
    for (let i = 0; i < preferredOrder.length; i++) {
      const vp = preferredOrder[i];
      if (vp !== undefined) {
        preferredButtonsModel.append(vp);
      }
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
          qml: { uri: "Fk.Pages.Common", name: "ModesOverview" }
        },
        {
          name: "Replay",
          iconUrl: Cpp.path + "/image/symbolic/categories/emoji-recent-symbolic.svg",
          qml: { uri: "Fk.Pages.Replay", name: "Replay" }
        },
        {
          name: "Settings",
          iconUrl: Cpp.path + "/image/symbolic/categories/applications-system-symbolic.svg",
          popup: true,
          qml: { uri: "Fk.Pages.Lobby", name: "EditProfile" }
        },
        {
          name: "称号图鉴",
          iconUrl: Cpp.path + "/image/symbolic/places/user-bookmarks-symbolic.svg",
          popup: true,
          qml: { uri: "Fk.Pages.Lobby", name: "TitleGalleryPage" }
        },
        {
          name: "About",
          iconUrl: Cpp.path + "/image/symbolic/actions/help-about-symbolic.svg",
          qml: { uri: "Fk.Pages.Common", name: "About" }
        },
      ],
    });

    const groups = [
      ["Default Settings", ["About", "Replay", "Settings", "Skin Settings"]],
      ["standard", ["Generals Overview", "Cards Overview", "Modes Overview"]],
      ["Personal Settings", ["Ban List", "Card Ban List", "称号图鉴", "Skin Gallery", "player_achievements_page"]],
    ];
    const entries = new Map();
    const other = [];
    for (const spec of customPagesSpecs) {
      const pages = [];
      for (const page of spec.pages) {
        if (groups.some(group => group[1].includes(page.name)) && !entries.has(page.name))
          entries.set(page.name, page);
        else
          pages.push(page);
      }
      if (pages.length) other.push({ pkname: spec.name, pages });
    }
    for (const [pkname, names] of groups) {
      const pages = names.filter(name => entries.has(name)).map(name => entries.get(name));
      if (pages.length) morePagesModel.append({ pkname, pages });
    }
    for (const section of other) morePagesModel.append(section);
    rearrangePreferred();

    Db.tryInitModeSettings();

    Config.observing = false;
    Config.replaying = false;
    if (!openGuideOnLogin) App.showToast(Lua.tr("$WelcomeToLobby"));
  }
}
