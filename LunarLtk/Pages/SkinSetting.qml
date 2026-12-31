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
  property var currentDownloadArr: []
  property bool pause: false

  property var downloadPool: []
  property int poolIdx: 0
  property int activeCount: 0
  property int maxConcurrent: 5
  property var skinResults: []

  signal downloaded(bool ok, string path)
  signal allFinished()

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
        text: {
          return `${root.skins.length - root.unsolvedSkins.length} / ${root.skins.length}`
        }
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

      LogEdit {
        id: log
        anchors.fill: parent
        anchors.margins: 20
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
    enabled: root.unsolvedSkins.length > 0
    onClicked: {
      if (currentDownloadArr.length === 0) {
        root.startDownloadArray()
      } else if (root.pause) {
        root.pause = false;
        root.addLog(Lua.tr("Continue Skin Downloading"))
        root.pumpDownload();
        if (root.activeCount === 0 && root.poolIdx >= root.downloadPool.length) {
          root.allFinished();
        }
      } else root.pause = true;
    }
  }

  Connections {
    target: Backend
    function onAssetsDownloadFinished(ok, path, error) {
      const doneIdx = downloadPool.findIndex(f => f.dest === path);
      if (doneIdx < 0 || doneIdx >= poolIdx || downloadPool[doneIdx].finished) return;
      downloadPool[doneIdx].finished = true;
      const idx = doneIdx + 1;
      if (ok) {
        const spl = path.split("/")
        root.addLog(`<font color='green'><b>${Lua.tr("Download Success")}[${idx}/${downloadPool.length}]</b></font>: ${Lua.tr(spl[spl.length - 1] ?? path)}  ${spl}`)
      } else {
        root.addLog(`<font color='red'><b>${Lua.tr("Download Fail")}[${idx}/${downloadPool.length}]</b>: ${error}`)
      }
      downloaded(ok, path)
    }
  }

  onDownloaded: (ok, path) => {
    activeCount--;
    const doneIdx = downloadPool.findIndex(f => f.dest === path);
    if (doneIdx >= 0 && !ok) {
      for (const i of downloadPool[doneIdx].skinIndices) skinResults[i] = false;
    }
    if (pause) {
      addLog(Lua.tr("Skin Downloading Paused"));
      // 暂停期间所有在飞下载都已收尾且池已排空时，也要正常收尾
      if (activeCount === 0 && poolIdx >= downloadPool.length) {
        allFinished()
      }
      return;
    }
    pumpDownload();
    if (activeCount === 0 && poolIdx >= downloadPool.length) {
      allFinished()
    }
  }

  onAllFinished: {
    const failed = skinResults.filter(r => !r).length;
    addLog(Lua.tr("All skins downloaded: success: %1; fail: %2; total: %3").arg(currentDownloadArr.length - failed).arg(failed).arg(currentDownloadArr.length));
    currentDownloadArr = [];
    pause = false;
    unsolvedSkins = getUnsolvedSkins(skins);
  }

  function startDownloadArray() {
    addLog(Lua.tr("Start Downloading Skins"));
    currentDownloadArr = [...unsolvedSkins];
    skinResults = currentDownloadArr.map(() => true);
    poolIdx = 0;
    activeCount = 0;

    downloadPool = generateFiles();
    if (!downloadPool.length) { allFinished(); return; }
    for (let i = 0; i < Math.min(maxConcurrent, downloadPool.length); i++) {
      pumpDownload();
    }
  }

  function downloadFile(file) {
    root.addLog(`${Lua.tr("Downloading: ")}${file.path + file.fileName}`);
    Fs.downloadFileToAssets(file.url, file.dest);
  }

  function missingFiles(skin) {
    if (!/^https?:\/\//.test(skin.path)) return [];
    const dir = Ltk.skinAssetDir(skin);
    const names = skin.is_skel ? skin.files : [skin.name];
    return names.filter(name => !Fs.resolveFile(`${Cpp.path}/assets/${dir}${Ltk.encodeSkinPath(name)}`))
      .map(name => ({
        path: skin.path,
        fileName: name,
        url: Ltk.skinRemoteUrl(skin, name),
        dest: dir + name
      }));
  }

  function generateFiles() {
    // 多个皮肤共享贴图时，下载器只对同一目标回调一次。
    const jobs = new Map();
    currentDownloadArr.forEach((skin, i) => {
      for (const file of missingFiles(skin)) {
        if (!jobs.has(file.dest)) {
          file.skinIndices = [];
          jobs.set(file.dest, file);
        }
        jobs.get(file.dest).skinIndices.push(i);
      }
    });
    return Array.from(jobs.values());
  }

  function pumpDownload() {
    if (poolIdx >= downloadPool.length) return;
    const file = downloadPool[poolIdx];
    poolIdx++;
    activeCount++;
    downloadFile(file);
  }

  function getSkins() {
    return Lua.evaluate(`(function()
      local skins = {}
      local full_paths = {}
      for g, v in pairs(Fk.skin_packages) do
        for skin, skin_data in pairs(v) do
          local key = tostring(skin_data.path) .. "|" .. tostring(skin_data.name) .. "|" .. tostring(skin_data.version or "")
          if not table.contains(full_paths, key) then
            table.insert(full_paths, key)
            table.insert(skins, skin_data)
          end
        end
      end
      return skins
    end)()`) ?? []
  }

  function getUnsolvedSkins(items) {
    return items.filter(s => missingFiles(s).length > 0);
  }

  function addLog(msg) {
    log.append({
      logText: msg
    })
  }

  Component.onCompleted: {
    unsolvedSkins = getUnsolvedSkins(skins);
    log.append({
      logText: Lua.tr("Total skins %1, %2 skins waiting for downloading").arg(skins.length).arg(root.unsolvedSkins.length)
    })
  }
}
