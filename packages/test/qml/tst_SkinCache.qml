// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import LunarLtk
import LunarLtk.Pages

Item {
  width: 1200
  height: 540

  QtObject {
    id: network
    property var files: ({})
    property var requests: []
    signal assetsDownloadFinished(bool ok, string path, string error)
    function existsInAssets(path) { return path in files; }
    function readFileFromAssets(path) { return files[path]; }
    function writeFileToAssets(path, text) { files[path] = text; return true; }
    function downloadFileToAssets(url, dest) { requests.push({url, dest}); }
    function finish(ok, index = 0) {
      const job = requests.splice(index, 1)[0];
      if (ok) files[job.dest] = "data";
      assetsDownloadFinished(ok, job.dest, ok ? "" : "network error");
    }
  }

  SkinSetting {
    id: page
    anchors.fill: parent
    skins: []
  }

  TestCase {
    name: "SkinCache"
    when: windowShown

    function skin(revision) {
      return { name: "示例", is_skel: true, path: "https://example.invalid/skin/",
        files: ["body.atlas", "body.skel", "body.png"], body: "body", revision }
    }

    function init() {
      SkinCache.backend = network;
      network.files = {};
      network.requests = [];
      page.skins = [];
      page.maxConcurrent = 5;
    }

    function test_literalFileNames() {
      const s = skin(3);
      s.files = ["BeiJing#1.skel", "XingXiang#1.atlas", "XingXiang#12.png"];
      const dir = SkinCache.directory(s);
      network.files[dir + "BeiJing"] = "old";
      network.files[dir + "XingXiang"] = "old";
      compare(SkinCache.missing(s), s.files);
      for (const file of s.files) {
        SkinCache.request(s, file);
        compare(network.requests.length, 1);
        compare(network.requests[0].url, s.path + file.replace("#", "%23") + "?revision=3");
        compare(network.requests[0].dest, dir + file);
        network.finish(true);
      }
      compare(SkinCache.missing(s, true).length, 0);
      compare(SkinCache.encodePath("sub/20%#1.png"), "sub/20%25%231.png");
    }

    function test_optionalLayers() {
      const s = skin(1);
      s.path = "packages/local/";
      const bodyOnly = Ltk.resolveSkeletonSkin(s);
      compare(bodyOnly.atlasBgFile, "");
      compare(bodyOnly.skelBgFile, "");
      compare(bodyOnly.atlasFrontFile, "");
      compare(bodyOnly.skelFrontFile, "");
      s.bg = "bg";
      s.front = "front";
      s.files.push("bg.atlas", "bg.json", "front.atlas", "front.skel");
      const layered = Ltk.resolveSkeletonSkin(s);
      compare(layered.atlasBgFile, "bg.atlas");
      compare(layered.skelBgFile, "bg.json");
      compare(layered.atlasFrontFile, "front.atlas");
      compare(layered.skelFrontFile, "front.skel");
    }

    function test_batch() {
      const s = skin(undefined);
      const dir = SkinCache.directory(s);
      compare(dir, "lunarltk/skel/" + Ltk.urlToBase62(s.path) + "/");
      compare(page.getUnsolvedSkins([s]).length, 1);
      compare(page.getUnsolvedSkins([{path: "packages/local/"}]).length, 0);
      network.files[dir + "body.png"] = "old";
      page.skins = [s, Object.assign({}, s, {name: "共享素材"})];
      page.maxConcurrent = 1;
      page.startDownloadArray();
      compare(page.downloadPool.length, 2);
      compare(network.requests.length, 1);
      network.assetsDownloadFinished(true, "other/file", "");
      compare(page.activeCount, 1);
      page.pause = true;
      network.finish(true);
      compare(network.requests.length, 0);
      page.pause = false;
      page.continueDownload();
      network.finish(false);
      compare(page.skinProgress.filter(p => p.errors.length > 0).length, 2);
      compare(SkinCache.missing(s).join(), "body.skel");
      page.startDownloadArray();
      compare(network.requests.length, 1);
      network.finish(true);
      compare(page.unsolvedSkins.length, 0);
      compare(network.files[dir + "body.png"], "old");
      page.startDownloadArray();
      compare(page.currentDownloadArr.length, 0);
    }

    function test_groupedProgress() {
      const first = skin(2);
      const second = skin(1);
      second.name = "春朝凤仪";
      second.path += "second/";
      network.files[SkinCache.directory(first) + "body.png"] = "cached";
      page.skins = [first, second];
      const log = findChild(page, "skinDownloadLog");
      verify(log !== null);
      const start = log.count;
      page.startDownloadArray();
      compare(log.count, start + 3); // 开始提示和两套皮肤
      const row = i => log.model.get(start + 1 + i).logText;
      verify(row(0).includes(first.name) && row(0).includes("1 / 3"));
      verify(row(1).includes(second.name) && !row(1).includes("https://"));
      network.finish(true, 4);
      network.finish(true, 2);
      compare(page.readySkinCount, 0);
      verify(row(1).includes("2 / 3"));
      network.finish(true, 2);
      compare(page.readySkinCount, 1);
      compare(page.completedSkins, 1);
      network.finish(false);
      network.finish(true);
      compare(log.count, start + 4); // 只追加一条汇总
      verify(row(0).includes("body.atlas") && row(0).includes("2 / 3"));
      verify(row(1).includes("3 / 3"));
      compare(page.readySkinCount, 1);
      page.startDownloadArray();
      compare(network.requests.length, 1);
      network.finish(true);
      compare(page.readySkinCount, 2);
    }

    function test_previewDuringPause() {
      const s = skin(2);
      page.skins = [s];
      page.maxConcurrent = 2;
      const log = findChild(page, "skinDownloadLog");
      const start = log.count;
      page.startDownloadArray();
      page.pause = true;
      network.finish(true);
      network.finish(true);
      compare(network.requests.length, 0);
      compare(log.count, start + 2);
      verify(log.model.get(start + 1).logText.includes("2 / 3"));
      Ltk.resolveSkeletonSkin(s);
      network.finish(true);
      page.pause = false;
      page.continueDownload();
      compare(network.requests.length, 0);
      compare(page.readySkinCount, 1);
      compare(log.count, start + 3);
      verify(log.model.get(start + 1).logText.includes("3 / 3"));
    }

    function test_revision() {
      const s = skin(2);
      const old = SkinCache.directory(s, 1);
      const next = SkinCache.directory(s);
      for (const f of s.files) network.files[old + f] = "old";
      verify(next !== old);
      compare(page.getUnsolvedSkins([s]).length, 1);
      verify(Ltk.resolveSkeletonSkin(s).path.endsWith(old));
      verify(Ltk.resolveSkeletonSkin(s).path.endsWith(old));
      page.skins = [s];
      page.startDownloadArray();
      compare(network.requests.length, 3);
      verify(network.requests.every(job => job.url.endsWith("?revision=2")));
      network.finish(true);
      network.finish(true);
      network.finish(false);
      verify(!network.existsInAssets(SkinCache.marker(s)));
      const fallback = Ltk.resolveSkeletonSkin(s);
      verify(fallback.path.endsWith(old));
      compare(fallback.pendingDirectory, next);
      // 预览沿用旧版，不自动重发最终失败的请求。手动重试仅补缺失文件。
      compare(network.requests.length, 0);
      verify(SkinCache.hasFailed(s));
      page.startDownloadArray();
      compare(network.requests.length, 1);
      network.finish(true);
      verify(Ltk.resolveSkeletonSkin(s).path.endsWith(next));
      compare(network.files[old + "body.png"], "old");
      compare(SkinCache.missing(s).length, 0);
      compare(network.requests.length, 0);
      const newer = skin(3);
      verify(Ltk.resolveSkeletonSkin(newer).path.endsWith(next));
      while (network.requests.length) network.finish(true);
      verify(Ltk.resolveSkeletonSkin(newer).path.endsWith(SkinCache.directory(newer)));
    }

    function test_incomplete() {
      const s = skin(2);
      network.files[SkinCache.directory(s, 1) + "body.png"] = "old";
      network.files[SkinCache.directory(s) + "body.atlas"] = "new";
      compare(Ltk.resolveSkeletonSkin(s), undefined);
      compare(network.requests.length, 2);
      network.finish(true);
      compare(Ltk.resolveSkeletonSkin(s), undefined);
      network.finish(true);
      verify(Ltk.resolveSkeletonSkin(s).path.endsWith(SkinCache.directory(s)));
    }

    function test_missingAfterSuccess() {
      const s = skin(2);
      page.skins = [s];
      page.startDownloadArray();
      network.finish(true);
      network.finish(true);
      const job = network.requests.shift();
      network.assetsDownloadFinished(true, job.dest, "");
      compare(page.skinProgress[0].errors.length, 1);
      compare(page.unsolvedSkins.length, 1);
      verify(!network.existsInAssets(SkinCache.marker(s)));
      page.startDownloadArray();
      compare(network.requests.length, 1);
      network.finish(true);
      compare(page.unsolvedSkins.length, 0);
    }
  }
}
