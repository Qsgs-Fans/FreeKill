-- SPDX-License-Identifier: GPL-3.0-or-later

Request = require "server.request"
GameLogic = require "ltk.server.gamelogic"
ServerPlayer = require "ltk.server.serverplayer"
Room = require "ltk.server.room"

for _, l in ipairs(Fk._custom_events) do
  local name, p, m, c, e = l.name, l.p, l.m, l.c, l.e
  -- GameEvent.prepare_funcs[name] = p
  -- GameEvent.functions[name] = m
  -- GameEvent.cleaners[name] = c
  -- GameEvent.exit_funcs[name] = e
  local custom = GameEvent:subclass(name)
  custom.prepare = p
  custom.main = m
  custom.clear = c
  custom.exit = e
  GameEvent[name] = custom
end

---@type Player
Self = nil -- `Self' is client-only, but we need it in AI
dofile "ltk/server/ai/init.lua"

local Task = require "server.task"

-- 所有当前正在运行的房间（即游戏尚未结束的房间）
---@type table<integer, Room>
local runningRooms = {}

-- 所有正在执行中的Lobby task
local runningTasks = {}

-- 单次释放任务引用，区分调用发出与远端确认；异常或结果不明时仅记录诊断，不盲目重发
local function releaseTaskRefOnce(server, cTask, rawTaskId, stage)
  local ok, ret, rpcErr
  if cTask and type(cTask.decreaseRefCount) == "function" then
    ok, ret, rpcErr = pcall(cTask.decreaseRefCount, cTask)
  elseif server and type(server.releaseTask) == "function" and type(rawTaskId) == "number" then
    ok, ret, rpcErr = pcall(server.releaseTask, server, rawTaskId)
  else
    fk.qWarning(string.format("[taskRef] cannot release task %s at %s: no release handle",
      tostring(rawTaskId), tostring(stage)))
    return false
  end
  if not ok then
    fk.qCritical(string.format("[taskRef] release exception for task %s at %s",
      tostring(rawTaskId), tostring(stage)))
    return false
  end
  if rpcErr ~= nil then
    local code = type(rpcErr) == "table" and rpcErr.code or nil
    fk.qWarning(string.format("[taskRef] release remote error for task %s at %s (code=%s)",
      tostring(rawTaskId), tostring(stage), tostring(code)))
    return false
  end
  return ret ~= false
end

-- 仿照Room接口编写的request协程处理器
local requestRoom = setmetatable({
  id = -1,
  runningRooms = runningRooms,
  runningTasks = runningTasks,

  getRoom = function(_, roomId)
    return runningRooms[roomId]
  end,

  getTask = function(_, taskId)
    return runningTasks[taskId]
  end,

  registerRoom = function(self, id)
    local cRoom = self.thread:getRoom(id) ---@type fk.Room

    local gameMode
    local ok, settings = pcall(cbor.decode, cRoom:settings())
    if ok then
      gameMode = settings.gameMode
    end

    local room_klass = Fk:getBoardGame(gameMode).room_klass
    local room = room_klass:new(cRoom)
    cRoom:increaseRefCount() -- FIXME: 这行理应不需要了 但是Qt版服务端还依赖着
    runningRooms[room.id] = room
  end,

  registerTask = function(self, id)
    if type(id) ~= "number" or id >= 0 then
      fk.qWarning("registerTask rejected invalid task id: " .. tostring(id))
      return nil
    end
    if runningTasks[id] then
      fk.qWarning("registerTask skipped duplicate active task id: " .. tostring(id))
      return nil
    end

    -- 引用交接点：成功登记入 runningTasks[id] 之前，由登记路径负责释放；登记后由 resumeTask 负责
    local okFetch, cTask = pcall(self.server.getTask, self.server, id)
    if not okFetch or not cTask then
      fk.qWarning("registerTask failed to fetch task " .. tostring(id))
      releaseTaskRefOnce(self.server, nil, id, "fetch_failed")
      return nil
    end

    local okId, fetchedId = pcall(cTask.getId, cTask)
    local okType, fetchedType = pcall(cTask.getTaskType, cTask)
    local okData, fetchedData = pcall(cTask.getData, cTask)
    if not okId or fetchedId ~= id or
        not okType or type(fetchedType) ~= "string" or #fetchedType == 0 or
        not okData or type(fetchedData) ~= "string" or #fetchedData == 0 then
      fk.qWarning("registerTask rejected mismatched or malformed task " .. tostring(id))
      releaseTaskRefOnce(self.server, (okId and fetchedId == id) and cTask or nil, id, "invalid_meta")
      return nil
    end

    local okInit, task = pcall(Task.new, Task, self.server, cTask)
    if not okInit or type(task) ~= "table" then
      fk.qCritical("registerTask failed to initialize task " .. tostring(id))
      releaseTaskRefOnce(self.server, cTask, id, "init_failed")
      return nil
    end

    -- 统一以调度器原始 id 作为运行表键，完成引用所有权交接
    task.id = id
    runningTasks[id] = task
    return task
  end,

  callbacks = {
    ["newroom"] = function(s, id)
      s:registerRoom(id)
      ResumeRoom(id)
    end,

    ["newtask"] = function(s, id)
      local task = s:registerTask(id)
      if not task then return end
      ResumeRoom(id)
    end,
  }
}, {
  __tostring = function()
    return "<Request Room>"
  end,
})

runningRooms[-1] = requestRoom

-- 将当前工作线程已加载的客户端任务白名单与模式人数规则单向同步给主线程
local function syncRuntimeRegistry(_server)
  if not (_server and type(_server.syncRegistry) == "function") then
    if fk and fk.qInfo then
      fk.qInfo("[syncRegistry] skipped: server has no syncRegistry interface (standalone/legacy)")
    end
    return false, "unsupported"
  end
  if not (Fk and json) then
    fk.qWarning("[syncRegistry] failed: Fk or json not ready")
    return false, "not_ready"
  end
  local clientTasks = {}
  if type(Fk.taskdefs) == "table" then
    for tp, def in pairs(Fk.taskdefs) do
      if type(tp) == "string" and def and def.allow_client == true and type(def.handler) == "function" then
        clientTasks[#clientTasks + 1] = tp
      end
    end
  end
  local gameModes = {}
  local modeCount = 0
  if type(Fk.game_modes) == "table" then
    for modeName, mode in pairs(Fk.game_modes) do
      if type(modeName) == "string" and type(mode) == "table" then
        local spec = {
          min = tonumber(mode.minPlayer) or 1,
          max = tonumber(mode.maxPlayer) or 10,
        }
        if type(mode.playerNums) == "table" and #mode.playerNums > 0 then
          spec.nums = mode.playerNums
        end
        gameModes[modeName] = spec
        modeCount = modeCount + 1
      end
    end
  end
  local ok, encoded = pcall(json.encode, {
    clientTasks = clientTasks,
    gameModes = gameModes,
  })
  if not ok or type(encoded) ~= "string" then
    fk.qWarning("[syncRegistry] encode failed: " .. tostring(encoded))
    return false, "encode_failed"
  end

  local callOk, ret, rpcErr = pcall(_server.syncRegistry, _server, encoded)
  if not callOk then
    fk.qWarning("[syncRegistry] call exception: " .. tostring(ret))
    return false, "call_error"
  end
  if rpcErr ~= nil then
    local code = type(rpcErr) == "table" and rpcErr.code or nil
    local msg = type(rpcErr) == "table" and rpcErr.message or tostring(rpcErr)
    if code == -32601 then
      fk.qInfo("[syncRegistry] peer does not support Server_syncRegistry (legacy ASIO, code=-32601)")
      return false, "unsupported"
    end
    fk.qWarning(string.format("[syncRegistry] remote failed: code=%s msg=%s", tostring(code), tostring(msg)))
    return false, "remote_error"
  end
  if ret == true then
    fk.qInfo(string.format("[syncRegistry] synced ok (tasks=%d, modes=%d)", #clientTasks, modeCount))
    return true, "ok"
  end
  fk.qWarning("[syncRegistry] unconfirmed remote result: " .. tostring(ret))
  return false, "unconfirmed"
end

-- 供 ASIO 在首次同步失败后按上限触发重试
function SyncRuntimeRegistry()
  local synced = syncRuntimeRegistry(requestRoom.server)
  return synced == true
end

function InitScheduler(_thread, _server)
  requestRoom.thread = _thread
  requestRoom.server = _server
  syncRuntimeRegistry(_server)
end

function IsConsoleStart()
  return requestRoom.thread:isConsoleStart()
end

function HandleRequest(req)
  local reqlist = req:split(",")
  local roomId = tonumber(table.remove(reqlist, 1))
  local isClient = false
  -- 识别服务端 C++ 注入的 @client 标记，隔离客户端 PushRequest 与内部事件
  if reqlist[1] == "@client" then
    table.remove(reqlist, 1)
    isClient = true
  end

  if not roomId or (isClient and roomId < 0) then
    return true
  end

  local room = requestRoom:getRoom(roomId)

  if room then
    RoomInstance = room
    local id = tonumber(reqlist[1])
    local command = reqlist[2]
    local fn
    if isClient then
      if id and command and room.client_callbacks then
        fn = room.client_callbacks[command]
      end
    else
      fn = (room.callbacks and room.callbacks[command]) or Util.DummyFunc
    end
    if fn then
      Pcall(fn, room, id, reqlist)
    end
    RoomInstance = nil
  end

  return true
end

local function resumeTask(taskId, reason)
  local task = requestRoom:getTask(taskId)
  if not task then return false end
  local ok, over = pcall(task.resume, task, reason)
  if not ok then
    fk.qCritical("Task resume error (" .. tostring(taskId) .. "): " .. tostring(over))
    over = true
  end

  if over then
    runningTasks[taskId] = nil
    -- 保证运行路径至多释放一次 C++ 引用计数，结果不明时不盲目重发
    if not task._ref_released then
      task._ref_released = true
      releaseTaskRefOnce(requestRoom.server, task.cTask, taskId, "resume_over")
    end
  end
  return over
end

function ResumeRoom(roomId, reason)
  -- 经典负id干别的
  if roomId < 0 then return resumeTask(roomId, reason) end

  local room = requestRoom:getRoom(roomId)
  if not room then return false end
  RoomInstance = (room ~= requestRoom and room or nil)
  local over = room:resume(reason)
  RoomInstance = nil
  Self = nil -- 致敬传奇变量Self

  if over then
    for _, e in ipairs(room.logic.game_event_stack.t) do
      coroutine.close(e._co)
    end
    for _, e in ipairs(room.logic.cleaner_stack.t) do
      coroutine.close(e._co)
    end
    runningRooms[room.id] = nil
    room.room:decreaseRefCount()
  end
  return over
end

-- 这三个空函数是为了兼容同名Rpc方法
SetPlayerState = Util.DummyFunc
AddObserver = Util.DummyFunc
RemoveObserver = Util.DummyFunc

-- Rpc用
function GetRoom(id)
  return requestRoom:getRoom(id)
end

if FileIO.pwd():endsWith("packages/freekill-core") then
  FileIO.cd("../..")
end

-- server端的开屏动画
print [[

███████╗██████╗ ███████╗███████╗██╗  ██╗██╗██╗     ██╗     
██╔════╝██╔══██╗██╔════╝██╔════╝██║ ██╔╝██║██║     ██║     
█████╗  ██████╔╝█████╗  █████╗  █████╔╝ ██║██║     ██║     
██╔══╝  ██╔══██╗██╔══╝  ██╔══╝  ██╔═██╗ ██║██║     ██║     
██║     ██║  ██║███████╗███████╗██║  ██╗██║███████╗███████╗
╚═╝     ╚═╝  ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝╚═╝╚══════╝╚══════╝

        Free          Open         Flexible

   Git: <https://github.com/Qsgs-Fans/FreeKill>
   Doc: <https://fkbook-all-in-one.readthedocs.io>
]]

-- 此为服务端入口lua的末尾，服务端VM等待调试器
if fk._VscodeDbgEnabled == "server" then
  fk._VscodeDbgWait(5928)
  -- fk._VscodeDbgAttach()
end
