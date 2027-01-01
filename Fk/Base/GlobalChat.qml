// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

QtObject {
  id: root
  property bool supported: false
  readonly property bool available: supported && !Config.replaying
  readonly property ListModel messages: ListModel {}
  property double nextSendAt: 0
  property int remaining: 0
  property bool unread: false
  signal sendRequested(string text)
  signal arrived()

  // 同一登录会话共用截止时间。退房、切换视角或聊天框销毁都不重置。
  readonly property Timer tick: Timer {
    interval: 250
    repeat: true
    running: root.remaining > 0
    onTriggered: root.refresh()
  }

  function refresh() {
    remaining = Math.max(0, Math.ceil((nextSendAt - Date.now()) / 1000));
  }

  function reset() {
    messages.clear();
    supported = false;
    unread = false;
    nextSendAt = 0;
    remaining = 0;
  }

  // 兼容房内的 $技能:序号:武将、$!胜利、$~阵亡以及快捷语音。
  function plainLine(text) {
    if (!text.startsWith("$")) return text;
    const m = /^\$([^:]+):(\d*)(?::([^:]+))?$/.exec(text);
    let key = text;
    if (m) key = "$" + m[1] + (m[3] ? "_" + m[3] : "") + (Number(m[2]) || "");
    else if (/^\$[!~]/.test(text)) key = text.slice(1);
    const line = Lua.tr(key);
    if (line && line !== key) return line;
    return m || key !== text ? "" : text;
  }

  function send(text) {
    refresh();
    if (!available || remaining > 0) return false;
    const message = plainLine(text.trim()).trim();
    if (!message) return false;
    nextSendAt = Date.now() + 15000;
    remaining = 15;
    sendRequested(message);
    return true;
  }

  function escapeText(value) {
    return value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
  }

  function receive(data) {
    if (!available || !data || typeof data.msg !== "string" || !data.msg ||
        typeof data.userName !== "string" || Config.blockedUsers.includes(data.userName)) return;
    const name = Config.hideScreenName ? "Player" : escapeText(data.userName);
    const time = data.time || Qt.formatTime(new Date(), "hh:mm:ss");
    const text = escapeText(data.msg).replace(/\{emoji([0-9]|[1-4][0-9]|5[0-8])\}/g,
      '<img src="' + Cpp.path + '/image/emoji/$1.png" height="20" width="20" />');
    const own = data.sender === (RoomInvites.accountId || Cpp.self.id);
    messages.append({
      logText: "<b>[" + time + "] " + name + "</b> " + text,
      avatar: data.avatar || "__observer", general: "", userName: name, time: time,
      msg: text, userTitle: data.title || "", userTitleStyle: data.titleStyle || "", isSelf: own
    });
    if (messages.count > 200) messages.remove(0);
    if (!own) unread = true;
    arrived();
  }
}
