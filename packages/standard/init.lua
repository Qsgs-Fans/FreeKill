-- SPDX-License-Identifier: GPL-3.0-or-later

local prefix = "packages."
if UsingNewCore then prefix = "packages.freekill-core." end

require(prefix .. "standard.aux_poxi")
require(prefix .. "standard.aux_choose_general")

Fk:appendKingdomMap("god", {"wei", "shu", "wu", "qun"})

require(prefix .. "standard.i18n")

local extension = require(prefix .. "standard.pkg") ---@type Package
-- 覆盖安装的话会有个aux_skills.lua被优先加载，修复这个sb bug
extension:loadSkillSkels(require(prefix .. "standard.aux_skills_dir"))

-- 武将一览和卡牌一览解耦？
-- 注：这里name是因为已经有对应翻译了。实际并不建议把页面name写成这样
-- 注：注册新页面的写法有待商讨。
-- 卡牌相关入口使用随客户端分发的图标，离线也可正常显示。
local iconRoot = FileIO.pwd():gsub("\\", "/")
iconRoot = iconRoot:gsub("/packages/freekill%-core$", "")
if iconRoot:sub(1, 1) ~= "/" then iconRoot = "/" .. iconRoot end
iconRoot = "file://" .. iconRoot .. "/image/symbolic/"
extension.customPages = {
  {
    name = "Generals Overview",
    iconUrl = iconRoot .. "status/avatar-default-symbolic.svg",
    qml = {
      uri = "LunarLtk.Pages",
      name = "GeneralsOverview",
    }
  },
  {
    name = "Cards Overview",
    iconUrl = iconRoot .. "actions/edit-copy-symbolic.svg",
    qml = {
      uri = "LunarLtk.Pages",
      name = "CardsOverview",
    }
  },
  {
    name = "Ban List",
    iconUrl = iconRoot .. "mimetypes/x-office-document-symbolic.svg",
    popup = true,
    qml = {
      uri = "Fk.Pages.Lobby",
      name = "BanGeneralSetting",
    }
  },
  {
    name = "Card Ban List",
    iconUrl = iconRoot .. "status/changes-prevent-symbolic.svg",
    popup = true,
    qml = {
      uri = "LunarLtk.Pages",
      name = "CardBanOverview",
    }
  },
  {
    name = "Skin Settings",
    iconUrl = iconRoot .. "places/folder-download-symbolic.svg",
    popup = true,
    qml = {
      uri = "LunarLtk.Pages",
      name = "SkinSetting",
    }
  },
  {
    name = "Skin Gallery",
    iconUrl = iconRoot .. "categories/applications-graphics-symbolic.svg",
    popup = true,
    qml = {
      uri = "LunarLtk.Pages",
      name = "SkinGallery",
    }
  }
}

-- 单机嵌入服云端禁将方案调试/预览支持（正式联机走 freekill-asio 原生 C++ BanSchemeStore）
if type(Fk.addTaskDef) == "function" then
  local function cleanStringList(raw, maxLen)
    if type(raw) ~= "table" then return {} end
    local out, seen = {}, {}
    for _, v in ipairs(raw) do
      if type(v) == "string" and #v > 0 and #v <= 64 and not seen[v] then
        seen[v] = true
        out[#out + 1] = v
        if #out >= maxLen then break end
      end
    end
    return out
  end

  local function cleanPkgMap(raw, maxPkgs, maxPerPkg)
    if type(raw) ~= "table" then return {} end
    local out, count = {}, 0
    for k, v in pairs(raw) do
      if type(k) == "string" and #k > 0 and #k <= 64 and type(v) == "table" then
        out[k] = cleanStringList(v, maxPerPkg)
        count = count + 1
        if count >= maxPkgs then break end
      end
    end
    return out
  end

  local function cleanScheme(raw)
    if type(raw) ~= "table" then return nil end
    local name = type(raw.name) == "string" and raw.name:sub(1, 64) or ""
    return {
      name = name,
      banPkg = cleanPkgMap(raw.banPkg, 256, 1024),
      normalPkg = cleanPkgMap(raw.normalPkg, 256, 2048),
      banCardPkg = cleanStringList(raw.banCardPkg, 256),
    }
  end

  Fk:addTaskDef {
    type = "cloud_ban_schemes.console",
    allow_client = true,
    handler = function(task)
      if not task or not task.player then return end
      local isConsoleFn = rawget(_G, "IsConsoleStart")
      local okConsole, isConsole = false, false
      if type(isConsoleFn) == "function" then
        okConsole, isConsole = pcall(isConsoleFn)
      end
      if not okConsole or isConsole ~= true then return end

      local req = type(task.data) == "table" and task.data or {}
      local action = req.action or "list"
      local state = task:getGlobalSaveState("cloud_ban_schemes.console")
      if type(state) ~= "table" then state = {} end
      local uidKey = tostring(task.player.id)
      local userSlots = type(state[uidKey]) == "table" and state[uidKey] or {}

      local ok, errMsg, targetSlot = true, "", tonumber(req.slot) or 0
      if action == "save" then
        if targetSlot < 1 or targetSlot > 3 or targetSlot % 1 ~= 0 then
          ok, errMsg = false, "云端禁将方案仅支持最多 3 个槽位（1~3）"
        else
          local normalized = cleanScheme(req.scheme)
          if not normalized then
            ok, errMsg = false, "无效的禁将方案数据"
          else
            userSlots[tostring(targetSlot)] = {
              updatedAt = os.time(),
              scheme = normalized,
            }
            state[uidKey] = userSlots
            task:saveGlobalState("cloud_ban_schemes.console", state)
          end
        end
      elseif action == "delete" then
        if targetSlot < 1 or targetSlot > 3 or targetSlot % 1 ~= 0 then
          ok, errMsg = false, "无效的云端禁将槽位"
        else
          userSlots[tostring(targetSlot)] = nil
          state[uidKey] = userSlots
          task:saveGlobalState("cloud_ban_schemes.console", state)
        end
      elseif action ~= "list" then
        return
      end

      local slots = {}
      for i = 1, 3 do
        local rec = userSlots[tostring(i)]
        local saved = type(rec) == "table" and type(rec.scheme) == "table"
        slots[i] = {
          slot = i,
          saved = saved,
          updatedAt = saved and (tonumber(rec.updatedAt) or 0) or 0,
          scheme = saved and rec.scheme or nil,
        }
      end

      task.player:doNotify("CloudBanSchemes", {
        playerId = task.player.id,
        supported = true,
        maxSlots = 3,
        slots = slots,
        ok = ok,
        action = action == "list" and "" or action,
        slot = targetSlot,
        error = errMsg,
      })
    end,
  }
end

return extension
