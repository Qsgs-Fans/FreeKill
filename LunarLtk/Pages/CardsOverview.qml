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

  property bool loaded: false
  property bool roomPool: false
  property bool banOnly: false
  readonly property bool standalonePage: !banOnly && (root.parent instanceof StackView)
  readonly property var banned: roomPool ? (Lua.client.disabled_cards ?? []) : Config.disabledCards
  property var roomBans: ({})
  property var allCardsInPkg: []
  property int totalPhysicalCards: 0

  readonly property var filteredCards: {
    const q = searchField.text.trim().toLowerCase();
    if (!q) return allCardsInPkg;
    return allCardsInPkg.filter(c =>
      Lua.tr(c.name).toLowerCase().includes(q) || String(c.name).toLowerCase().includes(q));
  }

  function isBanned(card) {
    return root.roomPool || (card.canDisable && banned.includes(card.name));
  }

  W.SceneCanvas {
    anchors.fill: parent
    visible: !root.banOnly
  }

  RowLayout {
    anchors.fill: parent
    spacing: 0

    // Left Package Rail (140px)
    Rectangle {
      Layout.preferredWidth: root.width < 520 ? 112 : 144
      Layout.fillHeight: true
      color: root.banOnly ? "transparent" : Config.surface2Color

      Rectangle {
        visible: !root.banOnly
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Config.outlineVariantColor
      }

      ListView {
        id: listView
        anchors.fill: parent
        anchors.margins: 4
        clip: true
        spacing: 2
        model: ListModel { id: packages }

        delegate: Rectangle {
          id: pkgItem
          required property string name
          required property int banCount
          required property int index
          width: listView.width
          height: 48
          radius: 8
          readonly property bool active: listView.currentIndex === index
          color: pkgHover.hovered && !active ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent"

          Rectangle {
            visible: pkgItem.active
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 24
            radius: 1.5
            color: Config.primaryColor
          }

          HoverHandler { id: pkgHover }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 5
            spacing: 3

            Text {
              Layout.fillWidth: true
              text: Lua.tr(pkgItem.name)
              color: pkgItem.active ? Config.primaryColor : Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(15)
              font.weight: pkgItem.active ? Font.DemiBold : Font.Normal
              elide: Text.ElideRight
            }

            Text {
              visible: pkgItem.banCount > 0
              text: String(pkgItem.banCount)
              color: Config.errorColor
              font.family: Config.fontMono
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }
          }

          W.TapHandler {
            onTapped: listView.currentIndex = pkgItem.index
          }
        }

        onCurrentIndexChanged: vanishAnim.start()
      }
    }

    // Right Main Content Area
    ColumnLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.leftMargin: root.banOnly ? 8 : 16
      Layout.rightMargin: root.banOnly ? 4 : 16
      Layout.topMargin: root.banOnly ? 6 : 12
      Layout.bottomMargin: root.banOnly ? 4 : 12
      spacing: 8

      // Header Row (.dex-head)
      Item {
        id: overviewHeader
        Layout.fillWidth: true
        Layout.preferredHeight: Math.ceil(Math.max(32, bar.implicitHeight) * 5 / 4)
        visible: !root.banOnly
        RowLayout {
          id: bar
          anchors.verticalCenter: parent.verticalCenter
          transformOrigin: Item.Left
          // 在原基础上整体缩小 1/4（5/3 * 3/4 = 5/4），窄屏按控件正常宽度限制放大倍数。
          scale: Math.min(5 / 4, Math.max(1, parent.width) / Math.max(1, implicitWidth))
          width: parent.width / scale
          spacing: 10

          Text {
            text: root.roomPool ? "本房间禁用卡牌" : Lua.tr("Cards Overview")
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: 22
            font.weight: Font.Bold
          }

          Text {
            visible: packages.count > 0 && listView.currentIndex >= 0
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: 160
            elide: Text.ElideRight
            text: Lua.tr(packages.get(Math.max(0, listView.currentIndex))?.name ?? "")
                  + " · 共 " + root.allCardsInPkg.length + " 种牌 · " + root.totalPhysicalCards + " 张"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }

          Item { visible: packages.count === 0 || listView.currentIndex < 0; Layout.fillWidth: true }

          W.MTextField {
            id: searchField
            small: true
            leadingIcon: "search"
            clearable: true
            Layout.preferredWidth: 170
            Layout.minimumWidth: 80
            placeholderText: "搜索牌名"
          }

          W.MButton {
            visible: root.standalonePage
            size: "sm"
            variant: "ghost"
            iconName: "exit"
            text: Lua.tr("Quit")
            onClicked: App.quitPage()
          }
        }
      }

      // Card Grid + Right Detail Panel
      RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12

        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true

          GridView {
            id: gridView
            anchors.fill: parent
            clip: true
            cellHeight: 142
            cellWidth: 102
            model: root.filteredCards
            ScrollBar.vertical: W.CommonScrollBar {}

            delegate: CardItem {
              id: tile
              autoBack: false
              showDetail: false
              selectable: true
              property int dupCount: 0
              required property var modelData
              dataModel: Ltk.createCardModel(modelData.cid)

              Rectangle {
                visible: cardDetail.selectedCard && cardDetail.selectedCard.cid === tile.modelData.cid
                anchors.fill: parent
                anchors.margins: -2
                z: 9
                radius: 6
                color: "transparent"
                border.width: 2
                border.color: Config.primaryColor
              }

              Rectangle {
                anchors.fill: parent
                z: 10
                radius: 4
                color: "black"
                opacity: root.isBanned(tile.modelData) ? 0.5 : 0
              }

              GlowText {
                z: 11
                visible: root.isBanned(tile.modelData)
                anchors.centerIn: parent
                text: Lua.tr("Prohibit")
                font.family: Config.li2Name
                font.pixelSize: 34
                font.weight: Font.Medium
                color: "#E4D5A0"
                glow.color: "black"
                glow.spread: 0.3
                glow.radius: 5
              }

              Rectangle {
                visible: tile.dupCount > 1
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 4
                z: 12
                height: 18
                width: cntLbl.implicitWidth + 10
                radius: 5
                color: "#CC1E1C18"

                Text {
                  id: cntLbl
                  anchors.centerIn: parent
                  text: "x" + tile.dupCount
                  color: "#F3CC81"
                  font.family: Config.fontMono
                  font.pixelSize: 11
                  font.weight: Font.Bold
                }
              }

              Component.onCompleted: {
                if (modelData.cards) {
                  dataModel.suit = "";
                  dataModel.number = 0;
                  dataModel.color = "";
                  dupCount = modelData.cards.length;
                }
              }

              onClicked: cardDetail.selectCardEntry(modelData)
            }
          }

          ColumnLayout {
            anchors.centerIn: parent
            visible: root.loaded && (packages.count === 0 || gridView.count === 0)
            spacing: 6
            W.UiIcon {
              Layout.alignment: Qt.AlignHCenter
              name: "cards"
              size: 24
              iconColor: Config.surfaceFaintTextColor
            }
            Text {
              Layout.alignment: Qt.AlignHCenter
              text: packages.count === 0
                  ? Lua.tr(root.roomPool ? "No banned cards in room" : "No bannable cards")
                  : "未找到匹配的卡牌"
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(14)
            }
          }
        }

        // Right 278px Solid Card Detail Panel
        Rectangle {
          id: cardDetail
          visible: selectedCard !== null
          property var selectedCard: null
          property int cid: 1
          property var cards: null

          Layout.preferredWidth: Math.min(284, Math.max(190, root.width * 0.26))
          Layout.fillHeight: true
          radius: 12
          color: Config.surfaceColor
          border.width: 1
          border.color: Config.outlineVariantColor

          function selectCardEntry(entry) {
            if (!entry) {
              selectedCard = null;
              return;
            }
            cid = entry.cid;
            selectedCard = entry;
            cards = entry.cards;
            updateCard();
          }

          function updateCard() {
            const data = Ltk.createCardModel(cid);
            detailFlickable.contentY = 0;
            const suitTable = {
              spade: "♠", heart: '<font color="#B3261E">♥</font>',
              club: "♣", diamond: '<font color="#B3261E">♦</font>',
              nosuit: "无花色",
            };

            if (!cards) {
              detailCard.dataModel = data;
              detailCard.dupCount = 1;
            } else {
              data.color = "";
              data.suit = "";
              data.number = 0;
              detailCard.dataModel = data;
              detailCard.dupCount = cards.length;
            }
            detailCard.known = true;
            cardText.clear();
            cardText.clearSavedText();
            audioRow.clear();
            cardText.append(Lua.tr(":" + data.name));
            root.addCardAudio(data);
            const skills = Ltk.getCard(cid).special_skills || [];
            if (skills.length > 0) {
              cardText.append("<br/><b>" + Lua.tr("Special card skills:") + "</b>");
              skills.forEach(t => {
                cardText.append("<b>" + Lua.tr(t) + "</b>：" + Lua.tr(":" + t));
              });
            }

            if (cards) {
              cardText.append("<br/><span style='color:#8A857A'>" + Lua.tr("Every suit & number:") + "</span>");
              cardText.append(cards.map(c => ((suitTable[c.suit] || "") + Ltk.convertNumber(c.number))).join(", "));
            }
          }

          ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Flickable {
              id: detailFlickable
              Layout.fillWidth: true
              Layout.fillHeight: true
              Layout.margins: 14
              flickableDirection: Flickable.VerticalFlick
              contentWidth: width
              contentHeight: detailLayout.implicitHeight
              clip: true
              ScrollBar.vertical: W.CommonScrollBar {}

              ColumnLayout {
                id: detailLayout
                width: detailFlickable.width - 4
                spacing: 10

                CardItem {
                  id: detailCard
                  Layout.alignment: Qt.AlignHCenter
                  dataModel: Ltk.createCardModel(1)
                  known: false
                  showDetail: false
                  selectable: true
                  property int dupCount: 1
                }

                RowLayout {
                  Layout.alignment: Qt.AlignHCenter
                  spacing: 6
                  W.MTag {
                    visible: !!cardDetail.selectedCard
                    tone: "gold"
                    text: cardDetail.selectedCard ? Lua.tr(cardDetail.selectedCard.name) : ""
                  }
                  W.MTag {
                    visible: !!cardDetail.selectedCard
                    tone: "mute"
                    text: cardDetail.selectedCard ? Lua.tr(cardDetail.selectedCard.extension) : ""
                  }
                }

                TextEdit {
                  id: cardText
                  color: Config.surfaceVarTextColor
                  property var savedtext: []
                  function clearSavedText() { savedtext = []; }
                  Layout.fillWidth: true
                  readOnly: true
                  selectByKeyboard: true
                  selectByMouse: false
                  wrapMode: TextEdit.WordWrap
                  textFormat: TextEdit.RichText
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(13)
                  onLinkActivated: (link) => {
                    if (link === "back") {
                      text = savedtext.pop();
                    } else {
                      savedtext.push(text);
                      text = '<a href="back">' + Lua.tr("Click to back") + '</a><br>' + Lua.tr(link);
                    }
                  }
                }

                GridLayout {
                  visible: audioRow.count > 0
                  Layout.fillWidth: true
                  columns: 2
                  columnSpacing: 6
                  rowSpacing: 6

                  Repeater {
                    model: ListModel { id: audioRow }
                    delegate: W.MButton {
                      required property string audioType
                      required property string extension
                      Layout.fillWidth: true
                      size: "xs"
                      iconName: "volume"
                      text: {
                        if (audioType === "male") return Lua.tr("Male Audio");
                        if (audioType === "female") return Lua.tr("Female Audio");
                        if (audioType === "equip_effect") return Lua.tr("Equip Effect Audio");
                        return Lua.tr("Equip Use Audio");
                      }
                      onClicked: {
                        const data = Ltk.getCardData(cardDetail.cid);
                        let path;
                        if (audioType === "male" || audioType === "female") {
                          path = SkinBank.getAudio(data.name, extension, "card/" + audioType);
                        } else if (audioType === "equip_effect") {
                          path = SkinBank.getAudio(data.name, extension, "card");
                        } else {
                          Backend.playSound("./audio/card/common/" + extension);
                          return;
                        }
                        if (path) Backend.playSound(path);
                      }
                    }
                  }
                }

                Rectangle {
                  visible: !root.roomPool && !!cardDetail.selectedCard?.canDisable
                  Layout.fillWidth: true
                  implicitHeight: 38
                  radius: 8
                  color: Config.surface2Color
                  border.width: 1
                  border.color: Config.outlineVariantColor

                  RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8

                    Text {
                      Layout.fillWidth: true
                      text: Lua.tr("Disable Card")
                      color: Config.surfaceTextColor
                      font.family: Config.fontBody
                      font.pixelSize: Config.uiFontSize(13)
                      font.weight: Font.Medium
                    }

                    W.MSwitch {
                      checked: !!cardDetail.selectedCard && root.banned.includes(cardDetail.selectedCard.name)
                      onToggled: {
                        const card = cardDetail.selectedCard;
                        if (root.roomPool || !card?.canDisable) return;
                        const names = Config.disabledCards.filter(n => n !== card.name);
                        if (checked) names.push(card.name);
                        Config.saveCardBanScheme(names);
                      }
                    }
                  }
                }
              }
            }

            Rectangle {
              Layout.fillWidth: true
              height: 1
              color: Config.outlineVariantColor
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.preferredHeight: 38
              Layout.leftMargin: 14
              Layout.rightMargin: 14

              Text {
                text: "牌堆中数量"
                color: Config.surfaceFaintTextColor
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(12)
              }

              Item { Layout.fillWidth: true }

              Text {
                text: "x" + detailCard.dupCount
                color: Config.primaryColor
                font.family: Config.fontMono
                font.pixelSize: Config.uiFontSize(13)
                font.weight: Font.Bold
              }
            }
          }
        }
      }
    }
  }

  PropertyAnimation {
    id: vanishAnim
    target: gridView
    property: "opacity"
    to: 0
    duration: 100
    onFinished: {
      if (listView.currentIndex < 0 || listView.currentIndex >= packages.count) {
        root.allCardsInPkg = [];
        root.totalPhysicalCards = 0;
        cardDetail.selectedCard = null;
        return;
      }
      const pkg = listView.model.get(listView.currentIndex).name;
      const idList = root.roomPool ? root.roomBans[pkg] : Ltk.getCards(pkg);
      const cardList = idList.map(id => Ltk.getCardData(id));
      if (root.roomPool) {
        const mapped = cardList.map(c => ({ name: c.name, extension: pkg, cid: c.cid, canDisable: c.canDisable }));
        root.allCardsInPkg = mapped;
        root.totalPhysicalCards = mapped.length;
        cardDetail.selectCardEntry(mapped[0] || null);
        appearAnim.start();
        return;
      }

      const groupedCardList = [];
      const groupedCards = {};
      let physTotal = 0;
      cardList.forEach(c => {
        if (root.banOnly && !c.canDisable) return;
        physTotal++;
        const name = c.name;
        if (!groupedCards[name]) {
          groupedCardList.push(name);
          groupedCards[name] = [];
        }
        groupedCards[name].push({
          canDisable: c.canDisable,
          cid: c.cid,
          suit: c.suit,
          number: c.number,
        });
      });

      const model = [];
      groupedCardList.forEach(name => {
        const cards = groupedCards[name];
        if (cards.length === 1) {
          model.push({
            name: name,
            extension: pkg,
            canDisable: cards[0].canDisable,
            suit: cards[0].suit,
            number: cards[0].number,
            cid: cards[0].cid,
          });
        } else {
          model.push({
            name: name,
            cid: cards[0].cid,
            cards: cards,
            extension: pkg,
            canDisable: cards[0].canDisable,
          });
        }
      });
      root.allCardsInPkg = model;
      root.totalPhysicalCards = physTotal;
      cardDetail.selectCardEntry(model[0] || null);
      appearAnim.start();
    }
  }

  PropertyAnimation {
    id: appearAnim
    target: gridView
    property: "opacity"
    to: 1
    duration: 130
  }

  function loadAudio(cardName, type, extension, orig_extension) {
    const prefix = AppPath + "/packages/";
    const suffix = cardName + ".mp3";
    const midfix = type === "equip_effect" ? "" : (type + "/");
    let fname = prefix + extension + "/audio/card/" + midfix + suffix;
    if (Fs.exists(fname)) {
      audioRow.append({ audioType: type, extension: extension });
    } else {
      fname = prefix + orig_extension + "/audio/card/" + midfix + suffix;
      if (Fs.exists(fname)) {
        audioRow.append({ audioType: type, extension: orig_extension });
      }
    }
  }

  function addCardAudio(card) {
    const extension = card.extension;
    const orig_extension = Ltk.getCardExtensionByName(card.name);
    loadAudio(card.name, "male", extension, orig_extension);
    loadAudio(card.name, "female", extension, orig_extension);
    if (audioRow.count === 0 && card.type === 3) {
      loadAudio(card.name, "equip_effect", extension, orig_extension);
      if (audioRow.count === 0) {
        let subType = "armor";
        if (card.subtype === "defensive_ride" || card.subtype === "offensive_ride") {
          subType = "horse";
        } else if (card.subtype === "weapon") {
          subType = "weapon";
        }
        audioRow.append({ audioType: "equip_use", extension: subType });
      }
    }
  }

  function loadPackages() {
    if (loaded) return;
    const packs = Ltk.getAllCardPack(root.banOnly);
    if (root.roomPool) {
      root.roomBans = Ltk.getRoomCardBans() || {};
      packs.sort((a, b) => (root.roomBans[b]?.length ?? 0) - (root.roomBans[a]?.length ?? 0));
    }
    packs.forEach(name => {
      const banCount = root.roomBans[name]?.length ?? 0;
      if (!Config.serverHiddenPacks.includes(name) && (!root.roomPool || banCount > 0)) {
        packages.append({ name, banCount });
      }
    });
    loaded = true;
  }

  Component.onCompleted: {
    loadPackages();
  }
}
