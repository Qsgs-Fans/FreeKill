// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

QtObject {
  id: packs
  property var backend: typeof Backend !== "undefined" ? Backend : null
  property bool android: Cpp.os === "Android"
  readonly property string folder: "resource_pak/"
  property var imported: null
  property string importing: ""
  property string pending: ""
  property int copied: 0
  property var queue: []
  signal finished(string name, string error)

  function validName(name) {
    return !!name && name !== "." && name !== ".." && !/[\\/\x00]/.test(name);
  }

  // 只认完整导入的目录，避免中断时覆盖同名的手动安装包。
  function importedNames() {
    if (!android) return [];
    if (imported === null) {
      imported = backend.ls("assets/" + folder).filter(name =>
        validName(name) && backend.existsInAssets(folder + name + "/.ready"));
    }
    return imported;
  }

  function scan() {
    const url = Cpp.path + "/" + folder;
    const names = new Set();
    // 原生接口已确认是目录。不能再用故障时返回 false 的 Qt isDir 二次过滤。
    const hasNativeScan = android && typeof backend.resourcePackDirectories === "function";
    if (hasNativeScan) {
      for (const name of backend.resourcePackDirectories())
        if (validName(name)) names.add(name);
    }

    // 兼容旧 APK 与桌面端。沿用 0.5.27 的绝对地址，并保留原始文件名。
    const plain = Fs.convertUrlToPath(url);
    for (const root of names.size ? [] : [url, folder, plain]) {
      const entries = backend.ls(root);
      for (const name of entries) {
        if (!validName(name) || names.has(name)) continue;
        if (backend.isDir(url + encodeURIComponent(name)) || backend.isDir(folder + name)
            || backend.isDir(plain + name))
          names.add(name);
      }
      if (names.size) break;
    }

    imported = null;
    for (const name of importedNames()) names.add(name);
    // 从文件管理器切回时，之前不存在的皮肤或音频可能已复制完成。
    if (android) {
      if (!names.size)
        console.info("[ResourcePacks] no visible folders in", url, "nativeScan:", hasNativeScan);
      const importedUrl = Cpp.path + "/assets/" + folder;
      for (const key of Object.keys(Fs.existsCache)) {
        if (key.startsWith(url) || key.startsWith(importedUrl)) delete Fs.existsCache[key];
      }
    }
    return Array.from(names);
  }

  function rootFor(name) {
    return android && importedNames().includes(name) ? "assets/" + folder : folder;
  }

  function urlFor(name) {
    return Cpp.path + "/" + rootFor(name) + encodeURIComponent(name);
  }

  function pathFor(name) {
    return "./" + rootFor(name) + name;
  }

  // 包一层 file:，让旧版 QUrl::path 和新版 toLocalFile 都把完整的
  // content URI 交给 Qt Android 文件引擎，保留文档 ID 中的 %2F。
  function documentUrl(uri) {
    return "file:" + uri.replace(/%/g, "%25");
  }

  // 系统文件选择器的本机存储提供者用「卷名:相对路径」作为文档 ID。
  // 其他提供者的 ID 不一定能拼接，不能把它们当成本机路径。
  function importFolder(selection) {
    if (!android || importing) return;
    const match = /^content:\/\/com\.android\.externalstorage\.documents\/tree\/([^/]+)\/?$/.exec(String(selection));
    let tree = "";
    try {
      if (match) tree = decodeURIComponent(match[1]);
    } catch (e) {}
    const relative = tree.slice(tree.indexOf(":") + 1);
    const name = relative.slice(relative.lastIndexOf("/") + 1);
    if (!/^[^:/]+:.+/.test(tree) || relative.split("/").some(part => !validName(part)))
      return finished("", "请从手机存储的 Download 目录选择已解压的资源包文件夹");
    if (importedNames().includes(name))
      return finished("", "已导入同名资源包，请先给新文件夹改名");

    const base = "content://com.android.externalstorage.documents/tree/"
      + encodeURIComponent(tree) + "/document/";
    const source = base + encodeURIComponent(tree);
    const entries = backend.ls(documentUrl(source));
    const dirs = ["packages", "image", "audio"].filter(dir =>
      entries.includes(dir) && backend.isDir(documentUrl(source + "%2F" + dir)));
    if (!dirs.length)
      return finished("", "无法读取资源包，请选择直接含 packages、image 或 audio 的文件夹");

    importing = name;
    copied = 0;
    queue = dirs.map(dir => ({ uri: source + "%2F" + dir, path: dir, directory: true }));
    if (entries.includes("icon.png"))
      queue.unshift({ uri: source + "%2Ficon.png", path: "icon.png" });
    Qt.callLater(copyNext);
  }

  function stop(error) {
    const name = importing;
    importing = "";
    pending = "";
    queue = [];
    if (!error) imported = null;
    finished(name, error);
  }

  function copyNext() {
    if (!importing) return;
    const dest = folder + importing + "/";
    if (!queue.length) {
      if (!copied) return stop("资源包中没有可读取的图片、视频或音频");
      if (!backend.writeFileToAssets(dest + ".ready", "1"))
        return stop("无法保存资源包，请检查剩余空间");
      return stop("");
    }
    const item = queue.pop();
    if (item.directory) {
      for (const child of backend.ls(documentUrl(item.uri))) {
        if (!validName(child)) return stop("文件名无效，导入已停止");
        const uri = item.uri + "%2F" + encodeURIComponent(child);
        const directory = backend.isDir(documentUrl(uri));
        if (directory || /\.(png|jpe?g|gif|webp|bmp|svg|avif|ico|mp3|wav|ogg|mp4|webm)$/i.test(child))
          queue.push({ uri, path: item.path + "/" + child, directory });
      }
      Qt.callLater(copyNext);
      return;
    }
    if (item.path === "icon.png" && !copied) return stop("资源包中没有可读取的图片、视频或音频");
    pending = dest + item.path;
    backend.downloadFileToAssets(documentUrl(item.uri), pending);
  }

  readonly property Connections transfer: Connections {
    target: packs.backend
    function onAssetsDownloadFinished(ok, path, error) {
      if (!packs.pending || path !== packs.pending) return;
      if (!ok) return packs.stop("导入失败，" + path + " " + error);
      packs.pending = "";
      packs.copied++;
      Qt.callLater(packs.copyNext);
    }
  }
}
