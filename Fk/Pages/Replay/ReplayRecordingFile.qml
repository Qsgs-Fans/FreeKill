// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import Fk
import Fk.Components.Common
import Fk.Widgets as W

Item {
  id: root

  function formatRepDate(repDate) {
    if (!repDate || repDate.length < 14) return repDate || "";
    return `${repDate.slice(0, 4)}-${repDate.slice(4, 6)}-${repDate.slice(6, 8)} ${repDate.slice(8, 10)}:${repDate.slice(10, 12)}`;
  }

  RowLayout {
    anchors.fill: parent
    spacing: 12

    // Left Bookmarked Replays List (.rep-list)
    ListView {
      id: list
      Layout.fillWidth: true
      Layout.fillHeight: true
      clip: true
      spacing: 6
      ScrollBar.vertical: W.CommonScrollBar {}
      model: ListModel { id: model }

      ColumnLayout {
        anchors.centerIn: parent
        visible: model.count === 0
        spacing: 8
        W.UiIcon {
          Layout.alignment: Qt.AlignHCenter
          name: "star"
          size: 26
          iconColor: Config.surfaceFaintTextColor
        }
        Text {
          Layout.alignment: Qt.AlignHCenter
          text: "暂无已收藏或本地保存的录像"
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: 14
        }
        Text {
          Layout.alignment: Qt.AlignHCenter
          text: "可在「战绩一览」中收藏对局，或在右侧打开本地 .fk.rep 文件"
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: 12
        }
      }

      delegate: Rectangle {
        id: favRow
        required property int index
        required property string fileName
        required property string repDate
        required property string playerName
        required property string gameMode
        required property string _general
        required property string role
        required property string resultKey
        required property var query

        width: list.width - 6
        height: 58
        radius: 10
        readonly property bool selected: list.currentIndex === index
        color: selected
             ? (Config.darkMode ? Qt.tint(Config.surfaceColor, Qt.alpha(Config.primaryColor, 0.14)) : "#FFFDF8")
             : Config.surfaceColor
        border.width: selected ? 1.5 : 1
        border.color: selected ? Config.primaryColor
                    : (favHover.hovered ? Config.outlineColor : Config.outlineVariantColor)

        HoverHandler { id: favHover }

        W.TapHandler {
          onTapped: {
            list.currentIndex = favRow.index;
            commentEdit.updateText();
          }
        }

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          spacing: 12

          Rectangle {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 8
            color: Config.primaryContainerColor

            W.UiIcon {
              anchors.centerIn: parent
              name: "starFill"
              size: 14
              iconColor: Config.primaryColor
            }
          }

          Avatar {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            general: favRow._general
          }

          ColumnLayout {
            Layout.preferredWidth: 185
            spacing: 2

            RowLayout {
              spacing: 6
              Text {
                text: Lua.tr(favRow.gameMode)
                color: Config.surfaceTextColor
                font.family: Config.fontBody
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
              }
              W.MTag {
                visible: favRow.resultKey !== "unknown"
                tone: favRow.resultKey === "Game Win" ? "gold" : "mute"
                text: Lua.tr(favRow.resultKey)
              }
            }

            Text {
              Layout.fillWidth: true
              text: favRow.playerName + " · " + Lua.tr(favRow._general) + " · " + Lua.tr(favRow.role)
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              elide: Text.ElideRight
            }
          }

          Text {
            Layout.fillWidth: true
            text: (favRow.query?.my_comment && favRow.query.my_comment !== "⭐")
                ? favRow.query.my_comment : "点击添加备注…"
            color: (favRow.query?.my_comment && favRow.query.my_comment !== "⭐")
                 ? Config.surfaceVarTextColor : Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: 12
            elide: Text.ElideRight
          }

          Text {
            text: root.formatRepDate(favRow.repDate)
            color: Config.surfaceFaintTextColor
            font.family: Config.fontMono
            font.pixelSize: 12
          }

          W.MButton {
            size: "xs"
            variant: "gold"
            iconName: "play"
            text: "播放"
            onClicked: {
              Config.observing = true;
              Config.replaying = true;
              Backend.playRecord("recording/" + favRow.fileName);
            }
          }

          W.MIconButton {
            small: true
            iconName: "trash"
            customColor: Config.errorColor
            onClicked: {
              const safeFileName = favRow.fileName.replace(/'/g, "''");
              Backend.removeRecord(favRow.fileName);
              Cpp.sqlquery(`DELETE FROM starredRecording WHERE replay_name = '${safeFileName}';`);
              const removedIdx = favRow.index;
              model.remove(removedIdx);
              if (list.currentIndex >= model.count) {
                list.currentIndex = model.count - 1;
              }
              commentEdit.updateText();
            }
          }
        }
      }
    }

    // Right 276px Note & Local File Action Panel
    Rectangle {
      id: replayDetail
      Layout.preferredWidth: 276
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        W.SectionEyebrow {
          Layout.fillWidth: true
          text: "录像备注"
        }

        W.MTextField {
          id: commentEdit
          Layout.fillWidth: true
          placeholderText: list.currentIndex >= 0 ? "为所选录像添加备注…" : "请先在左侧选择一条录像"
          enabled: list.currentIndex >= 0 && list.currentIndex < model.count

          function updateText() {
            if (list.currentIndex < 0 || list.currentIndex >= model.count) {
              text = "";
              return;
            }
            const mdata = model.get(list.currentIndex);
            text = mdata?.query?.my_comment ?? "";
          }

          onTextEdited: {
            if (!ClientInstance.checkSqlString(text)) return;
            if (list.currentIndex < 0 || list.currentIndex >= model.count) return;
            const mdata = model.get(list.currentIndex);
            if (!mdata) return;
            const safeFileName = mdata.fileName.replace(/'/g, "''");
            const safeComment = text.replace(/'/g, "''");
            Cpp.sqlquery(`REPLACE INTO starredRecording (id, replay_name, my_comment)
              VALUES (${mdata.query?.id ?? 'NULL'}, '${safeFileName}', '${safeComment}');`);
            mdata.query = Cpp.sqlquery(
              `SELECT * FROM starredRecording WHERE replay_name = '${safeFileName}';`)[0] ?? {};
          }
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          W.MButton {
            id: replayBtn
            Layout.fillWidth: true
            variant: "gold"
            iconName: "play"
            text: Lua.tr("Play the Replay")
            enabled: list.currentIndex >= 0 && list.currentIndex < model.count
            onClicked: {
              const mdata = model.get(list.currentIndex);
              if (!mdata) return;
              Config.observing = true;
              Config.replaying = true;
              Backend.playRecord("recording/" + mdata.fileName);
            }
          }

          W.MButton {
            id: delBtn
            variant: "danger"
            iconName: "trash"
            text: Lua.tr("Delete Replay")
            enabled: list.currentIndex >= 0 && list.currentIndex < model.count
            onClicked: {
              const mdata = model.get(list.currentIndex);
              if (!mdata) return;
              const safeFileName = mdata.fileName.replace(/'/g, "''");
              Backend.removeRecord(mdata.fileName);
              Cpp.sqlquery(`DELETE FROM starredRecording WHERE replay_name = '${safeFileName}';`);
              model.remove(list.currentIndex);
              if (list.currentIndex >= model.count) list.currentIndex = model.count - 1;
              commentEdit.updateText();
            }
          }
        }

        Item { Layout.fillHeight: true }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        W.SectionEyebrow {
          Layout.fillWidth: true
          text: "外部录像文件"
        }

        W.MButton {
          Layout.fillWidth: true
          iconName: "upload"
          text: Lua.tr("Replay from File")
          onClicked: fdialog.open()
        }
      }
    }
  }

  FileDialog {
    id: fdialog
    nameFilters: ["FK Rep Files (*.fk.rep)"]
    onAccepted: {
      Config.observing = true;
      Config.replaying = true;
      Backend.playRecord(selectedFile.toString());
    }
  }

  function replayResult(result, role, winner) {
    switch (Number(result)) {
    case 1: return "Game Win";
    case 2: return "Game Lose";
    case 3: return "Game Draw";
    }
    if (!winner) return "Game Draw";
    if (/^-?\d+(\+-?\d+)*$/.test(winner) || !role || role === "unknown") return "unknown";
    return winner.split("+").includes(role) ? "Game Win" : "Game Lose";
  }

  function updateList() {
    model.clear();
    const data = Backend.ls("recording");
    data.reverse();
    data.forEach(s => {
      const d = s.split(".");
      if (d.length !== 8) return;
      const [t, name, mode, general, role, winner] = d;
      const safeFileName = s.replace(/'/g, "''");
      const query = Cpp.sqlquery(`SELECT s.*, d.result FROM starredRecording AS s
        LEFT JOIN myGameData AS d ON d.id = s.id
        WHERE s.replay_name = '${safeFileName}';`)[0] ?? {};
      if (query.id === "#null") {
        query.id = null;
      } else {
        query.id = parseInt(query.id);
        if (query.id !== query.id) query.id = null;
      }

      model.append({
        fileName: s,
        repDate: t,
        playerName: name,
        gameMode: mode,
        _general: general,
        role: role,
        resultKey: replayResult(query.result, role, winner),
        query,
      });
    });
    if (model.count > 0) {
      list.currentIndex = 0;
      commentEdit.updateText();
    }
  }

  Component.onCompleted: {
    updateList();
  }
}
