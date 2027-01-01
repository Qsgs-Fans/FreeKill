---@type table<string, fun(self: Client, data: any)>
fk.client_callback = {}

dofile "ltk/client/client.lua"

-- 在客户端按已安装的武将表解析，缺包或已移除的武将不生成空卡和未读提醒。
fk.client_callback.GeneralUpdates = function(self, groups)
  local result = {}
  for _, group in ipairs(groups) do
    local entries, seen = {}, {}
    -- 过滤缺包和重复武将前按原始下标取描述，兼容仅下发 ID 的旧服。
    local descriptions = type(group[4]) == "table" and group[4] or {}
    for index, id in ipairs(group[3]) do
      local g = Fk.generals[id]
      if g and not g.total_hidden and not seen[id] then
        seen[id] = true
        local description = descriptions[index]
        table.insert(entries, { id, g.package.name, type(description) == "string" and description or "" })
      end
    end
    if #entries > 0 then
      table.insert(result, { group[1], group[2], entries })
    end
  end
  self:notifyUI("GeneralUpdates", result)
end

-- 总而言之就是会让roomScene.state变为responding或者playing的状态
local pattern_refresh_commands = {
  "PlayCard",
  "AskForUseActiveSkill",
  "AskForUseCard",
  "AskForResponseCard",
}

-- 传了个string且不知道为什么不走cbor.decode的
local no_decode_commands = {
  "ErrorMsg",
  "ErrorDlg",
  "Heartbeat",
  "ServerMessage",

  "UpdateAvatar",
  "UpdatePassword",
}

ClientCallback = function(_self, command, jsonData, isRequest)
  local self = ClientInstance
  -- Account/session notifications belong to the live connection, never to a replay.
  local live_session_message = command == "GlobalChat" or command == "GeneralUpdates" or
    command == "RoomInviteSettings" or command == "RoomInvitePlayers" or
    command == "RoomInviteResult" or command == "RoomInvitation" or command == "RoomInvitationClosed" or
    command == "TitleProfile" or command == "TitleGranted" or
    command == "AchievementProfile" or command == "CloudBanSchemes" or
    command == "CloudBanSchemeLimits"
  if self.replaying and live_session_message then return end
  if self.recording and not live_session_message then
    table.insert(self.record, {math.floor(os.getms() / 1000), isRequest, command, jsonData})
  end

  -- CBOR调试中。。。
  -- print(command, jsonData:gsub(".", function(c) return ("%02x"):format(c:byte()) end))

  local cb = self.callbacks[command] or fk.client_callback[command]
  local data
  if table.contains(no_decode_commands, command) then
    data = jsonData
  else
    data = cbor.decode(jsonData)
  end

  if table.contains(pattern_refresh_commands, command) then
    Fk.currentResponsePattern = nil
    Fk.currentResponseReason = nil
  end

  if (type(cb) == "function") then
    if command:startsWith("AskFor") or command == "PlayCard" then
      self:notifyUI("CancelRequest") -- 确保变成notactive 防止卡双active 权宜之计
    end
    cb(self, data)
  else
    self:notifyUI(command, data)
  end
end

-- Create ClientInstance (used by Lua)
-- Let Cpp call this function to create
function CreateLuaClient(cpp_client)
  ClientInstance = Client:new(cpp_client)
end

dofile "lua/client/client_util.lua"
dofile "lua/client/i18n/init.lua"

if FileIO.pwd():endsWith("packages/freekill-core") then
  FileIO.cd("../..")
end

-- 此为client.lua的末尾，客户端VM等待调试器
-- 由于可能的bug，暂时不开启
if fk._VscodeDbgEnabled == "client" then
  fk._VscodeDbgWait(5927)
end
