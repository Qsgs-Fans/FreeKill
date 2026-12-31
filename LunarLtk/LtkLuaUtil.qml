// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Fk
import LunarLtk

QtObject {

  // 遵循Lua里面那样，把相关枚举全堆到这里
  enum General {
    Male = 1,
    Female = 2,
    Bigender = 3,
    Agender = 4
  }

  enum Player {
    RoundStart = 1,
    Start = 2,
    Judge = 3,
    Draw = 4,
    Play = 5,
    Discard = 6,
    Finish = 7,
    NotActive = 8,
    PhaseNone = 9
  }

  enum Card {
    Spade = 1,
    Club = 2,
    Heart = 3,
    Diamond = 4,
    NoSuit = 5,

    Black = 1,
    Red = 2,
    NoColor = 3,

    Unknown = 0,
    PlayerHand = 1,
    PlayerEquip = 2,
    PlayerJudge = 3,
    PlayerSpecial = 4,
    Processing = 5,
    DrawPile = 6,
    DiscardPile = 7,
    Void = 8
  }

  readonly property var _L: Lua.createProxy(`require "packages.freekill-core.ltk.client.util"`)
  property var roomScene
  property var roomModel

  function getPlayer(id) {
    return Lua.evaluate(`ClientInstance:getPlayerById(${id})`);
  }

  function getCard(id) {
    return Lua.evaluate(`Fk:getCardById(${id})`);
  }

  function getGeneral(name) {
    return Lua.evaluate(`Fk.generals['${name}']`);
  }

  function getSkill(name) {
    return Lua.evaluate(`Fk.skills['${name}']`);
  }

  function getGeneralData(name) {
    return _L.getGeneralData(name);
  }

  function getGeneralDetail(name) {
    return _L.getGeneralDetail(name);
  }

  function getSameGenerals(name) {
    return _L.getSameGenerals(name);
  }

  function canMatchInHegemony(general, deputy, enabled_kingdoms) {
    return _L.canMatchInHegemony(general, deputy, enabled_kingdoms)
  }

  function isCompanionWith(general, general2) {
    return _L.isCompanionWith(general, general2);
  }

  function getCardData(id, filterCard) {
    return _L.getCardData(id, filterCard);
  }

  function getCardExtensionByName(cardName) {
    return _L.getCardExtensionByName(cardName);
  }

  function getAllGeneralPack() {
    return _L.getAllGeneralPack();
  }

  function getAllProperties() {
    return _L.getAllProperties();
  }

  function getRoomGeneralPool() {
    return _L.getRoomGeneralPool();
  }

  function getGenerals(pack_name) {
    return _L.getGenerals(pack_name);
  }

  function searchAllGenerals(word) {
    return _L.searchAllGenerals(word);
  }

  function searchGenerals(pack_name, word) {
    return _L.searchGenerals(pack_name, word);
  }

  function filterAllGenerals(filter) {
    const enabledStates = filter.enabledStates
    let generals
    if (enabledStates.length === 1) {
      const generalPacks = Lua.evaluate(`table.filter(Fk.package_names, function(name) return Fk.packages[name].type == Package.GeneralPack end)`);

      const findEnable = enabledStates[0] === Lua.tr("Enable");
      const banPkg = Config.curScheme.banPkg;
      const normalPkg = Config.curScheme.normalPkg;
      const isEnabled = (pack, g) => {
        const hidden = Lua.ev(`Fk.generals['${g}'] and Fk.generals['${g}'].hidden`);
        if (hidden) return false;
        if (Object.prototype.hasOwnProperty.call(banPkg, pack)) {
          const arr = banPkg[pack] || [];
          if (arr.length === 0) return false;
          return arr.includes(g);
        }
        if (Object.prototype.hasOwnProperty.call(normalPkg, pack)) {
          const arr = normalPkg[pack] || [];
          return !arr.includes(g);
        }
        return true;
      };
      const result = [];
      for (const pack of generalPacks) {
        const generals = Ltk.getGenerals(pack);
        for (const g of generals) {
          if (isEnabled(pack, g) === findEnable) {
            result.push(g);
          }
        }
      }
      generals = result;
    }
    return _L.filterAllGenerals(filter, generals);
  }

  function updatePackageEnable(pkg, enabled) {
    return _L.updatePackageEnable(pkg, enabled);
  }

  function getAvailableGeneralsNum() {
    return _L.getAvailableGeneralsNum();
  }

  function getRoomCardBans() {
    return _L.getRoomCardBans();
  }

  function getAllCardPack(onlyBannable = false) {
    return _L.getAllCardPack(onlyBannable);
  }

  function getCards(pack_name) {
    return _L.getCards(pack_name);
  }

  function getPlayerSkills(id) {
    return _L.getPlayerSkills(id);
  }

  function getCardDescription(id) {
    return _L.getCardDescription(id);
  }

  function getCardName(id, filterCard) {
    return _L.getCardName(id, filterCard);
  }

  function getCardUIName(id, filterCard) {
    return _L.getCardUIName(id, filterCard);
  }

  function getEnableKingdoms(general) {
    return _L.getEnableKingdoms(general)
  }

  function getKingdomInHegemony(general, deputy, enabled_kingdoms) {
    return _L.getKingdomInHegemony(general, deputy, enabled_kingdoms)
  }

  function getSkillData(skill_name) {
    return _L.getSkillData(skill_name);
  }

  function cardFitPattern(card_name, pattern) {
    return _L.cardFitPattern(card_name, pattern);
  }

  function getVirtualEquipData(playerid, cid) {
    return _L.getVirtualEquipData(playerid, cid);
  }

  readonly property var _skinCache: ({
    names: {},
    byName: {},
    resolved: {}
  })

  function clearSkeletonCache() {
    _skinCache.resolved = {};
  }

  function getSkinNamesByGeneral(general) {
    if (!general) return [];
    if (general in _skinCache.names) return _skinCache.names[general];
    const res = _L.getSkinNamesByGeneral(general) || [];
    if (res.length > 0) _skinCache.names[general] = res;
    return res;
  }

  function getSkinByName(general, name) {
    if (!general || !name) return null;
    const key = general + "\n" + name;
    if (key in _skinCache.byName) return _skinCache.byName[key];
    const res = _L.getSkinByName(general, name);
    if (res) _skinCache.byName[key] = res;
    return res;
  }

  function findMosts() {
    return _L.findMosts();
  }

  function entitle(data, seat, winner) {
    return _L.entitle(data, seat, winner);
  }

  function getCardProhibitReason(cid) {
    return _L.getCardProhibitReason(cid);
  }

  function getCardTip(cid) {
    return _L.getCardTip(cid);
  }

  function getTargetTip(pid) {
    return _L.getTargetTip(pid);
  }

  function canSortHandcards(pid) {
    return _L.canSortHandcards(pid);
  }

  function chooseGeneralPrompt(rule_name, data, extra_data) {
    return _L.chooseGeneralPrompt(rule_name, data, extra_data);
  }

  function chooseGeneralFilter(rule_name, to_select, selected, data, extra_data) {
    return _L.chooseGeneralFilter(rule_name, to_select, selected, data, extra_data);
  }

  function chooseGeneralFeasible(rule_name, selected, data, extra_data) {
    return _L.chooseGeneralFeasible(rule_name, selected, data, extra_data);
  }

  function poxiPrompt(poxi_type, data, extra_data, selected) {
    return _L.poxiPrompt(poxi_type, data, extra_data, selected);
  }

  function poxiFilter(poxi_type, to_select, selected, data, extra_data) {
    return _L.poxiFilter(poxi_type, to_select, selected, data, extra_data);
  }

  function poxiFeasible(poxi_type, selected, data, extra_data) {
    return _L.poxiFeasible(poxi_type, selected, data, extra_data);
  }

  function getMiniGame(gtype, p, data) {
    return _L.getMiniGame(gtype, p, data);
  }

  function revertSelection() {
    return _L.revertSelection();
  }

  function hasVisibleCard(me, other, special_name) {
    return _L.hasVisibleCard(me, other, special_name);
  }

  function refreshStatusSkills() {
    return _L.refreshStatusSkills();
  }

  // 以下为QML常用函数
  function convertNumber(number) {
    if (number === 1)
    return "A";
    if (number >= 2 && number <= 10)
    return number.toString();
    if (number >= 11 && number <= 13) {
      const strs = ["J", "Q", "K"];
      return strs[number - 11];
    }
    return "";
  }

  function getPlayerStr(playerid) {
    const player = getPlayer(playerid);
    const general = player.general;
    const deputy = player.deputyGeneral;
    const seatNumber = player.seat;

    let ret;
    if (general === "anjiang" && (deputy === "anjiang" || !deputy)) {
      ret = Lua.tr("seat#" + player.seat);
    } else {
      ret = Lua.tr(general);
      if (deputy && deputy !== "") {
        ret = ret + "/" + Lua.tr(deputy);
      }
    }
    const hasSameName = Lua.fn(`function(player)
    local ret = false
    for _, p2 in ipairs(Fk:currentRoom().players) do
    if p2 ~= player and p2.general == player.general and p2.deputyGeneral == player.deputyGeneral then
    ret = true
    break
    end
    end
    return ret
    end`)(player);
    if (hasSameName) {
      ret = ret + ("[") + player.seat + ("]");
    }
    if (playerid == Cpp.self.id) {
      ret = ret + Lua.tr("playerstr_self");
    }
    return ret;
  }

  function processPrompt(prompt) {
    const data = prompt.split(":");
    let raw = Lua.tr(data[0]);
    const src = parseInt(data[1]);
    const dest = parseInt(data[2]);
    if (raw.match("%src"))
    raw = raw.replace(/%src/g, getPlayerStr(src));
    if (raw.match("%dest"))
    raw = raw.replace(/%dest/g, getPlayerStr(dest));

    if (data.length > 3) {
      for (let i = 4; i < data.length; i++) {
        raw = raw.replace(new RegExp("%arg" + (i - 2), "g"), Lua.tr(data[i]));
      }

      raw = raw.replace(new RegExp("%arg", "g"), Lua.tr(data[3]));
    }
    return raw;
  }

  function setMark(marks, mark, rawValue, playerid) {
    const elemIdx = marks.findIndex(e => e.origName === mark);
    const elem = marks[elemIdx];
    if (rawValue === 0) {
      if (elemIdx !== -1) marks.splice(elemIdx, 1);
      return;
    }

    let value = rawValue;
    if (mark.startsWith("@@")) {
      value = "";
    } else if (rawValue instanceof ArrayBuffer) {
      // cbor的情况
      value = Lua.toUIString(rawValue);
    } else if (!(rawValue instanceof Object)) {
      value = rawValue.toString();
    }

    let textValue = "";
    let qmlComponentSpec = {
      uri: "LunarLtk.Pages.InfoPopups",
    };
    let qmlData = { name: mark };

    if (!mark.startsWith("@")) {
      // Lua不会把不可见mark传来的，所以这部分肯定是玩家pile
      const pile = Ltk.getPlayer(playerid).getPile(mark);
      if (pile.length === 0) return;
      const visibleIds = pile.filter(e => Lua.selfPlayer.cardVisible(e));

      textValue = pile.length.toString();
      if (visibleIds.length > 0) {
        qmlComponentSpec.name = "ViewPile";
        qmlData.ids = visibleIds;
        qmlComponentSpec.prop = qmlData;
      }
    } else if (mark.startsWith("@$")) {
      // 游戏牌名列表 但也可能是游戏牌id列表呢
      textValue = value.length.toString();
      qmlComponentSpec.name = "ViewPile";
      if (typeof value[0] === "number") {
        qmlData.ids = value;
      } else {
        qmlData.cardNames = value;
      }
      qmlComponentSpec.prop = qmlData;
    } else if (mark.startsWith("@&")) {
      // 武将牌名列表
      textValue = value.length.toString();
      qmlComponentSpec.name = "ViewGeneralPile";
      qmlData.cardNames = value;
      qmlComponentSpec.prop = qmlData;
    } else if (mark.startsWith("@[")) {
      const close_br = mark.indexOf(']');
      if (close_br !== -1) {
        const mark_type = mark.slice(2, close_br);
        const data = Lua.getQmlMark(mark_type, mark, playerid);
        if (data) {
          qmlComponentSpec = typeof data.qml == "object" ? data.qml : {};
          let propObj;
          if (qmlComponentSpec.prop) {
            propObj = qmlComponentSpec.prop;
          } else if (qmlComponentSpec.model?.prop) {
            propObj = qmlComponentSpec.model.prop;
          }
          if (propObj) {
            propObj.name = mark;
            // 由于对应组件必须提供prop包含的属性，所以先不写owner了
          }
          textValue = data.text;
        }
      }
    } else {
      textValue = value instanceof Array
      ? value.map((markText) => Lua.tr(markText)).join(' ')
      : Lua.tr(value);
    }

    // @!! 追加翻译标记名和描述
    let desc;
    if (mark.startsWith('@!!')) {
      desc = `<b>${Lua.tr(mark)}</b><br>` +
      `${Lua.tr(":" + mark)}${textValue && "<br>" + textValue}`;
    }

    if (!("name" in qmlComponentSpec || "url" in qmlComponentSpec)) {
      qmlComponentSpec = null;
    }

    if (elem) {
      elem.value = textValue;
      elem.origValue = value;
      elem.qml = qmlComponentSpec;
      elem.desc = desc;
    } else {
      marks.push({
        name: Lua.tr(mark),
        value: textValue,
        origName: mark,
        origValue: value,
        qml: qmlComponentSpec,
        desc,
      });
    }
  }

  function createCardModel(cardId, additionalProp) {
    const component = Qt.createComponent("LunarLtk.Models", "CardModel");
    const data = Ltk.getCardData(cardId);
    const { name, extension, number, suit, color, type, subtype } = data;
    const prop = {
      cardId: data.cid,
      marks: [],
      name, extension, number, suit, color, type, subtype,
      picName: data.pic_name,
    };

    for (const {k, v} of data.mark) {
      Ltk.setMark(prop.marks, k, v);
    }

    if (additionalProp instanceof Object) Object.assign(prop, additionalProp);
    return component.createObject(null, prop);
  }

  function createCardModelFromName(cardName, additionalProp) {
    const component = Qt.createComponent("LunarLtk.Models", "CardModel");
    const dataGetter = Lua.fn(`function(name)
    local cd = Fk.all_card_types[name]
    return {
      name = cd.name,
      extension = cd.package.extensionName,
    }
    end`)

    const data = dataGetter(cardName);
    const prop = {
      name: data.name, extension: data.extension,
      number: 0, suit: "",
    }

    if (additionalProp instanceof Object) Object.assign(prop, additionalProp);
    return component.createObject(null, prop);
  }

  function createCardModelFromLuaValue(cardVal, additionalProp) {
    const data = Lua.toQml(cardVal);
    if (additionalProp instanceof Object) Object.assign(data.model.prop, additionalProp);
    return Lua.createQmlObject(data.model);
  }

  function createGeneralCardModel(name, additionalProp) {
    const component = Qt.createComponent("LunarLtk.Models", "GeneralCardModel");
    const data = Ltk.getGeneralData(name);
    const { kingdom, subkingdom, hp, maxHp } = data;
    const prop = {
      name,
      prefix: Lua.tr(data.prefix),
      kingdom,
      subkingdom: subkingdom || "",
      hp, maxHp,
      shieldNum: data.shield,
      mainMaxHp: data.mainMaxHpAdjustedValue,
      deputyMaxHp: data.deputyMaxHpAdjustedValue,
    };
    if (additionalProp instanceof Object) Object.assign(prop, additionalProp);
    return component.createObject(null, prop);
  }

  function createSkillModel(skillName, additionalProp) {
    const component = Qt.createComponent("LunarLtk.Models", "SkillModel");
    const data = Ltk.getSkillData(skillName);
    // 有品 赶紧杀了getSkillData罢
    const prop = {
      name: data.skill,
      origName: data.orig_skill,
      isActive: data.freq === "active"||additionalProp?.isActive == true,
      frequency: data.frequency ?? "",
      extension: data.extension,
      enabled: additionalProp?.enabled === true,
    };
    return component.createObject(null, prop);
  }

  function isSkeletonSkin(general, name) {
    if (!general || !name) return false;
    return canPlaySkeleton(getSkinByName(general, name))
  }

  function canPlaySkeleton(skin) {
    if (!skin?.is_skel || !skin.body) return false;
    // 旧版 4.2 运行库不能安全加载名将杀序列帧。
    return !/^hero_/i.test(skin.body) ||
      (typeof Backend !== "undefined" && typeof Backend.supportsSpine42Sequences === "function"
        && Backend.supportsSpine42Sequences());
  }

  // 获得完整的皮肤地址，如果为远程链接则下载到assets文件夹
  function getFullSkinPath(general, name) {
    if (!general || !name) return "";
    const skin = getSkinByName(general, name)
    if (!skin) return SkinBank.getGeneralPicture(general);
    if (skin.is_skel) return canPlaySkeleton(skin) ? "" : SkinBank.getGeneralPicture(general);

    // 编码文件名中的 URL 保留字符（如 '#'、'?'），避免 Image/Video 解析为 QUrl 时被截断
    const encodedName = SkinCache.encodePath(skin.name);
    if (skin.path.startsWith("http")) {
      const dir = SkinCache.directory(skin);
      const local = `${Cpp.path}/assets/${dir}${encodedName}`;
      if (Fs.resolveFile(local)) {
        return local;
      }
      SkinCache.request(skin, skin.name);
      const rev = SkinCache.version(skin);
      const remote = skin.path + encodedName;
      return rev !== 1 ? `${remote}${remote.includes("?") ? "&" : "?"}revision=${encodeURIComponent(String(rev))}` : remote;
    }

    return Cpp.path + "/" + SkinCache.encodePath(skin.path) + encodedName
  }

  function getSkeletonSkinData(general, name) {
    return resolveSkeletonSkin(getSkinByName(general, name));
  }

  function resolveSkeletonSkin(skin) {
    if (!canPlaySkeleton(skin)) return;
    const isRemoteFile = skin.path.startsWith("http://") || skin.path.startsWith("https://");
    const rev = SkinCache.version(skin);
    const cacheKey = (typeof SkinCache.usePersistentCache === "function" && SkinCache.usePersistentCache())
      ? `${skin.path}\n${skin.name || ""}\n${rev}\n${Config.reduceMjsEffects ? 1 : 0}`
      : "";
    if (cacheKey && (cacheKey in _skinCache.resolved)) {
      return _skinCache.resolved[cacheKey];
    }

    let path = Cpp.path + "/" + SkinCache.encodePath(skin.path) + (skin.path.endsWith("/") ? "" : "/");
    const extraData = skin.extra_data ?? {};
    const enabled = name => !(Config.reduceMjsEffects && /^hero_.+_Vx(Back|Front)\d*$/i.test(name));
    const bg = enabled(skin.bg) ? skin.bg : "";
    const front = enabled(skin.front) ? skin.front : "";
    const extraBg = Array.from(extraData.extra_bg ?? []).filter(enabled);
    const extraFront = Array.from(extraData.extra_front ?? []).filter(enabled);
    const files = new Set(Array.from(skin.files));
    const skeleton = name => name ? name + (files.has(name + ".skel") ? ".skel"
      : files.has(name + ".skel.json") && !files.has(name + ".json") ? ".skel.json" : ".json") : "";
    const bodySources = {};
    const extraBody = [];
    for (const action of ["shown", "attack", "skill", "hurt", "kill"]) {
      const name = extraData.body_sources?.[action];
      if (typeof name !== "string" || !name || name === skin.body) continue;
      bodySources[action] = name;
      if (extraBody.includes(name)) continue;
      if (files.has(name + ".atlas") && files.has(skeleton(name))) extraBody.push(name);
    }
    const extraFiles = {};
    for (const name of extraBg.concat(extraFront, extraBody)) extraFiles[name] = skeleton(name);

    let pendingDirectory = "";
    if (isRemoteFile) {
      const dir = SkinCache.directory(skin);
      const missing = SkinCache.missing(skin, true);
      for (const file of missing) {
        const dest = dir + file;
        // 已最终失败（如 404 或耗尽重试）的文件不再由预览层自动死循环重发
        if (!SkinCache.lastFailures[dest]) {
          SkinCache.request(skin, file);
        }
      }
      const ready = missing.length ? SkinCache.previousDirectory(skin) : dir;
      if (!ready) return;
      if (ready !== dir) pendingDirectory = dir;
      path = `${Cpp.path}/assets/${ready}`;
    }

    const resolved = {
      path: path,
      pendingDirectory: pendingDirectory,
      atlasBgFile: bg ? bg + ".atlas" : "",
      skelBgFile: skeleton(bg),
      atlasBodyFile: skin.body + ".atlas",
      skelBodyFile: skeleton(skin.body),
      atlasFrontFile: front ? front + ".atlas" : "",
      skelFrontFile: skeleton(front),
      skelType: files.has(skin.body + ".skel") ? ".skel" : ".json",
      extraFiles: extraFiles,
      bgScale: extraData.bg_scale ?? (extraData.scale ?? 1),
      bodyScale: extraData.body_scale ?? (extraData.scale ?? 1),
      frontScale: extraData.front_scale ?? (extraData.scale ?? 1),
      bgRotation: extraData.bg_rotation ?? extraData.rotation ?? 0,
      bodyRotation: extraData.body_rotation ?? extraData.rotation ?? 0,
      frontRotation: extraData.front_rotation ?? extraData.rotation ?? 0,
      bgXOffset: extraData.bg_x_offset ?? (extraData.x_offset ?? 0.5),
      bgYOffset: extraData.bg_y_offset ?? (extraData.y_offset ?? 0.5),
      bodyXOffset: extraData.body_x_offset ?? (extraData.x_offset ?? 0.5),
      bodyYOffset: extraData.body_y_offset ?? (extraData.y_offset ?? 0.5),
      frontXOffset: extraData.front_x_offset ?? (extraData.x_offset ?? 0.5),
      frontYOffset: extraData.front_y_offset ?? (extraData.y_offset ?? 0.5),
      bgShownAnim: extraData.bg_shown_anim ?? (extraData.shown_anim ?? ""),
      bgNormalAnim: extraData.bg_normal_anim ?? (extraData.normal_anim ?? "DaiJi"),
      bgAttackAnim: extraData.bg_attack_anim ?? (extraData.attack_anim ?? ""),
      bgSpecialAnim: extraData.bg_special_anim ?? (extraData.special_anim ?? ""),
      bgSkillAnim: extraData.bg_skill_anim ?? extraData.bg_special_anim ?? extraData.skill_anim ?? extraData.special_anim ?? "",
      bgKillAnim: extraData.bg_kill_anim ?? extraData.kill_anim ?? "",
      bgHurtAnim: extraData.bg_hurt_anim ?? extraData.hurt_anim ?? "",
      bodyShownAnim: extraData.body_shown_anim ?? (extraData.shown_anim ?? ""),
      bodyNormalAnim: extraData.body_normal_anim ?? (extraData.normal_anim ?? "DaiJi"),
      bodyAttackAnim: extraData.body_attack_anim ?? (extraData.attack_anim ?? ""),
      bodySpecialAnim: extraData.body_special_anim ?? (extraData.special_anim ?? ""),
      bodySkillAnim: extraData.body_skill_anim ?? extraData.body_special_anim ?? extraData.skill_anim ?? extraData.special_anim ?? "",
      bodyKillAnim: extraData.body_kill_anim ?? extraData.kill_anim ?? "",
      bodyHurtAnim: extraData.body_hurt_anim ?? extraData.hurt_anim ?? "",
      frontNormalAnim: extraData.front_normal_anim ?? (extraData.normal_anim ?? "DaiJi"),
      frontAttackAnim: extraData.front_attack_anim ?? (extraData.attack_anim ?? ""),
      frontSpecialAnim: extraData.front_special_anim ?? (extraData.special_anim ?? ""),
      frontSkillAnim: extraData.front_skill_anim ?? extraData.front_special_anim ?? extraData.skill_anim ?? extraData.special_anim ?? "",
      frontKillAnim: extraData.front_kill_anim ?? extraData.kill_anim ?? "",
      frontHurtAnim: extraData.front_hurt_anim ?? extraData.hurt_anim ?? "",
      frontShownAnim: extraData.front_shown_anim ?? (extraData.shown_anim ?? ""),
      renderScale: extraData.render_scale ?? 1,
      staticBg: extraData.static_bg ?? "",
      layerOrder: extraData.layer_order ?? [],
      layerSettings: extraData.layer_settings ?? {},
      bodySources: bodySources,
      bodyOverlays: extraData.body_overlays ?? {},
      extraBody: extraBody,
      extraBg: extraBg,
      extraFront: extraFront,
    };
    if (cacheKey && !pendingDirectory) {
      _skinCache.resolved[cacheKey] = resolved;
    }
    return resolved;
  }

  // 将某一地址的资源根据地址hash值统一存放
  function urlToBase62(url) {
    // 先生成 32 位十六进制哈希（FNV-1a）
    let h = 0x811c9dc5;
    for (let i = 0; i < url.length; i++) {
      h ^= url.charCodeAt(i);
      h = (h * 0x01000193) >>> 0;  // 32 位溢出
    }

    // 再转 base62
    const chars = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ";
    let result = "";
    let n = h;
    do {
      result = chars[n % 62] + result;
      n = Math.floor(n / 62);
    } while (n > 0);
    return result;
  }
}
