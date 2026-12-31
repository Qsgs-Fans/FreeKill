// 中文客户端定制与补全提示（其余条目回退到 qt 翻译文件 Logic 上下文，非中文客户端保持原语言）
const ZH_CN_ERROR_MAP = {
  "server supports version %1, please update": "服务端支持版本%1，请使用合适的版本连接，请从群文件下载最新版！",
  "server is using version %1, please update": "服务端使用的是版本%1，该更新你的客户端了，请从群文件下载最新版！",
  "user name not in whitelist": "你的名称不在白名单中，请查看群公告申请白名单。",
  "you have been temporarily banned!": "你已被临时封禁！",
  "Server Internal Error": "服务器内部错误",
  "Title service unavailable": "称号服务暂不可用",
  "Room is full": "房间已满",
  "Room owner cannot spectate: no eligible player": "房主无法旁观：没有可移交房主的玩家",
  "Unknown Error": "未知错误",
};

function translateKey(key, language) {
  if (language && language.startsWith("zh_") && Object.prototype.hasOwnProperty.call(ZH_CN_ERROR_MAP, key)) {
    return ZH_CN_ERROR_MAP[key];
  }
  return qsTr(key);
}

function translateErrorMsg(data, language) {
  let log;
  try {
    const a = JSON.parse(data);
    if (Array.isArray(a) && a.length > 0) {
      log = translateKey(a[0], language);
      for (let i = 1; i < a.length; i++) {
        log = log.arg(a[i]);
      }
      return log;
    }
    log = translateKey(data, language);
  } catch (e) {
    log = translateKey(data, language);
  }
  return log;
}
