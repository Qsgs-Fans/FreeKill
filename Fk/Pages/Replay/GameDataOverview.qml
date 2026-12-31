// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Components.Common
import Fk.Widgets as W

Item {
  id: root

  property int totalMatches: 0
  property int winMatches: 0
  property int loseMatches: 0
  property int maxWinStreak: 0
  property var recordingMap: ({})
  property var endgameMap: ({})
  property var starredMap: ({})

  readonly property string winRateText: totalMatches > 0
    ? ((winMatches / totalMatches) * 100).toFixed(1) : "0.0"

  function pad2(n) {
    return n < 10 ? ("0" + n) : String(n);
  }

  function formatMatchTime(unixSec) {
    const date = new Date(unixSec * 1000);
    return `${date.getFullYear()}-${pad2(date.getMonth() + 1)}-${pad2(date.getDate())} ${pad2(date.getHours())}:${pad2(date.getMinutes())}`;
  }

  component SummaryCard: Rectangle {
    property string label: ""
    property string mainValue: ""
    property string unitText: ""
    property bool accent: false

    Layout.fillWidth: true
    Layout.preferredHeight: 68
    radius: 12
    color: Config.surfaceColor
    border.width: 1
    border.color: Config.outlineVariantColor

    ColumnLayout {
      anchors.fill: parent
      anchors.leftMargin: 14
      anchors.rightMargin: 14
      anchors.topMargin: 10
      anchors.bottomMargin: 10
      spacing: 4

      Text {
        text: parent.parent.label
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: 12
      }

      RowLayout {
        spacing: 4
        Text {
          text: parent.parent.parent.mainValue
          color: parent.parent.parent.accent ? Config.primaryColor : Config.surfaceTextColor
          font.family: Config.fontMono
          font.pixelSize: 21
          font.weight: Font.Bold
        }
        Text {
          visible: parent.parent.parent.unitText !== ""
          text: parent.parent.parent.unitText
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: 12
          Layout.alignment: Qt.AlignBottom
          Layout.bottomMargin: 2
        }
      }
    }
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: 10

    // 4 Summary Stat Cards (.rep-stats)
    RowLayout {
      Layout.fillWidth: true
      spacing: 10

      SummaryCard {
        label: "总场次"
        mainValue: String(root.totalMatches)
        unitText: "局"
      }

      SummaryCard {
        label: "胜率"
        mainValue: root.winRateText
        unitText: "%"
        accent: true
      }

      SummaryCard {
        label: "胜 / 负"
        mainValue: root.winMatches + " · " + root.loseMatches
        unitText: "胜·负"
      }

      SummaryCard {
        label: "最长连胜"
        mainValue: String(root.maxWinStreak)
        unitText: "连胜"
      }
    }

    // Match History List (.rep-list)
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
          name: "trophy"
          size: 26
          iconColor: Config.surfaceFaintTextColor
        }
        Text {
          Layout.alignment: Qt.AlignHCenter
          text: "暂无对局战绩记录"
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: 14
        }
      }

      delegate: Rectangle {
        id: repRow
        required property int index
        required property int id
        required property int time
        required property int result
        required property string mode
        required property string general
        required property string deputy_general
        required property string role

        width: list.width - 6
        height: Config.touchUi ? Math.max(50, Config.touchHeight + 8) : 50
        radius: 10
        color: Config.surfaceColor
        border.width: 1
        border.color: rowHover.hovered ? Config.outlineColor : Config.outlineVariantColor

        readonly property bool hasRecording: !!root.recordingMap[String(id)]
        readonly property bool hasEndgame: !!root.endgameMap[String(id)]
        readonly property bool isStarred: !!root.starredMap[String(id)]

        HoverHandler { id: rowHover }

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          spacing: 12

          // Win / Lose / Draw Badge
          Rectangle {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 8
            color: repRow.result === 1 ? Config.primaryContainerColor
                 : (repRow.result === 2 ? Qt.alpha(Config.surfaceTextColor, 0.07) : Config.infoContainerColor)

            Text {
              anchors.centerIn: parent
              text: repRow.result === 1 ? "胜" : (repRow.result === 2 ? "负" : "平")
              color: repRow.result === 1 ? Config.primaryContainerTextColor
                   : (repRow.result === 2 ? Config.surfaceVarTextColor : Config.infoContainerTextColor)
              font.family: Config.fontBody
              font.pixelSize: 13
              font.weight: Font.Bold
            }
          }

          // Mode
          Text {
            Layout.preferredWidth: 96
            text: Lua.tr(repRow.mode)
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: 13
            font.weight: Font.Medium
            elide: Text.ElideRight
          }

          // Avatar + General(/Deputy)
          RowLayout {
            Layout.preferredWidth: 164
            spacing: 8

            Avatar {
              Layout.preferredWidth: 30
              Layout.preferredHeight: 30
              general: repRow.general
            }

            Avatar {
              visible: !!repRow.deputy_general
              Layout.preferredWidth: 30
              Layout.preferredHeight: 30
              general: repRow.deputy_general || "diaochan"
            }

            Text {
              Layout.fillWidth: true
              text: Lua.tr(repRow.general) + (repRow.deputy_general ? (" / " + Lua.tr(repRow.deputy_general)) : "")
              color: Config.primaryColor
              font.family: Config.fontBody
              font.pixelSize: 13
              font.weight: Font.DemiBold
              elide: Text.ElideRight
            }
          }

          // Role
          Text {
            Layout.preferredWidth: 64
            text: Lua.tr(repRow.role)
            color: Config.surfaceVarTextColor
            font.family: Config.fontBody
            font.pixelSize: 13
            elide: Text.ElideRight
          }

          // Timestamp
          Text {
            Layout.fillWidth: true
            text: root.formatMatchTime(repRow.time)
            color: Config.surfaceFaintTextColor
            font.family: Config.fontMono
            font.pixelSize: 12
            elide: Text.ElideRight
          }

          // Actions: 回放 / 终盘 / 收藏
          W.MButton {
            size: "sm"
            variant: "ghost"
            iconName: "play"
            text: repRow.hasRecording ? "回放" : "已过期"
            enabled: repRow.hasRecording
            onClicked: {
              Config.observing = true;
              Config.replaying = true;
              Backend.playBlobRecord(repRow.id);
            }
          }

          W.MButton {
            size: "sm"
            variant: "ghost"
            iconName: "eye"
            text: "终盘"
            enabled: repRow.hasEndgame
            onClicked: {
              Config.observing = true;
              Config.replaying = true;
              Backend.reviewGameOverScene(repRow.id);
            }
          }

          W.MButton {
            size: "sm"
            variant: "ghost"
            iconName: repRow.isStarred ? "starFill" : "star"
            text: repRow.isStarred ? "已收藏" : "收藏"
            enabled: repRow.hasRecording && !repRow.isStarred
            onClicked: {
              const fileName = Backend.saveBlobRecordToFile(repRow.id);
              const safeFileName = (fileName + '.fk.rep').replace(/'/g, "''");
              Cpp.sqlquery(`REPLACE INTO starredRecording (id, replay_name, my_comment)
                VALUES (${repRow.id}, '${safeFileName}', '');`);
              const nextMap = Object.assign({}, root.starredMap);
              nextMap[String(repRow.id)] = true;
              root.starredMap = nextMap;
              App.showToast("已收藏录像");
            }
          }
        }
      }
    }
  }

  Component.onCompleted: {
    model.clear();
    const recMap = {};
    const endMap = {};
    const starMap = {};
    for (const r of Cpp.sqlquery("SELECT id FROM myGameRecordings;")) recMap[String(r.id)] = true;
    for (const r of Cpp.sqlquery("SELECT id FROM myGameRoomData;")) endMap[String(r.id)] = true;
    for (const r of Cpp.sqlquery("SELECT id FROM starredRecording WHERE id IS NOT NULL;")) starMap[String(r.id)] = true;
    recordingMap = recMap;
    endgameMap = endMap;
    starredMap = starMap;

    const data = ClientInstance.getMyGameData();
    let wins = 0, loses = 0, curStreak = 0, bestStreak = 0;
    for (let i = data.length - 1; i >= 0; i--) {
      const res = parseInt(data[i].result);
      if (res === 1) {
        wins++;
        curStreak++;
        if (curStreak > bestStreak) bestStreak = curStreak;
      } else {
        if (res === 2) loses++;
        curStreak = 0;
      }
    }
    totalMatches = data.length;
    winMatches = wins;
    loseMatches = loses;
    maxWinStreak = bestStreak;

    data.forEach(s => {
      s.id = parseInt(s.id);
      s.time = parseInt(s.time);
      s.pid = parseInt(s.pid);
      s.result = parseInt(s.result);
      s.deputy_general = s.deputy_general ?? "";
      model.append(s);
    });
  }
}
