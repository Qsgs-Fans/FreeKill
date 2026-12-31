// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W
import LunarLtk
import LunarLtk.Components.Photo

Item {
  id: gallery
  anchors.fill: parent
  focus: true

  signal finish()

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    onWheel: wheel => wheel.accepted = true
  }

  readonly property color panelBg: Config.surfaceColor
  readonly property color cardBg: Config.surfaceColor
  readonly property color inputBg: Config.surface2Color
  readonly property color borderColor: Config.outlineVariantColor
  readonly property color accent: Config.primaryColor
  readonly property color textPrimary: Config.surfaceTextColor
  readonly property color textSecondary: Config.surfaceVarTextColor
  readonly property color primaryBtnBg: Config.primaryColor
  readonly property color primaryBtnHover: Config.primaryHoverColor
  readonly property color primaryBtnBorder: Config.accentLineColor
  readonly property color errorColor: Config.errorColor
  readonly property color warnColor: Config.warnColor
  readonly property color infoColor: Config.infoColor
  readonly property string titleFont: Config.fontBody

  // ---- 响应式布局与平台适配 ----
  readonly property bool isAndroid: Qt.platform.os === "android"
  readonly property real layerOversample: isAndroid ? 1.5 : 2.0
  readonly property bool isNarrow: width < 740
  property bool _galleryLoaded: false
  property bool mobileDetailOpen: false
  property bool fullPreviewOpen: false
  property bool generalsExpanded: false
  property bool errorDetailExpanded: false

  // ---- 筛选与数据状态 ----
  property bool recentOnly: false         // 最近更新模式（按版本更新与最新收录倒序排列）
  property string typeFilter: "all"       // all | skel | video | gif | image
  property string statusFilter: "all"     // all | ready | pending | update | downloading | failed
  property var allSkins: []
  property var skinByKey: ({})
  property string selectedKey: ""
  property string previewKey: ""
  property int dataTick: 0
  property int statusTick: 0

  // ---- 分批异步缓存检查 ----
  property int checkCursor: 0
  property int checkedRemoteCount: 0
  property int totalRemoteCount: 0
  readonly property bool isCheckingCache: checkedRemoteCount < totalRemoteCount

  // ---- 网格皮肤按缓存顺序逐个挂载调度（避免同时解码多套骨骼导致卡顿） ----
  property var mountedSkinKeys: ({})
  property var mountQueue: []        // [{ key, index }]
  property int mountTick: 0
  property int mountEpoch: 0

  onTypeFilterChanged: resetCardMounts()
  onStatusFilterChanged: resetCardMounts()
  onRecentOnlyChanged: resetCardMounts()

  // ---- 单皮肤 5 并发下载调度 ----
  readonly property int maxConcurrent: 5
  property var skinDownloads: ({})   // skinKey -> { total, ready, queued: [], active: {}, failed: {} }
  property var downloadQueue: []     // [{ skinKey, skin, file, dest }]
  property var activeDests: ({})     // dest -> true
  property var destWaiters: ({})     // dest -> [skinKey, ...]
  property bool pumpingDownloads: false

  readonly property bool hasGifSkins: {
    const _t = dataTick;
    return allSkins.some(item => item.kind === "gif");
  }
  readonly property bool hasUpdateSkins: {
    const _t = statusTick;
    return allSkins.some(item => item.state === "update");
  }
  readonly property bool hasFailedSkins: {
    const _t = statusTick;
    return allSkins.some(item => item.state === "failed");
  }
  readonly property bool hasDownloadingSkins: {
    const _t = statusTick;
    return allSkins.some(item => item.state === "downloading");
  }

  readonly property var filteredSkins: {
    const _d = dataTick;
    if (statusFilter !== "all") {
      const _s = statusTick;
    } else if (recentOnly) {
      const _c = isCheckingCache;
    }
    const rawQuery = searchField.text.trim().toLowerCase();
    const terms = rawQuery ? rawQuery.split(/\s+/).filter(Boolean) : [];
    const list = allSkins.filter(item => {
      if (typeFilter !== "all" && item.kind !== typeFilter) return false;
      if (statusFilter !== "all") {
        // 检查中不归入待下载或其他确定状态
        if (item.state !== statusFilter) return false;
      }
      if (terms.length > 0) {
        for (let i = 0; i < terms.length; i++) {
          if (!item.searchKey.includes(terms[i])) return false;
        }
      }
      return true;
    });
    if (recentOnly) {
      return list.slice().sort((a, b) => {
        const aUpd = a.state === "update" ? 1 : 0;
        const bUpd = b.state === "update" ? 1 : 0;
        if (aUpd !== bUpd) return bUpd - aUpd;
        const aRev = (a.revision || 1) > 1 ? 1 : 0;
        const bRev = (b.revision || 1) > 1 ? 1 : 0;
        if (aRev !== bRev) return bRev - aRev;
        const ordDiff = (b.order || 0) - (a.order || 0);
        if (ordDiff !== 0) return ordDiff;
        return kindPriority(b.kind) - kindPriority(a.kind);
      });
    }
    return list;
  }

  readonly property var updateCandidateSkins: {
    const _d = dataTick;
    const _s = statusTick;
    return filteredSkins.filter(item => item.state === "update");
  }

  readonly property int updateCandidateCount: updateCandidateSkins.length

  readonly property var selectedItem: {
    const _d = dataTick;
    const _s = statusTick;
    if (selectedKey && skinByKey[selectedKey]) return skinByKey[selectedKey];
    return filteredSkins.length > 0 ? filteredSkins[0] : null;
  }

  readonly property string selectedState: {
    const _s = statusTick;
    return selectedItem ? selectedItem.state : "";
  }

  readonly property int selectedMissingCount: {
    const _s = statusTick;
    return selectedItem ? selectedItem.missingCount : 0;
  }

  readonly property bool canPreviewSelected: {
    const _s = statusTick;
    const item = selectedItem;
    if (!item || !previewKey || previewKey !== item.key) return false;
    if (item.state !== "ready") return false;
    if (item.kind === "skel" && !item.canPlaySkel) return false;
    if (item.kind === "unknown") return false;
    return true;
  }

  // ---- 辅助函数 ----
  function stableStringify(val) {
    if (val === null || val === undefined) return "";
    if (typeof val !== "object") return JSON.stringify(val);
    if (Array.isArray(val)) return "[" + val.map(stableStringify).join(",") + "]";
    const keys = Object.keys(val).sort();
    return "{" + keys.map(k => JSON.stringify(k) + ":" + stableStringify(val[k])).join(",") + "}";
  }

  function stripKnownExt(name) {
    return String(name || "").replace(/\.(png|jpe?g|webp|gif|mp4|bmp)$/i, "");
  }

  function computeDisplayName(rawName) {
    const raw = String(rawName || "");
    const translated = Lua.tr(raw);
    if (translated && translated !== raw) return translated;
    const noExt = stripKnownExt(raw);
    if (noExt.includes("、")) {
      const parts = noExt.split("、").filter(p => p.length > 0);
      if (parts.length > 0) return parts[parts.length - 1];
    }
    return noExt || raw;
  }

  function classifyKind(skin) {
    if (skin.is_skel) return "skel";
    const lower = String(skin.name || "").toLowerCase();
    if (lower.endsWith(".mp4")) return "video";
    if (lower.endsWith(".gif")) return "gif";
    if (/\.(png|jpe?g|webp|bmp)$/.test(lower)) return "image";
    return "unknown";
  }

  function kindPriority(kind) {
    switch (kind) {
      case "skel": return 4;
      case "video": return 3;
      case "gif": return 2;
      case "image": return 1;
      default: return 0;
    }
  }

  function kindLabel(kind) {
    switch (kind) {
      case "skel": return "骨骼";
      case "video": return "视频";
      case "gif": return "动图";
      case "image": return "图片";
      default: return "未知";
    }
  }

  function stateLabel(state) {
    switch (state) {
      case "checking": return "检查中";
      case "ready": return "已就绪";
      case "update": return "有更新";
      case "pending": return "待下载";
      case "downloading": return "下载中";
      case "failed": return "失败";
      default: return "";
    }
  }

  function stateBadgeColor(state) {
    switch (state) {
      case "downloading": return Config.infoContainerColor;
      case "failed": return Config.errorContainerColor;
      case "ready": return Config.successContainerColor;
      default: return Config.surface2Color;
    }
  }

  function stateTextColor(state) {
    switch (state) {
      case "ready": return Config.successContainerTextColor;
      case "failed": return Config.errorContainerTextColor;
      case "update": return warnColor;
      case "downloading": return infoColor;
      default: return textPrimary;
    }
  }

  // 与 LtkLuaUtil.resolveSkeletonSkin 保持一致的动作解析，动态生成可用动作按钮
  function extractAvailableActions(skin) {
    if (!skin || !skin.is_skel) return [];
    const extra = skin.extra_data || {};
    const defs = [
      { id: "shown", label: "登场" },
      { id: "attack", label: "出杀" },
      { id: "skill", label: "技能" },
      { id: "hurt", label: "受伤" },
      { id: "kill", label: "击杀" }
    ];
    const hasAnim = (action) => {
      const roles = ["body", "bg", "front"];
      for (let i = 0; i < roles.length; i++) {
        const r = roles[i];
        let val;
        if (action === "skill") {
          val = extra[r + "_skill_anim"] ?? extra[r + "_special_anim"] ?? extra.skill_anim ?? extra.special_anim ?? "";
        } else {
          val = extra[r + "_" + action + "_anim"] ?? extra[action + "_anim"] ?? "";
        }
        if (typeof val === "string" && val.length > 0) return true;
      }
      if (extra.body_sources && typeof extra.body_sources[action] === "string" && extra.body_sources[action].length > 0) {
        return true;
      }
      if (extra.layer_settings && typeof extra.layer_settings === "object") {
        const layerNames = Object.keys(extra.layer_settings);
        for (let i = 0; i < layerNames.length; i++) {
          const s = extra.layer_settings[layerNames[i]];
          if (s && typeof s[action + "_anim"] === "string" && s[action + "_anim"].length > 0) return true;
        }
      }
      return false;
    };
    return defs.filter(d => hasAnim(d.id));
  }

  // 绝不触发远程下载的缩略图解析：仅使用本地已存在图片/动图，否则回退武将原画
  function resolveThumbInfo(item) {
    if (!item || !item.skin) return { source: "", isFallback: true };
    const skin = item.skin;
    if (item.kind === "image" || item.kind === "gif") {
      if (!item.isRemote) {
        return { source: Cpp.path + "/" + SkinCache.encodePath(skin.path + skin.name), isFallback: false };
      }
      const dir = SkinCache.directory(skin);
      const localPath = `${Cpp.path}/assets/${dir}${SkinCache.encodePath(skin.name)}`;
      if (Fs.resolveFile(localPath)) {
        return { source: localPath, isFallback: false };
      }
    }
    const genPic = SkinBank.getGeneralPicture(item.primaryGeneral);
    return { source: genPic || "", isFallback: true };
  }

  function fileTotalCount(skin) {
    if (!skin) return 0;
    if (skin.is_skel) {
      const set = new Set(Array.from(skin.files || []));
      return set.size;
    }
    return 1;
  }

  function selectSkinByKey(key, openMobile) {
    if (!key || !skinByKey[key]) return;
    const changed = selectedKey !== key;
    selectedKey = key;
    generalsExpanded = false;
    errorDetailExpanded = false;
    if (openMobile && isNarrow) mobileDetailOpen = true;

    const item = skinByKey[key];
    if (item && !item.checked) {
      checkSingleItem(item);
      statusTick++;
    }
    if (changed) {
      // 先卸载旧预览再加载新预览，避免两套骨骼同时运行
      previewKey = "";
      previewSwitchTimer.restart();
    } else if (!previewKey) {
      previewSwitchTimer.restart();
    }
  }

  function handleBackNavigation() {
    if (fullPreviewOpen) {
      fullPreviewOpen = false;
      return;
    }
    if (generalsExpanded) {
      generalsExpanded = false;
      return;
    }
    if (errorDetailExpanded) {
      errorDetailExpanded = false;
      return;
    }
    if (isNarrow && mobileDetailOpen) {
      mobileDetailOpen = false;
      return;
    }
    finish();
  }

  // ---- 逐个顺序挂载网格皮肤（仅针对已缓存就绪的皮肤，按列表顺序一次挂载 1 个） ----
  function resetCardMounts() {
    skinMountTimer.stop();
    mountQueue = [];
    mountedSkinKeys = ({});
    mountTick++;
    Qt.callLater(function() {
      if (gallery) gallery.mountEpoch++;
    });
  }

  function requestCardMount(key, idx) {
    if (!key || mountedSkinKeys[key]) return;
    for (let i = 0; i < mountQueue.length; i++) {
      if (mountQueue[i].key === key) {
        mountQueue[i].index = idx;
        return;
      }
    }
    mountQueue.push({ key: key, index: idx });
    mountQueue.sort((a, b) => a.index - b.index);
    if (!skinMountTimer.running) {
      skinMountTimer.start();
      Qt.callLater(gallery.pumpCardMount);
    }
  }

  function cancelCardMount(key) {
    if (!key || mountQueue.length === 0) return;
    for (let i = mountQueue.length - 1; i >= 0; i--) {
      if (mountQueue[i].key === key) mountQueue.splice(i, 1);
    }
    if (mountQueue.length === 0) skinMountTimer.stop();
  }

  function pumpCardMount() {
    if (!gallery || !gallery.visible) {
      skinMountTimer.stop();
      return;
    }
    while (mountQueue.length > 0) {
      const next = mountQueue.shift();
      if (!next || !next.key || mountedSkinKeys[next.key]) continue;
      const item = skinByKey[next.key];
      if (!item || item.state !== "ready") continue;
      mountedSkinKeys[next.key] = true;
      mountTick++;
      break;
    }
    if (mountQueue.length === 0) {
      skinMountTimer.stop();
    }
  }

  // ---- 读取 Fk.skin_packages 并两步去重（全部武将过翻译表走中文显示） ----
  function loadSkins() {
    const pkgSig = Lua.fn(`function()
      local gCount, sCount, maxOrd = 0, 0, 0
      for _, group in pairs(Fk.skin_packages or {}) do
        if type(group) == "table" then
          gCount = gCount + 1
          for _, skin in pairs(group) do
            if type(skin) == "table" then
              sCount = sCount + 1
              local ord = tonumber(skin.order) or 0
              if ord > maxOrd then maxOrd = ord end
            end
          end
        end
      end
      return gCount .. ":" .. sCount .. ":" .. maxOrd
    end`)() || "";

    const cached = SkinCache.galleryCache;
    if (cached && cached.signature === pkgSig && cached.allSkins && cached.allSkins.length > 0) {
      allSkins = cached.allSkins;
      skinByKey = cached.skinByKey;
      totalRemoteCount = cached.totalRemoteCount;
      let alreadyChecked = 0;
      for (let i = 0; i < allSkins.length; i++) {
        const it = allSkins[i];
        if (!it.isRemote) continue;
        // 非就绪项（待下载/有更新/下载中/失败）在二次打开时重新校验，避免其他页面下载完成后图鉴状态滞后
        if (it.checked && it.state === "ready") {
          alreadyChecked++;
        } else {
          it.checked = false;
        }
      }
      checkedRemoteCount = alreadyChecked;
      checkCursor = 0;
      resetCardMounts();
      dataTick++;
      statusTick++;
      if (allSkins.length > 0) {
        selectSkinByKey(allSkins[0].key, false);
      }
      if (checkedRemoteCount < totalRemoteCount) {
        cacheCheckTimer.start();
      }
      return;
    }

    const rawEntries = Lua.fn(`function()
      local zh = (Fk.translations and Fk.translations["zh_CN"]) or {}
      local function tr(key)
        if not key or key == "" then return nil end
        local v = Fk:translate(key)
        if v and v ~= "" and v ~= key then return v end
        local zv = zh[key]
        if zv and zv ~= "" and zv ~= key then return zv end
        return nil
      end
      local function translateGeneral(gid)
        local direct = tr(gid)
        if direct then return direct end
        local g = Fk.generals and Fk.generals[gid]
        if g and g.trueName then
          local tName = tr(g.trueName)
          if tName then return tName end
        end
        local prefix, base = gid:match("^(.-)__([^_].*)$")
        if not base then
          prefix, base = gid:match("^(.-)__(.+)$")
        end
        if base then
          local baseTr = tr(base)
          if not baseTr then
            local stripped = base:gsub("_?%d+$", "")
            if stripped ~= base then baseTr = tr(stripped) end
          end
          if not baseTr and base:find("_") then
            local tail = base:match("_([^_]+)$")
            if tail then baseTr = tr(tail) or tr(tail:gsub("%d+$", "")) end
          end
          if baseTr then
            local pfxTr = tr(prefix)
            if not pfxTr and prefix and prefix:find("_") then
              local parts = {}
              for seg in prefix:gmatch("[^_]+") do
                local st = tr(seg)
                if st then table.insert(parts, st) end
              end
              if #parts > 0 then pfxTr = table.concat(parts, "") end
            end
            if pfxTr and pfxTr ~= "" and not baseTr:find(pfxTr, 1, true) then
              return pfxTr .. baseTr
            end
            return baseTr
          end
        end
        local noNum = gid:gsub("_?%d+$", "")
        if noNum ~= gid then
          local t = tr(noNum)
          if t then return t end
        end
        local godBase = gid:match("^god_?(.+)$")
        if godBase then
          local t = tr(godBase) or tr(godBase:gsub("%d+$", ""))
          if t then return "神" .. t end
        end
        return gid
      end
      local out = {}
      local nameCache = {}
      for generalId, group in pairs(Fk.skin_packages or {}) do
        if type(group) == "table" then
          local gid = tostring(generalId)
          local gName = nameCache[gid]
          if not gName then
            gName = translateGeneral(gid)
            nameCache[gid] = gName
          end
          for rawName, skin in pairs(group) do
            if type(skin) == "table" then
              table.insert(out, {
                generalId = gid,
                generalName = gName,
                rawName = tostring(skin.name or rawName or ""),
                skin = skin
              })
            end
          end
        end
      end
      return out
    end`)() ?? [];

    // 第 1 步：同一武将 + 同一归一化展示名下，按 骨骼 > 视频 > 动图 > 图片 去重
    const generalNameLookup = {};
    const perGeneralMap = {};
    for (let i = 0; i < rawEntries.length; i++) {
      const row = rawEntries[i];
      if (!row || !row.skin || !row.generalId) continue;
      if (row.generalName) generalNameLookup[row.generalId] = String(row.generalName);
      const skin = row.skin;
      const rawName = String(skin.name || row.rawName || "");
      const displayName = computeDisplayName(rawName);
      const kind = classifyKind(skin);
      const dedupKey = row.generalId + "\n" + displayName.toLowerCase();
      const prev = perGeneralMap[dedupKey];
      if (!prev || kindPriority(kind) > kindPriority(prev.kind)) {
        perGeneralMap[dedupKey] = {
          generalId: row.generalId,
          rawName: rawName,
          displayName: displayName,
          kind: kind,
          skin: skin
        };
      }
    }

    // 第 2 步：跨武将仅在底层资源完全一致时合并
    const mergedMap = {};
    const mergedList = [];
    const perGeneralValues = Object.values(perGeneralMap);
    for (let i = 0; i < perGeneralValues.length; i++) {
      const rec = perGeneralValues[i];
      const skin = rec.skin;
      const sortedFiles = skin.is_skel
        ? Array.from(new Set(Array.from(skin.files || []))).sort()
        : [String(skin.name || "")];
      const rev = Number.isSafeInteger(skin.revision) && skin.revision > 1 ? skin.revision : 1;
      const sig = [
        String(skin.path || ""),
        rec.rawName,
        String(rev),
        rec.kind,
        sortedFiles.join("|"),
        stableStringify(skin.extra_data || {})
      ].join("\n");

      let entry = mergedMap[sig];
      if (!entry) {
        const isRemote = /^https?:\/\//.test(String(skin.path || ""));
        const canPlaySkel = rec.kind === "skel" ? Ltk.canPlaySkeleton(skin) : false;
        entry = {
          key: sig,
          rawName: rec.rawName,
          displayName: rec.displayName,
          kind: rec.kind,
          isSkel: rec.kind === "skel",
          isRemote: isRemote,
          canPlaySkel: canPlaySkel,
          revision: rev,
          order: Number(skin.order || 0),
          totalFiles: fileTotalCount(skin),
          actions: rec.kind === "skel" ? extractAvailableActions(skin) : [],
          skin: skin,
          generalIds: [],
          generalNames: [],
          generalMap: {},
          primaryGeneral: "",
          primaryGeneralName: "",
          searchKey: "",
          checked: !isRemote,
          state: isRemote ? "checking" : "ready",
          missingCount: 0,
          hasPreviousVersion: false
        };
        mergedMap[sig] = entry;
        mergedList.push(entry);
      } else {
        const ord = Number(skin.order || 0);
        if (ord > entry.order) entry.order = ord;
      }
      if (!entry.generalMap[rec.generalId]) {
        entry.generalMap[rec.generalId] = rec.rawName;
        entry.generalIds.push(rec.generalId);
      }
    }

    const byKey = {};
    let remoteCount = 0;
    for (let i = 0; i < mergedList.length; i++) {
      const item = mergedList[i];
      item.generalIds.sort((a, b) => {
        const na = generalNameLookup[a] || Lua.tr(a) || a;
        const nb = generalNameLookup[b] || Lua.tr(b) || b;
        const c = na.localeCompare(nb, "zh-CN");
        return c !== 0 ? c : a.localeCompare(b);
      });
      const translatedNames = item.generalIds.map(id => generalNameLookup[id] || Lua.tr(id) || id);
      item.generalNames = Array.from(new Set(translatedNames));
      item.primaryGeneral = item.generalIds[0] || "";
      item.primaryGeneralName = item.generalNames[0] || item.primaryGeneral;
      const seriesPrefix = item.rawName.includes("、") ? item.rawName.split("、")[0] : "";
      item.searchKey = [
        item.displayName,
        item.rawName,
        seriesPrefix,
        item.generalNames.join(" "),
        item.generalIds.join(" ")
      ].join(" ").toLowerCase();
      if (item.isRemote) remoteCount++;
      byKey[item.key] = item;
    }

    mergedList.sort((a, b) => {
      const pDiff = kindPriority(b.kind) - kindPriority(a.kind);
      if (pDiff !== 0) return pDiff;
      const gCmp = a.primaryGeneralName.localeCompare(b.primaryGeneralName, "zh-CN");
      if (gCmp !== 0) return gCmp;
      return a.displayName.localeCompare(b.displayName, "zh-CN");
    });

    allSkins = mergedList;
    skinByKey = byKey;
    checkCursor = 0;
    checkedRemoteCount = 0;
    totalRemoteCount = remoteCount;
    SkinCache.galleryCache = {
      signature: pkgSig,
      allSkins: mergedList,
      skinByKey: byKey,
      totalRemoteCount: remoteCount
    };
    resetCardMounts();
    dataTick++;
    statusTick++;

    if (mergedList.length > 0) {
      selectSkinByKey(mergedList[0].key, false);
    }
    if (remoteCount > 0) {
      cacheCheckTimer.start();
    }
  }

  // ---- 分批异步检查本地缓存状态 ----
  function checkSingleItem(item) {
    if (!item || !item.isRemote) return;
    const wasUnchecked = !item.checked;
    const missing = SkinCache.missing(item.skin);
    item.missingCount = missing.length;
    item.hasPreviousVersion = item.isSkel && missing.length > 0 && SkinCache.previousDirectory(item.skin) !== "";
    item.checked = true;
    if (wasUnchecked) checkedRemoteCount++;

    const sd = skinDownloads[item.key];
    if (sd && (sd.queued.length > 0 || Object.keys(sd.active).length > 0)) {
      item.state = "downloading";
    } else if (missing.length === 0) {
      item.state = "ready";
      if (sd) {
        const nextSd = Object.assign({}, skinDownloads);
        delete nextSd[item.key];
        skinDownloads = nextSd;
      }
    } else if (sd && Object.keys(sd.failed).length > 0) {
      item.state = "failed";
    } else if (item.hasPreviousVersion) {
      item.state = "update";
    } else {
      item.state = "pending";
    }
  }

  function runCacheCheckBatch() {
    const budget = 120;
    let done = 0;

    // 优先检查当前选中项
    if (selectedItem && !selectedItem.checked) {
      checkSingleItem(selectedItem);
      done++;
    }

    // 优先检查当前列表可见区域附近的项
    const list = filteredSkins;
    if (list.length > 0 && grid.cellHeight > 0) {
      const cols = Math.max(2, Math.floor(grid.width / Math.max(1, grid.cellWidth)));
      const firstRow = Math.max(0, Math.floor(grid.contentY / grid.cellHeight));
      const startIdx = Math.max(0, firstRow * cols);
      const endIdx = Math.min(list.length, startIdx + cols * 5);
      for (let i = startIdx; i < endIdx && done < budget; i++) {
        if (!list[i].checked) {
          checkSingleItem(list[i]);
          done++;
        }
      }
    }

    // 顺次推进其余未检查项
    while (checkCursor < allSkins.length && done < budget) {
      const item = allSkins[checkCursor++];
      if (!item.checked) {
        checkSingleItem(item);
        done++;
      }
    }

    if (done > 0) statusTick++;

    if (checkedRemoteCount >= totalRemoteCount || checkCursor >= allSkins.length) {
      // 确保所有远程项都完成检查
      for (let i = 0; i < allSkins.length; i++) {
        if (!allSkins[i].checked) checkSingleItem(allSkins[i]);
      }
      checkedRemoteCount = totalRemoteCount;
      cacheCheckTimer.stop();
      statusTick++;
    }
  }

  // ---- 单皮肤 5 并发下载调度 ----
  function startSkinDownload(item, deferPump) {
    if (!item || !item.isRemote) return false;
    const missing = [...new Set(SkinCache.missing(item.skin))];
    if (missing.length === 0) {
      checkSingleItem(item);
      if (!deferPump) statusTick++;
      return false;
    }

    const total = Math.max(item.totalFiles, missing.length);
    const dir = SkinCache.directory(item.skin);
    const nextSdMap = Object.assign({}, skinDownloads);
    const existing = nextSdMap[item.key];

    // 已在下载中则跳过重复触发
    if (existing && (existing.queued.length > 0 || Object.keys(existing.active).length > 0)) {
      return false;
    }

    const sd = {
      total: total,
      ready: Math.max(0, total - missing.length),
      queued: missing.slice(),
      active: {},
      failed: {}
    };
    nextSdMap[item.key] = sd;
    skinDownloads = nextSdMap;

    item.state = "downloading";
    item.missingCount = missing.length;
    item.checked = true;
    errorDetailExpanded = false;

    const q = downloadQueue.slice();
    for (let i = 0; i < missing.length; i++) {
      const file = missing[i];
      q.push({
        skinKey: item.key,
        skin: item.skin,
        file: file,
        dest: dir + file
      });
    }
    downloadQueue = q;
    if (!deferPump) {
      statusTick++;
      pumpDownloads();
    }
    return true;
  }

  function startUpdateAllSkins() {
    const targets = updateCandidateSkins.slice();
    if (targets.length === 0) return;
    let started = 0;
    for (let i = 0; i < targets.length; i++) {
      if (startSkinDownload(targets[i], true)) started++;
    }
    statusTick++;
    if (started > 0) {
      pumpDownloads();
      if (statusFilter === "update" && updateCandidateCount === 0) {
        statusFilter = "downloading";
      }
      if (typeof App !== "undefined" && typeof App.showToast === "function") {
        App.showToast(`已开始更新 ${started} 个皮肤`);
      }
    }
  }

  function finishSkinFile(skinKey, dest, file, ok, errorMsg) {
    const item = skinByKey[skinKey];
    const sd = skinDownloads[skinKey];
    if (!item || !sd) return;

    const fname = sd.active[dest] || file || dest;
    delete sd.active[dest];

    if (ok) {
      sd.ready = Math.min(sd.total, sd.ready + 1);
      delete sd.failed[fname];
    } else {
      sd.failed[fname] = String(errorMsg || "下载失败").trim() || "下载失败";
    }

    if (sd.queued.length === 0 && Object.keys(sd.active).length === 0) {
      // 全部队列和在途文件结束后，复查 SkinCache.missing 确认真实完整
      const stillMissing = SkinCache.missing(item.skin);
      item.missingCount = stillMissing.length;
      item.hasPreviousVersion = item.isSkel && stillMissing.length > 0 && SkinCache.previousDirectory(item.skin) !== "";
      if (stillMissing.length === 0) {
        item.state = "ready";
        const nextSdMap = Object.assign({}, skinDownloads);
        delete nextSdMap[skinKey];
        skinDownloads = nextSdMap;
        if (selectedKey === skinKey) {
          previewKey = "";
          previewSwitchTimer.restart();
        }
      } else if (Object.keys(sd.failed).length > 0) {
        item.state = "failed";
      } else {
        item.state = item.hasPreviousVersion ? "update" : "pending";
      }
    }
  }

  function pumpDownloads() {
    if (pumpingDownloads) return;
    pumpingDownloads = true;
    try {
      while (Object.keys(activeDests).length < maxConcurrent && downloadQueue.length > 0) {
        const job = downloadQueue.shift();
        const sd = skinDownloads[job.skinKey];
        if (!sd) continue;

        const qIdx = sd.queued.indexOf(job.file);
        if (qIdx >= 0) sd.queued.splice(qIdx, 1);

        // 排队期间可能已就绪
        if (SkinCache.present(job.dest)) {
          finishSkinFile(job.skinKey, job.dest, job.file, true, "");
          continue;
        }

        // 先登记等待关系，再发起请求，避免同步失败丢失回调
        const waiters = destWaiters[job.dest] ? destWaiters[job.dest].slice() : [];
        if (waiters.indexOf(job.skinKey) < 0) waiters.push(job.skinKey);
        destWaiters[job.dest] = waiters;
        sd.active[job.dest] = job.file;
        activeDests[job.dest] = true;

        const started = SkinCache.request(job.skin, job.file);
        if (!started) {
          if (SkinCache.present(job.dest)) {
            delete activeDests[job.dest];
            const w = destWaiters[job.dest] || [];
            delete destWaiters[job.dest];
            for (let i = 0; i < w.length; i++) {
              finishSkinFile(w[i], job.dest, job.file, true, "");
            }
          } else if (SkinCache.pending[job.dest]) {
            // 已有同目标在途请求，继续等待 onFileFinished
          } else {
            // request 同步失败时已发出 fileFinished；做兜底清理
            if (destWaiters[job.dest]) {
              const reason = SkinCache.lastFailures[job.dest] || "下载失败";
              const w = destWaiters[job.dest];
              delete destWaiters[job.dest];
              delete activeDests[job.dest];
              for (let i = 0; i < w.length; i++) {
                finishSkinFile(w[i], job.dest, job.file, false, reason);
              }
            }
          }
        }
      }
    } finally {
      pumpingDownloads = false;
      statusTick++;
    }
  }

  Connections {
    target: SkinCache
    function onSkeletonReady(directory) {
      if (!directory) return;
      let changed = false;
      let refreshPreview = false;
      for (let i = 0; i < gallery.allSkins.length; i++) {
        const item = gallery.allSkins[i];
        if (!item || !item.isRemote || !item.isSkel) continue;
        if (SkinCache.directory(item.skin) !== directory) continue;
        const prev = item.state;
        gallery.checkSingleItem(item);
        changed = true;
        if (item.state === "ready" && prev !== "ready" && item.key === gallery.selectedKey) {
          refreshPreview = true;
        }
      }
      if (changed) {
        gallery.statusTick++;
        if (refreshPreview) {
          gallery.previewKey = "";
          previewSwitchTimer.restart();
        }
      }
    }
    function onFileFinished(ok, dest, error) {
      const waiters = gallery.destWaiters[dest];
      if (waiters && waiters.length > 0) {
        delete gallery.destWaiters[dest];
        delete gallery.activeDests[dest];
        for (let i = 0; i < waiters.length; i++) {
          gallery.finishSkinFile(waiters[i], dest, "", ok, error);
        }
        gallery.statusTick++;
        gallery.pumpDownloads();
        return;
      }
      // 兼容后台批量下载完成当前选中项的文件
      const sel = gallery.selectedItem;
      if (ok && sel && sel.isRemote && sel.state !== "ready") {
        const dir = SkinCache.directory(sel.skin);
        if (dest.startsWith(dir)) {
          const prev = sel.state;
          gallery.checkSingleItem(sel);
          gallery.statusTick++;
          if (prev !== "ready" && sel.state === "ready") {
            gallery.previewKey = "";
            previewSwitchTimer.restart();
          }
        }
      }
    }
  }

  Timer {
    id: cacheCheckTimer
    interval: 16
    repeat: true
    running: false
    onTriggered: gallery.runCacheCheckBatch()
  }

  Timer {
    id: skinMountTimer
    interval: gallery.isAndroid ? 90 : 40
    repeat: true
    running: false
    onTriggered: gallery.pumpCardMount()
  }

  Timer {
    id: previewSwitchTimer
    interval: 20
    repeat: false
    running: false
    onTriggered: {
      gallery.previewKey = gallery.selectedKey;
    }
  }

  Keys.onEscapePressed: (event) => {
    event.accepted = true;
    gallery.handleBackNavigation();
  }

  Keys.onReleased: (event) => {
    if (event.key === Qt.Key_Back) {
      event.accepted = true;
      gallery.handleBackNavigation();
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: 16
    color: Config.panelColor
    border.color: gallery.borderColor
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 16
    spacing: 10

    // ---- 顶栏：新月标识 + 标题 + 搜索 + 关闭 ----
    RowLayout {
      Layout.fillWidth: true
      spacing: 10

      // 窄屏详情态返回按钮
      Rectangle {
        visible: gallery.isNarrow && gallery.mobileDetailOpen
        implicitWidth: Math.max(76, backLbl.implicitWidth + 24)
        implicitHeight: 40
        radius: 6
        color: backTap.pressed ? Config.selectedColor : Config.surface2Color
        border.color: gallery.borderColor
        border.width: 1

        Text {
          id: backLbl
          anchors.centerIn: parent
          text: "← 返回"
          font.pixelSize: Config.uiFontSize(15)
          color: gallery.textPrimary
        }

        MouseArea {
          anchors.fill: parent
          id: backTap
          onClicked: gallery.mobileDetailOpen = false
        }
      }

      Row {
        spacing: 8
        Layout.alignment: Qt.AlignVCenter

        W.UiIcon {
          name: "image"
          size: 17
          iconColor: gallery.accent
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          text: "皮肤图鉴"
          font.family: gallery.titleFont
          font.pixelSize: Config.uiFontSize(16)
          font.bold: true
          color: gallery.textPrimary
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          text: `${gallery.filteredSkins.length} / ${gallery.allSkins.length}`
          font.pixelSize: Config.uiFontSize(13)
          color: gallery.textSecondary
          anchors.verticalCenter: parent.verticalCenter
          leftPadding: 4
        }
      }

      // 搜索框（窄屏进入详情后隐藏，避免挤压）
      Rectangle {
        visible: !(gallery.isNarrow && gallery.mobileDetailOpen)
        Layout.fillWidth: true
        Layout.minimumWidth: 120
        implicitHeight: 40
        radius: 6
        color: gallery.inputBg
        border.color: searchField.activeFocus ? gallery.accent : gallery.borderColor
        border.width: 1

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: 10
          anchors.rightMargin: 6
          spacing: 4

          TextInput {
            id: searchField
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            onTextChanged: gallery.resetCardMounts()
            color: gallery.textPrimary
            selectionColor: Config.primaryColor
            selectedTextColor: Config.primaryTextColor
            font.pixelSize: Config.uiFontSize(15)
            clip: true
            selectByMouse: true

            Text {
              anchors.fill: parent
              verticalAlignment: Text.AlignVCenter
              text: "搜索皮肤名、系列或武将（支持空格多词）"
              color: Config.surfaceFaintTextColor
              font.pixelSize: Config.uiFontSize(14)
              elide: Text.ElideRight
              visible: !searchField.text && !searchField.activeFocus
            }
          }

          Rectangle {
            visible: searchField.text.length > 0
            implicitWidth: 28
            implicitHeight: 28
            radius: 14
            color: clearTap.pressed ? Config.selectedColor : "transparent"

            Text {
              anchors.centerIn: parent
              text: "×"
              font.pixelSize: Config.uiFontSize(18)
              color: gallery.textSecondary
            }

            MouseArea {
              anchors.fill: parent
              id: clearTap
              onClicked: searchField.text = ""
            }
          }
        }
      }

      Item {
        visible: gallery.isNarrow && gallery.mobileDetailOpen
        Layout.fillWidth: true
      }

      // 关闭按钮（>= 40x40 点击区，吞掉点击事件防止穿透到底层大厅按钮；右留白避开边缘并相应缩短搜索框）
      Rectangle {
        implicitWidth: 40
        implicitHeight: 40
        Layout.rightMargin: 48
        radius: 6
        color: closeMouse.pressed ? Config.selectedColor : Config.surface2Color
        border.color: gallery.borderColor
        border.width: 1

        Text {
          anchors.centerIn: parent
          text: "×"
          font.pixelSize: 22
          color: gallery.textPrimary
        }

        MouseArea {
          id: closeMouse
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: (mouse) => {
            mouse.accepted = true;
            gallery.finish();
          }
        }
      }
    }

    // ---- 菜单上方快捷模式栏：全部皮肤 / 最近更新 ----
    RowLayout {
      visible: !(gallery.isNarrow && gallery.mobileDetailOpen)
      Layout.fillWidth: true
      spacing: 8

      Rectangle {
        implicitWidth: Math.max(78, allModeLbl.implicitWidth + 22)
        implicitHeight: 32
        radius: 6
        color: !gallery.recentOnly ? Config.primaryContainerColor : (allModeTap.pressed ? Config.selectedColor : Config.surface2Color)
        border.color: !gallery.recentOnly ? gallery.accent : gallery.borderColor
        border.width: 1

        Text {
          id: allModeLbl
          anchors.centerIn: parent
          text: "全部皮肤"
          font.pixelSize: Config.uiFontSize(13)
          font.bold: !gallery.recentOnly
          color: !gallery.recentOnly ? gallery.accent : gallery.textSecondary
        }

        MouseArea {
          anchors.fill: parent
          id: allModeTap
          onClicked: gallery.recentOnly = false
        }
      }

      Rectangle {
        implicitWidth: Math.max(88, recentModeLbl.implicitWidth + 24)
        implicitHeight: 32
        radius: 6
        color: gallery.recentOnly ? Config.primaryContainerColor : (recentModeTap.pressed ? Config.selectedColor : Config.surface2Color)
        border.color: gallery.recentOnly ? gallery.accent : Config.accentLineColor
        border.width: 1

        Text {
          id: recentModeLbl
          anchors.centerIn: parent
          text: "★ 最近更新"
          font.pixelSize: Config.uiFontSize(13)
          font.bold: gallery.recentOnly
          color: gallery.recentOnly ? gallery.accent : gallery.warnColor
        }

        MouseArea {
          anchors.fill: parent
          id: recentModeTap
          onClicked: gallery.recentOnly = !gallery.recentOnly
        }
      }

      Text {
        visible: gallery.recentOnly
        Layout.fillWidth: true
        text: "按版本更新与最新收录倒序排列"
        font.pixelSize: Config.uiFontSize(12)
        color: gallery.textSecondary
        elide: Text.ElideRight
      }
    }

    // ---- 筛选栏（类型 + 状态可独立组合） ----
    Flow {
      visible: !(gallery.isNarrow && gallery.mobileDetailOpen)
      Layout.fillWidth: true
      spacing: 6

      Repeater {
        model: {
          const list = [
            { id: "all", label: "全部类型" },
            { id: "skel", label: "骨骼" },
            { id: "video", label: "视频" }
          ];
          if (gallery.hasGifSkins) list.push({ id: "gif", label: "动图" });
          list.push({ id: "image", label: "图片" });
          return list;
        }
        delegate: Rectangle {
          required property var modelData
          readonly property bool active: gallery.typeFilter === modelData.id
          width: Math.max(58, typeLbl.implicitWidth + 20)
          height: 32
          radius: 6
          color: active ? Config.primaryContainerColor : (typeTap.pressed ? Config.selectedColor : Config.surface2Color)
          border.color: active ? gallery.accent : gallery.borderColor
          border.width: 1

          Behavior on border.color { ColorAnimation { duration: 120 } }

          Text {
            id: typeLbl
            anchors.centerIn: parent
            text: parent.modelData.label
            font.pixelSize: Config.uiFontSize(13)
            font.bold: parent.active
            color: parent.active ? gallery.accent : gallery.textSecondary
          }

          MouseArea {
            anchors.fill: parent
            id: typeTap
            onClicked: gallery.typeFilter = parent.modelData.id
          }
        }
      }

      // 细分隔竖线
      Item {
        width: 5
        height: 32
        Rectangle {
          anchors.centerIn: parent
          width: 1
          height: 18
          color: gallery.borderColor
        }
      }

      Repeater {
        model: {
          const list = [
            { id: "all", label: "全部状态" },
            { id: "ready", label: "已就绪" },
            { id: "pending", label: "待下载" }
          ];
          if (gallery.hasUpdateSkins) list.push({ id: "update", label: "有更新" });
          if (gallery.hasDownloadingSkins) list.push({ id: "downloading", label: "下载中" });
          if (gallery.hasFailedSkins) list.push({ id: "failed", label: "失败" });
          return list;
        }
        delegate: Rectangle {
          required property var modelData
          readonly property bool active: gallery.statusFilter === modelData.id
          width: Math.max(58, stLbl.implicitWidth + 20)
          height: 32
          radius: 6
          color: active ? Config.primaryContainerColor : (stTap.pressed ? Config.selectedColor : Config.surface2Color)
          border.color: active ? gallery.accent : gallery.borderColor
          border.width: 1

          Behavior on border.color { ColorAnimation { duration: 120 } }

          Text {
            id: stLbl
            anchors.centerIn: parent
            text: parent.modelData.label
            font.pixelSize: Config.uiFontSize(13)
            font.bold: parent.active
            color: parent.active ? gallery.accent : gallery.textSecondary
          }

          MouseArea {
            anchors.fill: parent
            id: stTap
            onClicked: gallery.statusFilter = parent.modelData.id
          }
        }
      }

      Text {
        visible: gallery.isCheckingCache
        height: 32
        verticalAlignment: Text.AlignVCenter
        leftPadding: 6
        text: `检查本地缓存 ${gallery.checkedRemoteCount}/${gallery.totalRemoteCount}...`
        font.pixelSize: Config.uiFontSize(12)
        color: gallery.textSecondary
      }
    }

    // ---- 「有更新」状态下的批量一键更新栏 ----
    Rectangle {
      visible: !(gallery.isNarrow && gallery.mobileDetailOpen)
        && gallery.statusFilter === "update"
        && gallery.updateCandidateCount > 0
      Layout.fillWidth: true
      implicitHeight: 44
      radius: 7
      color: Config.surface2Color
      border.color: Config.accentLineColor
      border.width: 1

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 10

        Text {
          Layout.fillWidth: true
          text: `当前有 ${gallery.updateCandidateCount} 个皮肤检测到新版本`
          font.pixelSize: Config.uiFontSize(13)
          color: gallery.warnColor
          elide: Text.ElideRight
        }

        Rectangle {
          implicitWidth: Math.max(96, updateAllLbl.implicitWidth + 24)
          implicitHeight: 32
          radius: 6
          color: updateAllTap.pressed ? gallery.primaryBtnHover : gallery.primaryBtnBg
          border.color: gallery.primaryBtnBorder
          border.width: 1

          Text {
            id: updateAllLbl
            anchors.centerIn: parent
            text: `一键更新 (${gallery.updateCandidateCount})`
            font.pixelSize: Config.uiFontSize(13)
            font.bold: true
            color: Config.primaryTextColor
          }

          MouseArea {
            anchors.fill: parent
            id: updateAllTap
            onClicked: gallery.startUpdateAllSkins()
          }
        }
      }
    }

    // ---- 主体内容区：左侧网格 + 右侧详情面板 ----
    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: 12

      // 左侧皮肤网格
      Item {
        visible: !gallery.isNarrow || !gallery.mobileDetailOpen
        Layout.fillWidth: true
        Layout.fillHeight: true

        GridView {
          id: grid
          anchors.fill: parent
          clip: true
          model: gallery.filteredSkins
          readonly property int columns: Math.max(2, Math.floor((width - 8) / 128))
          cellWidth: Math.floor((width - 8) / columns)
          cellHeight: Math.round((cellWidth - 10) * 164.0 / 114.0) + 10
          boundsBehavior: Flickable.StopAtBounds
          cacheBuffer: gallery.isAndroid ? 0 : 120
          ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
          }

          delegate: Item {
            id: cardWrap
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight

            readonly property bool isSelected: modelData.key === gallery.selectedKey
            readonly property bool useSkinFrame: {
              const _s = gallery.statusTick;
              if (modelData.state !== "ready" || modelData.kind === "unknown") return false;
              if (modelData.isSkel) return modelData.canPlaySkel;
              return true;
            }
            readonly property bool canMountSkin: {
              const _m = gallery.mountTick;
              return cardWrap.useSkinFrame && !!gallery.mountedSkinKeys[modelData.key];
            }
            readonly property string defaultGeneralPic: SkinBank.getGeneralPicture(modelData.primaryGeneral) || ""

            Connections {
              target: gallery
              function onMountEpochChanged() {
                if (cardWrap.useSkinFrame && !gallery.mountedSkinKeys[cardWrap.modelData.key]) {
                  gallery.requestCardMount(cardWrap.modelData.key, cardWrap.index);
                }
              }
            }
            onUseSkinFrameChanged: {
              if (useSkinFrame && !gallery.mountedSkinKeys[modelData.key]) {
                gallery.requestCardMount(modelData.key, index);
              }
            }
            Component.onCompleted: {
              if (useSkinFrame && !gallery.mountedSkinKeys[modelData.key]) {
                gallery.requestCardMount(modelData.key, index);
              }
            }
            Component.onDestruction: {
              gallery.cancelCardMount(modelData.key);
            }

            Rectangle {
              id: cardBox
              anchors.fill: parent
              anchors.margins: 5
              radius: 2
              color: "#000000"
              border.color: cardWrap.isSelected ? gallery.accent : "#000000"
              border.width: 3
              clip: true

              Behavior on border.color { ColorAnimation { duration: 120 } }

              // 未下载、不可播放或排队等待挂载时显示该角色默认原画（绝不触发下载）
              Image {
                id: thumbImg
                anchors.fill: parent
                anchors.margins: cardWrap.isSelected ? 2 : 1
                source: cardWrap.defaultGeneralPic
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                visible: !cardSkinLoader.active
              }

              // 已下载皮肤按队列顺序逐个挂载离屏 layer SkinArea（严格裁切在卡框内，桌面 2x / 安卓 1.5x）
              Loader {
                id: cardSkinLoader
                anchors.fill: parent
                anchors.margins: 3
                // 打开全屏预览遮盖整屏时卸载网格骨骼节省显存，普通选中保持卡片骨骼不闪回原画
                active: gallery.visible && !gallery.fullPreviewOpen && cardWrap.canMountSkin
                sourceComponent: Component {
                  SkinArea {
                    anchors.fill: parent
                    general: cardWrap.modelData.primaryGeneral
                    skinName: cardWrap.modelData.generalMap[cardWrap.modelData.primaryGeneral] || cardWrap.modelData.rawName
                    enabledShown: false
                    layer.enabled: true
                    layer.smooth: true
                    layer.textureSize: Qt.size(
                      Math.max(1, Math.round(width * gallery.layerOversample)),
                      Math.max(1, Math.round(height * gallery.layerOversample))
                    )
                  }
                }
              }

              // 无原画兜底显示
              Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                color: Config.surface2Color
                visible: !cardSkinLoader.active && (thumbImg.status === Image.Error || thumbImg.status === Image.Null || !cardWrap.defaultGeneralPic)

                Text {
                  anchors.centerIn: parent
                  width: parent.width - 16
                  horizontalAlignment: Text.AlignHCenter
                  wrapMode: Text.Wrap
                  text: cardWrap.modelData.primaryGeneralName
                  font.family: gallery.titleFont
                  font.pixelSize: Config.uiFontSize(18)
                  color: gallery.textSecondary
                }
              }

              // 底部渐暗遮罩（仅覆盖文字区）
              Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.max(52, parent.height * 0.34)
                gradient: Gradient {
                  GradientStop { position: 0.0; color: "#000B161E" }
                  GradientStop { position: 0.42; color: "#CC0B161E" }
                  GradientStop { position: 1.0; color: "#F20B161E" }
                }
              }

              // 左上角类型小标
              Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 6
                height: 20
                width: kindText.implicitWidth + 10
                radius: 4
                color: cardWrap.modelData.kind === "skel" ? "#CC176B67" : "#CC10222D"
                border.color: cardWrap.modelData.kind === "skel" ? Config.accentLineColor : "#5536515A"
                border.width: 1

                Text {
                  id: kindText
                  anchors.centerIn: parent
                  text: gallery.kindLabel(cardWrap.modelData.kind)
                  font.pixelSize: Config.uiFontSize(12)
                  color: "#F5F3EF"
                }
              }

              // 右上角状态角标（仅非就绪态显示）
              Rectangle {
                visible: cardWrap.modelData.state !== "ready"
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                height: 20
                width: stateText.implicitWidth + 10
                radius: 4
                color: gallery.stateBadgeColor(cardWrap.modelData.state)

                Text {
                  id: stateText
                  anchors.centerIn: parent
                  text: gallery.stateLabel(cardWrap.modelData.state)
                  font.pixelSize: Config.uiFontSize(12)
                  color: gallery.stateTextColor(cardWrap.modelData.state)
                }
              }

              // 底部皮肤名 + 主武将名
              Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.bottomMargin: 7
                spacing: 2

                Text {
                  width: parent.width
                  text: cardWrap.modelData.displayName
                  font.pixelSize: Config.uiFontSize(14)
                  font.bold: true
                  color: cardWrap.isSelected ? "#F5DCAC" : "#FFFFFF"
                  elide: Text.ElideRight
                }

                Text {
                  width: parent.width
                  text: cardWrap.modelData.generalNames.length > 1
                    ? `${cardWrap.modelData.primaryGeneralName} +${cardWrap.modelData.generalNames.length - 1}`
                    : cardWrap.modelData.primaryGeneralName
                  font.pixelSize: Config.uiFontSize(12)
                  color: "#F5F3EF"
                  elide: Text.ElideRight
                }
              }

              MouseArea {
                anchors.fill: parent
                onClicked: gallery.selectSkinByKey(cardWrap.modelData.key, true)
              }
            }
          }
        }

        // 空状态提示
        Column {
          anchors.centerIn: parent
          spacing: 8
          visible: gallery.filteredSkins.length === 0

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: gallery.allSkins.length === 0
              ? "当前未加载到任何皮肤资源"
              : (gallery.isCheckingCache && gallery.statusFilter !== "all"
                ? "正在检查本地缓存状态..."
                : "没有符合当前筛选条件的皮肤")
            font.pixelSize: Config.uiFontSize(15)
            color: gallery.textSecondary
          }

          Rectangle {
            visible: gallery.allSkins.length > 0 && (searchField.text.length > 0 || gallery.typeFilter !== "all" || gallery.statusFilter !== "all")
            anchors.horizontalCenter: parent.horizontalCenter
            width: resetLbl.implicitWidth + 28
            height: 36
            radius: 6
            color: Config.surface2Color
            border.color: gallery.borderColor
            border.width: 1

            Text {
              id: resetLbl
              anchors.centerIn: parent
              text: "重置筛选条件"
              font.pixelSize: Config.uiFontSize(14)
              color: gallery.textPrimary
            }

            MouseArea {
              anchors.fill: parent
              onClicked: {
                searchField.text = "";
                gallery.typeFilter = "all";
                gallery.statusFilter = "all";
              }
            }
          }
        }
      }

      // 右侧详情预览面板（窄屏时作为全宽详情页）
      Rectangle {
        id: detailPanel
        visible: !gallery.isNarrow || gallery.mobileDetailOpen
        Layout.fillWidth: gallery.isNarrow
        Layout.preferredWidth: gallery.isNarrow ? -1 : Math.max(300, Math.min(430, Math.round(gallery.width * 0.36)))
        Layout.fillHeight: true
        radius: 8
        color: gallery.panelBg
        border.color: gallery.borderColor
        border.width: 1
        clip: true

        // 顶部柔和微光背景装饰
        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.top: parent.top
          anchors.topMargin: -40
          width: parent.width * 1.1
          height: 220
          radius: width / 2
          color: Config.accentSoftColor
        }

        // 极低对比度新月环装饰（位于预览舞台后方）
        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.top: parent.top
          anchors.topMargin: 28
          width: 190
          height: 190
          radius: 95
          color: "transparent"
          border.color: Config.accentSoftColor
          border.width: 2
        }

        Flickable {
          id: detailScroll
          anchors.fill: parent
          anchors.margins: 14
          contentWidth: width
          contentHeight: detailCol.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

          ColumnLayout {
            id: detailCol
            width: detailScroll.width
            spacing: 12

            // ---- 居中预览舞台（严格保持 114:164 武将卡比例） ----
            Item {
              id: stageBox
              Layout.fillWidth: true
              readonly property real maxH: Math.max(190, Math.min(310, gallery.height * 0.48))
              readonly property real maxW: Math.max(130, detailCol.width - 16)
              readonly property real cardH: Math.min(maxH, maxW * 164.0 / 114.0)
              readonly property real cardW: cardH * 114.0 / 164.0
              implicitHeight: Math.round(cardH) + 8

              Rectangle {
                id: previewFrame
                anchors.centerIn: parent
                width: Math.round(stageBox.cardW)
                height: Math.round(stageBox.cardH)
                radius: 8
                color: Config.surface2Color
                border.color: gallery.selectedItem ? Config.accentLineColor : gallery.borderColor
                border.width: 1
                clip: true

                // 未下载 / 不可播放 / 切换中时显示该角色默认原画
                Image {
                  id: fallbackPreviewImg
                  anchors.fill: parent
                  anchors.margins: 1
                  fillMode: Image.PreserveAspectCrop
                  source: gallery.selectedItem ? (SkinBank.getGeneralPicture(gallery.selectedItem.primaryGeneral) || "") : ""
                  smooth: true
                  visible: !previewLoader.active
                }

                // 默认与卡框一致的离屏 layer SkinArea 展示（严格裁切，绝不遮挡左侧 UI）
                Loader {
                  id: previewLoader
                  anchors.fill: parent
                  anchors.margins: 1
                  active: gallery.visible && gallery.canPreviewSelected && !gallery.fullPreviewOpen
                  opacity: active ? 1.0 : 0.0
                  Behavior on opacity { NumberAnimation { duration: 180 } }

                  sourceComponent: Component {
                    SkinArea {
                      anchors.fill: parent
                      general: gallery.selectedItem ? gallery.selectedItem.primaryGeneral : ""
                      skinName: gallery.selectedItem
                        ? (gallery.selectedItem.generalMap[gallery.selectedItem.primaryGeneral] || gallery.selectedItem.rawName)
                        : ""
                      enabledShown: false
                      layer.enabled: true
                      layer.smooth: true
                      layer.textureSize: Qt.size(
                        Math.max(1, Math.round(width * gallery.layerOversample)),
                        Math.max(1, Math.round(height * gallery.layerOversample))
                      )
                    }
                  }
                }

                // 武将原画回退标注（未展示真实皮肤时）
                Rectangle {
                  visible: !previewLoader.active && !gallery.fullPreviewOpen && !!gallery.selectedItem
                  anchors.left: parent.left
                  anchors.bottom: parent.bottom
                  anchors.margins: 6
                  height: 22
                  width: origHint.implicitWidth + 12
                  radius: 4
                  color: Config.surfaceColor

                  Text {
                    id: origHint
                    anchors.centerIn: parent
                    text: "武将原画"
                    font.pixelSize: Config.uiFontSize(12)
                    color: gallery.textSecondary
                  }
                }

                // 不支持当前骨骼运行库提示
                Rectangle {
                  visible: !!gallery.selectedItem && gallery.selectedItem.kind === "skel" && !gallery.selectedItem.canPlaySkel
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.bottom: parent.bottom
                  height: 34
                  color: Config.surfaceColor

                  Text {
                    anchors.centerIn: parent
                    text: "当前客户端不支持此动画"
                    font.pixelSize: Config.uiFontSize(12)
                    color: gallery.warnColor
                  }
                }
              }
            }

            // ---- 完整展示 / 折叠展示 切换按钮 ----
            Rectangle {
              visible: gallery.canPreviewSelected
              Layout.fillWidth: true
              height: 40
              radius: 6
              color: fullToggleTap.pressed ? gallery.primaryBtnHover : gallery.primaryBtnBg
              border.color: gallery.primaryBtnBorder
              border.width: 1

              Text {
                anchors.centerIn: parent
                text: gallery.fullPreviewOpen ? "折叠展示" : "完整展示"
                font.pixelSize: Config.uiFontSize(14)
                font.bold: true
                color: Config.primaryTextColor
              }

              MouseArea {
                anchors.fill: parent
                id: fullToggleTap
                onClicked: {
                  if (!gallery.fullPreviewOpen) {
                    fullPreviewPopup.resetTransform();
                  }
                  gallery.fullPreviewOpen = !gallery.fullPreviewOpen;
                }
              }
            }

            // ---- 皮肤标题 + 类型/状态标签 ----
            ColumnLayout {
              visible: !!gallery.selectedItem
              Layout.fillWidth: true
              spacing: 6

              Text {
                Layout.fillWidth: true
                text: gallery.selectedItem ? gallery.selectedItem.displayName : ""
                font.family: gallery.titleFont
                font.pixelSize: 20
                font.bold: true
                color: gallery.accent
                wrapMode: Text.Wrap
              }

              Flow {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                  height: 24
                  width: dKindLbl.implicitWidth + 14
                  radius: 4
                  color: Config.surface2Color
                  border.color: gallery.borderColor
                  border.width: 1

                  Text {
                    id: dKindLbl
                    anchors.centerIn: parent
                    text: gallery.selectedItem ? gallery.kindLabel(gallery.selectedItem.kind) : ""
                    font.pixelSize: Config.uiFontSize(12)
                    color: gallery.textPrimary
                  }
                }

                Rectangle {
                  height: 24
                  width: dStateLbl.implicitWidth + 14
                  radius: 4
                  color: gallery.selectedState ? gallery.stateBadgeColor(gallery.selectedState) : Config.surface2Color

                  Text {
                    id: dStateLbl
                    anchors.centerIn: parent
                    text: gallery.selectedState ? gallery.stateLabel(gallery.selectedState) : ""
                    font.pixelSize: Config.uiFontSize(12)
                    color: gallery.selectedState ? gallery.stateTextColor(gallery.selectedState) : gallery.textPrimary
                  }
                }

                Rectangle {
                  visible: !!gallery.selectedItem && !gallery.selectedItem.isRemote
                  height: 24
                  width: localLbl.implicitWidth + 14
                  radius: 4
                  color: Config.surface2Color

                  Text {
                    id: localLbl
                    anchors.centerIn: parent
                    text: "本地内置"
                    font.pixelSize: Config.uiFontSize(12)
                    color: gallery.textSecondary
                  }
                }
              }
            }

            // ---- 适用武将（长列表自动折叠 + 展开） ----
            ColumnLayout {
              visible: !!gallery.selectedItem
              Layout.fillWidth: true
              spacing: 6

              Text {
                text: "适用武将"
                font.pixelSize: Config.uiFontSize(12)
                color: gallery.textSecondary
              }

              Flow {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                  model: {
                    if (!gallery.selectedItem) return [];
                    const names = gallery.selectedItem.generalNames || [];
                    if (gallery.generalsExpanded || names.length <= 4) return names;
                    return names.slice(0, 4);
                  }
                  delegate: Rectangle {
                    required property string modelData
                    height: 26
                    width: genChipLbl.implicitWidth + 16
                    radius: 5
                    color: Config.surface2Color
                    border.color: gallery.borderColor
                    border.width: 1

                    Text {
                      id: genChipLbl
                      anchors.centerIn: parent
                      text: parent.modelData
                      font.pixelSize: Config.uiFontSize(13)
                      color: gallery.textPrimary
                    }
                  }
                }

                Rectangle {
                  visible: !!gallery.selectedItem && (gallery.selectedItem.generalNames || []).length > 4
                  height: 26
                  width: moreGenLbl.implicitWidth + 16
                  radius: 5
                  color: moreGenTap.pressed ? Config.selectedColor : Config.surface2Color
                  border.color: gallery.accent
                  border.width: 1

                  Text {
                    id: moreGenLbl
                    anchors.centerIn: parent
                    text: gallery.generalsExpanded
                      ? "收起"
                      : `另有 ${(gallery.selectedItem ? gallery.selectedItem.generalNames.length : 0) - 4} 位`
                    font.pixelSize: Config.uiFontSize(12)
                    color: gallery.accent
                  }

                  MouseArea {
                    anchors.fill: parent
                    id: moreGenTap
                    onClicked: gallery.generalsExpanded = !gallery.generalsExpanded
                  }
                }
              }
            }

            // ---- 骨骼动作触发区（按 extra_data 动态显示） ----
            ColumnLayout {
              visible: gallery.canPreviewSelected
                && !!gallery.selectedItem
                && gallery.selectedItem.kind === "skel"
                && gallery.selectedItem.actions.length > 0
              Layout.fillWidth: true
              spacing: 6

              Text {
                text: "动画预览"
                font.pixelSize: Config.uiFontSize(12)
                color: gallery.textSecondary
              }

              Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                  model: gallery.selectedItem ? gallery.selectedItem.actions : []
                  delegate: Rectangle {
                    required property var modelData
                    width: Math.max(66, actLbl.implicitWidth + 24)
                    height: 40
                    radius: 6
                    color: actTap.pressed ? Config.selectedColor : Config.selectedColor
                    border.color: Config.accentLineColor
                    border.width: 1

                    Text {
                      id: actLbl
                      anchors.centerIn: parent
                      text: parent.modelData.label
                      font.pixelSize: Config.uiFontSize(14)
                      color: gallery.textPrimary
                    }

                    MouseArea {
                      anchors.fill: parent
                      id: actTap
                      onClicked: {
                        if (previewLoader.item) {
                          previewLoader.item.playAction(parent.modelData.id);
                        }
                      }
                    }
                  }
                }
              }
            }

            // ---- 下载 / 更新 / 进度 / 失败详情操作区 ----
            Rectangle {
              id: actionCard
              visible: !!gallery.selectedItem && gallery.selectedItem.isRemote && gallery.selectedItem.state !== "ready"
              Layout.fillWidth: true
              implicitHeight: actionCardCol.implicitHeight + 20
              radius: 7
              color: Config.surface2Color
              border.color: gallery.selectedItem && gallery.selectedItem.state === "failed" ? "#88FFB4A4" : gallery.borderColor
              border.width: 1

              readonly property var dlState: {
                const _s = gallery.statusTick;
                return gallery.selectedItem ? (gallery.skinDownloads[gallery.selectedItem.key] || null) : null;
              }
              readonly property var failedEntries: {
                const sd = dlState;
                if (!sd || !sd.failed) return [];
                return Object.keys(sd.failed).map(k => ({ file: k, reason: sd.failed[k] }));
              }

              ColumnLayout {
                id: actionCardCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                spacing: 8

                // 状态说明行
                Text {
                  Layout.fillWidth: true
                  wrapMode: Text.Wrap
                  font.pixelSize: Config.uiFontSize(13)
                  color: gallery.selectedItem && gallery.selectedItem.state === "failed"
                    ? gallery.errorColor
                    : gallery.textSecondary
                  text: {
                    const item = gallery.selectedItem;
                    if (!item) return "";
                    if (item.state === "checking") return "正在检查本地缓存...";
                    if (item.state === "downloading") {
                      const sd = actionCard.dlState;
                      return sd ? `正在下载资源（${sd.ready} / ${sd.total} 个文件）...` : "正在下载资源...";
                    }
                    if (item.state === "update") {
                      return `检测到新版皮肤，需更新 ${item.missingCount} 个文件（本地已有旧版缓存）。`;
                    }
                    if (item.state === "failed") {
                      const n = actionCard.failedEntries.length;
                      return n > 0 ? `有 ${n} 个文件下载失败，可点击重试仅补下缺失文件。` : "下载未完成，可点击重试。";
                    }
                    return `未缓存到本地，需下载 ${item.missingCount} 个文件后预览。`;
                  }
                }

                // 下载进度条
                Rectangle {
                  visible: !!gallery.selectedItem && gallery.selectedItem.state === "downloading" && !!actionCard.dlState
                  Layout.fillWidth: true
                  height: 6
                  radius: 3
                  color: Config.surface2Color

                  Rectangle {
                    height: parent.height
                    radius: 3
                    color: gallery.accent
                    width: {
                      const sd = actionCard.dlState;
                      if (!sd || sd.total <= 0) return 0;
                      return Math.round(parent.width * Math.min(1, sd.ready / sd.total));
                    }
                    Behavior on width { NumberAnimation { duration: 120 } }
                  }
                }

                // 主操作按钮（下载 / 更新 / 重试）
                Rectangle {
                  visible: !!gallery.selectedItem
                    && (gallery.selectedItem.state === "pending"
                      || gallery.selectedItem.state === "update"
                      || gallery.selectedItem.state === "failed")
                  Layout.fillWidth: true
                  height: 42
                  radius: 6
                  color: dlBtnTap.pressed ? gallery.primaryBtnHover : gallery.primaryBtnBg
                  border.color: gallery.primaryBtnBorder
                  border.width: 1

                  Text {
                    anchors.centerIn: parent
                    font.pixelSize: Config.uiFontSize(15)
                    font.bold: true
                    color: Config.primaryTextColor
                    text: {
                      const item = gallery.selectedItem;
                      if (!item) return "";
                      if (item.state === "update") return "更新皮肤";
                      if (item.state === "failed") return "重试下载缺失文件";
                      return "下载并预览";
                    }
                  }

                  MouseArea {
                    anchors.fill: parent
                    id: dlBtnTap
                    onClicked: gallery.startSkinDownload(gallery.selectedItem)
                  }
                }

                // 失败详情展开/收起
                Rectangle {
                  visible: actionCard.failedEntries.length > 0
                  Layout.fillWidth: true
                  height: 32
                  radius: 5
                  color: "transparent"

                  Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: gallery.errorDetailExpanded ? "▾ 收起失败详情" : "▸ 查看失败详情"
                    font.pixelSize: Config.uiFontSize(12)
                    color: gallery.errorColor
                  }

                  MouseArea {
                    anchors.fill: parent
                    onClicked: gallery.errorDetailExpanded = !gallery.errorDetailExpanded
                  }
                }

                Column {
                  visible: gallery.errorDetailExpanded && actionCard.failedEntries.length > 0
                  Layout.fillWidth: true
                  spacing: 4

                  Repeater {
                    model: actionCard.failedEntries
                    delegate: Text {
                      required property var modelData
                      width: actionCardCol.width
                      wrapMode: Text.WrapAnywhere
                      font.pixelSize: Config.uiFontSize(12)
                      color: gallery.errorColor
                      text: `• ${modelData.file}：${modelData.reason}`
                    }
                  }
                }
              }
            }

            // 就绪态简明缓存说明
            Text {
              visible: !!gallery.selectedItem && gallery.selectedState === "ready"
              Layout.fillWidth: true
              font.pixelSize: Config.uiFontSize(12)
              color: gallery.textSecondary
              text: gallery.selectedItem
                ? (gallery.selectedItem.isRemote
                  ? `资源已缓存就绪（共 ${gallery.selectedItem.totalFiles} 个文件）`
                  : `本地内置资源（共 ${gallery.selectedItem.totalFiles} 个文件）`)
                : ""
            }
          }
        }
      }
    }
  }

  // ---- 全屏完整展示弹窗（半透明黑底，全量拦截鼠标/滚轮/悬停事件禁止穿透，支持拖拽、缩放、动作预览与右上角关闭） ----
  Popup {
    id: fullPreviewPopup
    parent: Overlay.overlay
    z: 10000
    x: 0
    y: 0
    width: Overlay.overlay ? Overlay.overlay.width : gallery.width
    height: Overlay.overlay ? Overlay.overlay.height : gallery.height
    padding: 0
    modal: true
    dim: true
    focus: true
    visible: gallery.fullPreviewOpen && gallery.canPreviewSelected
    closePolicy: Popup.CloseOnEscape
    onClosed: gallery.fullPreviewOpen = false

    Overlay.modal: Rectangle {
      color: "transparent"
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        preventStealing: true
        onPressed: (mouse) => { mouse.accepted = true; }
        onWheel: (wheel) => { wheel.accepted = true; }
      }
    }

    property real zoomScale: 1.0
    property real panX: 0
    property real panY: 0
    readonly property real minZoom: 0.35
    readonly property real maxZoom: 3.0

    function clampZoom(z) { return Math.max(minZoom, Math.min(maxZoom, z)); }
    function resetTransform() { zoomScale = 1.0; panX = 0; panY = 0; }

    background: Rectangle {
      color: "#DE000000"
    }

    contentItem: Item {
      id: fullStage
      anchors.fill: parent
      clip: true

      // 全屏事件拦截层：阻断点击/右键/悬停/滚轮穿透，不抢占双指手势
      MouseArea {
        id: stageBlocker
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        cursorShape: dragHandler.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: (mouse) => { mouse.accepted = true; }
        onReleased: (mouse) => { mouse.accepted = true; }
        onDoubleClicked: (mouse) => {
          mouse.accepted = true;
          if (mouse.button === Qt.LeftButton) fullPreviewPopup.resetTransform();
        }
        onWheel: (wheel) => {
          wheel.accepted = true;
          const factor = wheel.angleDelta.y > 0 ? 1.12 : 0.89;
          fullPreviewPopup.zoomScale = fullPreviewPopup.clampZoom(fullPreviewPopup.zoomScale * factor);
        }
      }

      // 单指 / 鼠标左键拖拽移动（双指缩放激活时自动暂停，兼容安卓触屏）
      DragHandler {
        id: dragHandler
        target: null
        acceptedButtons: Qt.LeftButton
        enabled: !pinchHandler.active
        property real startPanX: 0
        property real startPanY: 0
        onActiveChanged: {
          if (active) {
            startPanX = fullPreviewPopup.panX;
            startPanY = fullPreviewPopup.panY;
          }
        }
        onTranslationChanged: {
          if (active) {
            fullPreviewPopup.panX = startPanX + translation.x;
            fullPreviewPopup.panY = startPanY + translation.y;
          }
        }
      }

      // 双指捏合缩放（专享 2 触点，不与单指拖拽冲突）
      PinchHandler {
        id: pinchHandler
        target: null
        minimumPointCount: 2
        maximumPointCount: 2
        property real startZoom: 1.0
        onActiveChanged: if (active) startZoom = fullPreviewPopup.zoomScale
        onActiveScaleChanged: {
          if (active) fullPreviewPopup.zoomScale = fullPreviewPopup.clampZoom(startZoom * activeScale);
        }
      }

      // 完整骨骼 / 皮肤展示容器（不加裁切，居中可拖拽缩放）
      Item {
        id: fullSkinHolder
        readonly property real baseH: Math.max(220, Math.min(fullStage.height * 0.62, 460))
        readonly property real baseW: baseH * 114.0 / 164.0
        width: Math.round(baseW)
        height: Math.round(baseH)
        x: Math.round((fullStage.width - width) / 2 + fullPreviewPopup.panX)
        y: Math.round((fullStage.height - height) / 2 + fullPreviewPopup.panY)
        scale: fullPreviewPopup.zoomScale
        transformOrigin: Item.Center

        Loader {
          id: fullPreviewLoader
          anchors.fill: parent
          active: fullPreviewPopup.visible
          sourceComponent: Component {
            SkinArea {
              anchors.fill: parent
              clip: false
              general: gallery.selectedItem ? gallery.selectedItem.primaryGeneral : ""
              skinName: gallery.selectedItem
                ? (gallery.selectedItem.generalMap[gallery.selectedItem.primaryGeneral] || gallery.selectedItem.rawName)
                : ""
              enabledShown: false
            }
          }
        }
      }

      // 左上角皮肤名称与交互提示（窄屏自动省略长提示避免撞到右上角关闭按钮）
      Rectangle {
        z: 100
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 18
        height: 38
        width: Math.min(parent.width - 96, fullTitleRow.implicitWidth + 24)
        radius: 8
        color: Config.surfaceColor
        border.color: Config.accentLineColor
        border.width: 1
        clip: true

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          hoverEnabled: true
          onPressed: (mouse) => { mouse.accepted = true; }
          onWheel: (wheel) => { wheel.accepted = true; }
        }

        Row {
          id: fullTitleRow
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.leftMargin: 12
          spacing: 10

          Text {
            text: gallery.selectedItem ? gallery.selectedItem.displayName : ""
            font.family: gallery.titleFont
            font.pixelSize: Config.uiFontSize(18)
            font.bold: true
            color: gallery.accent
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            visible: fullStage.width >= 560
            text: gallery.isAndroid ? "拖拽移动 · 双指/按钮缩放 · 双击重置" : "拖拽移动 · 滚轮/按钮缩放 · 双击重置"
            font.pixelSize: Config.uiFontSize(12)
            color: gallery.textSecondary
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      // 右上角关闭按钮
      Rectangle {
        z: 100
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 18
        width: 44
        height: 44
        radius: 22
        color: fullCloseMouse.pressed ? Config.selectedColor : Config.surfaceColor
        border.color: gallery.accent
        border.width: 1.5

        Text {
          anchors.centerIn: parent
          text: "×"
          font.pixelSize: 24
          color: gallery.textPrimary
        }

        MouseArea {
          id: fullCloseMouse
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: (mouse) => {
            mouse.accepted = true;
            if (mouse.button === Qt.LeftButton) gallery.fullPreviewOpen = false;
          }
          onWheel: (wheel) => { wheel.accepted = true; }
        }
      }

      // 底部悬浮控制栏（窄屏支持横向滑动，桌面自动贴合宽度，无绑定循环）
      Rectangle {
        z: 100
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        width: Math.min(parent.width - 28, fullCtrlRow.implicitWidth + 24)
        height: 48
        radius: 10
        color: Config.surfaceColor
        border.color: Config.accentLineColor
        border.width: 1

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          hoverEnabled: true
          onPressed: (mouse) => { mouse.accepted = true; }
          onWheel: (wheel) => { wheel.accepted = true; }
        }

        Flickable {
          anchors.fill: parent
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          contentWidth: fullCtrlRow.implicitWidth
          contentHeight: height
          clip: true
          interactive: contentWidth > width
          boundsBehavior: Flickable.StopAtBounds

          Row {
            id: fullCtrlRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

          Rectangle {
            width: 36; height: 34; radius: 6
            color: zoomOutMouse.pressed ? Config.selectedColor : Config.surface2Color
            border.color: gallery.borderColor; border.width: 1
            Text { anchors.centerIn: parent; text: "−"; font.pixelSize: Config.uiFontSize(18); color: gallery.textPrimary }
            MouseArea {
              id: zoomOutMouse
              anchors.fill: parent
              acceptedButtons: Qt.AllButtons
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: (mouse) => {
                mouse.accepted = true;
                if (mouse.button === Qt.LeftButton) fullPreviewPopup.zoomScale = fullPreviewPopup.clampZoom(fullPreviewPopup.zoomScale * 0.85);
              }
              onWheel: (wheel) => { wheel.accepted = true; }
            }
          }

          Rectangle {
            width: 68; height: 34; radius: 6
            color: resetZoomMouse.pressed ? Config.selectedColor : Config.surface2Color
            border.color: gallery.borderColor; border.width: 1
            Text {
              anchors.centerIn: parent
              text: `${Math.round(fullPreviewPopup.zoomScale * 100)}%`
              font.pixelSize: Config.uiFontSize(13)
              color: gallery.accent
            }
            MouseArea {
              id: resetZoomMouse
              anchors.fill: parent
              acceptedButtons: Qt.AllButtons
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: (mouse) => {
                mouse.accepted = true;
                if (mouse.button === Qt.LeftButton) fullPreviewPopup.resetTransform();
              }
              onWheel: (wheel) => { wheel.accepted = true; }
            }
          }

          Rectangle {
            width: 36; height: 34; radius: 6
            color: zoomInMouse.pressed ? Config.selectedColor : Config.surface2Color
            border.color: gallery.borderColor; border.width: 1
            Text { anchors.centerIn: parent; text: "+"; font.pixelSize: Config.uiFontSize(18); color: gallery.textPrimary }
            MouseArea {
              id: zoomInMouse
              anchors.fill: parent
              acceptedButtons: Qt.AllButtons
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: (mouse) => {
                mouse.accepted = true;
                if (mouse.button === Qt.LeftButton) fullPreviewPopup.zoomScale = fullPreviewPopup.clampZoom(fullPreviewPopup.zoomScale * 1.18);
              }
              onWheel: (wheel) => { wheel.accepted = true; }
            }
          }

          Repeater {
            model: (gallery.selectedItem && gallery.selectedItem.kind === "skel") ? gallery.selectedItem.actions : []
            delegate: Rectangle {
              required property var modelData
              width: Math.max(54, fullActLbl.implicitWidth + 18)
              height: 34
              radius: 6
              color: fullActMouse.pressed ? Config.selectedColor : Config.selectedColor
              border.color: Config.accentLineColor
              border.width: 1
              Text {
                id: fullActLbl
                anchors.centerIn: parent
                text: parent.modelData.label
                font.pixelSize: Config.uiFontSize(13)
                color: gallery.textPrimary
              }
              MouseArea {
                id: fullActMouse
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => {
                  mouse.accepted = true;
                  if (mouse.button === Qt.LeftButton && fullPreviewLoader.item) {
                    fullPreviewLoader.item.playAction(parent.modelData.id);
                  }
                }
                onWheel: (wheel) => { wheel.accepted = true; }
              }
            }
          }

          Rectangle {
            width: collapseLbl.implicitWidth + 22; height: 34; radius: 6
            color: collapseMouse.pressed ? gallery.primaryBtnHover : gallery.primaryBtnBg
            border.color: gallery.primaryBtnBorder; border.width: 1
            Text {
              id: collapseLbl
              anchors.centerIn: parent
              text: "折叠展示"
              font.pixelSize: Config.uiFontSize(13)
              font.bold: true
              color: Config.primaryTextColor
            }
            MouseArea {
              id: collapseMouse
              anchors.fill: parent
              acceptedButtons: Qt.AllButtons
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: (mouse) => {
                mouse.accepted = true;
                if (mouse.button === Qt.LeftButton) gallery.fullPreviewOpen = false;
              }
              onWheel: (wheel) => { wheel.accepted = true; }
            }
          }
        }
        }
      }
    }
  }

  function suspendWhenHidden() {
    cacheCheckTimer.stop();
    skinMountTimer.stop();
    previewSwitchTimer.stop();
    fullPreviewOpen = false;
    previewKey = "";
    mountQueue = [];
    mountedSkinKeys = ({});
    mountTick++;
  }

  onVisibleChanged: {
    if (visible) {
      if (!_galleryLoaded) {
        _galleryLoaded = true;
        loadSkins();
      } else if (selectedKey && !previewKey) {
        previewSwitchTimer.restart();
        resetCardMounts();
      }
      forceActiveFocus();
    } else {
      suspendWhenHidden();
    }
  }

  Component.onCompleted: {
    if (visible) {
      _galleryLoaded = true;
      loadSkins();
      forceActiveFocus();
    }
  }

  Component.onDestruction: {
    cacheCheckTimer.stop();
    skinMountTimer.stop();
    previewSwitchTimer.stop();
  }
}
