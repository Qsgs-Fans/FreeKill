// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

QtObject {
  id: root
  property bool supported: false
  property bool invitesSupported: false
  property bool playing: false
  property int currentRoomId: 0
  property double nextJoinAt: 0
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
    invitesSupported = false;
    currentRoomId = 0;
    playing = false;
    nextJoinAt = 0;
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

  function sendInvite() {
    refresh();
    if (!available || !invitesSupported || playing || !RoomInvites.inRoom || Config.observing) return;
    if (remaining > 0) {
      App.showToast("全服发言还需等待 " + remaining + " 秒");
      return;
    }
    nextSendAt = Date.now() + 15000;
    remaining = 15;
    Cpp.notifyServer("GlobalChat", { inviteRoom: true });
  }

  function disabledReason(card) {
    if (playing) return "对局中";
    if (!available || !invitesSupported || !card || card.inviteState === "closed") return "已失效";
    if (card.inviteState === "started") return "已开始";
    if (card.inviteState !== "waiting") return "已失效";
    if (RoomInvites.inRoom && currentRoomId === card.inviteId) return "已在房内";
    if (card.inviteCount >= card.inviteCapacity) return "人数已满";
    return "";
  }

  function joinInvite(card) {
    if (disabledReason(card) || Date.now() < nextJoinAt) return;
    nextJoinAt = Date.now() + 800;
    Cpp.notifyServer("GlobalChat", { joinRoomId: card.inviteId, serial: card.inviteSerial });
  }

  // 同一个等待阶段发出的多张卡片同步变化。只改已有行，避免刷新时滚动或产生未读。
  function updateInvites(room) {
    for (let i = messages.count - 1; i >= 0; --i) {
      const row = messages.get(i);
      if (row.inviteId !== room.id || row.inviteSerial !== room.serial || row.inviteState !== "waiting") continue;
      if (room.state === "closed") messages.setProperty(i, "inviteState", "closed");
      else messages.set(i, { inviteCount: room.count, inviteCapacity: room.capacity,
                             inviteName: room.name, inviteMode: room.mode, inviteState: room.state });
    }
  }

  function receive(data) {
    if (available && invitesSupported && data?.roomUpdate) {
      updateInvites(data.roomUpdate);
      return;
    }
    if (!available || !data || typeof data.msg !== "string" || !data.msg ||
        typeof data.userName !== "string" || Config.blockedUsers.includes(data.userName)) return;
    const name = Config.hideScreenName ? "Player" : escapeText(data.userName);
    const time = data.time || Qt.formatTime(new Date(), "hh:mm:ss");
    const text = escapeText(data.msg).replace(/\{emoji([0-9]|[1-4][0-9]|5[0-8])\}/g,
      '<img src="' + Cpp.path + '/image/emoji/$1.png" height="20" width="20" />');
    const own = data.sender === (RoomInvites.accountId || Cpp.self.id);
    const room = invitesSupported ? data.roomInvite : null;
    messages.append({
      inviteId: room?.id || 0, inviteSerial: room?.serial || 0, inviteState: room?.state || "",
      inviteName: room?.name || "", inviteMode: room?.mode || "",
      inviteCount: room?.count || 0, inviteCapacity: room?.capacity || 0,
      logText: "<b>[" + time + "] " + name + "</b> " + text,
      avatar: data.avatar || "__observer", general: "", userName: name, time: time,
      msg: text, userTitle: data.title || "", userTitleStyle: data.titleStyle || "", isSelf: own
    });
    if (messages.count > 200) messages.remove(0);
    if (!own) unread = true;
    else if (room) App.showToast("已向全服发送房间邀请");
    arrived();
  }
}
