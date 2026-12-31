// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W
import Fk.Components.Common

import LunarLtk

W.PageBase {
  id: root
  objectName: "SkinSetting"
  property var skins: getSkins()
  property var unsolvedSkins: []
  readonly property var currentDownloadArr: SkinCache.batchSkins
  property bool pause: SkinCache.batchPaused

  readonly property var downloadPool: SkinCache.batchPool
  readonly property int activeCount: SkinCache.batchActiveCount
  property int maxConcurrent: SkinCache.batchMaxConcurrent
  readonly property var skinProgress: SkinCache.batchProgress
  readonly property int completedSkins: SkinCache.batchCompletedSkins
  property int legacyStallTimeout: SkinCache.legacyStallTimeout
  property int initialCompletedOffset: 0
  readonly property int readySkinCount: skins.length - unsolvedSkins.length + Math.max(0, completedSkins - initialCompletedOffset)

  signal allFinished()

  onPauseChanged: {
    if (SkinCache.batchPaused !== pause) SkinCache.batchPaused = pause;
  }

  onMaxConcurrentChanged: {
    if (SkinCache.batchMaxConcurrent !== maxConcurrent) SkinCache.batchMaxConcurrent = maxConcurrent;
  }

  onLegacyStallTimeoutChanged: {
    if (SkinCache.legacyStallTimeout !== legacyStallTimeout) SkinCache.legacyStallTimeout = legacyStallTimeout;
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 30
    spacing: 20
    RowLayout {
      Layout.alignment: Qt.AlignTop
      Text {
        id: skinCount
        text: Lua.tr("Skins Count: ")
        font.bold: true
        color: Config.mutedColor
        font.pixelSize: 30
      }
      Text {
        text: `${root.readySkinCount} / ${root.skins.length}`
        font.bold: true
        color: Config.mutedColor
        font.pixelSize: 30
      }
      Text {
        Layout.leftMargin: 50
        text: Lua.tr("Download Threads: ") + String(root.maxConcurrent)
        font.bold: true
        color: Config.mutedColor
        font.pixelSize: 22
      }
    }
    Rectangle {
      Layout.fillHeight: true
      Layout.fillWidth: true
      color: "transparent"
      border.width: 2
      border.color: Config.lineColor
      radius: 5

      Item {
        anchors.fill: parent
        anchors.margins: 20

        Text {
          id: batchProgress
          visible: root.currentDownloadArr.length > 0
          text: Lua.tr(root.pause ? "Paused: %1 / %2 skins" : "This batch: %1 / %2 skins")
            .arg(root.completedSkins).arg(root.currentDownloadArr.length)
          font.pixelSize: Config.uiFontSize(16)
          font.bold: true
          color: Config.accentColor
        }

        LogEdit {
          id: log
          objectName: "skinDownloadLog"
          anchors.fill: parent
          anchors.topMargin: batchProgress.visible ? batchProgress.height + 10 : 0
        }
      }
    }
  }

  Button {
    anchors {
      top: parent.top
      topMargin: 30
      right: parent.right
      rightMargin: 30
    }
    text: Lua.tr(currentDownloadArr.length > 0 ? (root.pause ? "Continue Download" : "Pause Download") : "Start Download")
    enabled: currentDownloadArr.length > 0 || root.unsolvedSkins.length > 0
    onClicked: {
      if (currentDownloadArr.length === 0) {
        root.startDownloadArray()
      } else if (root.pause) {
        root.pause = false;
        root.continueDownload();
      } else root.pause = true;
    }
  }

  // 记录本页日志列表与 SkinCache.batchLogs 之间的起始偏移量
  property int logOffset: 0

  Connections {
    target: SkinCache
    function onBatchPausedChanged() {
      if (root.pause !== SkinCache.batchPaused) root.pause = SkinCache.batchPaused;
    }
    function onBatchLogAppended(text) {
      root.addLog(text);
    }
    function onBatchLogUpdated(row, text) {
      const idx = root.logOffset + row;
      if (idx >= 0 && idx < log.model.count) {
        log.model.setProperty(idx, "logText", text);
      }
    }
    function onBatchAllFinished(completed, failed, total) {
      root.initialCompletedOffset = 0;
      root.unsolvedSkins = root.getUnsolvedSkins(root.skins);
      root.allFinished();
    }
  }

  function checkLegacyStalls(now = Date.now()) {
    return SkinCache.checkLegacyStalls(now);
  }

  function continueDownload() {
    SkinCache.continueBatchDownload();
  }

  function startDownloadArray() {
    initialCompletedOffset = 0;
    unsolvedSkins = getUnsolvedSkins(skins);
    SkinCache.startBatchDownload(unsolvedSkins);
  }

  function getSkins() {
    return Lua.fn(`function()
      local skins, seen = {}, {}
      for _, group in pairs(Fk.skin_packages) do
        for _, skin in pairs(group) do
          local key = skin.path .. "\\n" .. skin.name .. "\\n" .. tostring(skin.revision or 1)
          if not seen[key] then
            seen[key] = true
            table.insert(skins, skin)
          end
        end
      end
      return skins
    end`)() ?? []
  }

  function getUnsolvedSkins(list) {
    return list.filter(s => SkinCache.missing(s).length > 0);
  }

  function addLog(msg) {
    log.append({
      logText: msg
    })
  }

  Component.onCompleted: {
    unsolvedSkins = getUnsolvedSkins(skins);
    initialCompletedOffset = SkinCache.batchCompletedSkins;
    addLog(Lua.tr("Total skins %1, %2 skins waiting for downloading").arg(skins.length).arg(root.unsolvedSkins.length));
    logOffset = log.model.count;
    // 恢复后台正在进行或刚完成的批量下载日志
    for (let i = 0; i < SkinCache.batchLogs.length; i++) {
      addLog(SkinCache.batchLogs[i]);
    }
  }
}
