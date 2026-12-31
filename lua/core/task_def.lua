---@class TaskDefSpec
---@field type string
---@field handler fun(task: Task)
---@field allow_client? boolean

---@class TaskDef: Object
---@field type string
---@field allow_client boolean
local TaskDef = class("TaskDef")

function TaskDef:initialize(tp, allow_client)
  self.type = tp
  -- 默认仅服务端内部可调用，仅显式声明 allow_client = true 时允许客户端 LobbyTask 触发
  self.allow_client = (allow_client == true)
end

---@param task Task
function TaskDef.handler(task)
end

return TaskDef
