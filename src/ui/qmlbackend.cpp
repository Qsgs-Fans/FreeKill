// SPDX-License-Identifier: GPL-3.0-or-later

#include "ui/qmlbackend.h"
#include <qjsondocument.h>
#include <qjsonobject.h>

#ifndef FK_SERVER_ONLY
#include <QCoreApplication>
#include <QNetworkAccessManager>
#include <QNetworkDatagram>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QDnsLookup>
#include <QHash>
#include <QFileDialog>
#include <QImageReader>
#include <QPointer>
#include <QSaveFile>
#include <QMimeDatabase>
#include <QStandardPaths>
#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QJsonArray>
#endif
#include <QSslError>
#include <QTimer>

#include <QClipboard>
#include <QMessageBox>
#include <QAbstractButton>
#include <QLibrary>
#include <QtConcurrent>
#endif

#include "ui/soloudplayer.h"

#include <cstdlib>
#include "server/server.h"
#include "client/client.h"
#include "client/clientplayer.h"
#include "client/replayer.h"
#include "core/util.h"
#include "core/c-wrapper.h"
#include "network/router.h"

QmlBackend *Backend = nullptr;

// 静默 FFmpeg 刷屏的日志（仅保留 error 级别），定义见文件末尾
static void silenceFfmpegLogs();

QmlBackend::QmlBackend(QObject *parent) : QObject(parent) {
  Backend = this;
  m_quickStartMode = QStringLiteral("");
#ifndef FK_SERVER_ONLY
  // 尽早静默 FFmpeg 的控制台刷屏日志（Input #0, mov,mp4...）
  silenceFfmpegLogs();
  engine = nullptr;
  replayer = nullptr;
  udpSocket = new QUdpSocket(this);
  udpSocket->bind(0);
  connect(udpSocket, &QUdpSocket::readyRead,
          this, &QmlBackend::readPendingDatagrams);
  connect(this, &QmlBackend::dialog, this, &QmlBackend::showDialog);
  // 事件循环退出前正确关闭 SoLoud 音频后端（停音/释放缓存/关设备）
  connect(qApp, &QCoreApplication::aboutToQuit, [] {
    SoloudPlayer::shutdown();
  });
#endif
}

QmlBackend::~QmlBackend() {
  SoloudPlayer::shutdown();
  Backend = nullptr;
}

namespace {

// 将本地路径或 file:// URL 规范为文件系统路径，保留文件名中的 '#' 与 '?' 而不被 QUrl 截断
QString localPathFromString(const QString &raw) {
  if (!raw.startsWith(QLatin1String("file:"), Qt::CaseInsensitive)) {
    // 兼容旧版 QML 先 strip file:// 再传 percent-encoded 中文路径（如 Fs.convertUrlToPath + encodeURIComponent）
    if (raw.contains(QLatin1Char('%')) && !QFileInfo::exists(raw)) {
      const QString decoded = QUrl::fromPercentEncoding(raw.toUtf8());
      if (decoded != raw && QFileInfo::exists(decoded))
        return decoded;
    }
    return raw;
  }

  QString normalized = raw;
#ifdef Q_OS_WIN
  // 兼容历史上把 file:///C:/... 改写为 file://C:/... 的传入形式
  if (normalized.startsWith(QLatin1String("file://"), Qt::CaseInsensitive) &&
      !normalized.startsWith(QLatin1String("file:///"), Qt::CaseInsensitive) &&
      normalized.size() >= 9 && normalized.at(8) == QLatin1Char(':')) {
    normalized.insert(7, QLatin1Char('/'));
  }
#endif

  const QUrl url(normalized);
  QString path = url.toLocalFile();
  if (!url.isValid() || path.isEmpty())
    return {};
  // QML 直接字符串拼接 file:///.../BeiJing#1.skel 时，'#'/'?' 未编码会被 QUrl 拆为 query/fragment
  if (url.hasQuery())
    path += QLatin1Char('?') + url.query(QUrl::FullyDecoded);
  if (url.hasFragment())
    path += QLatin1Char('#') + url.fragment(QUrl::FullyDecoded);
  return path;
}

} // namespace

void QmlBackend::cd(const QString &path) { QDir::setCurrent(path); }

QStringList QmlBackend::ls(const QString &dir) {
  return QDir(localPathFromString(dir))
      .entryList(QDir::Files | QDir::Dirs | QDir::NoDotAndDotDot);
}

#if defined(Q_OS_ANDROID) && !defined(FK_SERVER_ONLY)
QStringList QmlBackend::resourcePackDirectories() {
  const auto data = QJniObject::callStaticObjectMethod(
      "org/notify/FreeKill/Helper", "ListResourcePacks", "()Ljava/lang/String;").toString();
  const auto doc = QJsonDocument::fromJson(data.toUtf8());
  if (!doc.isArray()) {
    qWarning() << "[ResourcePacks] Android could not list the app resource_pak directory";
    return {};
  }
  QStringList names;
  for (const auto &entry : doc.array())
    names.append(entry.toString());
  return names;
}
#endif

QString QmlBackend::pwd() { return QDir::currentPath(); }

bool QmlBackend::exists(const QString &file) {
  return QFile::exists(localPathFromString(file));
}

bool QmlBackend::isDir(const QString &file) {
  return QFileInfo(localPathFromString(file)).isDir();
}

QJsonObject QmlBackend::readJsonObjectFromFile(const QString &file) {
  QJsonObject jsonObject;

  // Open the file
  QFile jsonFile(localPathFromString(file));
  if (!jsonFile.open(QIODevice::ReadOnly)) {
    qWarning() << "Failed to open file:" << file;
    return jsonObject; // Return empty object on failure
  }

  // Read the file content
  QByteArray jsonData = jsonFile.readAll();
  jsonFile.close();

  // Parse the JSON data
  QJsonParseError parseError;
  QJsonDocument jsonDoc = QJsonDocument::fromJson(jsonData, &parseError);

  if (parseError.error != QJsonParseError::NoError) {
    qWarning() << "Failed to parse JSON:" << parseError.errorString();
    return jsonObject; // Return empty object on parse error
  }

  if (!jsonDoc.isObject()) {
    qWarning() << "JSON document is not an object";
    return jsonObject; // Return empty object if not a JSON object
  }

  return jsonDoc.object();
}

namespace {

QString assetsRootPath() {
  return QDir::currentPath() + QStringLiteral("/assets");
}

// 将 path 解析为 assets 目录内的绝对路径，若越界或非法则返回空串
QString resolveAssetsPath(const QString &path) {
  const QString p = localPathFromString(path);
  if (p.isEmpty())
    return QString();

  const QString root = QDir::cleanPath(assetsRootPath());
  const QString abs = QDir::cleanPath(QDir(root).absoluteFilePath(p));
  if (abs != root && !abs.startsWith(root + QLatin1Char('/')))
    return QString();
  return abs;
}

} // namespace

QString QmlBackend::readFileFromAssets(const QString &path) {
  const QString abs = resolveAssetsPath(path);
  if (abs.isEmpty()) {
    qWarning() << "Assets path out of bounds:" << path;
    return QString();
  }

  QFile f(abs);
  if (!f.open(QIODevice::ReadOnly)) {
    qWarning() << "Failed to open assets file for reading:" << abs;
    return QString();
  }
  return QString::fromUtf8(f.readAll());
}

bool QmlBackend::writeFileToAssets(const QString &path, const QString &content) {
  const QString abs = resolveAssetsPath(path);
  if (abs.isEmpty()) {
    qWarning() << "Assets path out of bounds:" << path;
    return false;
  }

  if (!QDir().mkpath(QFileInfo(abs).absolutePath())) {
    qWarning() << "Failed to create parent directory:" << abs;
    return false;
  }

  QFile f(abs);
  if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
    qWarning() << "Failed to open assets file for writing:" << abs;
    return false;
  }
  f.write(content.toUtf8());
  f.close();
  return true;
}

bool QmlBackend::existsInAssets(const QString &path) {
  const QString abs = resolveAssetsPath(path);
  return !abs.isEmpty() && QFile::exists(abs);
}

bool QmlBackend::removeFileFromAssets(const QString &path) {
  const QString abs = resolveAssetsPath(path);
  if (abs.isEmpty()) {
    qWarning() << "Assets path out of bounds:" << path;
    return false;
  }
  return QFile::remove(abs);
}

#ifndef FK_SERVER_ONLY

QQmlApplicationEngine *QmlBackend::getEngine() const { return engine; }

void QmlBackend::setEngine(QQmlApplicationEngine *engine) {
  this->engine = engine;
}

static QString detectMediaSuffix(const QByteArray &header, const QUrl &source,
                                 const QString &extraMime = {},
                                 const QString &displayName = {}) {
  static const QHash<QString, QString> formats = {
    {"image/jpeg", "jpg"}, {"image/pjpeg", "jpg"},
    {"image/png", "png"}, {"image/apng", "png"},
    {"image/gif", "gif"},
    {"image/webp", "webp"},
    {"image/bmp", "bmp"}, {"image/x-ms-bmp", "bmp"}, {"image/x-bmp", "bmp"},
    {"image/heif", "heic"}, {"image/heic", "heic"},
    {"image/heif-sequence", "heic"}, {"image/heic-sequence", "heic"},
    {"image/avif", "avif"},
    {"image/tiff", "tif"},
    {"image/svg+xml", "svg"},
    {"video/mp4", "mp4"}, {"video/x-m4v", "mp4"},
    {"video/webm", "webm"},
    {"video/quicktime", "mov"},
    {"video/x-matroska", "mkv"}, {"video/matroska", "mkv"},
    {"video/x-msvideo", "avi"}, {"video/vnd.avi", "avi"}, {"video/avi", "avi"},
    {"video/3gpp", "3gp"}, {"video/3gpp2", "3gp"},
    {"video/mpeg", "mpg"},
    {"video/ogg", "ogv"},
    {"video/x-flv", "flv"},
    {"video/mp2t", "ts"}
  };
  static const QHash<QString, QString> extMap = {
    {"jpg", "jpg"}, {"jpeg", "jpg"}, {"jpe", "jpg"}, {"jfif", "jpg"},
    {"png", "png"}, {"apng", "png"},
    {"gif", "gif"}, {"webp", "webp"}, {"bmp", "bmp"},
    {"heic", "heic"}, {"heif", "heic"}, {"avif", "avif"},
    {"tif", "tif"}, {"tiff", "tif"}, {"svg", "svg"},
    {"mp4", "mp4"}, {"m4v", "mp4"}, {"webm", "webm"},
    {"mov", "mov"}, {"mkv", "mkv"}, {"avi", "avi"},
    {"3gp", "3gp"}, {"3g2", "3gp"}, {"mpg", "mpg"},
    {"mpeg", "mpg"}, {"ogv", "ogv"}, {"flv", "flv"}, {"ts", "ts"}
  };

  // 1. 优先按文件头魔数识别，最可靠且不受安卓 URI 无扩展名影响
  QString suffix;
  if (header.size() >= 3 && header.startsWith("\xFF\xD8\xFF"))
    suffix = "jpg";
  else if (header.size() >= 8 && header.startsWith("\x89PNG\r\n\x1A\n"))
    suffix = "png";
  else if (header.size() >= 6 && (header.startsWith("GIF87a") || header.startsWith("GIF89a")))
    suffix = "gif";
  else if (header.size() >= 12 && header.startsWith("RIFF") && header.mid(8, 4) == "WEBP")
    suffix = "webp";
  else if (header.size() >= 12 && header.startsWith("RIFF") && header.mid(8, 4) == "AVI ")
    suffix = "avi";
  else if (header.size() >= 2 && header.startsWith("BM"))
    suffix = "bmp";
  else if (header.size() >= 4 &&
           (header.startsWith(QByteArray::fromRawData("II*\0", 4)) ||
            header.startsWith(QByteArray::fromRawData("MM\0*", 4))))
    suffix = "tif";
  else if (header.size() >= 4 && header.startsWith("OggS"))
    suffix = "ogv";
  else if (header.size() >= 3 && header.startsWith("FLV"))
    suffix = "flv";
  else if (header.size() >= 12 && header.mid(4, 4) == "ftyp") {
    const auto brand = header.mid(8, 4);
    if (brand == "avif" || brand == "avis")
      suffix = "avif";
    else if (brand == "heic" || brand == "heix" || brand == "hevc" || brand == "hevx" ||
             brand == "mif1" || brand == "msf1")
      suffix = "heic";
    else if (brand == "qt  ")
      suffix = "mov";
    else
      suffix = "mp4";
  }

  // 2. QMimeDatabase 按数据内容 / Android ContentResolver MIME / 原始文件名 / URL 逐级兜底
  QMimeDatabase mimeDb;
  if (suffix.isEmpty())
    suffix = formats.value(mimeDb.mimeTypeForData(header).name());
  if (suffix.isEmpty() && !extraMime.isEmpty())
    suffix = formats.value(extraMime.section(';', 0, 0).trimmed().toLower());
  if (suffix.isEmpty() && !displayName.isEmpty()) {
    suffix = formats.value(mimeDb.mimeTypeForFile(displayName, QMimeDatabase::MatchExtension).name());
    if (suffix.isEmpty())
      suffix = extMap.value(QFileInfo(displayName).suffix().toLower());
  }
  if (suffix.isEmpty())
    suffix = formats.value(mimeDb.mimeTypeForUrl(source).name());
  if (suffix.isEmpty())
    suffix = extMap.value(QFileInfo(source.path()).suffix().toLower());
  if (suffix == "mov" && header.size() >= 12 && header.mid(4, 4) == "ftyp" &&
      header.mid(8, 4) != "qt  ")
    suffix = "mp4";
  return suffix;
}

struct BackgroundImportResult {
  QString url;
  QString error;
};

// 手机文件选择器可能只授予临时读取权限，且文档 URI 不一定带扩展名。
static BackgroundImportResult copyBackground(const QString &key, const QUrl &source,
                                             const QUrl &current) {
  if (key != "lobbyBg" && key != "roomBg")
    return {{}, QStringLiteral("无效的背景配置键: %1").arg(key)};
  if (!source.isLocalFile() && source.scheme() != "content" &&
      !(source.scheme().isEmpty() && !source.path().isEmpty())) {
    qWarning() << "[importBackground] unsupported url scheme:" << source;
    return {{}, QStringLiteral("不支持的地址协议: %1").arg(source.scheme())};
  }

  const auto base = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
  if (base.isEmpty())
    return {{}, QStringLiteral("无法获取应用数据目录")};
  QDir dir(base + "/backgrounds");
  if (!dir.mkpath("."))
    return {{}, QStringLiteral("无法创建背景存储目录")};

  QString androidCopyErr;
#ifdef Q_OS_ANDROID
  // 安卓优先通过 Java ContentResolver.openInputStream 拷贝到私有临时文件，
  // 绕过 QFile(QAndroidContentFileEngine) 依赖 openFileDescriptor 导致部分文件管理器失败的问题。
  {
    const QString tmpPath = dir.filePath(
        QStringLiteral(".%1-%2.tmp").arg(key).arg(QRandomGenerator::global()->generate()));
    QStringList candidates;
    auto addCandidate = [&candidates](const QString &s) {
      if (!s.isEmpty() && !candidates.contains(s))
        candidates.append(s);
    };
    const QString rawNone = source.toString(QUrl::None);
    addCandidate(rawNone);
    if (rawNone.contains(QLatin1String("%25")))
      addCandidate(QUrl::fromPercentEncoding(rawNone.toUtf8()));
    addCandidate(source.toString(QUrl::FullyEncoded));
    addCandidate(source.toString());
    if (source.isLocalFile())
      addCandidate(source.toLocalFile());

    QString copyResult;
    for (const QString &cand : candidates) {
      QFile::remove(tmpPath);
      copyResult = QJniObject::callStaticObjectMethod(
          "org/notify/FreeKill/Helper",
          "CopyContentUri",
          "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;",
          QJniObject::fromString(cand).object<jstring>(),
          QJniObject::fromString(tmpPath).object<jstring>()).toString();
      if (copyResult.startsWith("OK|"))
        break;
    }

    if (copyResult.startsWith("OK|")) {
      const QStringList parts = copyResult.split('|');
      const QString androidMime = parts.size() > 1 ? parts[1] : QString();
      const QString displayName = parts.size() > 2 ? parts[2] : QString();

      QByteArray header;
      QFile tmpFile(tmpPath);
      if (tmpFile.open(QIODevice::ReadOnly)) {
        header = tmpFile.read(16384);
        tmpFile.close();
      }
      QString suffix = detectMediaSuffix(header, source, androidMime, displayName);
      if (suffix.isEmpty()) {
        qWarning() << "[importBackground] unrecognized media format. mime:" << androidMime
                   << "name:" << displayName << "source:" << source;
        QFile::remove(tmpPath);
        return {{}, QStringLiteral("无法识别格式(mime=%1, name=%2, head=%3)")
                        .arg(androidMime, displayName, QString::fromLatin1(header.left(12).toHex()))};
      }

      QString readyPath = tmpPath;
      if ((suffix == "heic" || suffix == "avif") &&
          !QImageReader::supportedImageFormats().contains(suffix.toLatin1())) {
        const QString jpgTmp = tmpPath + ".jpg";
        jboolean ok = QJniObject::callStaticMethod<jboolean>(
            "org/notify/FreeKill/Helper",
            "TranscodeImageToJpeg",
            "(Ljava/lang/String;Ljava/lang/String;)Z",
            QJniObject::fromString(tmpPath).object<jstring>(),
            QJniObject::fromString(jpgTmp).object<jstring>());
        if (ok && QFileInfo::exists(jpgTmp)) {
          QFile::remove(tmpPath);
          readyPath = jpgTmp;
          suffix = "jpg";
        } else {
          QFile::remove(jpgTmp);
        }
      }

      auto path = dir.filePath(key + "-0." + suffix);
      if (current.toLocalFile() == path)
        path = dir.filePath(key + "-1." + suffix);
      QFile::remove(path);
      if (!QFile::rename(readyPath, path)) {
        qWarning() << "[importBackground] rename failed:" << readyPath << "->" << path;
        QFile::remove(readyPath);
        return {{}, QStringLiteral("保存背景文件失败(rename)")};
      }
      return {QUrl::fromLocalFile(path).toString(QUrl::FullyEncoded), {}};
    }
    QFile::remove(tmpPath);
    androidCopyErr = copyResult.isEmpty() ? QStringLiteral("JNI调用返回空") : copyResult;
    qWarning() << "[importBackground] Android CopyContentUri failed:" << androidCopyErr
               << "source:" << source;
  }
#endif

  QFile input(source.isLocalFile() ? source.toLocalFile() : source.toString(QUrl::None));
  if (!input.open(QIODevice::ReadOnly)) {
    if (!source.isLocalFile()) {
      input.setFileName(source.toString(QUrl::FullyEncoded));
      if (!input.open(QIODevice::ReadOnly)) {
        input.setFileName(source.toString());
        if (!input.open(QIODevice::ReadOnly)) {
          qWarning() << "[importBackground] QFile open failed:" << source << input.errorString();
          const QString err = androidCopyErr.isEmpty()
              ? QStringLiteral("无法读取文件(%1)").arg(input.errorString())
              : QStringLiteral("%1 | QFile:%2").arg(androidCopyErr, input.errorString());
          return {{}, err};
        }
      }
    } else {
      qWarning() << "[importBackground] local QFile open failed:" << source << input.errorString();
      const QString err = androidCopyErr.isEmpty()
          ? QStringLiteral("无法读取本地文件(%1)").arg(input.errorString())
          : QStringLiteral("%1 | QFile:%2").arg(androidCopyErr, input.errorString());
      return {{}, err};
    }
  }

  // 部分文档提供者只支持顺序读取。首块既用于识别格式，也直接写入文件。
  const auto size = input.size();
  QByteArray buffer(256 * 1024, Qt::Uninitialized);
  auto n = input.read(buffer.data(), buffer.size());
  if (n <= 0) {
    qWarning() << "[importBackground] read failed or empty:" << source;
    return {{}, QStringLiteral("读取文件内容为空")};
  }
  const auto header = buffer.left(qMin<qint64>(n, 16384));
  const auto suffix = detectMediaSuffix(header, source);
  if (suffix.isEmpty()) {
    qWarning() << "[importBackground] unrecognized media format:" << source;
    return {{}, QStringLiteral("无法识别格式(head=%1)").arg(QString::fromLatin1(header.left(12).toHex()))};
  }

  // 交替写入两个位置，换同名文件时也会刷新，写入失败不影响正在使用的背景。
  auto path = dir.filePath(key + "-0." + suffix);
  if (current.toLocalFile() == path)
    path = dir.filePath(key + "-1." + suffix);

  QSaveFile output(path);
  if (!output.open(QIODevice::WriteOnly))
    return {{}, QStringLiteral("无法写入背景文件(%1)").arg(output.errorString())};
  while (n > 0) {
    if (output.write(buffer.constData(), n) != n)
      return {{}, QStringLiteral("写入背景数据中断")};
    n = input.read(buffer.data(), buffer.size());
  }
  if (n < 0 || output.pos() == 0 ||
      (source.isLocalFile() && size > 0 && output.pos() != size) || !output.commit())
    return {{}, QStringLiteral("提交背景文件失败")};
  return {QUrl::fromLocalFile(path).toString(QUrl::FullyEncoded), {}};
}

void QmlBackend::pickBackground(const QString &key, const QUrl &current,
                                const QStringList &filters) {
  // Qt Quick FileDialog 会对相册的 content:// 地址做本地文件存在性检查。
  // 直接接收系统选择器的 URL，不经过 QQmlFile::urlToLocalFileOrQrc。
  auto *dialog = new QFileDialog;
  dialog->setAttribute(Qt::WA_DeleteOnClose);
  dialog->setAttribute(Qt::WA_QuitOnClose, false);
  dialog->setAcceptMode(QFileDialog::AcceptOpen);
  dialog->setFileMode(QFileDialog::ExistingFile);
  dialog->setNameFilters(filters);
  // 平台回调和对话框确认都可能发出 urlSelected，同一次选择只导入一次。
  connect(dialog, &QFileDialog::urlSelected, this, [this, key, current](const QUrl &url) {
    importBackground(key, url, current);
  }, Qt::SingleShotConnection);
  connect(dialog, &QDialog::rejected, this, &QmlBackend::backgroundSelectionCanceled);
  dialog->open();
}

void QmlBackend::importBackground(const QString &key, const QUrl &source,
                                  const QUrl &current) {
  // 大视频放到工作线程复制，结果由常驻页面接收，关闭设置页不打断导入。
  auto watcher = new QFutureWatcher<BackgroundImportResult>(this);
  connect(watcher, &QFutureWatcher<BackgroundImportResult>::finished, this, [this, watcher, key] {
    const auto res = watcher->result();
    emit backgroundImported(key, res.url, res.error);
    watcher->deleteLater();
  });
  watcher->setFuture(QtConcurrent::run(copyBackground, key, source, current));
}

void QmlBackend::startServer(ushort port) {
  if (!ServerInstance) {
    Server *server = new Server(nullptr);

    if (!server->listen(QHostAddress::Any, port)) {
      server->deleteLater();
      emit notifyUI("ErrorMsg", tr("Cannot start server!"));
    }
  }
}

static ClientPlayer dummyPlayer(0, nullptr);

void QmlBackend::joinServer(QString address, ushort port) {
  if (ClientInstance != nullptr)
    return;

  auto future = QtConcurrent::run([] {
    QThread::currentThread()->setObjectName("Pool");

    auto ret = new Client;
    ret->moveToThread(qApp->thread());
    return ret;
  });
  QFutureWatcher<Client *> watcher;
  watcher.setFuture(future);

  QEventLoop loop;
  connect(&watcher, &QFutureWatcher<Client *>::finished, &loop, &QEventLoop::quit);
  loop.exec();

  auto client = future.result();
  client->setParent(this);
  connect(client, &Client::notifyUI, this, &QmlBackend::notifyUI);
  engine->rootContext()->setContextProperty("ClientInstance", client);
  engine->rootContext()->setContextProperty("Self", client->getSelf());
  connect(client, &Client::destroyed, this, [=, this] {
    engine->rootContext()->setContextProperty("Self", &dummyPlayer);
    engine->rootContext()->setContextProperty("ClientInstance", nullptr);
  });
  connect(client, &Client::error_message, this, [=, this](const QString &msg) {
    if (replayer) {
      emit replayerShutdown();
    }
    client->deleteLater();
    emit notifyUI("ErrorMsg", msg);
    emit notifyUI("BackToStart", "[]");
  });
  connect(client, &Client::self_changed, this, [=, this] {
    engine->rootContext()->setContextProperty("Self", client->getSelf());
  });
  connect(client, &Client::toast_message, this, &QmlBackend::showToast);

  /*
  QString addr = "127.0.0.1";
  ushort port = 9527u;

  if (address.contains(QChar(':'))) {
    QStringList texts = address.split(QChar(':'));
    addr = texts.value(0);
    port = texts.value(1).toUShort();
  } else {
    addr = address;
    // SRV解析查询
    QDnsLookup *dns = new QDnsLookup(QDnsLookup::SRV, "_freekill._tcp." + addr);
    QEventLoop eventLoop;
    // 阻塞的SRV解析查询回调
    connect(dns, &QDnsLookup::finished,[&eventLoop](void){
        eventLoop.quit();
    });
    dns->lookup();
    eventLoop.exec();
    if (dns->error() == QDnsLookup::NoError) { // SRV解析成功
      const auto records = dns->serviceRecords();
      const QDnsServiceRecord &record = records.first();
      QHostInfo host = QHostInfo::fromName(record.target());
      if (host.error() == QHostInfo::NoError) { // 主机解析成功
          addr = host.addresses().first().toString();
          port = record.port();
      }
    }
  }
  */

  client->connectToHost(address, port);
}

void QmlBackend::quitLobby(bool close) {
  if (ClientInstance)
    delete ClientInstance;
  // if (ServerInstance && close)
  //   ServerInstance->deleteLater();
}

QString QmlBackend::translate(const QString &src) {
  if (!ClientInstance)
    return src;

  auto L = ClientInstance->getLua();
  auto bytes = src.toUtf8();
  return L->call("Translate", { bytes }).toString();
}

QVariant QmlBackend::callLuaFunction(const QString &func_name,
                                    QVariantList params) {
  if (!ClientInstance) return QVariantMap();

  auto L = ClientInstance->getLua();
  return L->call(func_name, params);
}

QVariant QmlBackend::evalLuaExp(const QString &lua) {
  if (!ClientInstance) return QVariantMap();

  auto L = ClientInstance->getLua();
  return L->eval(lua);
}

static QString touchAndRead(const QString &fname, QString init_conf) {
  QFile conf(fname);
  if (!conf.exists()) {
    if (!conf.open(QIODevice::WriteOnly)) return init_conf;
    conf.write(init_conf.toUtf8());
    conf.close();
    return init_conf;
  }
  if (!conf.open(QIODevice::ReadOnly)) return init_conf;
  auto ret = conf.readAll();
  conf.close();
  return ret;
}

QString QmlBackend::getPublicServerList() {
  // TODO: Download new JSON via http
  return touchAndRead("server-list.json", "[]");
}

QString QmlBackend::loadConf() {
  return touchAndRead("freekill.client.config.json", "{}");
}

QString QmlBackend::loadTips() {
  return touchAndRead("waiting_tips.txt", "转啊~ 转啊~");
}

void QmlBackend::saveConf(const QString &conf) {
  QFile c("freekill.client.config.json");
  if (!c.open(QIODevice::WriteOnly)) return;
  c.write(conf.toUtf8());
  c.close();
}

namespace {

constexpr int kAssetIdleTimeoutMs = 30000;
constexpr int kAssetMaxRetries = 3;
constexpr int kAssetRetryDelaysMs[kAssetMaxRetries] = {1000, 2000, 4000};

QString assetDownloadTr(const char *text) {
  return QCoreApplication::translate("QmlBackend", text);
}

QString timeoutError() {
  return assetDownloadTr("Timeout: no data received for 30 seconds");
}

bool isSkinAssetPath(const QString &absPath) {
  const QString root = QDir::cleanPath(assetsRootPath()) + QLatin1Char('/');
  const QString normalized = QDir::cleanPath(absPath);
  if (!normalized.startsWith(root, Qt::CaseInsensitive)) return false;
  const QString relative = normalized.mid(root.size());
  return relative.startsWith(QStringLiteral("lunarltk/skel/"), Qt::CaseInsensitive)
      || relative.startsWith(QStringLiteral("lunarltk/skins/"), Qt::CaseInsensitive);
}

bool isRetryableServerStatus(int status) {
  switch (status) {
  case 408: // Request Timeout
  case 425: // Too Early
  case 429: // Too Many Requests
  case 500:
  case 502:
  case 503:
  case 504:
    return true;
  default:
    return false;
  }
}

bool isTransientNetworkError(QNetworkReply::NetworkError error) {
  switch (error) {
  case QNetworkReply::ConnectionRefusedError:
  case QNetworkReply::RemoteHostClosedError:
  case QNetworkReply::HostNotFoundError:
  case QNetworkReply::TimeoutError:
  case QNetworkReply::OperationCanceledError:
  case QNetworkReply::TemporaryNetworkFailureError:
  case QNetworkReply::NetworkSessionFailedError:
  case QNetworkReply::UnknownNetworkError:
  case QNetworkReply::ProxyConnectionRefusedError:
  case QNetworkReply::ProxyConnectionClosedError:
  case QNetworkReply::ProxyNotFoundError:
  case QNetworkReply::ProxyTimeoutError:
  case QNetworkReply::ContentReSendError:
    return true;
  default:
    return false;
  }
}

QString httpErrorText(int status, const QString &reason) {
  QString text = QStringLiteral("HTTP %1").arg(status);
  const QString trimmed = reason.trimmed();
  if (!trimmed.isEmpty()) text += QLatin1Char(' ') + trimmed;
  return text;
}

} // namespace

class AssetDownloadTask;

class AssetDownloadManager final : public QObject {
public:
  explicit AssetDownloadManager(QmlBackend *backend);
  ~AssetDownloadManager() override;

  void download(const QUrl &url, const QString &absPath,
                const QString &signalPath);
  void forget(const QString &absPath, AssetDownloadTask *task);

  QNetworkAccessManager *network() const { return m_network; }
  QmlBackend *backend() const { return m_backend; }

private:
  QmlBackend *m_backend;
  QNetworkAccessManager *m_network;
  QHash<QString, AssetDownloadTask *> m_tasks;
};

class AssetDownloadTask final : public QObject {
public:
  AssetDownloadTask(AssetDownloadManager *manager, const QUrl &url,
                    const QString &absPath, const QString &signalPath)
      : QObject(manager), m_manager(manager), m_url(url), m_absPath(absPath),
        m_signalPath(signalPath), m_idleTimer(new QTimer(this)),
        m_retryTimer(new QTimer(this)) {
    m_idleTimer->setSingleShot(true);
    m_retryTimer->setSingleShot(true);
    connect(m_idleTimer, &QTimer::timeout, this,
            &AssetDownloadTask::onIdleTimeout);
    connect(m_retryTimer, &QTimer::timeout, this,
            &AssetDownloadTask::startAttempt);
  }

  ~AssetDownloadTask() override { cancelSilently(); }

  void start() { startAttempt(); }

  // 用于管理器析构或正常收尾后的清理；不发送完成通知。
  void cancelSilently() {
    if (m_finished) return;
    m_finished = true;
    m_idleTimer->stop();
    m_retryTimer->stop();
    discardReply(true);
  }

private:
  void startAttempt() {
    if (m_finished) return;
    ++m_attempt;
    m_tlsFailed = false;

    QNetworkRequest request(m_url);
    request.setHeader(QNetworkRequest::UserAgentHeader,
                      QStringLiteral("FreeKill Asset Download"));
    request.setTransferTimeout(kAssetIdleTimeoutMs);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::NoLessSafeRedirectPolicy);
    if (isSkinAssetPath(m_absPath)) {
      // QNetworkRequest 的 HTTP/1.1 开关同时作用于 HTTPS，TLS 与证书校验保持不变。
      request.setAttribute(QNetworkRequest::Http2AllowedAttribute, false);
      request.setAttribute(QNetworkRequest::Http2CleartextAllowedAttribute, false);
    }

    QNetworkReply *reply = m_manager->network()->get(request);
    m_reply = reply;
    connect(reply, &QNetworkReply::metaDataChanged, this, [this, reply]() {
      if (!m_finished && m_reply == reply) resetIdleTimer();
    });
    connect(reply, &QNetworkReply::encrypted, this, [this, reply]() {
      if (!m_finished && m_reply == reply) resetIdleTimer();
    });
    connect(reply, &QNetworkReply::readyRead, this, [this, reply]() {
      if (!m_finished && m_reply == reply) resetIdleTimer();
    });
    connect(reply, &QNetworkReply::sslErrors, this, [this, reply](
                const QList<QSslError> &) {
      if (!m_finished && m_reply == reply) m_tlsFailed = true;
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
      onReplyFinished(reply);
    });

    if (reply->isFinished()) {
      onReplyFinished(reply);
      return;
    }
    resetIdleTimer();
  }

  void resetIdleTimer() {
    if (!m_finished && m_reply) m_idleTimer->start(kAssetIdleTimeoutMs);
  }

  void discardReply(bool abortRequest) {
    if (!m_reply) return;
    QNetworkReply *reply = m_reply.data();
    m_reply.clear();
    m_idleTimer->stop();
    QObject::disconnect(reply, nullptr, this, nullptr);
    if (abortRequest && reply->isRunning()) reply->abort();
    reply->deleteLater();
  }

  void onIdleTimeout() {
    if (m_finished || !m_reply) return;
    discardReply(true);
    handleFailure(timeoutError(), true);
  }

  QString saveReply(QNetworkReply *reply) {
    const QByteArray data = reply->readAll();
    const qint64 expected = static_cast<qint64>(data.size());
    if (expected <= 0) {
      return assetDownloadTr("Empty response");
    }
    const QByteArray encoding =
        reply->rawHeader("Content-Encoding").trimmed().toLower();
    if (encoding.isEmpty() || encoding == "identity") {
      const QVariant contentLengthAttr =
          reply->header(QNetworkRequest::ContentLengthHeader);
      bool hasContentLength = false;
      const qint64 contentLength = contentLengthAttr.toLongLong(&hasContentLength);
      if (hasContentLength && contentLength > 0 && expected != contentLength) {
        return assetDownloadTr("Incomplete download");
      }
    }
    if (!QDir().mkpath(QFileInfo(m_absPath).absolutePath())) {
      return assetDownloadTr("Failed to create directory");
    }

    QSaveFile file(m_absPath);
    if (!file.open(QIODevice::WriteOnly)) {
      const QString detail = file.errorString();
      return detail.isEmpty()
          ? assetDownloadTr("Failed to open file for writing")
          : assetDownloadTr("Failed to open file for writing") + ": " + detail;
    }

    qint64 written = 0;
    while (written < expected) {
      const qint64 n = file.write(data.constData() + written, expected - written);
      if (n <= 0) {
        file.cancelWriting();
        return assetDownloadTr("Failed to write file");
      }
      written += n;
    }
    if (written != expected) {
      file.cancelWriting();
      return assetDownloadTr("Failed to write file");
    }
    if (!file.commit()) {
      const QString detail = file.errorString();
      return detail.isEmpty()
          ? assetDownloadTr("Failed to save file")
          : assetDownloadTr("Failed to save file") + ": " + detail;
    }
    return QString();
  }

  void onReplyFinished(QNetworkReply *reply) {
    if (m_finished || m_reply != reply) return;
    m_idleTimer->stop();
    m_reply.clear();

    const auto error = reply->error();
    const int status = reply->attribute(
        QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const bool tlsFailed = m_tlsFailed || error == QNetworkReply::SslHandshakeFailedError;

    if (error == QNetworkReply::NoError && status < 400) {
      const QString writeError = saveReply(reply);
      reply->deleteLater();
      if (writeError.isEmpty()) finalize(true, QString());
      else finalize(false, writeError);
      return;
    }

    QString errorText;
    bool retryable = false;
    if (tlsFailed) {
      const QString detail = reply->errorString();
      errorText = assetDownloadTr("TLS verification failed");
      if (!detail.isEmpty()) errorText += ": " + detail;
    } else if (status >= 400) {
      const QString reason = reply->attribute(
          QNetworkRequest::HttpReasonPhraseAttribute).toString();
      errorText = httpErrorText(status, reason);
      retryable = isRetryableServerStatus(status);
    } else if (error == QNetworkReply::TimeoutError
               || error == QNetworkReply::OperationCanceledError) {
      errorText = timeoutError();
      retryable = true;
    } else {
      errorText = reply->errorString();
      if (errorText.isEmpty()) errorText = assetDownloadTr("Download failed");
      retryable = isTransientNetworkError(error);
    }

    reply->deleteLater();
    handleFailure(errorText, retryable);
  }

  void handleFailure(const QString &errorText, bool retryable) {
    if (m_finished) return;
    if (retryable && m_attempt <= kAssetMaxRetries) {
      m_retryTimer->start(kAssetRetryDelaysMs[m_attempt - 1]);
      return;
    }
    finalize(false, errorText);
  }

  void finalize(bool ok, const QString &errorText) {
    if (m_finished) return;
    m_finished = true;
    m_idleTimer->stop();
    m_retryTimer->stop();
    discardReply(true);
    m_manager->forget(m_absPath, this);
    if (QmlBackend *backend = m_manager->backend()) {
      emit backend->assetsDownloadFinished(ok, m_signalPath, errorText);
    }
    deleteLater();
  }

  AssetDownloadManager *m_manager;
  QUrl m_url;
  QString m_absPath;
  QString m_signalPath;
  QPointer<QNetworkReply> m_reply;
  QTimer *m_idleTimer;
  QTimer *m_retryTimer;
  int m_attempt = 0;
  bool m_finished = false;
  bool m_tlsFailed = false;
};

AssetDownloadManager::AssetDownloadManager(QmlBackend *backend)
    : QObject(backend), m_backend(backend),
      m_network(new QNetworkAccessManager(this)) {
  m_network->setTransferTimeout(kAssetIdleTimeoutMs);
}

AssetDownloadManager::~AssetDownloadManager() {
  const auto tasks = m_tasks;
  m_tasks.clear();
  for (AssetDownloadTask *task : tasks) {
    if (task) task->cancelSilently();
  }
}

void AssetDownloadManager::download(const QUrl &url, const QString &absPath,
                                    const QString &signalPath) {
  if (m_tasks.contains(absPath)) {
    qWarning() << "Download already active for:" << signalPath;
    return;
  }
  auto *task = new AssetDownloadTask(this, url, absPath, signalPath);
  m_tasks.insert(absPath, task);
  task->start();
}

void AssetDownloadManager::forget(const QString &absPath,
                                  AssetDownloadTask *task) {
  if (m_tasks.value(absPath) == task) m_tasks.remove(absPath);
}

void QmlBackend::downloadFileToAssets(const QString &url,
                                      const QString &path) {
  const QString abs = resolveAssetsPath(path);
  if (abs.isEmpty()) {
    qWarning() << "Assets path out of bounds:" << path;
    emit assetsDownloadFinished(false, path, tr("Invalid path"));
    return;
  }

  if (!m_assetDownloads) m_assetDownloads = new AssetDownloadManager(this);
  m_assetDownloads->download(QUrl(url), abs, path);
}

// 静默 FFmpeg 刷屏的日志（仅保留 error 级别）
static void silenceFfmpegLogs() {
  // AV_LOG_ERROR = 16，屏蔽 warning/info/debug
  const QStringList candidates = {
#ifdef Q_OS_WIN
    QStringLiteral("avutil-59"), QStringLiteral("avutil-58"),
    QStringLiteral("avutil-57"),
#else
    QStringLiteral("avutil"),
#endif
  };
  for (const auto &name : candidates) {
    QLibrary lib(name);
    if (!lib.load()) continue;
    using AvLogSetLevel = void (*)(int);
    auto setLevel =
        reinterpret_cast<AvLogSetLevel>(lib.resolve("av_log_set_level"));
    if (setLevel) {
      setLevel(16);
      return;
    }
  }
}

// 音频播放池大小
static constexpr int kSoundPoolSize = 12;

void QmlBackend::playSound(const QString &name, int index) {
  QString fname(name);
  if (index == -1) {
    int i = 1;
    while (true) {
      if (!QFile::exists(name + QString::number(i) + ".mp3")) {
        i--;
        break;
      }
      i++;
    }

    index = i == 0 ? 0 : (QRandomGenerator::global()->generate()) % i + 1;
  }
  if (index != 0)
    fname = fname + QString::number(index) + ".mp3";
  else
    fname = fname + ".mp3";

  if (!QFile::exists(fname))
    return;

#ifdef Q_OS_ANDROID
  QJniObject::callStaticMethod<void>("org/notify/FreeKill/Helper", "PlaySound",
      "(Ljava/lang/String;F)V", QJniObject::fromString(fname).object<jstring>(),
      (float)(m_volume / 100));
#else
  // 用 SoLoud 播放（dr_mp3 解 mp3 / wav），低延迟、支持并发、无 Qt ffmpeg 解码开销。
  SoloudPlayer::init();
  SoloudPlayer::playFile(fname, float(m_volume / 100.0));
#endif
}

void QmlBackend::copyToClipboard(const QString &s) {
  QGuiApplication::clipboard()->setText(s);
}

QString QmlBackend::readClipboard() {
  return QGuiApplication::clipboard()->text();
}

void QmlBackend::detectServer() {
  static const char *ask_str = "fkDetectServer";
  udpSocket->writeDatagram(ask_str,
      strlen(ask_str),
      QHostAddress::Broadcast,
      9527);
}

void QmlBackend::getServerInfo(const QString &address, ushort port) {
  QString addr = address;
  // ushort port = 9527u;
  static const char *ask_str = "fkGetDetail,";

  QByteArray ask(ask_str);
  ask.append(address.toLatin1());
  ask.append(QString(",%1").arg(port).toUtf8());

  if (QHostAddress(addr).isNull()) { // 不是ip？考虑解析域名
    QHostInfo::lookupHost(addr, this, [=, this](const QHostInfo &host) {
      if (host.error() == QHostInfo::NoError) {
        udpSocket->writeDatagram(ask, ask.size(),
            host.addresses().first(), port);
      }
      else if (host.error() == QHostInfo::HostNotFound
        && !address.contains(QChar(':'))){ // 直接解析主机失败，尝试获取其SRV记录
        QDnsLookup* dns = new QDnsLookup(QDnsLookup::SRV, "_freekill._tcp." + addr);
        // SRV解析回调
        connect(dns, &QDnsLookup::finished, this, [=, this]() {
          if (dns->error() != QDnsLookup::NoError) {
            return;
          }
          // SRV解析成功，再次进行解析主机
          const auto records = dns->serviceRecords();
          if (records.isEmpty()) {
            return;
          }
          const QDnsServiceRecord &record = records.first();
          // 获取到真实端口
          QHostInfo::lookupHost(record.target(), [=, this](const QHostInfo &host) {
            if (host.error() == QHostInfo::NoError) {
              // 获取到真实地址
              udpSocket->writeDatagram(ask, ask.size(),
                host.addresses().first(), record.port());
            }
          });
        });
        // SRV解析查询
        dns->lookup();
      }
    });
  } else {
    udpSocket->writeDatagram(ask, ask.size(),
        QHostAddress(addr), port);
  }
}

void QmlBackend::readPendingDatagrams() {
  while (udpSocket->hasPendingDatagrams()) {
    QNetworkDatagram datagram = udpSocket->receiveDatagram();
    if (datagram.isValid()) {
      auto data = datagram.data();
      auto addr = datagram.senderAddress();
      // auto port = datagram.senderPort();

      if (data == "me") {
        emit notifyUI("ServerDetected", addr.toString());
      } else {
        auto arr = QJsonDocument::fromJson(data).array();
        emit notifyUI("GetServerDetail", JsonArray2Bytes(arr));
      }
    }
  }
}

void QmlBackend::showDialog(const QString &type, const QString &text, const QString &orig) {
  //static const QString title = tr("FreeKill") + " v" + FK_VERSION;
  QMessageBox *box = nullptr;
  if (type == "critical") {
    box = new QMessageBox(QMessageBox::Critical, text, text, QMessageBox::Ok);
    connect(box, &QMessageBox::buttonClicked, box, &QObject::deleteLater);
  } else if (type == "info") {
    box = new QMessageBox(QMessageBox::Information, text, text, QMessageBox::Ok);
    connect(box, &QMessageBox::buttonClicked, box, &QObject::deleteLater);
  } else if (type == "warning") {
    box = new QMessageBox(QMessageBox::Warning, text, text, QMessageBox::Ok);
    connect(box, &QMessageBox::buttonClicked, box, &QObject::deleteLater);
  }

  if (box) {
    if (!orig.isEmpty()) {
      auto bytes = orig.toLocal8Bit().prepend("help: ");
      if (tr(bytes) != bytes) box->setInformativeText(tr(bytes));
    }
    box->setWindowModality(Qt::NonModal);
    box->show();
  }
}

void QmlBackend::askFixResource() {
#if defined(Q_OS_ANDROID) || defined(Q_OS_LINUX)
  auto box = new QMessageBox(QMessageBox::Question, tr("fix resource"),
      tr("help: fix resource"), QMessageBox::Ok | QMessageBox::Cancel);
  connect(box, &QMessageBox::accepted, box, []() {
      QFile::remove("fk_ver"); qApp->exit(); });
  connect(box, &QMessageBox::finished, box, &QObject::deleteLater);
  box->setWindowModality(Qt::NonModal);
  box->show();
#endif
}

void QmlBackend::removeRecord(const QString &fname) {
  QFile::remove("recording/" + fname);
}

void QmlBackend::playRecord(const QString &fname) {
  auto replayer = new Replayer(this, fname);
  setReplayer(replayer);
  connect(replayer, &Replayer::destroyed, this, [=, this] {
    setReplayer(nullptr);
  });
  replayer->start();
}

void QmlBackend::playBlobRecord(int id) {
  auto replayer = new Replayer(this, id);
  setReplayer(replayer);
  connect(replayer, &Replayer::destroyed, this, [=, this] {
    setReplayer(nullptr);
  });
  replayer->start();
}

QString QmlBackend::saveBlobRecordToFile(int id) {
  auto result = ClientInstance->database().select(QString(
    "SELECT hex(recording) as r FROM myGameRecordings WHERE id = %1;").arg(id));
  auto raw = QByteArray::fromHex(result[0]["r"].toLatin1());
  auto data = qUncompress(raw);
  auto arr = QCborValue::fromCbor(data).toArray();
  auto fileName = arr[1].toByteArray();
  ClientInstance->saveRecord(data, fileName);
  return fileName;
}

void QmlBackend::reviewGameOverScene(int id) {
  auto result = ClientInstance->database().select(QString(
    "SELECT hex(room_data) as r FROM myGameRoomData WHERE id = %1;").arg(id));
  auto raw = QByteArray::fromHex(result[0]["r"].toLatin1());
  auto data = qUncompress(raw);
  ClientInstance->callLua("Observe", data);
}

Replayer *QmlBackend::getReplayer() const {
  return replayer;
}

void QmlBackend::setReplayer(Replayer *rep) {
  auto r = replayer;
  if (r) {
    r->disconnect(this);
    disconnect(r);
  }
  replayer = rep;
  if (rep) {
    connect(rep, &Replayer::duration_set, this, [this](int sec) {
        this->notifyUI("ReplayerDurationSet", QString::number(sec));
        });
    connect(rep, &Replayer::elasped, this, [this](int sec) {
        this->notifyUI("ReplayerElapsedChange", QString::number(sec));
        });
    connect(rep, &Replayer::speed_changed, this, [this](qreal speed) {
        this->notifyUI("ReplayerSpeedChange", QString::number(speed));
        });
    connect(this, &QmlBackend::replayerToggle, rep, &Replayer::toggle);
    connect(this, &QmlBackend::replayerSlowDown, rep, &Replayer::slowDown);
    connect(this, &QmlBackend::replayerSpeedUp, rep, &Replayer::speedUp);
    connect(this, &QmlBackend::replayerUniform, rep, &Replayer::uniform);
    connect(this, &QmlBackend::replayerShutdown, rep, &Replayer::shutdown);
  }
}

void QmlBackend::controlReplayer(QString type) {
  if (type == "toggle") {
    emit replayerToggle();
  } else if (type == "speedup") {
    emit replayerSpeedUp();
  } else if (type == "slowdown") {
    emit replayerSlowDown();
  } else if (type == "uniform") {
    emit replayerUniform();
  } else if (type == "shutdown") {
    emit replayerShutdown();
  }
}

QJsonObject QmlBackend::getRequestData() const {
  auto obj = QJsonObject();
  auto router = ClientInstance->getRouter();
  obj["id"] = router->getRequestId();
  obj["timeout"] = router->getTimeout();
  auto timestamp = router->getRequestTimestamp();
  // 因为timestamp是服务器发来的时间，如果自己比服务器的时钟快的话，那么就得加上这个差值才行
  timestamp += ClientInstance->getServerLag();
  obj["timestamp"] = timestamp;
  return obj;
}

#endif
