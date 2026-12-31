// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Components.Common
import Fk.Widgets as W

import LunarLtk
import LunarLtk.Components

W.PageBase {
  id: root

  property var generals: []
  property bool recent: false
  readonly property var updateGroup: Config.generalUpdates[updates.currentIndex]
  readonly property var displayed: recent ? (updateGroup?.names ?? []) : generals
  onDisplayedChanged: gridView.positionViewAtBeginning()

  property bool loaded: false
  property int stat: 0 // 0=normal 1=banPkg 2=banChara
  property string activeSearchKeyword: ""
  property bool hasActiveFilter: false

  readonly property var currentPkgArray: JSON.parse(mods.get(modList.currentIndex)?.pkgs ?? "[]")
  readonly property string currentModName: mods.get(modList.currentIndex)?.name ?? ""
  readonly property string currentPkgName: currentPkgArray[pkgList.currentIndex] ?? ""

  component UpdateDot: Rectangle {
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.margins: 4
    width: 8
    height: 8
    radius: 4
    color: Config.errorColor
    border.width: 1.5
    border.color: Config.surfaceColor
    z: 3
  }

  W.SceneCanvas {
    anchors.fill: parent
  }

  // ==================== Left 272px Two-Tier Navigation (Master-Detail Inversion) ====================
  Rectangle {
    id: listBg
    width: 272
    height: parent.height
    color: Config.surface2Color

    Rectangle {
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: 1
      color: Config.outlineVariantColor
    }

    // Tier 1: Major Extension Column (132px, recessed surface2, 3px left primary bar)
    ColumnLayout {
      id: modCol
      x: 0
      y: 0
      width: 132
      height: parent.height
      spacing: 0

      // Recent Updates Entry
      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 76
        Layout.topMargin: 6

        Rectangle {
          anchors.fill: parent
          anchors.leftMargin: 6
          anchors.rightMargin: 6
          radius: 8
          color: root.recent ? Config.accentSoftColor
               : (recentHover.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

          Rectangle {
            visible: root.recent
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 32
            radius: 1.5
            color: Config.primaryColor
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 5

            W.UiIcon {
              name: "spark"
              size: 13
              iconColor: root.recent ? Config.primaryColor : Config.surfaceVarTextColor
            }

            Text {
              Layout.fillWidth: true
              text: "最近上新"
              color: root.recent ? Config.primaryColor : Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: root.recent ? Font.DemiBold : Font.Medium
              elide: Text.ElideRight
            }
          }

          UpdateDot { visible: Config.hasGeneralUpdates }
        }

        HoverHandler { id: recentHover }
        W.TapHandler {
          enabled: root.stat === 0
          onTapped: {
            root.recent = true;
            root.activeSearchKeyword = "";
            root.hasActiveFilter = false;
            word.text = "";
            updates.currentIndex = updates.count ? 0 : -1;
            gridView.positionViewAtBeginning();
          }
        }
      }

      Text {
        Layout.leftMargin: 14
        Layout.topMargin: 6
        Layout.bottomMargin: 4
        text: "武将包"
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: 11
        font.weight: Font.DemiBold
      }

      ListView {
        id: modList
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.bottomMargin: 8
        clip: true
        spacing: 1
        model: ListModel { id: mods }
        ScrollBar.vertical: W.CommonScrollBar {}

        delegate: Item {
          id: modDel
          required property string name
          required property int index
          width: modList.width
          height: 64
          readonly property bool active: !root.recent && modList.currentIndex === index

          Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            radius: 8
            color: modHover.hovered && !modDel.active ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent"

            Rectangle {
              visible: modDel.active
              x: 0
              anchors.verticalCenter: parent.verticalCenter
              width: 3
              height: 32
              radius: 1.5
              color: Config.primaryColor
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.leftMargin: 10
              anchors.rightMargin: 8
              text: Lua.tr(modDel.name)
              color: modDel.active ? Config.primaryColor : Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: modDel.active ? Font.DemiBold : Font.Normal
              elide: Text.ElideRight
            }
          }

          HoverHandler { id: modHover }
          W.TapHandler {
            onTapped: {
              const needReload = root.recent || root.activeSearchKeyword !== "" || root.hasActiveFilter;
              root.recent = false;
              root.activeSearchKeyword = "";
              root.hasActiveFilter = false;
              word.text = "";
              if (modList.currentIndex !== modDel.index) {
                modList.currentIndex = modDel.index;
              } else if (needReload) {
                vanishAnim.start();
              }
            }
          }
        }
      }
    }

    // Tier 2: Floating White Card for Sub-Packages / Update Dates (132px)
    Rectangle {
      id: pkgCard
      x: 132
      y: 8
      width: 132
      height: parent.height - 16
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 2

        Text {
          Layout.leftMargin: 8
          Layout.topMargin: 4
          Layout.bottomMargin: 3
          text: root.recent ? ("更新批次 · " + Config.generalUpdates.length)
                            : ("小包 · " + root.currentPkgArray.length)
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: 11
          font.weight: Font.DemiBold
        }

        // Sub-package List
        ListView {
          id: pkgList
          visible: !root.recent
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          spacing: 2
          model: root.currentPkgArray
          ScrollBar.vertical: W.CommonScrollBar {}

          delegate: Rectangle {
            id: pkgDel
            required property string modelData
            required property int index
            width: pkgList.width
            height: 34
            radius: 8
            readonly property bool active: !root.hasActiveFilter && root.activeSearchKeyword === ""
                                           && pkgList.currentIndex === index
            readonly property bool pkgBanned: !!Config.curScheme.banPkg[modelData]

            color: active ? Config.primaryContainerColor
                 : (pkgHover.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

            HoverHandler { id: pkgHover }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 9
              anchors.rightMargin: 7
              spacing: 4

              Text {
                Layout.fillWidth: true
                text: Lua.tr(pkgDel.modelData)
                color: pkgDel.pkgBanned ? Config.surfaceFaintTextColor
                     : (pkgDel.active ? Config.primaryContainerTextColor : Config.surfaceVarTextColor)
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(13)
                font.weight: pkgDel.active ? Font.DemiBold : Font.Normal
                font.strikeout: pkgDel.pkgBanned && Config.curScheme.banPkg[pkgDel.modelData]?.length === 0
                elide: Text.ElideRight
              }

              W.UiIcon {
                visible: pkgDel.pkgBanned
                name: "lock"
                size: 12
                iconColor: Config.errorColor
              }
            }

            W.TapHandler {
              onTapped: {
                if (root.stat === 1) {
                  const name = pkgDel.modelData;
                  const s = Config.curScheme;
                  if (s.banPkg[name]) {
                    delete s.banPkg[name];
                    delete s.normalPkg[name];
                  } else {
                    delete s.normalPkg[name];
                    s.banPkg[name] = [];
                  }
                  Config.curSchemeChanged();
                } else {
                  const sameIdx = pkgList.currentIndex === pkgDel.index;
                  const wasFiltered = root.activeSearchKeyword !== "" || root.hasActiveFilter;
                  root.activeSearchKeyword = "";
                  root.hasActiveFilter = false;
                  word.text = "";
                  if (!sameIdx) {
                    pkgList.currentIndex = pkgDel.index;
                  } else if (wasFiltered) {
                    vanishAnim.start();
                  }
                }
              }
            }
          }

          onCurrentIndexChanged: vanishAnim.start()
        }

        // Recent Updates List
        ListView {
          id: updates
          visible: root.recent
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          spacing: 3
          model: Config.generalUpdates
          ScrollBar.vertical: W.CommonScrollBar {}
          onModelChanged: currentIndex = Config.generalUpdates.length ? 0 : -1

          delegate: Rectangle {
            id: updDel
            required property var modelData
            required property int index
            width: updates.width
            height: 46
            radius: 8
            readonly property bool active: ListView.isCurrentItem
            color: active ? Config.primaryContainerColor
                 : (updHover.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

            HoverHandler { id: updHover }

            ColumnLayout {
              anchors.fill: parent
              anchors.leftMargin: 9
              anchors.rightMargin: 9
              anchors.topMargin: 5
              anchors.bottomMargin: 5
              spacing: 1

              Text {
                text: updDel.modelData.date
                color: updDel.active ? Config.primaryColor : Config.surfaceFaintTextColor
                font.family: Config.fontMono
                font.pixelSize: 11
              }

              Text {
                Layout.fillWidth: true
                text: updDel.modelData.label + " (" + updDel.modelData.names.length + ")"
                color: updDel.active ? Config.primaryContainerTextColor : Config.surfaceTextColor
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(13)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
              }
            }

            UpdateDot {
              visible: updDel.modelData.names.some(id => Config.unreadGenerals[updDel.modelData.prefix + id])
            }

            W.TapHandler { onTapped: updates.currentIndex = updDel.index }
          }
        }
      }
    }
  }

  // ==================== Right Main Dex Area ====================
  ColumnLayout {
    anchors.left: listBg.right
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    anchors.topMargin: 12
    anchors.bottomMargin: 4
    spacing: 8

    // Header Row (.dex-head)
    Item {
      id: overviewHeader
      Layout.fillWidth: true
      Layout.preferredHeight: Math.ceil(Math.max(38, bar.implicitHeight) * 5 / 3)
      RowLayout {
        id: bar
        anchors.verticalCenter: parent.verticalCenter
        transformOrigin: Item.Left
        // 高度增加三分之二，窄屏按控件的正常宽度限制放大倍数。
        scale: Math.min(5 / 3, Math.max(1, parent.width) / Math.max(1, implicitWidth))
        width: parent.width / scale
        spacing: 8

        Text {
          text: {
            if (root.stat === 1) return Lua.tr("$BanPkgHelp");
            if (root.stat === 2) return Lua.tr("$BanCharaHelp");
            return root.recent ? "最近上新" : Lua.tr("Generals Overview");
          }
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: root.stat === 0 ? 22 : 18
          font.weight: Font.Bold
        }

        Text {
          visible: root.stat === 0 && !root.recent
          text: root.activeSearchKeyword !== ""
                ? ("搜索「" + root.activeSearchKeyword + "」")
                : root.hasActiveFilter
                  ? "筛选结果"
                  : ((root.currentModName ? Lua.tr(root.currentModName) : "")
                     + (root.currentPkgName ? (" · " + Lua.tr(root.currentPkgName)) : ""))
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          elide: Text.ElideRight
          // 允许包路径在空间不足时省略，避免把右侧退出按钮挤出屏幕
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.preferredWidth: 92
          Layout.alignment: Qt.AlignVCenter
        }

        // 方案名只使用顶栏剩余空间，不参与搜索框和操作按钮的定位。
        Item {
          id: schemeSlot
          visible: root.stat !== 0 || root.recent
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.preferredWidth: root.stat !== 0 ? 154 : 0
          Layout.preferredHeight: schemeTag.implicitHeight
          clip: true

          W.MTag {
            id: schemeTag
            readonly property bool compact: schemeSlot.width < 166
            visible: root.stat !== 0 && width >= 48
            width: Math.min(implicitWidth, schemeSlot.width)
            anchors.verticalCenter: parent.verticalCenter
            tone: Config.usingCloudScheme ? "sky" : "gold"
            iconName: Config.usingCloudScheme ? "cloud" : "list"
            text: Config.usingCloudScheme
              ? (Lua.tr(compact ? "Cloud Slot" : "Editing Cloud Slot") + " " + Config.currentCloudSlot +
                 (Config.curScheme?.name ? "：" + Config.curScheme.name : ""))
              : (Lua.tr(compact ? "Local Ban List" : "Editing Local Scheme") + "：" +
                 (Config.curScheme?.name || (Lua.tr("List") + (Config.currentDisableIdx + 1))))
          }
        }

        W.MButton {
          visible: root.recent
          enabled: Config.hasGeneralUpdates
          size: "sm"
          variant: "ghost"
          iconName: "check"
          text: "一键已读"
          onClicked: Config.readGeneralUpdate()
        }

        W.MTextField {
          id: word
          visible: !root.recent
          small: true
          clearable: true
          searchable: true
          // 空间充足时保持默认宽度，窗口偏窄时动态收缩，确保退出按钮始终在屏内
          Layout.fillWidth: true
          Layout.preferredWidth: root.stat === 0 ? 176 : 144
          Layout.maximumWidth: root.stat === 0 ? 204 : 164
          Layout.minimumWidth: 64
          placeholderText: "搜索武将 / 技能"
          onAccepted: root.triggerSearch(true)
          onSearchTriggered: root.triggerSearch(true)
          onCleared: root.clearSearch()
          onEditingFinished: root.triggerSearch(false)
        }

        W.MButton {
          visible: !root.recent
          size: "sm"
          variant: "ghost"
          iconName: "filter"
          text: Lua.tr("Filter")
          onClicked: filterDrawer.open()
        }

        W.MButton {
          visible: !root.recent && root.stat === 2
          size: "sm"
          variant: "ghost"
          iconName: "refresh"
          text: Lua.tr("Revert Selection")
          onClicked: {
            root.generals.forEach((g) => root.doBanGeneral(g));
          }
        }

        W.MButton {
          id: banButton
          size: "sm"
          variant: root.stat === 2 ? "gold" : "ghost"
          iconName: root.stat === 2 ? "check" : "ban"
          text: root.stat === 2 ? Lua.tr("OK") : Lua.tr("BanGeneral")
          enabled: root.stat !== 1
          visible: !root.recent && root.parent instanceof StackView
          onClicked: root.stat = (root.stat === 0 ? 2 : 0)
        }

        W.MButton {
          id: banPkgButton
          size: "sm"
          variant: root.stat === 1 ? "gold" : "ghost"
          iconName: root.stat === 1 ? "check" : "box"
          text: root.stat === 1 ? Lua.tr("OK") : Lua.tr("BanPackage")
          enabled: root.stat !== 2
          visible: !root.recent && root.parent instanceof StackView
          onClicked: root.stat = (root.stat === 0 ? 1 : 0)
        }

        W.MButton {
          size: "sm"
          variant: "ghost"
          iconName: "exit"
          text: Lua.tr("Quit")
          visible: root.parent instanceof StackView
          onClicked: {
            Config.saveConf();
            if (Config.usingCloudScheme && Config.isCurrentCloudSlotDirty()) {
              const payload = Config.cloneBanScheme(Config.curScheme);
              if (!payload.name) {
                payload.name = Lua.tr("Cloud Slot") + " " + Config.currentCloudSlot;
              }
              Config.saveCloudBanScheme(Config.currentCloudSlot, payload);
            }
            App.quitPage();
          }
        }
      }
    }

    // Generals Card Grid
    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true

      GridView {
        id: gridView
        anchors.fill: parent
        anchors.leftMargin: (parent.width % 106) / 2
        clip: true
        cellHeight: 140
        cellWidth: 106
        model: root.displayed
        ScrollBar.vertical: W.CommonScrollBar {}

        ColumnLayout {
          anchors.centerIn: parent
          visible: gridView.count === 0
          spacing: 6
          W.UiIcon {
            Layout.alignment: Qt.AlignHCenter
            name: "users"
            size: 24
            iconColor: Config.surfaceFaintTextColor
          }
          Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.recent ? "暂无武将更新记录" : "未找到匹配的武将"
            color: Config.surfaceVarTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(14)
          }
        }

        delegate: GeneralCardItem {
          id: generalCard
          required property string modelData
          autoBack: false
          dataModel: Ltk.createGeneralCardModel(modelData, { showSkin: true })

          UpdateDot {
            visible: root.recent && !!Config.unreadGenerals[root.updateGroup?.prefix + generalCard.modelData]
          }

          onClicked: {
            if (root.stat === 2) {
              root.doBanGeneral(modelData);
            } else {
              generalDetailLoader.sourceItem = this;
              generalDetailLoader.item.general = modelData;
              generalDetailLoader.item.canSetAvatar = root.parent instanceof StackView;
              generalDetail.open();
              if (root.recent && root.updateGroup) {
                Config.readGeneralUpdate(root.updateGroup.prefix + modelData);
              }
            }
          }

          Rectangle {
            anchors.fill: parent
            radius: 6
            color: "black"
            opacity: {
              const s = Config.curScheme;
              const gdata = Ltk.getGeneralData(generalCard.modelData);
              const pack = gdata.package;
              if (s.banPkg[pack]) {
                if (!s.banPkg[pack].includes(generalCard.modelData)) return 0.52;
              } else if (s.normalPkg[pack]?.includes(generalCard.modelData)) {
                return 0.52;
              }
              return 0;
            }
            Behavior on opacity { NumberAnimation { duration: 130 } }
          }

          GlowText {
            id: banText
            visible: {
              const s = Config.curScheme;
              const gdata = Ltk.getGeneralData(generalCard.modelData);
              const pack = gdata.package;
              if (s.banPkg[pack]) return s.banPkg[pack].includes(generalCard.modelData);
              return !!s.normalPkg[pack]?.includes(generalCard.modelData);
            }
            text: {
              if (!visible) return '';
              const s = Config.curScheme;
              const gdata = Ltk.getGeneralData(generalCard.modelData);
              const pack = gdata.package;
              if (s.banPkg[pack] && s.banPkg[pack].includes(generalCard.modelData)) {
                return Lua.tr('Enable');
              }
              return Lua.tr('Prohibit');
            }
            anchors.centerIn: parent
            font.family: Config.li2Name
            color: "#E4D5A0"
            font.pixelSize: 34
            font.weight: Font.Medium
            glow.color: "black"
            glow.spread: 0.3
            glow.radius: 5
          }
        }
      }
    }

    // Bottom Status Footer (.dex-foot)
    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 30
      color: "transparent"

      Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: Config.outlineVariantColor
      }

      Text {
        anchors.centerIn: parent
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        text: root.stat !== 0
            ? ("当前视图共 " + gridView.count + " 名武将 · 修改将同步至当前禁将方案")
            : ("共 " + gridView.count + " 个武将")
      }
    }
  }

  ParallelAnimation {
    id: vanishAnim
    property bool filtering: false
    property var filter
    PropertyAnimation {
      target: gridView
      property: "opacity"
      to: 0
      duration: 110
      easing.type: Easing.InOutQuad
    }
    onFinished: {
      if (filtering) {
        generals = Ltk.filterAllGenerals(filter);
        filtering = false;
      } else if (root.activeSearchKeyword !== "") {
        generals = Ltk.searchAllGenerals(root.activeSearchKeyword);
      } else {
        const curPkg = root.currentPkgArray[pkgList.currentIndex];
        generals = curPkg ? Ltk.searchGenerals(curPkg, "") : [];
      }
      appearAnim.start();
    }
  }

  PropertyAnimation {
    id: appearAnim
    target: gridView
    property: "opacity"
    to: 1
    duration: 140
    easing.type: Easing.OutCubic
  }

  // ==================== Archive Photo General Detail Modal (810x424 unclipped) ====================
  Popup {
    id: generalDetail
    width: Math.min(Config.winWidth * 0.96, 810 * Config.winScale)
    height: Math.min(Config.winHeight * 0.94, 424 * Config.winScale)
    anchors.centerIn: parent
    modal: true
    clip: false
    Overlay.modal: Rectangle { color: Config.scrimColor }
    padding: 0
    background: Item {}
    onClosed: {
      generalDetailLoader.sourceItem?.dataModel?.refreshSkin();
      generalDetailLoader.sourceItem = null;
    }

    Loader {
      id: generalDetailLoader
      width: 810
      height: 424
      anchors.centerIn: parent
      scale: Math.min(parent.width / 810, parent.height / 424)
      source: "GeneralDetailPage.qml"

      property var sourceItem

      onLoaded: {
        item.updateGroup = Qt.binding(() => root.recent ? root.updateGroup : null);
        item.onChangeGeneralDetailInside.connect(function(to_general) {
          generalDetailLoader.item.general = to_general;
          generalDetailLoader.item.canSetAvatar = root.parent instanceof StackView;
          generalDetail.open();
        });
      }
    }
  }

  W.RightDrawer {
    id: filterDrawer
    drawerWidth: 420
    title: "筛选武将"
    hasFooter: false

    Loader {
      id: filterLoader
      anchors.fill: parent
      active: filterDrawer.visible
      source: "GeneralFilter.qml"
      onLoaded: {
        if (!item) return;
        item.finished.connect((data) => {
          filterDrawer.close();
          root.activeSearchKeyword = "";
          word.text = "";
          if (data) {
            root.hasActiveFilter = true;
            vanishAnim.filtering = true;
            vanishAnim.filter = data;
            vanishAnim.start();
          } else {
            root.hasActiveFilter = false;
            vanishAnim.filtering = false;
            vanishAnim.start();
          }
        });
      }
    }
  }

  function triggerSearch(force) {
    Qt.inputMethod.commit();
    const kw = word.text.trim();
    if (kw !== "") {
      if (word.text !== kw) word.text = kw;
      if (!force && kw === root.activeSearchKeyword && !root.hasActiveFilter) {
        Qt.inputMethod.hide();
        return;
      }
      root.activeSearchKeyword = kw;
      root.hasActiveFilter = false;
      vanishAnim.filtering = false;
      Qt.inputMethod.hide();
      vanishAnim.start();
    } else if (root.activeSearchKeyword !== "") {
      clearSearch();
    }
  }

  function clearSearch() {
    word.text = "";
    if (root.activeSearchKeyword !== "") {
      root.activeSearchKeyword = "";
      vanishAnim.filtering = false;
      vanishAnim.start();
    }
  }

  function loadPackages() {
    if (loaded) return;
    const modData = Lua.fk.extensions;
    const packs = Ltk.getAllGeneralPack();
    Lua.fk.extension_names.forEach(name => {
      const pkgs = modData[name].filter(p => packs.includes(p)
        && !Config.serverHiddenPacks.includes(p));
      if (pkgs.length > 0)
        mods.append({ name: name, pkgs: JSON.stringify(pkgs) });
    });
    loaded = true;
  }

  function doBanGeneral(name) {
    const s = Config.curScheme;
    const gdata = Ltk.getGeneralData(name);
    const pack = gdata.package;
    let arr;
    if (s.banPkg[pack]) {
      arr = s.banPkg[pack];
    } else {
      if (!s.normalPkg[pack]) {
        s.normalPkg[pack] = [];
      }
      arr = s.normalPkg[pack];
    }
    const idx = arr.indexOf(name);
    if (idx !== -1) {
      arr.splice(idx, 1);
    } else {
      arr.push(name);
    }
    Config.curSchemeChanged();
  }

  Component.onCompleted: {
    loadPackages();
  }
}
