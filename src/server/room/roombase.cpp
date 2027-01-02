#include <climits>
#include "server/room/roombase.h"
#include "server/room/room.h"
#include "server/user/serverplayer.h"
#include "server/server.h"
#include "core/util.h"
#include "core/c-wrapper.h"

using namespace Qt::Literals::StringLiterals;

RoomBase::~RoomBase() {
  for (auto p : players) {
    p->setRoom(nullptr);
  }
}

Server *RoomBase::getServer() const { return server; }

bool RoomBase::isLobby() const {
  return inherits("Lobby");
}

QList<ServerPlayer *> RoomBase::getPlayers() const { return players; }

QList<ServerPlayer *> RoomBase::getOtherPlayers(ServerPlayer *expect) const {
  QList<ServerPlayer *> others = getPlayers();
  others.removeOne(expect);
  return others;
}

ServerPlayer *RoomBase::findPlayer(int id) const {
  for (auto p : players) {
    if (p->getId() == id)
      return p;
  }
  return nullptr;
}

ServerPlayer *RoomBase::findObserver(int id) const {
  for (auto p : observers) {
    if (p->getId() == id)
      return p;
  }
  return nullptr;
}


void RoomBase::doBroadcastNotify(const QList<ServerPlayer *> targets,
                             const QByteArray &command, const QByteArray &jsonData) {
  for (auto p : targets) {
    p->doNotify(command, jsonData);
  }
}

void RoomBase::chat(ServerPlayer *sender, const QByteArray &jsonData) {
  auto doc = QCborValue::fromCbor(jsonData).toMap();
  auto type = doc.value("type").toInteger();
  doc["sender"_L1] = sender->getId();
  auto msgkey = "msg"_L1;

  auto msg = doc.value(msgkey).toString();
  if (!server->checkBanWord(msg)) {
    return;
  }
  // 屏蔽.号和百分号，防止有人在HTML文本发链接，而正常发链接看不出来有啥改动
  msg.replace(".", "․");
  msg.replace("%", "％");
  // 300字限制，与客户端相同
  msg.erase(msg.begin() + 300, msg.end());
  doc[msgkey] = msg;

  if (type == 1) {
    doc["userName"_L1] = sender->getScreenName();
    doBroadcastNotify(players, "Chat", doc.toCborValue().toCbor());
  } else {
    doBroadcastNotify(players, "Chat", doc.toCborValue().toCbor());
    doBroadcastNotify(observers, "Chat", doc.toCborValue().toCbor());
  }

  qInfo("[Chat/%ls] %ls: %ls",
        qUtf16Printable(isLobby() ? "Lobby" :
                        QString("#%1").arg(qobject_cast<Room *>(this)->getId())),
        qUtf16Printable(sender->getScreenName()),
        qUtf16Printable(doc[msgkey].toString()));
}

void RoomBase::globalChat(ServerPlayer *sender, const QByteArray &jsonData) {
  const auto request = QCborValue::fromCbor(jsonData).toMap();
  if (!sender || sender->getRoom() != this) return;
  auto source = qobject_cast<Room *>(this);
  if (request.contains("joinRoomId"_L1)) {
    const auto id = request.value("joinRoomId"_L1).toInteger();
    const auto serial = request.value("serial"_L1).toInteger();
    if (id <= 0 || id > INT_MAX || serial <= 0 || serial > INT_MAX) return;
    auto target = server->findRoom(int(id));
    if (!target || target == source || (source && (source->isStarted() || source->isOutdated()))
        || !target->acceptsChatInvite(int(serial), sender)) {
      sender->doNotify("ErrorMsg", "房间邀请已失效或暂时无法加入");
      return;
    }
    // 先校验，再离开原等待房间。复用常规入座的大厅切换信号。
    if (source) source->removePlayer(sender);
    target->addPlayer(sender);
    return;
  }
  const bool invite = request.value("inviteRoom"_L1).toBool();
  if (invite && (!source || !players.contains(sender) || source->isFull() || source->isStarted()
      || source->isOutdated() || !source->getSettingsObject().value("password"_L1).toString().isEmpty())) {
    sender->doNotify("ErrorMsg", "当前房间无法发布全服邀请");
    return;
  }
  auto bytes = invite ? QStringLiteral("邀请你加入房间 #%1").arg(source->getId()).toUtf8()
                      : request.value("msg"_L1).toString().trimmed().toUtf8();
  if (bytes.size() > 300) {
    qsizetype end = 300;
    while (end > 0 && (bytes.at(end) & 0xc0) == 0x80) --end;
    bytes.truncate(end);
  }
  const auto msg = QString::fromUtf8(bytes);
  if (msg.isEmpty() || !server->checkBanWord(msg)) return;

  QCborMap payload {
    {"sender"_L1, sender->getId()}, {"userName"_L1, sender->getScreenName()},
    {"avatar"_L1, sender->getAvatar()}, {"msg"_L1, msg},
  };
  if (invite) payload.insert("roomInvite"_L1, source->chatInvite());
  server->broadcast("GlobalChat", payload.toCborValue().toCbor());
  qInfo() << "[Chat/Global] uid=" << sender->getId()
          << "source=" << (isLobby() ? QStringLiteral("Lobby")
                                     : QStringLiteral("#%1").arg(qobject_cast<Room *>(this)->getId()))
          << "name=" << sender->getScreenName() << "msg=" << msg;
}

void RoomBase::saveGlobalState(const QString &key, const QString &jsonData) {
  if (!Sqlite3::checkString(key)) {
    qWarning("Invalid key string for saveGlobalState: %ls", qUtf16Printable(key));
    return;
  }

  auto hexData = jsonData.toUtf8().toHex();
  auto &gamedb = ServerInstance->gameDatabase();
  auto sql = QString("REPLACE INTO globalSaves (uid, key, data) VALUES (%1,'%2',X'%3')").arg(0).arg(key).arg(hexData);

  gamedb.exec(sql);
}

QString RoomBase::getGlobalSaveState(const QString &key) {
  if (!Sqlite3::checkString(key)) {
    qWarning("Invalid key string for getGlobalSaveState: %ls", qUtf16Printable(key));
    return "{}";
  }

  auto sql = QString("SELECT data FROM globalSaves WHERE uid = %1 AND key = '%2'").arg(0).arg(key);

  auto result = ServerInstance->gameDatabase().select(sql);
  if (result.empty() || result[0].count("data") == 0 || result[0]["data"] == "#null") {
    return "{}";
  }

  const auto& data = result[0]["data"];
  if (!data.isEmpty() && (data[0] == '{' || data[0] == '[')) {
    return data;
  }

  qWarning("Returned data is not valid JSON: %ls", qUtf16Printable(data));
  return "{}";
}
