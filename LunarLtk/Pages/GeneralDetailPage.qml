// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Widgets as W
import LunarLtk
import LunarLtk.Components

// Archive Photo Layout (762x402 solid Dialog + protruding -2deg 160x224 photo at top-left)
// Outer canvas: 810x424 (leftMargin: 48, topMargin: 22 for protruding photo)
Item {
  id: root
  implicitWidth: 810
  implicitHeight: 424

  property string general: ""
  property var updateGroup: null
  property bool canSetAvatar: false
  property bool isFavor: Config.favoriteGenerals.includes(general)

  property int skillCount: 0
  property int audioCount: 0
  property var sameGeneralsList: []
  property var sourceSkillNames: []

  readonly property color cardBgColor: Config.primaryContainerColor
  readonly property color cardInkColor: Config.darkMode ? Config.surfaceTextColor : "#3B2C0C"
  readonly property color cardSubColor: Config.darkMode ? Config.surfaceVarTextColor : "#5C4B28"
  readonly property color cardFaintColor: Config.darkMode ? Config.surfaceFaintTextColor : "#8A7A5E"
  readonly property color cardSubtleFill: Config.darkMode ? Qt.alpha("#FFFFFF", 0.08) : Qt.alpha("#FFFFFF", 0.58)
  readonly property color cardSubtleHover: Config.darkMode ? Qt.alpha("#FFFFFF", 0.14) : "#FFFFFF"
  readonly property color cardSubtleBorder: Config.darkMode ? Qt.alpha("#FFFFFF", 0.14) : Qt.alpha("#3B2C0C", 0.12)
  readonly property color relatedInk: Config.darkMode ? "#99C3FF" : "#2E639E"

  signal changeGeneralDetailInside(string to_general)

  Timer { id: opTimer; interval: 3000 }

  onGeneralChanged: {
    if (!general) return;
    root.updateGeneral();
    isFavor = Config.favoriteGenerals.includes(general);
    if (detailSwipeView.currentIndex === 5 && Ltk.getSkinNamesByGeneral(general).length === 0) {
      detailSwipeView.currentIndex = 0;
    }
    detailSwipeView.currentItem?.item?.update?.();
  }

  function countGeneralAudios(gen) {
    if (!gen) return 0;
    const data = Ltk.getGeneralDetail(gen);
    const gdata = Ltk.getGeneralData(gen);
    const ext = gdata.extension;
    let total = 0;
    for (const t of (data.skill || [])) {
      if (t.name.startsWith('#')) continue;
      let foundSpec = false;
      for (let i = 0; i < 64; i++) {
        if (SkinBank.getAudioRealPath(t.name + "_" + gen + (i !== 0 ? String(i) : ""), ext, "skill")) {
          foundSpec = true;
          total++;
        } else if (i > 0) {
          break;
        }
      }
      if (!foundSpec) {
        const sdata = Ltk.getSkillData(t.name);
        if (sdata) {
          for (let i = 0; i < 64; i++) {
            if (SkinBank.getAudioRealPath(t.name + (i !== 0 ? String(i) : ""), sdata.extension, "skill")) {
              total++;
            } else if (i > 0) {
              break;
            }
          }
        }
      }
    }
    if (SkinBank.getAudioRealPath(gen, ext, "win")) total++;
    if (SkinBank.getAudioRealPath(gen, ext, "death")) total++;
    return total;
  }

  function getSameNameGenerals(name) {
    if (!name) return [];
    // 图鉴包括禁将和未启用的包，不使用对局选将的可用性过滤。
    const names = Lua.fn(`function(name)
      local g = Fk.generals[name]
      if not g then return {} end
      local result = {}
      for _, id in ipairs(Fk.same_generals[g.trueName] or {}) do
        local other = Fk.generals[id]
        if id ~= name and other and not other.total_hidden then
          table.insert(result, id)
        end
      end
      return result
    end`)(name);
    return Array.from(names ?? []);
  }

  function updateGeneral() {
    if (!general) return;
    detailGeneralCard.dataModel = Ltk.createGeneralCardModel(general);
    const data = Ltk.getGeneralDetail(general);
    skillCount = (data.skill || []).filter(s => !s.name.startsWith('#')).length;
    sameGeneralsList = getSameNameGenerals(general);
    const key = JSON.stringify(general);
    const names = Lua.ev(`Fk.generals[${key}] and Fk.generals[${key}]:getSkillNameList(true, true) or {}`);
    sourceSkillNames = Array.from(names ?? []);
    Qt.callLater(() => {
      if (root.general) root.audioCount = root.countGeneralAudios(root.general);
    });
  }

  readonly property var navTabs: [
    { key: "skill", label: Lua.tr("skill"), icon: "spark", count: root.skillCount },
    { key: "audio", label: Lua.tr("Audio Text"), icon: "volume", count: root.audioCount },
    { key: "stats", label: "数据", icon: "trophy", count: 0 },
    { key: "same", label: "同名武将", icon: "users", count: root.sameGeneralsList.length },
    { key: "source", label: "源码", icon: "code", count: root.sourceSkillNames.length + 1 }
  ]

  // ==================== 762x402 White Dialog Card ====================
  Rectangle {
    id: dialogSurface
    anchors.fill: parent
    anchors.leftMargin: 48
    anchors.topMargin: 22
    radius: 20
    color: Config.surfaceColor
    border.width: 1
    border.color: Config.outlineVariantColor

    // Top-right more menu button
    W.MIconButton {
      id: moreBtn
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.topMargin: -6
      anchors.rightMargin: 2
      small: true
      iconName: "dots"
      z: 5
      onClicked: moreMenu.visible ? moreMenu.close() : moreMenu.open()

      background: Rectangle {
        radius: height / 2
        color: !moreBtn.enabled ? Config.disabledBgColor
             : moreBtn.down ? Config.surface3Color
             : (moreBtn.hovered ? Config.surface2Color : Config.surfaceColor)
        border.width: 1
        border.color: moreBtn.hovered || moreBtn.down ? Config.outlineColor : Config.outlineVariantColor
        Behavior on color { ColorAnimation { duration: 120 } }
      }

      Menu {
        id: moreMenu
        y: moreBtn.height + 4
        x: moreBtn.width - width
        width: 176
        padding: 4

        background: Rectangle {
          radius: 10
          color: Config.surfaceColor
          border.width: 1
          border.color: Config.outlineVariantColor
        }

        MenuItem {
          id: copyIdItem
          height: 32
          contentItem: Text {
            text: "复制武将 ID (" + root.general + ")"
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
          }
          background: Rectangle {
            radius: 6
            color: copyIdItem.highlighted ? Config.surface2Color : "transparent"
          }
          onTriggered: {
            Backend.copyToClipboard(root.general);
            App.showToast("已复制武将 ID：" + root.general);
          }
        }

        MenuItem {
          id: copyNameItem
          height: 32
          contentItem: Text {
            text: "复制武将名称"
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            verticalAlignment: Text.AlignVCenter
          }
          background: Rectangle {
            radius: 6
            color: copyNameItem.highlighted ? Config.surface2Color : "transparent"
          }
          onTriggered: {
            const trName = Lua.tr(root.general);
            Backend.copyToClipboard(trName);
            App.showToast("已复制：" + trName);
          }
        }
      }
    }

    // Left 112px Vertical 5-item Navigation Rail (below protruding photo)
    Column {
      id: tabsCol
      x: 4
      y: 210
      width: 112
      spacing: 2

      Repeater {
        model: root.navTabs
        delegate: Rectangle {
          id: navTab
          required property int index
          required property var modelData
          width: tabsCol.width
          height: 35
          radius: 12
          readonly property bool active: detailSwipeView.currentIndex === index
          color: active ? Config.primaryContainerColor
               : (tabHover.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

          HoverHandler { id: tabHover }
          W.TapHandler { onTapped: detailSwipeView.currentIndex = navTab.index }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            spacing: 4

            W.UiIcon {
              name: navTab.modelData.icon
              size: 15
              iconColor: navTab.active ? Config.primaryColor : Config.surfaceFaintTextColor
            }

            Text {
              Layout.fillWidth: true
              text: navTab.modelData.label
              fontSizeMode: Text.HorizontalFit
              minimumPixelSize: 12
              color: navTab.active ? Config.primaryContainerTextColor : Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: navTab.active ? Font.Bold : Font.Medium
              elide: Text.ElideRight
            }

            Text {
              visible: navTab.modelData.count > 0
              text: String(navTab.modelData.count)
              color: navTab.active ? Config.primaryColor : Config.surfaceFaintTextColor
              font.family: Config.fontMono
              font.pixelSize: 11
              font.weight: Font.Medium
            }
          }
        }
      }
    }

    // Right Primary-Container Content Card (#F1E3C4 in 月金 Light / primaryContainerColor)
    Rectangle {
      id: contentCard
      anchors.left: tabsCol.right
      anchors.leftMargin: 8
      anchors.right: parent.right
      anchors.rightMargin: 16
      anchors.top: parent.top
      anchors.topMargin: 16
      anchors.bottom: bottomActions.top
      anchors.bottomMargin: 10
      radius: 14
      color: root.cardBgColor
      clip: true

      SwipeView {
        id: detailSwipeView
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 14
        anchors.topMargin: 16
        anchors.bottomMargin: 12
        interactive: false
        currentIndex: 0
        clip: true

        Loader { active: SwipeView.isCurrentItem; sourceComponent: skillTextComponent }
        Loader { active: SwipeView.isCurrentItem; sourceComponent: skillAudioComponent }
        Loader { active: SwipeView.isCurrentItem; sourceComponent: statisticsComponent }
        Loader { active: SwipeView.isCurrentItem; sourceComponent: sameGeneralsComponent }
        Loader { active: SwipeView.isCurrentItem; sourceComponent: sourceCodeComponent }
        Loader { active: SwipeView.isCurrentItem; sourceComponent: checkSkinsComponent }
      }
    }

    // Bottom-Right 3 Action Pills (查看皮肤 / 设为关注 / 设为头像)
    RowLayout {
      id: bottomActions
      anchors.left: contentCard.left
      anchors.right: contentCard.right
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 12
      height: 32
      spacing: 10

      Item { Layout.fillWidth: true }

      // 1. Text Pill: 查看皮肤 / 返回技能
      AbstractButton {
        id: skinPill
        visible: Ltk.getSkinNamesByGeneral(root.general).length > 0
        hoverEnabled: true
        implicitHeight: 32
        horizontalPadding: 12
        implicitWidth: skinPillRow.implicitWidth + 24
        onClicked: detailSwipeView.currentIndex = (detailSwipeView.currentIndex === 5 ? 0 : 5)

        contentItem: RowLayout {
          id: skinPillRow
          spacing: 6
          W.UiIcon {
            name: detailSwipeView.currentIndex === 5 ? "arrowLeft" : "image"
            size: 15
            iconColor: Config.primaryColor
          }
          Text {
            text: detailSwipeView.currentIndex === 5 ? "返回详情" : Lua.tr("Check Skins")
            color: Config.primaryColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            font.weight: Font.DemiBold
          }
        }

        background: Rectangle {
          radius: 16
          color: skinPill.hovered ? Config.accentSoftColor : "transparent"
        }
      }

      // 2. Outlined Pill: 设为关注 / 取消关注
      AbstractButton {
        id: favPill
        hoverEnabled: true
        implicitHeight: 32
        horizontalPadding: 16
        implicitWidth: favPillRow.implicitWidth + 32
        onClicked: {
          const g = root.general;
          const fav = Config.favoriteGenerals;
          if (fav.includes(g)) {
            fav.splice(fav.indexOf(g), 1);
          } else {
            fav.push(g);
          }
          root.isFavor = fav.includes(g);
          Config.saveConf();
        }

        contentItem: RowLayout {
          id: favPillRow
          spacing: 6
          W.UiIcon {
            name: root.isFavor ? "starFill" : "star"
            size: 15
            iconColor: root.isFavor ? Config.primaryColor : Config.surfaceVarTextColor
          }
          Text {
            text: root.isFavor ? Lua.tr("Remove from Favorite") : Lua.tr("Set as Favorite")
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            font.weight: Font.Medium
          }
        }

        background: Rectangle {
          radius: 16
          color: favPill.hovered ? Config.surface2Color : Config.surfaceColor
          border.width: 1
          border.color: root.isFavor ? Config.accentLineColor : Config.outlineColor
        }
      }

      // 3. Tonal Pill: 设为头像
      AbstractButton {
        id: avatarPill
        visible: root.canSetAvatar
        enabled: detailGeneralCard.dataModel.name !== "" && !opTimer.running
                 && Cpp.self.avatar !== detailGeneralCard.dataModel.name
        hoverEnabled: true
        implicitHeight: 32
        horizontalPadding: 16
        implicitWidth: avaPillRow.implicitWidth + 32
        onClicked: {
          App.setBusy(true);
          opTimer.start();
          ClientInstance.notifyServer("UpdateAvatar", detailGeneralCard.dataModel.name);
        }

        contentItem: RowLayout {
          id: avaPillRow
          spacing: 6
          W.UiIcon {
            name: "user"
            size: 15
            iconColor: avatarPill.enabled ? Config.primaryColor : Config.disabledTextColor
          }
          Text {
            text: Cpp.self.avatar === detailGeneralCard.dataModel.name ? "当前头像" : Lua.tr("Set as Avatar")
            color: avatarPill.enabled ? Config.primaryContainerTextColor : Config.disabledTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            font.weight: Font.Bold
          }
        }

        background: Rectangle {
          radius: 16
          color: !avatarPill.enabled ? Config.disabledBgColor
               : (avatarPill.hovered ? Qt.darker(Config.primaryContainerColor, 1.05) : Config.primaryContainerColor)
        }
      }
    }
  }

  // ==================== Top-Left Protruding Archive Photo (160x224, -2deg) ====================
  Item {
    id: photoFrameWrap
    x: 0
    y: 0
    width: 160
    height: 224
    rotation: -2
    z: 6

    // Drop shadow behind tilted photo
    Rectangle {
      x: 3
      y: 6
      width: parent.width
      height: parent.height
      radius: 4
      color: "#3A22180A"
    }

    GeneralCardItem {
      id: detailGeneralCard
      dataModel: Ltk.createGeneralCardModel("caocao")
      anchors.centerIn: parent
      scale: Math.min(parent.width / width, parent.height / height)
      autoBack: false
      enabled: false
    }
  }

  // ==================== Tab 0: Skills ====================
  Component {
    id: skillTextComponent

    Flickable {
      id: skillPane
      clip: true
      contentWidth: width
      contentHeight: skillCol.implicitHeight + 8
      ScrollBar.vertical: W.CommonScrollBar {}

      ColumnLayout {
        id: skillCol
        width: skillPane.width - 8
        spacing: 8

        Rectangle {
          id: updateNoteBox
          readonly property string description: root.updateGroup?.descriptions?.[root.general] ?? ""
          visible: description.length > 0
          Layout.fillWidth: true
          implicitHeight: updateNoteLbl.implicitHeight + 14
          radius: 8
          color: root.cardSubtleFill
          border.width: 1
          border.color: root.cardSubtleBorder

          Text {
            id: updateNoteLbl
            anchors.fill: parent
            anchors.margins: 7
            text: updateNoteBox.visible
                ? (root.updateGroup.date + "　" + root.updateGroup.label + "　" + updateNoteBox.description) : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: Config.primaryColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            font.weight: Font.DemiBold
          }
        }

        TextEdit {
          id: generalText
          Layout.fillWidth: true
          color: root.cardInkColor
          property var savedtext: []
          function clearSavedText() { savedtext = []; }
          readOnly: true
          selectByKeyboard: true
          selectByMouse: false
          wrapMode: TextEdit.WordWrap
          textFormat: TextEdit.RichText
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(14)
          onLinkActivated: (link) => {
            if (link === "back") {
              text = savedtext.pop();
            } else {
              savedtext.push(text);
              text = '<a href="back">' + Lua.tr("Click to back") + '</a><br>' + Lua.tr(link);
            }
          }
        }

        RowLayout {
          id: relatedLegend
          property bool hasRelated: false
          visible: hasRelated
          spacing: 6

          Rectangle {
            width: 6
            height: 6
            radius: 3
            color: root.relatedInk
          }

          Text {
            text: "联动技能以蓝色显示"
            color: root.cardSubColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }
        }
      }

      Connections {
        target: Config
        function onDarkModeChanged() { Qt.callLater(skillPane.update); }
        function onThemeIndexChanged() { Qt.callLater(skillPane.update); }
      }

      function update() {
        if (!root.general) return;
        const data = Ltk.getGeneralDetail(root.general);
        contentY = 0;
        generalText.clear();
        generalText.clearSavedText();

        if (data.headnote !== "") {
          generalText.append(`<span style="color:${root.cardFaintColor};font-size:${Config.uiFontSize(12.5)}px">${Lua.tr(data.headnote)}</span>`);
        }

        if (data.companions.length > 0) {
          generalText.append(`<span style="color:${root.cardSubColor}"><b>${Lua.tr("Companions")}</b>：${data.companions.map(Lua.tr).join("、")}</span>`);
        }

        for (const t of data.skill) {
          if (!t.name.startsWith('#')) {
            const nameColor = t.is_related_skill ? root.relatedInk : root.cardInkColor;
            const bodyColor = t.is_related_skill ? root.relatedInk : root.cardInkColor;
            generalText.append(
              `<p style="line-height:1.55;margin-top:2px;margin-bottom:4px">` +
              `<span style="font-size:${Config.uiFontSize(14)}px;font-weight:700;color:${nameColor}">${Lua.tr(t.name)}</span>　` +
              `<span style="font-size:${Config.uiFontSize(13.5)}px;color:${bodyColor}">${t.description}</span></p>`
            );
          }
        }

        relatedLegend.hasRelated = data.skill.some(s => s.is_related_skill && !s.name.startsWith("#"));

        if (data.endnote !== "") {
          generalText.append(`<span style="color:${root.cardFaintColor};font-size:${Config.uiFontSize(12.5)}px">${Lua.tr(data.endnote)}</span>`);
        }
      }

      Component.onCompleted: update()
    }
  }

  // ==================== Tab 1: Audio Lines (2-col translucent cards) ====================
  Component {
    id: skillAudioComponent

    Flickable {
      id: audioFlick
      clip: true
      contentWidth: width
      contentHeight: audioGrid.implicitHeight + 8
      ScrollBar.vertical: W.CommonScrollBar {}

      GridLayout {
        id: audioGrid
        width: audioFlick.width - 8
        columns: 2
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
          model: ListModel { id: audioModel }

          delegate: Rectangle {
            id: lineCard
            required property string kind      // "skill" | "win" | "death"
            required property string name
            required property int idx
            required property bool specific
            readonly property bool spanFull: kind !== "skill"

            Layout.fillWidth: true
            Layout.columnSpan: spanFull ? 2 : 1
            Layout.preferredHeight: Math.max(48, lineCol.implicitHeight + 16)
            radius: 10
            color: lineHover.hovered ? root.cardSubtleHover : root.cardSubtleFill
            border.width: 1
            border.color: lineHover.hovered ? Config.accentLineColor : root.cardSubtleBorder

            HoverHandler { id: lineHover }

            readonly property string displayTitle: {
              if (kind === "win") return Lua.tr("Win audio");
              if (kind === "death") return Lua.tr("Death audio");
              return Lua.tr(name);
            }

            readonly property string quoteText: {
              let orig = "";
              if (kind === "win") orig = "!" + root.general;
              else if (kind === "death") orig = "~" + root.general;
              else orig = "$" + name + (specific ? "_" + root.general : "") + (idx ? String(idx) : "");
              const tr = Lua.tr(orig);
              return tr !== orig ? tr : "";
            }

            readonly property string chatCode: {
              if (kind === "win") return "$!" + root.general;
              if (kind === "death") return "$~" + root.general;
              return "$" + name + ":" + (idx ? String(idx) : "") + (specific ? ":" + root.general : "");
            }

            function playLine() {
              if (kind === "win" || kind === "death") {
                const ext = Ltk.getGeneralData(root.general).extension;
                const path = SkinBank.getAudio(root.general, ext, kind);
                if (path !== undefined) Backend.playSound(path);
                return;
              }
              if (specific) {
                const ext = Ltk.getGeneralData(root.general).extension;
                const path = SkinBank.getAudio(name + "_" + root.general, ext, "skill");
                if (path !== undefined) {
                  Backend.playSound(path, idx);
                  return;
                }
              }
              const sdat = Ltk.getSkillData(name);
              if (sdat) {
                const path = SkinBank.getAudio(name, sdat.extension, "skill");
                if (path !== undefined) Backend.playSound(path, idx);
              }
            }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 12
              anchors.rightMargin: 9
              spacing: 8

              ColumnLayout {
                id: lineCol
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                  spacing: 4
                  Text {
                    text: lineCard.displayTitle
                    color: root.cardInkColor
                    font.family: Config.fontBody
                    font.pixelSize: Config.uiFontSize(13)
                    font.weight: Font.Bold
                  }
                  Text {
                    visible: lineCard.kind === "skill" && lineCard.idx > 0
                    text: "(" + lineCard.idx + ")"
                    color: root.cardFaintColor
                    font.family: Config.fontMono
                    font.pixelSize: 11
                  }
                }

                Text {
                  visible: lineCard.quoteText !== ""
                  Layout.fillWidth: true
                  text: lineCard.quoteText
                  color: root.cardSubColor
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(12)
                  lineHeight: 1.35
                  wrapMode: Text.WordWrap
                }
              }

              Rectangle {
                width: 24
                height: 24
                radius: 12
                color: lineHover.hovered ? Config.primaryColor : Qt.alpha(Config.surfaceColor, 0.82)

                W.UiIcon {
                  anchors.centerIn: parent
                  name: "play"
                  size: 11
                  iconColor: lineHover.hovered ? Config.primaryTextColor : Config.primaryColor
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                  lineMenu.open();
                } else {
                  lineCard.playLine();
                }
              }
              onPressAndHold: {
                Backend.copyToClipboard(lineCard.chatCode);
                App.showToast(Lua.tr("Audio Code Copy Success"));
              }
            }

            Menu {
              id: lineMenu
              width: 156
              padding: 4
              background: Rectangle {
                radius: 10
                color: Config.surfaceColor
                border.width: 1
                border.color: Config.outlineVariantColor
              }
              MenuItem {
                text: Lua.tr("Copy Audio Code")
                onTriggered: {
                  Backend.copyToClipboard(lineCard.chatCode);
                  App.showToast(Lua.tr("Audio Code Copy Success"));
                }
              }
              MenuItem {
                enabled: lineCard.quoteText !== ""
                text: Lua.tr("Copy Audio Text")
                onTriggered: {
                  Backend.copyToClipboard(lineCard.quoteText);
                  App.showToast(Lua.tr("Audio Text Copy Success"));
                }
              }
            }
          }
        }
      }

      Text {
        anchors.centerIn: parent
        visible: audioModel.count === 0
        text: "该武将暂无配音台词"
        color: root.cardSubColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
      }

      function addSkillAudio(skill) {
        const gdata = Ltk.getGeneralData(root.general);
        const ext = gdata.extension;
        let found = false;
        for (let i = 0; i < 999; i++) {
          const fname = SkinBank.getAudioRealPath(skill + "_" + root.general + (i !== 0 ? String(i) : ""), ext, "skill");
          if (fname) {
            found = true;
            audioModel.append({ kind: "skill", name: skill, idx: i, specific: true });
          } else if (i > 0) {
            break;
          }
        }
        if (found) return;
        const skilldata = Ltk.getSkillData(skill);
        if (!skilldata) return;
        for (let i = 0; i < 999; i++) {
          const fname = SkinBank.getAudioRealPath(skill + (i !== 0 ? String(i) : ""), skilldata.extension, "skill");
          if (fname) {
            audioModel.append({ kind: "skill", name: skill, idx: i, specific: false });
          } else if (i > 0) {
            break;
          }
        }
      }

      function update() {
        if (!root.general) return;
        contentY = 0;
        audioModel.clear();
        const data = Ltk.getGeneralDetail(root.general);
        for (const t of data.skill) {
          if (!t.name.startsWith('#')) {
            addSkillAudio(t.name);
          }
        }
        const ext = Ltk.getGeneralData(root.general).extension;
        if (SkinBank.getAudioRealPath(root.general, ext, "win")) {
          audioModel.append({ kind: "win", name: root.general, idx: 0, specific: true });
        }
        if (SkinBank.getAudioRealPath(root.general, ext, "death")) {
          audioModel.append({ kind: "death", name: root.general, idx: 0, specific: true });
        }
        root.audioCount = audioModel.count;
      }

      Component.onCompleted: update()
    }
  }

  // ==================== Tab 2: Statistics & Profile KVs ====================
  Component {
    id: statisticsComponent

    Flickable {
      id: statsFlick
      clip: true
      contentWidth: width
      contentHeight: statsCol.implicitHeight + 8
      ScrollBar.vertical: W.CommonScrollBar {}

      property int descLen: 0
      property string descTierText: ""
      property string descTierTone: "gold"
      property int allTotal: 0
      property int allWin: 0
      property var modeRows: []
      property var profileKvs: []

      function trans(str) {
        const ret = Lua.tr(str);
        return ret === str ? Lua.tr("Official") : ret;
      }

      ColumnLayout {
        id: statsCol
        width: statsFlick.width - 8
        spacing: 0

        // Row 1: Character count & tier badge
        RowLayout {
          Layout.fillWidth: true
          Layout.minimumHeight: 38
          spacing: 6

          Text {
            text: "技能描述全字符数："
            color: root.cardSubColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
          }

          Text {
            text: String(statsFlick.descLen)
            color: root.cardInkColor
            font.family: Config.fontMono
            font.pixelSize: Config.uiFontSize(16)
            font.weight: Font.Bold
          }

          Text {
            text: "～"
            color: root.cardFaintColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
          }

          W.MTag {
            tone: statsFlick.descTierTone
            text: statsFlick.descTierText
          }

          Item { Layout.fillWidth: true }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: root.cardSubtleBorder
        }

        // Row 2: Match records (empty state or summary + per-mode rows)
        RowLayout {
          visible: statsFlick.allTotal === 0
          Layout.fillWidth: true
          Layout.minimumHeight: 42
          spacing: 8

          W.UiIcon {
            name: "trophy"
            size: 15
            iconColor: root.cardFaintColor
          }

          Text {
            text: "没有出战记录"
            color: root.cardInkColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            font.weight: Font.Medium
          }

          Text {
            Layout.fillWidth: true
            text: "完成对局后按游戏模式显示出战次数、胜利次数与胜率"
            color: root.cardFaintColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
            elide: Text.ElideRight
          }
        }

        ColumnLayout {
          visible: statsFlick.allTotal > 0
          Layout.fillWidth: true
          Layout.topMargin: 8
          Layout.bottomMargin: 6
          spacing: 6

          RowLayout {
            spacing: 8
            W.UiIcon { name: "trophy"; size: 15; iconColor: Config.primaryColor }
            Text {
              text: `总出战 ${statsFlick.allTotal} 场 · 胜利 ${statsFlick.allWin} 场 · 胜率 ${(statsFlick.allWin / statsFlick.allTotal * 100).toFixed(1)}%`
              color: root.cardInkColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: Font.DemiBold
            }
          }

          Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
              model: statsFlick.modeRows
              delegate: Rectangle {
                required property var modelData
                height: 26
                width: mrRow.implicitWidth + 16
                radius: 6
                color: root.cardSubtleFill
                border.width: 1
                border.color: root.cardSubtleBorder

                RowLayout {
                  id: mrRow
                  anchors.centerIn: parent
                  spacing: 6
                  Text {
                    text: parent.parent.modelData.mode
                    color: root.cardInkColor
                    font.family: Config.fontBody
                    font.pixelSize: Config.uiFontSize(12)
                    font.weight: Font.DemiBold
                  }
                  Text {
                    text: `${parent.parent.modelData.win}/${parent.parent.modelData.total} (${parent.parent.modelData.rate}%)`
                    color: Config.primaryColor
                    font.family: Config.fontMono
                    font.pixelSize: 11
                    font.weight: Font.Medium
                  }
                }
              }
            }
          }
        }

        // Section: 武将资料 (3 + 2 grid)
        RowLayout {
          Layout.fillWidth: true
          Layout.topMargin: 10
          Layout.bottomMargin: 8
          spacing: 10

          Text {
            text: "武将资料"
            color: Config.primaryColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
            font.weight: Font.Bold
            font.letterSpacing: 1.2
          }

          Rectangle {
            Layout.fillWidth: true
            height: 1
            color: root.cardSubtleBorder
          }
        }

        GridLayout {
          Layout.fillWidth: true
          columns: 6
          columnSpacing: 8
          rowSpacing: 8

          Repeater {
            model: statsFlick.profileKvs
            delegate: Rectangle {
              id: kvBox
              required property int index
              required property var modelData
              Layout.fillWidth: true
              Layout.columnSpan: index < 3 ? 2 : 3
              Layout.preferredHeight: 50
              radius: 10
              color: root.cardSubtleFill
              border.width: 1
              border.color: root.cardSubtleBorder

              ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 7
                anchors.bottomMargin: 7
                spacing: 2

                Text {
                  text: kvBox.modelData[0]
                  color: root.cardFaintColor
                  font.family: Config.fontBody
                  font.pixelSize: 11
                }

                Text {
                  Layout.fillWidth: true
                  text: kvBox.modelData[1]
                  color: root.cardInkColor
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(13)
                  font.weight: Font.DemiBold
                  elide: Text.ElideRight
                }
              }
            }
          }
        }
      }

      function update() {
        if (!root.general) return;
        const gen = root.general;
        const gdata = Ltk.getGeneralData(gen);
        profileKvs = [
          ["扩展包", Lua.tr(gdata.package) + (gdata.hidden ? (" · " + Lua.tr("Hidden General")) : "")],
          [Lua.tr("Title"), trans("#" + gen)],
          [Lua.tr("Designer"), trans("designer:" + gen)],
          [Lua.tr("Voice Actor"), trans("cv:" + gen)],
          [Lua.tr("Illustrator"), trans("illustrator:" + gen)]
        ];

        const len = Lua.fn(`function(general)
          local g = Fk.generals[general]
          if not g then return 0 end
          local allDesc = table.map(g:getSkillNameList(true, true), function(s)
            return Fk:translate(s) + Fk:translate(":" .. s)
          end)
          local ret = 0
          for _, s in ipairs(allDesc) do
            ret = ret + s:len()
          end
          return ret
        end`)(gen);
        descLen = len;

        if (len < 60) { descTierText = "惜墨如金 · 非常短"; descTierTone = "jade"; }
        else if (len < 80) { descTierText = "短小精悍 · 短"; descTierTone = "jade"; }
        else if (len < 115) { descTierText = "简明扼要 · 较短"; descTierTone = "jade"; }
        else if (len < 160) { descTierText = "恰到好处 · 适中"; descTierTone = "sky"; }
        else if (len < 210) { descTierText = "下笔成文 · 较长"; descTierTone = "gold"; }
        else if (len < 280) { descTierText = "洋洋洒洒 · 长"; descTierTone = "gold"; }
        else if (len <= 450) { descTierText = "鸿篇巨制 · 非常长"; descTierTone = "red"; }
        else { descTierText = "罄竹难书 · 极长"; descTierTone = "red"; }

        const addr = ClientInstance.peerAddress().replace(/'/g, "''");
        const safeGeneral = gen.replace(/'/g, "''");
        const query = `SELECT general, mode, role,
          COUNT(CASE result WHEN 1 THEN 1 END) AS win,
          COUNT() AS total
          FROM myGameData WHERE pid = ${Self.id} AND server_addr = '${addr}' AND general = '${safeGeneral}'
          GROUP BY mode;`;
        const result = Cpp.sqlquery(query);
        let tAll = 0, wAll = 0;
        const rows = [];
        for (const dat of result) {
          const total = parseInt(dat.total) || 0;
          const win = parseInt(dat.win) || 0;
          if (total > 0 && Lua.tr(dat.mode) !== dat.mode) {
            tAll += total;
            wAll += win;
            rows.push({
              mode: Lua.tr(dat.mode),
              total,
              win,
              rate: (win / total * 100).toFixed(1)
            });
          }
        }
        allTotal = tAll;
        allWin = wAll;
        modeRows = rows;
      }

      Component.onCompleted: update()
    }
  }

  // ==================== Tab 3: Same-Name Generals ====================
  Component {
    id: sameGeneralsComponent

    Item {
      GridView {
        id: otherSameLayout
        anchors.fill: parent
        clip: true
        cellWidth: Math.floor((width - 8) / Math.max(4, Math.floor((width - 8) / 76)))
        cellHeight: 74
        model: root.sameGeneralsList
        ScrollBar.vertical: W.CommonScrollBar {}

        delegate: Item {
          required property var modelData
          width: otherSameLayout.cellWidth
          height: otherSameLayout.cellHeight

          CompactGeneralCardItem {
            anchors.centerIn: parent
            dataModel: Ltk.createGeneralCardModel(parent.modelData)
            onClicked: {
              const target = parent.modelData;
              detailSwipeView.currentIndex = 0;
              root.changeGeneralDetailInside(target);
            }
          }
        }
      }

      ColumnLayout {
        anchors.centerIn: parent
        visible: root.sameGeneralsList.length === 0
        spacing: 6
        W.UiIcon {
          Layout.alignment: Qt.AlignHCenter
          name: "users"
          size: 22
          iconColor: root.cardFaintColor
        }
        Text {
          Layout.alignment: Qt.AlignHCenter
          text: "暂无其他同名武将"
          color: root.cardSubColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(13)
        }
      }
    }
  }

  // ==================== Tab 4: Collapsible Source Code Capsules ====================
  Component {
    id: sourceCodeComponent

    Flickable {
      id: srcFlick
      clip: true
      contentWidth: width
      contentHeight: srcList.implicitHeight + 12
      ScrollBar.vertical: W.CommonScrollBar {}

      component SourceAccordion: Rectangle {
        id: acc
        property string title: ""
        property string filePath: ""
        property string codeText: ""
        property bool available: true
        property bool expanded: false
        property var loaderFn: null

        Layout.fillWidth: true
        implicitHeight: expanded ? (36 + bodyCol.implicitHeight + 18) : 36
        radius: 10
        color: expanded ? Qt.alpha(Config.surfaceColor, Config.darkMode ? 0.22 : 0.78) : root.cardSubtleFill
        border.width: 1
        border.color: expanded ? Config.primaryColor : root.cardSubtleBorder
        clip: true

        ColumnLayout {
          anchors.fill: parent
          spacing: 0

          Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 36

            Text {
              anchors.centerIn: parent
              text: !acc.available ? (acc.title + "（源码不可用）")
                  : (acc.expanded ? (acc.title + "（点击折叠）") : (acc.title + "（点击查看源码）"))
              color: !acc.available ? root.cardFaintColor
                   : (acc.expanded ? Config.primaryColor : root.cardSubColor)
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: acc.expanded ? Font.DemiBold : Font.Medium
            }

            MouseArea {
              anchors.fill: parent
              enabled: acc.available
              cursorShape: acc.available ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: {
                if (!acc.expanded && acc.codeText === "" && acc.loaderFn) {
                  acc.loaderFn();
                }
                acc.expanded = !acc.expanded;
              }
            }
          }

          Rectangle {
            visible: acc.expanded
            Layout.fillWidth: true
            height: 1
            color: root.cardSubtleBorder
          }

          ColumnLayout {
            id: bodyCol
            visible: acc.expanded
            Layout.fillWidth: true
            Layout.margins: 9
            spacing: 5

            RowLayout {
              Layout.fillWidth: true
              spacing: 8

              Text {
                Layout.fillWidth: true
                text: acc.filePath
                color: root.cardFaintColor
                font.family: Config.fontMono
                font.pixelSize: 11
                elide: Text.ElideMiddle
              }

              W.MIconButton {
                small: true
                iconName: "copy"
                iconSize: 13
                onClicked: {
                  Backend.copyToClipboard(acc.codeText);
                  App.showToast("已复制源码到剪贴板");
                }
              }
            }

            TextEdit {
              Layout.fillWidth: true
              color: root.cardInkColor
              font.family: Config.fontMono
              font.pixelSize: Config.uiFontSize(12)
              readOnly: true
              wrapMode: Text.WrapAnywhere
              selectByKeyboard: true
              selectByMouse: true
              textFormat: Text.PlainText
              text: acc.codeText
            }
          }
        }
      }

      ColumnLayout {
        id: srcList
        width: srcFlick.width - 8
        spacing: 8

        SourceAccordion {
          id: generalAcc
          title: "武将定义"
          loaderFn: function() {
            const gen = root.general;
            const dat = Ltk.getGeneralData(gen);
            const relPath = `packages/${dat.extension}/pkg/${dat.package}/init.lua`;
            const wholePath = `${Cpp.path}/${relPath}`;
            if (!Fs.exists(wholePath)) {
              filePath = relPath;
              codeText = "-- 本地源码不可用";
              return;
            }
            const readFile = Lua.fn(`function(path)
              local f = io.open(path)
              if not f then return "" end
              local ret = f:read("a")
              f:close()
              return ret
            end`);
            const fileContent = readFile("./" + relPath) || "";

            function extractGeneralSnippet(content, name) {
              if (!content) return { snippet: content, startLine: -1, endLine: -1 };
              const lines = content.split(/\r?\n/);
              let startLine = -1;
              for (let i = 0; i < lines.length; i++) {
                const m = lines[i].match(/General(?::new)?\s*\(/);
                if (!m) continue;
                let parenCount = 0, foundClose = false, seg = "";
                for (let j = i; j < lines.length; j++) {
                  const fragment = (j === i) ? lines[j].slice(lines[j].indexOf('(')) : lines[j];
                  seg += (j === i ? fragment : '\n' + lines[j]);
                  for (let k = 0; k < fragment.length; k++) {
                    if (fragment[k] === '(') parenCount++;
                    else if (fragment[k] === ')') {
                      parenCount--;
                      if (parenCount === 0) { foundClose = true; break; }
                    }
                  }
                  if (foundClose) break;
                }
                const escName = name.replace(/[\\^$*+?.()|[\]{}]/g, '\\$&');
                const reSecond = new RegExp(`,\\s*["']${escName}["']`);
                if (reSecond.test(seg)) { startLine = i; break; }
              }
              if (startLine === -1) return { snippet: content, startLine: -1, endLine: -1 };
              let nextStartLine = lines.length;
              for (let i2 = startLine + 1; i2 < lines.length; i2++) {
                if (/General(?::new)?\s*\(/.test(lines[i2]) || /^\s*return\b/.test(lines[i2])) {
                  nextStartLine = i2;
                  break;
                }
              }
              return {
                snippet: lines.slice(startLine, nextStartLine).join("\n"),
                startLine: startLine + 1,
                endLine: nextStartLine
              };
            }

            const sObj = extractGeneralSnippet(fileContent, gen);
            filePath = relPath + (sObj.startLine > 0 ? `:${sObj.startLine}-${sObj.endLine}` : "");
            codeText = sObj.snippet;
          }
        }

        Repeater {
          model: root.sourceSkillNames
          delegate: SourceAccordion {
            required property string modelData
            title: Lua.tr(modelData)
            available: !!Lua.evaluate(`Fk.skill_skels["${modelData}"] and Fk.skill_skels["${modelData}"].file_path`)
            loaderFn: function() {
              const path = Lua.evaluate(`Fk.skill_skels["${modelData}"] and Fk.skill_skels["${modelData}"].file_path`);
              if (!path) {
                filePath = "";
                codeText = "-- 源码不可用";
                return;
              }
              const readFile = Lua.fn(`function(p)
                local f = io.open(p)
                if not f then return "" end
                local ret = f:read("a")
                f:close()
                return ret
              end`);
              filePath = String(path).replace(/^\.\//, "");
              codeText = readFile(path) || "";
            }
          }
        }
      }

      function update() {
        contentY = 0;
        generalAcc.expanded = false;
        generalAcc.codeText = "";
        generalAcc.filePath = "";
      }
    }
  }

  // ==================== Tab 5: Skin Viewer ====================
  Component {
    id: checkSkinsComponent
    GeneralSkinOverview {
      general: root.general
    }
  }
}
