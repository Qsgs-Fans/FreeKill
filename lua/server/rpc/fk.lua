-- fk.lua: 目标是干掉swig 实现新月杀swig提供的所有功能
-- 里面会有一系列非常像test中写过的代码。。
--
-- 带 --[[ mut ]] 注释的是模仿rust的let mut写法，意思就是这个是可变的
-- 因为平时lua依赖方法直接读取C++对象的值，现在没有C++
-- 具体的变化全都要通过rpc传递

local os = os

local RPC_MODE = os.getenv("FK_RPC_MODE") == "cbor" and "cbor" or "json"
local cbor = require 'server.rpc.cbor'

-- 下面俩是系统上要安装的 freekill不提供

-- 需安装lua-posix包
-- local posix = require 'posix'

-- 需安装lua-socket包
local socket = require "socket"

-- 需安装lua-filesystem包
local fs = require "lfs"

local jsonrpc = require "server.rpc.jsonrpc"
local stdio = require "server.rpc.stdio"
local dispatchers = require "server.rpc.dispatchers"

local callRpc = function(method, params, returnError)
  local req = jsonrpc.request(method, params)
  local id = req[jsonrpc.key_id]
  if RPC_MODE == "json" then
    stdio.send(json.encode(req))
  else
    stdio.stdout:write(cbor.encode(req))
    stdio.stdout:flush()
  end

  while true do
    local msg, packet
    if RPC_MODE == "json" then
      msg = stdio.receive()
      if msg == nil then break end

      local ok
      ok, packet = pcall(json.decode, msg)
      if not ok then
        stdio.send(json.encode(jsonrpc.response_error(req, 'parse_error', packet)))
        goto continue
      end
    else
      packet = cbor.decode_file(stdio.stdin)
      if packet == nil then break end
    end

    if packet[jsonrpc.key_jsonrpc] == "2.0" and
      packet[jsonrpc.key_id] == id and
      type(packet[jsonrpc.key_method]) ~= "string" and
      not packet[jsonrpc.key_error] then

      if returnError then
        return packet[jsonrpc.key_result], nil
      end
      return packet[jsonrpc.key_result]

    elseif packet[jsonrpc.key_error] then
      local errObj = packet[jsonrpc.key_error]
      local errmsg = ("method=%s params=%s ec=%d msg=%s"):format(
        method,
        json.encode(params),
        errObj[jsonrpc.key_error_code],
        errObj[jsonrpc.key_error_message]
      )

      -- 和Json RPC spec不合的一集，我们可能收到预期之外的error
      -- 这可能是我io编程不达标导致的
      if packet[jsonrpc.key_id] == id then
        -- id符合的话就报warn然后结束本函数
        fk.qWarning("RPC call error: " .. errmsg)

        if returnError then
          return nil, {
            code = errObj[jsonrpc.key_error_code],
            message = errObj[jsonrpc.key_error_message],
          }
        end
        return
      else
        -- 对于这种id不合的error包扔了
        fk.qCritical("RPC call error, but id is not same: " .. errmsg)
      end
    else
      local res = jsonrpc.server_response(dispatchers, packet)
      if res then
        if RPC_MODE == "json" then
          stdio.send(json.encode(res))
        else
          stdio.stdout:write(cbor.encode(res))
          stdio.stdout:flush()
        end
      end
    end

    ::continue::
  end
  if returnError then
    return nil, { code = -1, message = "rpc_eof" }
  end
end

local fk = {}

-- swig/freekill.i
-- 服务端不需要fk_ver

---@return string
function fk.GetDisabledPacks()
  return os.getenv("FK_DISABLED_PACKS") or "[]"
end

-- swig/qt.i

fk.QList = function(arr)
  return setmetatable(arr, {
    __index = {
      at = function(self, i)
        return self[i + 1]
      end,
      length = function(self)
        return #self
      end,
    }
  })
end

---@return integer
function fk.GetMicroSecond()
  -- local date = posix.sys.time.gettimeofday()
  -- return date.tv_sec * 1000000 + date.tv_usec
  return socket.gettime() * 1000 * 1000;
end

function fk.qDebug(fmt, ...)
  callRpc("qDebug", { string.format(fmt, ...) })
end

function fk.qInfo(fmt, ...)
  callRpc("qInfo", { string.format(fmt, ...) })
end

function fk.qWarning(fmt, ...)
  callRpc("qWarning", { string.format(fmt, ...) })
end

function fk.qCritical(fmt, ...)
  callRpc("qCritical", { string.format(fmt, ...) })
end

-- 连print也要？！

function print(...)
  local params = {}
  local args = { ... }
  local n = select("#", ...)
  for i = 1, n do
    table.insert(params, tostring(args[i]))
  end
  callRpc("print", params)
end

-- swig/player.i
fk.Player_Invalid = 0
fk.Player_Online = 1
fk.Player_Trust = 2
fk.Player_Run = 3
fk.Player_Leave = 4
fk.Player_Robot = 5
fk.Player_Offline = 6

-- 还好服务端用不到setter.
---@type metatable
local _Player_MT = {
  __index = {
    getId = function(t) return t.id end,
    getScreenName = function(t) return t.screenName end,
    getAvatar = function(t) return t.avatar end,
    getTotalGameTime = function(t) return t.totalGameTime end,
    getGameData = function(t) return t.gameData end,

    getState = function(t) return t.state end,
  },
}

-- swig/client.i

---@type fun(path: string)
fk.QmlBackend_cd = fs.chdir

---@type fun(path: string): string[]
fk.QmlBackend_ls = function(path)
  local ret = {}
  for entry in fs.dir(path) do
    if entry ~= "." and entry ~= ".." then
      table.insert(ret, entry)
    end
  end
  table.sort(ret)
  return ret
end

---@type fun(): string
fk.QmlBackend_pwd = fs.currentdir

---@type fun(path: string): boolean
fk.QmlBackend_exists = function(path)
  return fs.attributes(path) ~= nil
end

---@type fun(path: string): boolean
fk.QmlBackend_isDir = function(path)
  return fs.attributes(path) and fs.attributes(path).mode == "directory"
end

-- swig/server.i

local _Task_delay = function(self, ms)
  ms = math.floor(ms)

  callRpc("Task_delay", { self.id, ms })
end

local _Task_decreaseRefCount = function(self)
  return callRpc("Task_decreaseRefCount", { self.id }, true)
end

local _Task_saveGlobalState = function(self, key, jsonData)
  local ret, err = callRpc("Task_saveGlobalState", { self.id, tostring(key), tostring(jsonData) })
  if err ~= nil then
    return nil
  end
  return ret
end

local _Task_getGlobalSaveState = function(self, key)
  local ret, err = callRpc("Task_getGlobalSaveState", { self.id, tostring(key) })
  if err ~= nil then
    return nil
  end
  return ret
end

local _Task_savePlayerGlobalState = function(self, key, jsonData)
  local ret, err = callRpc("Task_savePlayerGlobalState", { self.id, tostring(key), tostring(jsonData) })
  if err ~= nil then
    return nil
  end
  return ret
end

local _Task_getPlayerGlobalSaveState = function(self, key)
  local ret, err = callRpc("Task_getPlayerGlobalSaveState", { self.id, tostring(key) })
  if err ~= nil then
    return nil
  end
  return ret
end

local _Task_getPlayer = function(self)
  local playerData = callRpc("Task_getPlayer", { self.id })
  -- 兼容旧端整数 0、新端 CBOR null（cbor.null）、nil 或空串，仅对非空二进制串执行内层解码
  if type(playerData) ~= "string" or #playerData == 0 then
    return nil
  end
  local ok, decoded = pcall(cbor.decode, playerData)
  if not ok or type(decoded) ~= "table" or decoded == cbor.null then
    fk.qWarning("Task_getPlayer failed to decode player payload for task " .. tostring(self.id))
    return nil
  end
  if type(decoded.id) ~= "number" or type(decoded.connId) ~= "number" or type(decoded.gameData) ~= "table" then
    fk.qWarning("Task_getPlayer received malformed player payload for task " .. tostring(self.id))
    return nil
  end
  return fk.ServerPlayer(decoded)
end

local _Task_MT = {
  __index = {
    getId = function(t) return t.id end,
    getTaskType = function(t) return t.taskType end,
    getData = function(t) return t.data end,
    -- 保留字段缺失语义，不默认补 0；内部标志存于独立字段 _internal，避免与方法名重名遮蔽
    getUserConnId = function(t) return t.userConnId end,
    isInternal = function(t) return t._internal end,

    delay = _Task_delay,
    decreaseRefCount = _Task_decreaseRefCount,
    saveGlobalState = _Task_saveGlobalState,
    getGlobalSaveState = _Task_getGlobalSaveState,
    savePlayerGlobalState = _Task_savePlayerGlobalState,
    getPlayerGlobalSaveState = _Task_getPlayerGlobalSaveState,
    getPlayer = _Task_getPlayer,
  }
}

fk.Task = function(t)
  return setmetatable({
    id = t.id,
    taskType = t.taskType,
    data = t.data,
    userConnId = t.userConnId,
    _internal = t.isInternal,
  }, _Task_MT)
end

local _Server_getTask = function(_, id)
  local taskData = callRpc("Server_getTask", { id })
  if type(taskData) ~= "string" or #taskData == 0 then
    return nil
  end
  local ok, decoded = pcall(cbor.decode, taskData)
  if not ok or type(decoded) ~= "table" or decoded == cbor.null then
    fk.qWarning("Server_getTask failed to decode task payload for id " .. tostring(id))
    return nil
  end
  -- 严格核对解码后的任务 ID、类型与数据符合协议，以调度器原始 ID 为准
  if type(decoded.id) ~= "number" or decoded.id ~= id or
      type(decoded.taskType) ~= "string" or #decoded.taskType == 0 or
      type(decoded.data) ~= "string" or #decoded.data == 0 then
    fk.qWarning("Server_getTask received invalid task structure for id " .. tostring(id))
    return nil
  end
  return fk.Task(decoded)
end

-- 当拉取或校验任务失败、尚未拿到 Task 实例时，按原始任务 ID 通知服务端结束任务
local _Server_releaseTask = function(_, id)
  return callRpc("Task_decreaseRefCount", { id }, true)
end

local _Server_syncRegistry = function(_, jsonStr)
  return callRpc("Server_syncRegistry", { tostring(jsonStr) }, true)
end

fk.Server = function()
  return {
    getTask = _Server_getTask,
    releaseTask = _Server_releaseTask,
    syncRegistry = _Server_syncRegistry,
  }
end

---@param command string
---@param jsondata string
---@param timeout integer
---@param timestamp? integer
local _ServerPlayer_doRequest = function(self, command, jsondata, timeout, timestamp)
  timeout = math.ceil(timeout) -- 细节向上取整
  assert(timestamp and math.type(timestamp) == "integer")

  callRpc("ServerPlayer_doRequest", { self.connId, command, tostring(jsondata), timeout, timestamp })
end

local _ServerPlayer_waitForReply = function(self, timeout)
  timeout = math.floor(timeout)

  local ret, err = callRpc("ServerPlayer_waitForReply", { self.connId, timeout })
  if err ~= nil then
    return "__cancel"
  end
  return ret
end

local _ServerPlayer_doNotify = function(self, command, jsondata)
  callRpc("ServerPlayer_doNotify", { self.connId, command, tostring(jsondata) })
end

local _ServerPlayer_thinking = function(self)
  return callRpc("ServerPlayer_thinking", { self.connId })
end

local _ServerPlayer_setThinking = function(self, think)
  callRpc("ServerPlayer_setThinking", { self.connId, think })
end

local _ServerPlayer_setDied = function(self, died)
  callRpc("ServerPlayer_setDied", { self.connId, died })
end

local _ServerPlayer_emitKick = function(self)
  callRpc("ServerPlayer_emitKick", { self.connId })
end

-- 存档相关
local _ServerPlayer_saveState = function(self, jsonData)
  local ret, err = callRpc("ServerPlayer_saveState", { self.connId, tostring(jsonData) })
  if err ~= nil then
    return nil
  end
  return ret
end

local _ServerPlayer_getSaveState = function(self)
  local ret, err = callRpc("ServerPlayer_getSaveState", { self.connId })
  if err ~= nil then
    return nil
  end
  return ret
end

local _ServerPlayer_saveGlobalState = function(self, key, jsonData)
  local ret, err = callRpc("ServerPlayer_saveGlobalState", { self.connId, tostring(key), tostring(jsonData) })
  if err ~= nil then
    return nil
  end
  return ret
end

local _ServerPlayer_getGlobalSaveState = function(self, key)
  local ret, err = callRpc("ServerPlayer_getGlobalSaveState", { self.connId, tostring(key) })
  if err ~= nil then
    return nil
  end
  return ret
end

---@type metatable
local _ServerPlayer_MT = {
  __index = setmetatable({
    doRequest = _ServerPlayer_doRequest,
    waitForReply = _ServerPlayer_waitForReply,
    doNotify = _ServerPlayer_doNotify,

    thinking = _ServerPlayer_thinking,
    setThinking = _ServerPlayer_setThinking,

    setDied = _ServerPlayer_setDied,
    emitKick = _ServerPlayer_emitKick,

    saveState = _ServerPlayer_saveState,
    getSaveState = _ServerPlayer_getSaveState,
    saveGlobalState = _ServerPlayer_saveGlobalState,
    getGlobalSaveState = _ServerPlayer_getGlobalSaveState,
  }, _Player_MT),
}

fk.ServerPlayer = function(t)
  return setmetatable({
    connId = t.connId,

    id = t.id,
    screenName = t.screenName,
    avatar = t.avatar,
    totalGameTime = t.totalGameTime,

    state = t.state,

    gameData = fk.QList(t.gameData),
  }, _ServerPlayer_MT)
end

local room_getOwner = function(self)
  local players = self.players
  local ownerId = self.ownerId

  for _, p in ipairs(players) do
    if p.id == ownerId then
      return p
    end
  end
end

local room_hasObserver = function(self, player)
  for _, p in ipairs(self.observers) do
    if p.id == player.id then
      return true
    end
  end
  return false
end

local _Room_delay = function(self, ms)
  ms = math.floor(ms)

  callRpc("Room_delay", { self.id, ms })
end

local _Room_updatePlayerWinRate = function(self, id, mode, role, result)
  callRpc("Room_updatePlayerWinRate", { self.id, id, mode, role, result })
end

local _Room_updateGeneralWinRate = function(self, general, mode, role, result)
  callRpc("Room_updateGeneralWinRate", { self.id, general, mode, role, result })
end

local _Room_gameOver = function(self)
  callRpc("Room_gameOver", { self.id })
end

local _Room_setRequestTimer = function(self, ms)
  ms = math.floor(ms)

  callRpc("Room_setRequestTimer", { self.id, ms })
end

local _Room_destroyRequestTimer = function(self)
  callRpc("Room_destroyRequestTimer", { self.id })
end

local _Room_increaseRefCount = function(self)
  -- callRpc("Room_increaseRefCount", { self.id })
end

local _Room_decreaseRefCount = function(self)
  callRpc("Room_decreaseRefCount", { self.id })
end

local _Room_getSessionId = function(self)
  return callRpc("Room_getSessionId", { self.id })
end

local _Room_getSessionData = function(self)
  return callRpc("Room_getSessionData", { self.id })
end

local _Room_setSessionData = function(self, jsonData)
  callRpc("Room_setSessionData", { self.id, tostring(jsonData) })
end

local _Room_addNpc = function(self)
  local ret = callRpc("Room_addNpc", { self.id })
  return fk.ServerPlayer(cbor.decode(ret))
end

local _Room_removeNpc = function(self, player)
  callRpc("Room_removeNpc", { self.id, player.connId })
end

local _Room_saveGlobalState = function(self, key, jsonData)
  local ret, err = callRpc("Room_saveGlobalState", { self.id, tostring(key), tostring(jsonData) })
  if err ~= nil then
    return nil
  end
  return ret
end

local _Room_getGlobalSaveState = function(self, key)
  local ret, err = callRpc("Room_getGlobalSaveState", { self.id, tostring(key) })
  if err ~= nil then
    return nil
  end
  return ret
end

---@type metatable
local _Room_MT = {
  __index = {
    getId = function(t) return t.id end,
    getPlayers = function(t) return t.players end,
    getOwner = room_getOwner,
    getObservers = function(t) return t.observers end,
    hasObserver = room_hasObserver,
    getTimeout = function(t) return t.timeout end,
    delay = _Room_delay,

    updatePlayerWinRate = _Room_updatePlayerWinRate,
    updateGeneralWinRate = _Room_updateGeneralWinRate,
    gameOver = _Room_gameOver,
    setRequestTimer = _Room_setRequestTimer,
    destroyRequestTimer = _Room_destroyRequestTimer,

    -- 虽然C++ Room变成NULL无关紧要了，但我们希望先保存数据库再销毁房间，所以做了
    increaseRefCount = _Room_increaseRefCount,
    decreaseRefCount = _Room_decreaseRefCount,

    getSessionId = _Room_getSessionId,
    getSessionData = _Room_getSessionData,
    setSessionData = _Room_setSessionData,

    addNpc = _Room_addNpc,
    removeNpc = _Room_removeNpc,

    saveGlobalState = _Room_saveGlobalState,
    getGlobalSaveState = _Room_getGlobalSaveState,

    settings = function(t) return t._settings end,
  }
}

fk.Room = function(t)
  local players = {}
  for _, obj in ipairs(t.players) do
    table.insert(players, fk.ServerPlayer(obj))
  end

  local observers = {}
  for _, obj in ipairs(t.observers or {}) do
    table.insert(observers, fk.ServerPlayer(obj))
  end

  return setmetatable({
    id = t.id,
    players = fk.QList(players),
    ownerId = t.ownerId,
    --[[ mut ]] observers = fk.QList(observers),
    timeout = t.timeout,

    _settings = t.settings,
  }, _Room_MT)
end

local _RoomThread_getRoom = function(_, id)
  local roomData = callRpc("RoomThread_getRoom", { id })
  return fk.Room(cbor.decode(roomData))
end

fk.RoomThread = function()
  return {
    getRoom = _RoomThread_getRoom,
  }
end

fk._rpc_finished = false

return fk
