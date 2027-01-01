// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick

QtObject {
  // TODO 全局变量堆一下 后面想办法
  property string libianName: "FZLiBian-S02"
  property string li2Name: "FZLiShu II-S06S"

  // Client configuration
  property real winX
  property real winY
  property real winWidth
  property real winHeight
  property real winScale
  // 横屏逻辑画布已经按窗口缩放；仅放大 Android 触控目标，不再乘设备像素比。
  readonly property bool touchUi: Qt.platform.os === "android"
  readonly property int touchHeight: Math.round(Math.min(52, Math.max(44, 36 / (winScale || 1))))
  property var conf: ({})
  property string lastLoginServer
  property list<string> preferredButtons: []
  //property var savedPassword: ({})
  property var favoriteServers: []
  readonly property string fontBody: "Microsoft YaHei UI"
  readonly property string fontMono: "Cascadia Mono"

  readonly property var themeColors: [
    ["月金","#7C5E24","#F3CC81","#F6F4EF","#F1E3C4","#1E1C18","#393124"],
    ["松青","#126655","#77D9BD","#EDF6F3","#D0EDE3","#12201E","#1B4138"],
    ["霁蓝","#245D98","#94C8FF","#EFF5FC","#D6E7FB","#131D2B","#203B58"],
    ["藤紫","#684293","#D5B1FF","#F6F1FC","#EBDDF9","#20192A","#402E56"],
    ["胭脂","#99384A","#FFADBC","#FCF1F2","#FADCE2","#27191C","#542933"]
  ]
  readonly property int defaultThemeIndex: 2 // 霁蓝。保留旧配置里的配色序号。
  property int themeIndex: defaultThemeIndex
  readonly property real fontScale: 1.30

  function uiFontSize(base) {
    return Math.max(12, Math.round(base * fontScale));
  }

  property bool darkMode: false
  readonly property var themeRow: themeColors[themeIndex] || themeColors[defaultThemeIndex]

  // Material 3 Surface & Outline tokens (5 themes x Light/Dark)
  readonly property color bgColor: themeRow[darkMode ? 5 : 3]
  readonly property color surfaceColor: darkMode ? Qt.tint(bgColor, "#14FFFFFF") : "#FFFFFF"
  readonly property color surface2Color: darkMode ? Qt.tint(bgColor, "#22FFFFFF") : Qt.darker(bgColor, 1.024)
  readonly property color surface3Color: darkMode ? Qt.tint(bgColor, "#32FFFFFF") : Qt.darker(bgColor, 1.062)
  readonly property color footerSurfaceColor: darkMode ? Qt.tint(bgColor, "#0DFFFFFF") : Qt.tint(bgColor, "#B8FFFFFF")
  readonly property color outlineColor: darkMode ? Qt.alpha("#FFFFFF", 0.24) : Qt.darker(bgColor, 1.22)
  readonly property color outlineVariantColor: darkMode ? Qt.alpha("#FFFFFF", 0.12) : Qt.darker(bgColor, 1.085)

  // Material 3 Text 4-tier hierarchy
  readonly property color surfaceTextColor: darkMode ? "#F4F3EF" : "#1E1C18"
  readonly property color surfaceVarTextColor: darkMode ? "#C7C4BC" : "#57534A"
  readonly property color surfaceFaintTextColor: darkMode ? "#949088" : "#8A857A"
  readonly property color disabledTextColor: Qt.alpha(surfaceTextColor, 0.38)
  readonly property color disabledBgColor: Qt.alpha(surfaceTextColor, darkMode ? 0.10 : 0.07)

  // Material 3 Primary & Container tokens
  readonly property color primaryColor: themeRow[darkMode ? 2 : 1]
  readonly property color primaryHoverColor: darkMode ? Qt.lighter(primaryColor, 1.08) : Qt.lighter(primaryColor, 1.14)
  readonly property color primaryPressColor: Qt.darker(primaryColor, 1.15)
  readonly property color primaryTextColor: darkMode ? themeRow[5] : "#FFFFFF"
  readonly property color primaryContainerColor: themeRow[darkMode ? 6 : 4]
  readonly property color primaryContainerTextColor: darkMode ? Qt.lighter(primaryColor, 1.22) : Qt.darker(primaryColor, 1.95)
  readonly property color accentSoftColor: Qt.alpha(primaryColor, darkMode ? 0.16 : 0.10)
  readonly property color accentLineColor: Qt.alpha(primaryColor, 0.45)

  // Semantic status tokens
  readonly property color errorColor: darkMode ? "#FFB4AB" : "#B3261E"
  readonly property color errorContainerColor: darkMode ? "#521815" : "#F9DEDC"
  readonly property color errorContainerTextColor: darkMode ? "#FFDAD6" : "#410E0B"
  readonly property color successColor: darkMode ? "#7DD4B8" : "#2F6B58"
  readonly property color successContainerColor: darkMode ? "#173D31" : "#D8EAE3"
  readonly property color successContainerTextColor: darkMode ? "#A6F2D8" : "#12352B"
  readonly property color infoColor: darkMode ? "#99C3FF" : "#3E5F8E"
  readonly property color infoContainerColor: darkMode ? "#1D3554" : "#DDE6F4"
  readonly property color infoContainerTextColor: darkMode ? "#D3E4FF" : "#1B2F4D"
  readonly property color warnColor: darkMode ? "#F0BD6C" : "#8A5A12"
  readonly property color inverseSurfaceColor: darkMode ? "#F1EEE7" : "#2E2B25"
  readonly property color inverseOnSurfaceColor: darkMode ? "#1E1C18" : "#F5F1E8"

  // Frosted chrome & modal scrim tokens（毛玻璃底色略微跟随主题色，并降低不透明度以透出模糊质感）
  readonly property color glassBarColor: darkMode
      ? Qt.alpha(Qt.tint(bgColor, Qt.alpha(primaryContainerColor, 0.28)), 0.58)
      : Qt.alpha(Qt.tint("#FAF9F6", Qt.alpha(primaryContainerColor, 0.32)), 0.56)
  readonly property color glassBarLineColor: darkMode ? Qt.alpha("#FFFFFF", 0.12) : Qt.alpha("#FFFFFF", 0.62)
  readonly property color glassBarEdgeColor: darkMode ? Qt.alpha(primaryColor, 0.22) : Qt.alpha(primaryColor, 0.18)
  readonly property color topBarBgColor: darkMode ? Qt.alpha(surfaceColor, 0.96) : Qt.alpha("#FCFBF8", 0.96)
  readonly property color scrimColor: darkMode ? "#88000000" : "#6B181510"

  // Legacy token aliases (preserved for extension compatibility)
  readonly property color accentColor: primaryColor
  readonly property color panelColor: bgColor
  readonly property color selectedColor: primaryContainerColor
  readonly property color lineColor: outlineVariantColor
  readonly property color inkColor: surfaceTextColor
  readonly property color mutedColor: surfaceVarTextColor
  readonly property color glassColor: glassBarColor
  function setAppearance(index, dark) {
    if (index === themeIndex && dark === darkMode) return;
    themeIndex = index;
    darkMode = dark;
    saveConf();
  }
  property string lobbyBg
  property string roomBg
  property bool importingBackground: false
  property string bgmFile
  property string language
  // property list<string> disabledPack: []
  property string preferedMode
  property int preferedPlayerNum
  property var preferredFilter
  property string ladyImg
  property real bgmVolume
  property bool disableMsgAudio
  property bool disableGameOverAudio
  property bool hideUseless
  property bool hideObserverChatter
  property bool rotateTableCard
  property bool hidePresents
  property bool autoTarget
  property bool doubleClickUse
  property bool noSelfNullification
  property bool banChangeSkin
  property bool reduceMjsEffects: false
  property bool hideAllTitles: false
  // property list<string> disabledGenerals: []
  // property list<var> disableGeneralSchemes: []
  // property int disableSchemeIdx: 0
  property var disableSchemes: []
  property var cardBanSchemes: [{ name: "", disabledCards: [] }]
  property int cardBanIndex: 0
  readonly property var disabledCards: cardBanSchemes[cardBanIndex]?.disabledCards ?? []

  function selectCardBanScheme(index) {
    if (!Number.isInteger(index) || !cardBanSchemes[index]) return;
    cardBanIndex = index;
    saveConf();
  }

  function saveCardBanScheme(names, name, append = false) {
    const schemes = cardBanSchemes.slice();
    const index = append ? schemes.length : cardBanIndex;
    schemes[index] = { name: name ?? schemes[index]?.name ?? "", disabledCards: [...new Set(names)] };
    cardBanSchemes = schemes;
    selectCardBanScheme(index);
  }

  function removeCardBanScheme() {
    if (cardBanSchemes.length <= 1) return;
    cardBanSchemes = cardBanSchemes.filter((_, i) => i !== cardBanIndex);
    selectCardBanScheme(Math.min(cardBanIndex, cardBanSchemes.length - 1));
  }

  function loadCardBanSchemes() {
    const saved = Array.isArray(conf.cardBanSchemes) ? conf.cardBanSchemes : [];
    const schemes = saved.filter(s => s && Array.isArray(s.disabledCards));
    if (!schemes.length) schemes.push({ disabledCards: Array.isArray(conf.disabledCards) ? conf.disabledCards : [] });
    cardBanSchemes = schemes.map(s => ({
      name: typeof s.name === "string" ? s.name : "",
      disabledCards: [...new Set(s.disabledCards.filter(n => typeof n === "string" && n.length))]
    }));
    cardBanIndex = Number.isInteger(conf.cardBanIndex) && cardBanSchemes[conf.cardBanIndex] ? conf.cardBanIndex : 0;
  }

  property int currentDisableIdx: 0
  // 当前方案只指向选中的数据源，切换和保存配置时不跨来源写回。
  readonly property var curScheme: usingCloudScheme
    ? cloudWorkingSchemes[String(currentCloudSlot)] : disableSchemes[currentDisableIdx]

  // Cloud ban schemes belong strictly to the authenticated server session (up to 3 slots)
  // and never overwrite local disableSchemes in freekill.client.config.json.
  readonly property int maxCloudBanSlots: 3
  // 单机和未下发容量的旧服使用默认值，连接到新服时以服务端为准。
  readonly property var defaultCloudBanLimits: ({
    maxPackagesPerMap: 1024, maxCardPackages: 1024,
    maxWhitelistPerPackage: 1024, maxBlacklistPerPackage: 1024,
    maxTotalEntries: 16384, maxSchemeKiB: 256
  })
  property var cloudBanLimits: defaultCloudBanLimits
  property bool cloudBanSupported: false
  property bool cloudBanPending: false
  property bool usingCloudScheme: false
  property int currentCloudSlot: 1
  property var cloudBanSlots: [
    { slot: 1, saved: false, updatedAt: 0, scheme: null },
    { slot: 2, saved: false, updatedAt: 0, scheme: null },
    { slot: 3, saved: false, updatedAt: 0, scheme: null }
  ]
  property var cloudWorkingSchemes: ({
    "1": { name: "", banPkg: {}, normalPkg: {}, banCardPkg: [] },
    "2": { name: "", banPkg: {}, normalPkg: {}, banCardPkg: [] },
    "3": { name: "", banPkg: {}, normalPkg: {}, banCardPkg: [] }
  })
  property Timer cloudBanRequestTimer: Timer {
    interval: 5000
    onTriggered: {
      cloudBanPending = false;
      App.showToast("云端禁将方案同步超时，请重试");
      if (cloudBanSupported || consoleStartRequested) requestCloudBanSchemes();
    }
  }

  function validBanIdent(id) {
    if (typeof id !== "string" || id.length === 0 || id.length > 64) return false;
    if (id === "__proto__" || id === "constructor" || id === "prototype") return false;
    if (id.includes("..")) return false;
    return /^[A-Za-z0-9_][A-Za-z0-9_.-]*$/.test(id);
  }

  function sanitizeBanName(rawName) {
    if (typeof rawName !== "string") return "";
    // 剔除控制符、零宽字符与双向覆盖欺骗符，并按 UTF-8 字节截断至不超过 64 字节
    const cleaned = rawName.replace(/[\u0000-\u001F\u007F-\u009F\u200B-\u200F\u2028-\u202F\u2066-\u2069\uFEFF]/g, "");
    let out = "";
    let bytes = 0;
    for (const ch of cleaned) {
      const code = ch.codePointAt(0);
      const b = code < 0x80 ? 1 : code < 0x800 ? 2 : code < 0x10000 ? 3 : 4;
      if (bytes + b > 64) break;
      out += ch;
      bytes += b;
    }
    return out;
  }

  function emptyBanScheme(name) {
    return {
      name: sanitizeBanName(name),
      banPkg: {},
      normalPkg: {},
      banCardPkg: []
    };
  }

  function applyCloudBanLimits(raw) {
    if (!raw || typeof raw !== "object") return;
    const next = {};
    for (const key of Object.keys(defaultCloudBanLimits)) {
      const value = raw[key];
      if (!Number.isSafeInteger(value) || value <= 0) return;
      next[key] = value;
    }
    cloudBanLimits = next;
  }

  // 仅云端写入受 BanSchemeStore 的数量限制。超限时保留原槽位，不截取前一部分。
  function fitsCloudBanLimits(s) {
    const limits = cloudBanLimits;
    const white = Object.values(s.banPkg);
    const black = Object.values(s.normalPkg);
    if (white.length > limits.maxPackagesPerMap || black.length > limits.maxPackagesPerMap
        || s.banCardPkg.length > limits.maxCardPackages
        || white.some(ids => ids.length > limits.maxWhitelistPerPackage)
        || black.some(ids => ids.length > limits.maxBlacklistPerPackage))
      return false;
    const entries = white.concat(black).reduce((n, ids) => n + 1 + ids.length, s.banCardPkg.length);
    if (entries > limits.maxTotalEntries) return false;
    // ID 只包含 ASCII，补上中文等方案名在 UTF-8 下多占的字节。
    const name = s.name || "";
    const nameBytes = encodeURIComponent(name).replace(/%../g, "_").length;
    return JSON.stringify(s).length + nameBytes - name.length <= limits.maxSchemeKiB * 1024;
  }

  function cloneBanScheme(s) {
    if (!s || typeof s !== "object" || Array.isArray(s)) return emptyBanScheme("");
    const cleanIdList = arr => Array.isArray(arr)
      ? [...new Set(arr.filter(id => validBanIdent(id)))] : [];
    const banPkg = {};
    if (s.banPkg && typeof s.banPkg === "object" && !Array.isArray(s.banPkg)) {
      for (const k of Object.keys(s.banPkg)) {
        if (validBanIdent(k)) banPkg[k] = cleanIdList(s.banPkg[k]);
      }
    }
    const normalPkg = {};
    if (s.normalPkg && typeof s.normalPkg === "object" && !Array.isArray(s.normalPkg)) {
      for (const k of Object.keys(s.normalPkg)) {
        if (!validBanIdent(k) || Object.prototype.hasOwnProperty.call(banPkg, k)) continue;
        const list = cleanIdList(s.normalPkg[k]);
        if (list.length > 0) normalPkg[k] = list;
      }
    }
    return {
      name: sanitizeBanName(s.name),
      banPkg: banPkg,
      normalPkg: normalPkg,
      banCardPkg: cleanIdList(s.banCardPkg)
    };
  }

  function cloudSavedCount() {
    let n = 0;
    for (const s of (cloudBanSlots || [])) {
      if (s && s.saved) n += 1;
    }
    return n;
  }

  function cloudSlotInfo(slot) {
    const found = (cloudBanSlots || []).find(s => s && s.slot === slot);
    return found || { slot: slot, saved: false, updatedAt: 0, scheme: null };
  }

  function isCurrentCloudSlotDirty() {
    if (!usingCloudScheme) return false;
    const info = cloudSlotInfo(currentCloudSlot);
    const baseline = info.saved && info.scheme ? cloneBanScheme(info.scheme) : emptyBanScheme("");
    const current = cloneBanScheme(curScheme);
    return JSON.stringify(current) !== JSON.stringify(baseline);
  }

  function resetCloudBanSession() {
    cloudBanLimits = defaultCloudBanLimits;
    usingCloudScheme = false;
    cloudBanSupported = false;
    cloudBanPending = false;
    currentCloudSlot = 1;
    cloudBanSlots = [
      { slot: 1, saved: false, updatedAt: 0, scheme: null },
      { slot: 2, saved: false, updatedAt: 0, scheme: null },
      { slot: 3, saved: false, updatedAt: 0, scheme: null }
    ];
    cloudWorkingSchemes = {
      "1": emptyBanScheme(""),
      "2": emptyBanScheme(""),
      "3": emptyBanScheme("")
    };
    cloudBanRequestTimer.stop();
  }

  function selectLocalBanScheme(idx) {
    if (disableSchemes.length === 0) return;
    currentDisableIdx = Math.max(0, Math.min(idx, disableSchemes.length - 1));
    usingCloudScheme = false;
  }

  function selectCloudBanSlot(slot) {
    if (slot < 1 || slot > maxCloudBanSlots) return;
    if (!cloudBanSupported && !consoleStartRequested) return;
    currentCloudSlot = slot;
    usingCloudScheme = true;
  }

  // 单机的云端槽位只作预览。嵌入服首次 LobbyTask 会在收包时加载全部扩展，
  // 此时发出的建房请求可能一直等到下一个包才被处理。
  function consoleBanSchemes(action, slot, scheme) {
    const id = Cpp.self.id;
    if (!(id > 0)) return false;
    const previews = conf.consoleBanPreviews || {};
    const slots = Array.isArray(previews[id]) ? previews[id].filter(s => s && s.slot !== slot) : [];
    if (action !== "list") {
      if (scheme) slots.push({ slot, saved: true, scheme, updatedAt: Math.floor(Date.now() / 1000) });
      previews[id] = slots;
      conf.consoleBanPreviews = previews;
      saveConf();
    }
    applyCloudBanSchemes({ supported: true, action, slot, slots });
    return true;
  }

  function requestCloudBanSchemes() {
    if (typeof ClientInstance === "undefined" || !ClientInstance) return;
    if (consoleStartRequested) {
      if (!cloudBanSupported) consoleBanSchemes("list");
    } else if (cloudBanSupported) {
      ClientInstance.notifyServer("GetCloudBanSchemes", "");
    }
  }

  function saveCloudBanScheme(slot, schemeObj) {
    if (slot < 1 || slot > maxCloudBanSlots) return false;
    if ((!cloudBanSupported && !consoleStartRequested) || cloudBanPending) return false;
    const payload = cloneBanScheme(schemeObj);
    if (!fitsCloudBanLimits(payload)) {
      App.showToast(Lua.tr("Cloud ban scheme too large"));
      return false;
    }
    if (consoleStartRequested) return consoleBanSchemes("save", slot, payload);
    cloudBanPending = true;
    cloudBanRequestTimer.restart();
    ClientInstance.notifyServer("SaveCloudBanScheme", { slot: slot, scheme: payload });
    return true;
  }

  function deleteCloudBanScheme(slot) {
    if (slot < 1 || slot > maxCloudBanSlots) return false;
    if ((!cloudBanSupported && !consoleStartRequested) || cloudBanPending) return false;
    if (consoleStartRequested) return consoleBanSchemes("delete", slot);
    cloudBanPending = true;
    cloudBanRequestTimer.restart();
    ClientInstance.notifyServer("DeleteCloudBanScheme", { slot: slot });
    return true;
  }

  function applyCloudBanSchemes(data) {
    const d = JSON.parse(JSON.stringify(data || {}));
    cloudBanPending = false;
    cloudBanRequestTimer.stop();
    if (d.limits) applyCloudBanLimits(d.limits);
    cloudBanSupported = (d.supported === true);

    const nextSlots = [];
    const nextWorking = Object.assign({}, cloudWorkingSchemes);
    const incoming = Array.isArray(d.slots) ? d.slots : [];

    for (let i = 1; i <= maxCloudBanSlots; i++) {
      const raw = incoming.find(x => x && x.slot === i);
      const saved = !!(raw && raw.saved && raw.scheme);
      const cleanScheme = saved ? cloneBanScheme(raw.scheme) : null;
      nextSlots.push({
        slot: i,
        saved: saved,
        updatedAt: (raw && typeof raw.updatedAt === "number") ? raw.updatedAt : 0,
        scheme: cleanScheme
      });
      // 列表刷新和其他槽位的保存回执不应清掉未保存的编辑。
      const previous = cloudSlotInfo(i).scheme || emptyBanScheme("");
      const draft = cloudWorkingSchemes[String(i)];
      const dirty = draft && JSON.stringify(draft) !== JSON.stringify(previous);
      const deleted = d.action === "delete" && d.slot === i;
      if (d.ok !== false && (!dirty || deleted)) {
        nextWorking[String(i)] = saved ? cloneBanScheme(cleanScheme) : emptyBanScheme("");
      }
    }

    cloudBanSlots = nextSlots;
    if (d.ok !== false) cloudWorkingSchemes = nextWorking;

    if (d.ok === false) {
      App.showToast(d.error || "云端禁将方案操作失败");
    } else if (d.action === "save") {
      App.showToast("已保存至云端禁将方案 " + (d.slot || ""));
    } else if (d.action === "delete") {
      App.showToast("已清空云端禁将方案 " + (d.slot || ""));
    }
  }

  function copyCloudSlotToLocal(slot) {
    const info = cloudSlotInfo(slot);
    if (!info.saved || !info.scheme) return -1;
    const copied = cloneBanScheme(info.scheme);
    if (!copied.name) {
      copied.name = "云端方案" + slot;
    }
    disableSchemes = disableSchemes.concat([copied]);
    saveConf();
    return disableSchemes.length - 1;
  }
  property list<string> shownPkg: []
  property list<string> favoriteGenerals: []
  property list<string> enabledResourcePacks: []
  property var enabledUIPackages
  property var enabledSkins

  property int preferredTimeout

  property bool enableSuperDrag
  property bool hideScreenName

  // Online account data comes from the server; single-player previews are session-only.
  property string myTitle: ""
  property string myTitleId: ""
  property string myTitleStyle: ""
  property var ownedTitles: []
  property var playerTitles: ({})
  property bool titleServerSupported: false
  property bool titlePending: false
  property bool titleTestEdition: false
  property bool consoleStartRequested: false
  // 单机模式下通过战功等解锁的本局会话称号（不写入客户端配置文件，不跨服保留）
  property var consoleUnlockedTitles: []
  // 称号获得提醒：pendingTitleGrants 为本次会话待逐条显示的 Toast 队列；
  // newTitleIds 为当前账号尚未查看的新称号（红点），按“服务器#账号”保存在 newTitleMarks。
  property var pendingTitleGrants: []
  property var newTitleIds: []
  property var newTitleMarks: ({})
  readonly property bool hasNewTitles: newTitleIds.length > 0
  property Timer titleRequestTimer: Timer {
    interval: 5000
    onTriggered: {
      titlePending = false;
      App.showToast("称号更新超时，请重试");
      if (titleServerSupported) requestTitleProfile();
    }
  }

  function resetTitleSession() {
    myTitle = ""; myTitleId = ""; myTitleStyle = "";
    ownedTitles = []; playerTitles = ({});
    titleServerSupported = false; titlePending = false;
    pendingTitleGrants = []; newTitleIds = []; consoleUnlockedTitles = [];
    titleRequestTimer.stop();
  }

  function titleAccountKey() {
    const id = (typeof Cpp !== "undefined" && Cpp.self) ? Math.floor(Cpp.self.id || 0) : 0;
    if (id <= 0) return "";
    return (consoleStartRequested ? "local" : (serverAddr || "server")) + "#" + id;
  }

  function storeNewTitleIds(ids) {
    const unique = [];
    for (const id of ids) {
      if (typeof id === "string" && id !== "" && !unique.includes(id)) unique.push(id);
    }
    newTitleIds = unique.slice(0, 64);
    const key = titleAccountKey();
    if (key === "") return;
    const next = Object.assign({}, newTitleMarks);
    if (newTitleIds.length > 0) next[key] = newTitleIds;
    else delete next[key];
    // 只保留最近 32 个账号的未读记录，避免配置文件无限增长。
    const keys = Object.keys(next);
    while (keys.length > 32) delete next[keys.shift()];
    newTitleMarks = next;
    saveConf();
  }

  function isNewTitle(id) {
    return typeof id === "string" && id !== "" && newTitleIds.includes(id);
  }

  function markTitlesSeen(ids) {
    if (newTitleIds.length === 0) return;
    if (ids === undefined) {
      storeNewTitleIds([]);
    } else {
      const drop = Array.isArray(ids) ? ids : [ids];
      storeNewTitleIds(newTitleIds.filter(id => !drop.includes(id)));
    }
  }

  function applyTitleGranted(data) {
    const d = JSON.parse(JSON.stringify(data || {}));
    if (typeof d.playerId === "number" && typeof Cpp !== "undefined" && Cpp.self
        && Cpp.self.id > 0 && d.playerId !== Cpp.self.id) return;
    const titles = (Array.isArray(d.titles) ? d.titles : []).filter(t =>
      t && typeof t.id === "string" && t.id !== "" && typeof t.title === "string")
      .map(t => ({ id: t.id, title: t.title, style: typeof t.style === "string" ? t.style : "" }));
    if (titles.length === 0) {
      if (typeof d.message === "string" && d.message !== "") App.showToast(d.message);
      return;
    }
    const queued = pendingTitleGrants.slice();
    for (const t of titles) {
      if (!queued.some(q => q.id === t.id)) queued.push(t);
    }
    pendingTitleGrants = queued;
    storeNewTitleIds(newTitleIds.concat(titles.map(t => t.id)));
  }

  function shiftTitleGrant() {
    if (pendingTitleGrants.length === 0) return;
    pendingTitleGrants = pendingTitleGrants.slice(1);
  }

  function clearTitleGrants() {
    pendingTitleGrants = [];
  }

  function titleForPlayer(id) {
    return playerTitles[String(id)] || { id: "", title: "", style: "", achievementPoints: -1 };
  }

  function applyPlayerTitle(data) {
    if (!data || typeof data.playerId !== "number") return;
    const key = String(data.playerId);
    const prev = playerTitles[key];
    const next = Object.assign({}, playerTitles);
    next[key] = {
      id: data.id || "", title: data.title || "", style: data.style || "",
      // 自己的 TitleProfile 不带战功点，沿用最近一次广播的数值。
      achievementPoints: typeof data.achievementPoints === "number"
        ? Math.max(0, Math.floor(data.achievementPoints))
        : (prev && typeof prev.achievementPoints === "number" ? prev.achievementPoints : -1)
    };
    playerTitles = next;
  }

  function applyPlayerAchievementPoints(playerId, points) {
    if (typeof playerId !== "number" || playerId <= 0 || typeof points !== "number") return;
    const key = String(playerId);
    const prev = playerTitles[key] || { id: "", title: "", style: "", achievementPoints: -1 };
    const next = Object.assign({}, playerTitles);
    next[key] = {
      id: prev.id || "",
      title: prev.title || "",
      style: prev.style || "",
      achievementPoints: points >= 0 ? Math.floor(points) : -1
    };
    playerTitles = next;
  }

  function applyTitleProfile(data) {
    // Qt QVariantList is array-like, but Array.isArray returns false for it.
    if (data && !Array.isArray(data.titles)) data = JSON.parse(JSON.stringify(data));
    if (!data || !Array.isArray(data.titles)) return;
    ownedTitles = data.titles;
    titleServerSupported = data.supported === true;
    const selected = data.equipped || {};
    myTitleId = selected.id || "";
    myTitle = selected.title || "";
    myTitleStyle = selected.style || "";
    applyPlayerTitle(Object.assign({ playerId: data.playerId }, selected));
    titlePending = false;
    titleRequestTimer.stop();
    if (data.ok !== false) {
      // 从本地记录恢复未读红点，并丢弃已不再拥有的称号。
      const key = titleAccountKey();
      const ownedIds = ownedTitles.map(t => t && t.id).filter(Boolean);
      const stored = key !== "" && Array.isArray(newTitleMarks[key]) ? newTitleMarks[key] : [];
      const merged = newTitleIds.concat(stored).filter(id => ownedIds.includes(id));
      if (JSON.stringify(merged) !== JSON.stringify(newTitleIds) || stored.length !== merged.length) {
        storeNewTitleIds(merged);
      }
    }
    if (data.ok === false) App.showToast(data.error || "称号更新失败");
  }

  function syncConsoleUnlockedTitles(list) {
    if (!Array.isArray(list) || list.length === 0) return;
    const merged = consoleUnlockedTitles.slice();
    let changed = false;
    for (const item of list) {
      if (!item || typeof item.id !== "string" || item.id === ""
          || typeof item.title !== "string" || !item.title.trim()) continue;
      const idx = merged.findIndex(x => x.id === item.id);
      const clean = {
        id: item.id,
        title: item.title,
        style: typeof item.style === "string" ? item.style : ""
      };
      if (idx < 0) {
        merged.push(clean);
        changed = true;
      } else if (merged[idx].title !== clean.title || merged[idx].style !== clean.style) {
        merged[idx] = clean;
        changed = true;
      }
    }
    if (!changed) return;
    consoleUnlockedTitles = merged;
    if (consoleStartRequested && !titleTestEdition && typeof Cpp !== "undefined" && Cpp.self) {
      TitleBank.refresh();
      applyTitleProfile(TitleBank.localProfile(Cpp.self.id, myTitleId, undefined, consoleUnlockedTitles));
    }
  }

  function requestTitleProfile() {
    if (consoleStartRequested && !titleTestEdition) {
      TitleBank.refresh();
      applyTitleProfile(TitleBank.localProfile(Cpp.self.id, myTitleId, undefined, consoleUnlockedTitles));
    } else if (consoleStartRequested && titleTestEdition) {
      ClientInstance.notifyServer("LobbyTask", ["player_titles.test_console", { action: "profile" }]);
    } else if (titleServerSupported) {
      ClientInstance.notifyServer("GetTitleProfile", "");
    }
  }

  function equipTitle(id) {
    if (!titleServerSupported || titlePending) return;
    if (typeof id === "string" && id !== "") markTitlesSeen(id);
    if (consoleStartRequested && !titleTestEdition) {
      applyTitleProfile(TitleBank.localProfile(Cpp.self.id, myTitleId, id, consoleUnlockedTitles));
      return;
    }
    titlePending = true;
    titleRequestTimer.restart();
    if (consoleStartRequested && titleTestEdition) {
      ClientInstance.notifyServer("LobbyTask", ["player_titles.test_console", { action: "equip", id: id }]);
    } else {
      ClientInstance.notifyServer("UpdateTitle", id);
    }
  }

  property bool firstRun: true

  // Player property of client
  property string serverAddr
  property int serverPort
  property string screenName: ""
  property string password: ""
  // string => { roomId => config }
  property var roomConfigCache: ({})

  // Client data
  property string serverMotd: ""
  property var generalUpdates: []
  property var unreadGenerals: ({})
  readonly property bool hasGeneralUpdates: Object.keys(unreadGenerals).length > 0
  property string generalUpdateAccount: ""

  function resetGeneralUpdates(accountId) {
    generalUpdateAccount = accountId > 0 ? JSON.stringify([serverAddr, serverPort, accountId]) : "";
    generalUpdates = [];
    unreadGenerals = {};
  }

  function applyGeneralUpdates(data) {
    const groups = [];
    const labels = { new: "上新", change: "调整", rework: "重做", maintenance: "维护" };
    const rows = JSON.parse(JSON.stringify(data || []));
    const seen = new Set(conf.generalUpdateReads?.[generalUpdateAccount] || []);
    const unread = {};
    for (const [date, kind, entries] of (Array.isArray(rows) ? rows : [])) {
      const names = [];
      const descriptions = {};
      for (const [id, pack, description] of entries) {
        if (serverHiddenPacks.includes(pack)) continue;
        names.push(id);
        if (description) descriptions[id] = description;
      }
      if (!names.length || !labels[kind]) continue;
      const prefix = date + "/" + kind + "/";
      groups.push({ date, label: labels[kind], prefix, names, descriptions });
      for (const id of names)
        if (!seen.has(prefix + id)) unread[prefix + id] = true;
    }
    unreadGenerals = unread;
    generalUpdates = groups;
  }

  function readGeneralUpdate(entry) {
    if (!hasGeneralUpdates || (entry && !unreadGenerals[entry])) return;
    const unread = entry ? Object.assign({}, unreadGenerals) : {};
    if (entry) delete unread[entry];
    unreadGenerals = unread;
    if (!generalUpdateAccount) return;
    const reads = [];
    for (const group of generalUpdates)
      for (const id of group.names)
        if (!unread[group.prefix + id]) reads.push(group.prefix + id);
    const accounts = conf.generalUpdateReads || {};
    accounts[generalUpdateAccount] = reads;
    conf.generalUpdateReads = accounts;
    saveConf();
  }

  property list<string> serverHiddenPacks: []
  property list<string> serverFeatures: []
  property string headerName: ""
  property int roomCapacity: 0
  property int roomTimeout: 0
  //property int roomChooseGeneralTimeout: 0
  property bool heg: false
  property bool observing: false
  property bool replaying: false
  property bool replayingShowCards: false
  property list<string> blockedUsers: []
  property int totalTime: 0 // FIXME: only for notifying

  onObservingChanged: Lua.setObserving(observing);
  onReplayingChanged: Lua.setReplaying(replaying);
  onReplayingShowCardsChanged: Lua.setReplayingShowCards(replayingShowCards);

  // onDisabledGeneralsChanged: {
  //   disableGeneralSchemes[disableSchemeIdx] = disabledGenerals;
  // }

  function findFavorite(addr, port) {
    for (const s of favoriteServers) {
      if (s.addr === addr && s.port === port) {
        return s;
      }
    }
    return undefined;
  }

  function removeFavorite(addr, port) {
    for (const i in favoriteServers) {
      const s = favoriteServers[i];
      if (s.addr === addr && s.port === port) {
        favoriteServers.splice(i, 1);
        saveConf();
        return;
      }
    }
  }

  function addFavorite(addr, port, name, username, password) {
    for (const i in favoriteServers) {
      const s = favoriteServers[i];
      if (s.addr === addr && s.port === port) {
        s.name = name;
        s.username = username;
        s.password = password;
        saveConf();
        return false;
      }
    }
    favoriteServers.unshift({ addr, port, name, username, password });
    saveConf();
    return true;
  }

  function loadConf() {
    conf = JSON.parse(Cpp.loadConf());
    winX = conf.winX ?? 100;
    winY = conf.winY ?? 100;
    winWidth = conf.winWidth || 960;
    winHeight = conf.winHeight || 540;
    lastLoginServer = conf.lastLoginServer ?? "127.0.0.1";
    preferredButtons = conf.preferredButtons ?? ["Generals Overview", "Cards Overview", "Modes Overview", "Replay"];
    //savedPassword = conf.savedPassword ?? {};
    favoriteServers = conf.favoriteServers ?? [];
    themeIndex = Number.isInteger(conf.themeIndex) && conf.themeIndex >= 0 &&
        conf.themeIndex < themeColors.length ? conf.themeIndex : defaultThemeIndex;
    delete conf.fontSizeIndex;
    darkMode = conf.darkMode === true;
    lobbyBg = conf.lobbyBg ?? Cpp.path + "/image/background";
    roomBg = conf.roomBg ?? Cpp.path + "/image/gamebg";
    bgmFile = conf.bgmFile ?? Cpp.path + "/audio/system/bgm.mp3";
    language = conf.language ?? (() => {
      let ret = Cpp.locale;
      if (ret.startsWith('zh_')) {
        return 'zh_CN';
      } else if (ret.startsWith('vi_')) {
        return 'vi_VN';
      } else {
        return 'en_US';
      }
    })();
    // disabledPack = conf.disabledPack ?? [ "test_p_0" ];
    preferedMode = conf.preferedMode ?? "aaa_role_mode";
    preferedPlayerNum = conf.preferedPlayerNum ?? 2;
    preferredFilter = conf.preferredFilter ?? {
      name: "", // 房间名
      id: "", // 房间ID
      modes : [], // 游戏模式
      full : 2, // 满员，0满，1未满，2不限
      hasPassword : 2, // 密码，0有，1无，2不限
    };
    ladyImg = conf.ladyImg ?? Cpp.path + "/image/lady";
    Cpp.setVolume(conf.effectVolume ?? 50.);
    bgmVolume = conf.bgmVolume ?? 50.;
    disableMsgAudio = conf.disableMsgAudio ?? false;
    disableGameOverAudio = conf.disableGameOverAudio ?? false;
    hideUseless = conf.hideUseless ?? false;
    hideObserverChatter = conf.hideObserverChatter ?? false;
    rotateTableCard = conf.rotateTableCard ?? false;
    hidePresents = conf.hidePresents ?? false;
    autoTarget = conf.autoTarget ?? false;
    doubleClickUse = conf.doubleClickUse ?? false;
    noSelfNullification = conf.noSelfNullification ?? false;
    banChangeSkin = conf.banChangeSkin ?? false;
    reduceMjsEffects = conf.reduceMjsEffects ?? false;
    hideAllTitles = conf.hideAllTitles ?? false;
    preferredTimeout = conf.preferredTimeout ?? 15;
    enableSuperDrag = conf.enableSuperDrag ?? false;
    hideScreenName = conf.hideScreenName ?? false;
    firstRun = conf.firstRun ?? true;
    // disabledGenerals = conf.disabledGenerals ?? [];
    // disableGeneralSchemes = conf.disableGeneralSchemes ?? [ disabledGenerals ];
    // disableSchemeIdx = conf.disableSchemeIdx ?? 0;
    loadCardBanSchemes();
    disableSchemes = Array.isArray(conf.disableSchemes) && conf.disableSchemes.length
      ? conf.disableSchemes : [emptyBanScheme("")];
    currentDisableIdx = Math.max(0, Math.min(conf.currentDisableIdx ?? 0, disableSchemes.length - 1));
    shownPkg = conf.shownPkg ?? [];
    favoriteGenerals = conf.favoriteGenerals ?? [];
    blockedUsers = conf.blockedUsers ?? [];
    enabledResourcePacks = conf.enabledResourcePacks ?? [];
    enabledUIPackages = conf.enabledUIPackages ?? {};
    enabledSkins = conf.enabledSkins ?? {};
    newTitleMarks = (conf.newTitleMarks && typeof conf.newTitleMarks === "object"
      && !Array.isArray(conf.newTitleMarks)) ? conf.newTitleMarks : {};
  }

  function saveConf() {
    conf.winX = winX;
    conf.winY = winY;
    conf.winWidth = winWidth;
    conf.winHeight = winHeight;
    conf.lastLoginServer = lastLoginServer;
    conf.preferredButtons = preferredButtons;
    //conf.savedPassword = savedPassword;
    conf.favoriteServers = favoriteServers;
    conf.themeIndex = themeIndex;
    conf.darkMode = darkMode;
    conf.lobbyBg = lobbyBg;
    conf.roomBg = roomBg;
    conf.bgmFile = bgmFile;
    conf.language = language;
    // conf.disabledPack = disabledPack;
    conf.preferedMode = preferedMode;
    conf.preferedPlayerNum = preferedPlayerNum;
    conf.preferredFilter = preferredFilter;
    conf.ladyImg = ladyImg;
    conf.effectVolume = Cpp.volume();
    conf.bgmVolume = bgmVolume;
    conf.disableMsgAudio = disableMsgAudio;
    conf.disableGameOverAudio = disableGameOverAudio;
    conf.hideUseless = hideUseless;
    conf.hideObserverChatter = hideObserverChatter;
    conf.rotateTableCard = rotateTableCard;
    conf.hidePresents = hidePresents;
    conf.autoTarget = autoTarget;
    conf.doubleClickUse = doubleClickUse;
    conf.noSelfNullification = noSelfNullification;
    conf.banChangeSkin = banChangeSkin;
    conf.reduceMjsEffects = reduceMjsEffects;
    conf.hideAllTitles = hideAllTitles;
    conf.preferredTimeout = preferredTimeout;
    conf.enableSuperDrag = enableSuperDrag;
    conf.hideScreenName = hideScreenName;
    delete conf.myTitle;
    delete conf.ownedTitles;
    delete conf.cloudBanSlots;
    delete conf.usingCloudScheme;
    conf.firstRun = firstRun;
    // conf.disabledGenerals = disabledGenerals;
    // conf.disableGeneralSchemes = disableGeneralSchemes;
    // conf.disableSchemeIdx = disableSchemeIdx;
    conf.disableSchemes = disableSchemes;
    conf.disabledCards = disabledCards;
    conf.cardBanSchemes = cardBanSchemes;
    conf.cardBanIndex = cardBanIndex;
    conf.shownPkg = shownPkg;
    conf.currentDisableIdx = currentDisableIdx;
    conf.favoriteGenerals = favoriteGenerals;
    conf.blockedUsers = blockedUsers;
    conf.enabledResourcePacks = enabledResourcePacks;
    conf.enabledUIPackages = enabledUIPackages;
    conf.enabledSkins = enabledSkins;
    conf.newTitleMarks = newTitleMarks;

    Cpp.saveConf(JSON.stringify(conf, undefined, 2));
  }
}
