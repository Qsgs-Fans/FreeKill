import QtQuick
import QtMultimedia
import Spine

import Fk

import LunarLtk

pragma ComponentBehavior: Bound

Item {
  id: root
  property string general: ""
  property string skinName: ""
  property bool enabledShown: false
  readonly property bool isSkeleton: Ltk.isSkeletonSkin(general, skinName)
  readonly property string source:  {
    if (general && !skinName) return SkinBank.getGeneralPicture(general);
    return Ltk.getFullSkinPath(general, skinName);
  }
  property int _skelRefreshTick: 0
  readonly property var skelData: {
    const _r = _skelRefreshTick;
    if (!isSkeleton) {
      refreshSkelSkinTimer.stop();
      return undefined;
    }
    const data = Ltk.getSkeletonSkinData(general, skinName)
    if (!data) {
      const skin = Ltk.getSkinByName(general, skinName);
      if (skin && SkinCache.hasPending(skin) && !SkinCache.hasFailed(skin)) {
        refreshSkelSkinTimer.restart();
      } else {
        refreshSkelSkinTimer.stop();
      }
    } else {
      refreshSkelSkinTimer.stop();
    }
    return data
  }
  property bool hasDeputy: false //是否使用dual这个功能还是相信后人智慧吧
  clip: true
  function playAction(action) {
    return skeletonLayers.itemAt(0)?.playAction(action) ?? false;
  }

  Connections {
    target: SkinCache
    function onSkeletonReady(directory) {
      if (!root.isSkeleton) return;
      if (root.skelData?.pendingDirectory === directory) {
        root._skelRefreshTick++;
        return;
      }
      if (!root.skelData) {
        const skin = Ltk.getSkinByName(root.general, root.skinName);
        if (skin && SkinCache.directory(skin) === directory) {
          root._skelRefreshTick++;
        }
      }
    }
  }

  Timer {
    id: refreshSkelSkinTimer
    interval: 1000
    repeat: false
    running: false

    onTriggered: {
      root._skelRefreshTick++; // 强制重新解析骨骼缓存
    }
  }

  readonly property bool hasActiveSkin: !!root.general && !!root.skinName && root.skinName !== "-"
    && !!Ltk.getSkinByName(root.general, root.skinName)
  readonly property bool showWhiteBackdrop: root.hasActiveSkin
    && (!root.isSkeleton || (skeletonLayers.count > 0 && !!skeletonLayers.itemAt(0)?.bodyReady))

  // 白底层：位于原画层上方、皮肤层下方，仅在已换肤（且骨骼皮肤就绪）时显示，避免无背景皮肤透出原画
  Image {
    id: whiteBackdrop
    anchors.fill: parent
    fillMode: Image.PreserveAspectCrop
    source: Qt.resolvedUrl("skin_white_bg.png")
    visible: root.showWhiteBackdrop
    smooth: false
  }

  Loader {
    anchors.fill: parent
    sourceComponent: {
      if (root.isSkeleton) {
        return skeletonLayers.count && skeletonLayers.itemAt(0)?.bodyReady ? null : staticImg;
      } else if (root.source.endsWith(".gif")) {
        return animated;
      } else if (root.source.endsWith(".mp4")) {
        return videoImg;
      } else {
        return staticImg;
      }
    }
  }

  // Updating either file path on a running Spine item would briefly pair
  // the old skin's files with the new skin's files.
  Repeater {
    id: skeletonLayers
    model: root.skelData ? [root.skelData] : []
    delegate: skeletonAnim
  }

  Component {
    id: staticImg
    Image {
      anchors.fill: parent
      fillMode: Image.PreserveAspectCrop
      source: root.isSkeleton ? SkinBank.getGeneralPicture(root.general) : root.source
      smooth: true

    }
  }

  Component {
    id: animated
    AnimatedImage {
      anchors.fill: parent
      fillMode: Image.PreserveAspectCrop
      source: root.source
      playing: true
    }
  }

  Component {
    id: videoImg
    Video {
      id: videoPlayer
      anchors.fill: parent
      source: root.source
      loops: MediaPlayer.Infinite
      fillMode: Image.PreserveAspectCrop
      muted: true

      Component.onCompleted: play()
      Component.onDestruction: {
        videoPlayer.stop();
        videoPlayer.source = "";
      }
      onSourceChanged: {
        if (source !== "") {
          play();
        }
      }
    }
  }

  Component {
    id: skeletonAnim
    Item {
      id: skelHost
      required property var modelData
      readonly property var skin: modelData
      readonly property bool bodyReady: skel.loadOk && _skeletonsStarted
      visible: bodyReady
      // 编码文件名中的 URL 保留字符（如 '#'、'?'、'%'），避免 QML 转 QUrl 时截断路径
      function fileUrl(file) {
        if (!file) return ""
        return skin.path + SkinCache.encodePath(file)
      }
      function extraSkeletonFile(name) {
        return fileUrl(skin.extraFiles?.[name] ?? name + skin.skelType)
      }
      function layerZ(name) {
        const order = skin.layerOrder
        // Repeater may expose the order as a QVariantList rather than a JS Array.
        if (!order) return 0
        for (let i = 0; i < order.length; ++i) {
          if (order[i] === name) return order.length - i
        }
        return 0
      }
      function extraLayer(name, role) {
        const settings = skin.layerSettings?.[name]
        if (!settings) return skin
        const layer = Object.assign({}, skin)
        for (const action of ["normal", "shown", "attack", "skill", "hurt", "kill"]) {
          const key = role + action[0].toUpperCase() + action.slice(1) + "Anim"
          layer[key] = settings[action + "_anim"] ?? skin[key]
        }
        layer[role + "XOffset"] = settings.x_offset ?? skin[role + "XOffset"]
        layer[role + "YOffset"] = settings.y_offset ?? skin[role + "YOffset"]
        layer[role + "Scale"] = settings.scale ?? skin[role + "Scale"]
        layer[role + "Rotation"] = settings.rotation ?? settings[role + "_rotation"] ?? skin[role + "Rotation"] ?? 0
        return layer
      }
      readonly property bool hasBgSkeleton: !skin.staticBg && !!skin.atlasBgFile
      anchors.fill: parent

      // —— 骨骼同步播放协调（等待真正加载完成 / 失败即跳过） ——
      // 先统计本皮肤应有的骨架层数量（bg / extraBg / body / front / extraFront；
      // bg、front 可能不存在，extra 数量可变），与下方实际创建逻辑保持一致。
      // 每层骨架在 Component.onCompleted 时注册到队列；但 QML 的 onCompleted 只
      // 代表组件树创建完成，骨架数据（PNG/JSON）是 C++ 异步加载的，二者并不同步。
      // 因此监听每层的 skeletonLoadFinished：只有“所有层都已给出加载结论（成功
      // loaded，或失败）”就统一播放——成功的层一起 setAnimation 起播，失败的层
      // 直接跳过。这样既保证各层真正同一时刻起播，又不会因个别坏层（文件缺失/
      // 版本不支持）而卡住整个皮肤等待。
      property var _skeletonQueue: []     // 元素：{ comp, shown, normal, done, ok }
      property var _layers: []
      property bool _skeletonsStarted: false
      property int _expectedCount: (function() {
        let n = 0
        if (skelHost.hasBgSkeleton) ++n                                 // 背景骨骼
        n += (skelHost.skin.extraBg ? skelHost.skin.extraBg.length : 0) // 额外背景
        ++n                                                             // 身体
        n += skelHost.skin.extraBody?.length ?? 0
        if (skelHost.skin.atlasFrontFile) ++n                           // 前景
        n += (skelHost.skin.extraFront ? skelHost.skin.extraFront.length : 0) // 额外前景
        return n
      })()

      function _registerSkeleton(comp, shown, normal) {
        skelHost._layers.push(comp)
        if (skelHost._skeletonsStarted) {
          // 统一播放后才完成注册（如模型动态增删）的层：立即单独起播
          skelHost._playOne(comp, shown, normal)
          return
        }
        const entry = { comp, shown, normal, done: comp.loadConcluded, ok: comp.loadOk }
        skelHost._skeletonQueue.push(entry)
        // 有新骨架注册 → 重置收集窗口（容纳 Loader/Repeater 内容稍晚注册）
        skeletonCollectTimer.restart()
        if (entry.done) {
          // 注册前已给出加载结论（极快完成或已失败）
          skelHost._maybeStartSkeletons()
          return
        }
        // 等待该层给出加载结论：成功(ok=true) 或失败(ok=false) 都算“结束”。
        // wrapper 缓存 loadConcluded/loadOk，这里用信号推进协调器。
        comp.skeletonLoadFinished.connect(function(ok) {
          entry.done = true
          entry.ok = !!ok
          skelHost._maybeStartSkeletons()
        })
      }

      // 收集窗口：任何骨架注册都会重启它，根 Item onCompleted 也会启动一次；
      // 窗口静默（没有新的层再加入）后判定收集完成——Loader 内容（front 等）
      // 即使比其它层晚一拍注册，也会在窗口内被纳入。
      Timer {
        id: skeletonCollectTimer
        interval: 32
        repeat: false
        onTriggered: skelHost._closeSkeletonCollection()
      }

      // 收集窗口关闭后调用：
      // 若统计数大于实际注册数（个别层因数据缺失/条件不满足未被创建），
      // 把期望修正为实际注册数，避免永远等一个不存在的层。
      function _closeSkeletonCollection() {
        if (skelHost._skeletonQueue.length < skelHost._expectedCount)
          skelHost._expectedCount = skelHost._skeletonQueue.length
        skelHost._maybeStartSkeletons()
      }

      // 所有层都已注册且全部给出结论（成功或失败）→ 统一播放成功层。
      // 关键：绝不“到点抢跑”——每个已注册层最终都会发加载结论（C++ 成功/失败
      // 都保证发出），等待不会卡死；抢跑会让先完成的层先播、后完成的层晚播，
      // 正是同一皮肤内各层不同步的根源。
      function _maybeStartSkeletons() {
        if (skelHost._skeletonsStarted)
          return
        if (skelHost._skeletonQueue.length < skelHost._expectedCount)
          return // 收集尚未完成
        for (const s of skelHost._skeletonQueue) {
          if (!s.done)
            return // 仍有层未给出加载结论：继续等待，不抢跑
        }
        skelHost._startSkeletons()
      }

      function _startSkeletons() {
        if (skelHost._skeletonsStarted)
          return
        // 仅当确有成功加载的层才锁定并统一播放；若全部失败（如远程文件暂不可用）
        // 保持未锁定，等待后续层重试成功后再次驱动播放。
        let anyOk = false
        for (const s of skelHost._skeletonQueue) {
          if (s.ok) { anyOk = true; break }
        }
        if (!anyOk) {
          const p = String(skelHost.skin?.path || "");
          const idx = p.indexOf("/assets/");
          if (idx >= 0) {
            SkinCache.invalidateDirectory(p.slice(idx + 8));
          }
          return
        }
        skelHost._skeletonsStarted = true
        const queue = skelHost._skeletonQueue
        skelHost._skeletonQueue = []
        for (const s of queue) {
          if (s.ok)
            skelHost._playOne(s.comp, s.shown, s.normal)
        }
      }

      function _playOne(comp, shown, normal) {
        comp.startPlayback(root.enabledShown)
      }

      function playAction(action) {
        if (!skelHost._skeletonsStarted) return false
        let played = false
        for (const layer of skelHost._layers) {
          if (layer && layer.loadOk) played = layer.playAction(action) || played
        }
        return played
      }

      // QSGRenderNode 直接内联绘制时父级 clip / OpacityMask 对它不生效，
      // 需用 layer 离屏成纹理。但 layer 默认按“逻辑尺寸”采样（不乘 DPR、
      // 也不超采样），在高分屏/放大显示时骨骼会糊；因此手动把 textureSize
      // 设为逻辑尺寸的 2 倍做超采样，显示时缩小回逻辑尺寸，画面锐利。

      // 背景静态图（可选）
      Image {
        visible: !!skelHost.skin.staticBg
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: skelHost.skin.staticBg ? skelHost.fileUrl(skelHost.skin.staticBg) : ""
      }

      // 背景骨骼 —— 与人物骨骼放在同一父层级（用 Loader 条件创建：
      // 有 staticBg 时用静态图代替，不创建背景骨架，让计数与实际创建一致）。
      Loader {
        z: skelHost.layerZ((skelHost.skin.atlasBgFile || "").replace(/\.atlas$/, ""))
        sourceComponent: skelHost.hasBgSkeleton ? bgSkelCom : null
      }

      Component {
        id: bgSkelCom
        SkinSkeleton {
          animationData: skelHost.skin
          animationRole: "bg"
          atlasFile: skelHost.fileUrl(skelHost.skin.atlasBgFile)
          skeletonDataFile: skelHost.fileUrl(skelHost.skin.skelBgFile)
          skeletonScale: skelHost.skin.renderScale
          spineVersion: SpineVersion.Auto
          premultipliedAlapha: false
          x: root.width * skelHost.skin.bgXOffset
          y: root.height * skelHost.skin.bgYOffset
          scale: skelHost.skin.bgScale * root.height / skelHost.skin.renderScale / 175
          rotation: skelHost.skin.bgRotation ?? 0
          transformOrigin: Item.TopLeft

          // 只注册不播放：等所有骨架层 onCompleted 后统一起播
          Component.onCompleted: skelHost._registerSkeleton(this,
            skelHost.skin.bgShownAnim, skelHost.skin.bgNormalAnim)
        }
      }

      Repeater {
        model: skelHost.skin.extraBg
        SkinSkeleton {
          z: skelHost.layerZ(modelData)
          animationData: skelHost.extraLayer(modelData, "bg")
          animationRole: "bg"
          required property var modelData
          atlasFile: skelHost.fileUrl(modelData + ".atlas")
          skeletonDataFile: skelHost.extraSkeletonFile(modelData)
          skeletonScale: skelHost.skin.renderScale
          spineVersion: SpineVersion.Auto
          premultipliedAlapha: false
          x: root.width * animationData.bgXOffset
          y: root.height * animationData.bgYOffset
          scale: animationData.bgScale * root.height / skelHost.skin.renderScale / 175
          rotation: animationData.bgRotation ?? 0
          transformOrigin: Item.TopLeft

          // 只注册不播放：等所有骨架层 onCompleted 后统一起播
          Component.onCompleted: skelHost._registerSkeleton(this,
            animationData.bgShownAnim, animationData.bgNormalAnim)
        }
      }

      SkinSkeleton {
        animationData: skelHost.skin
        animationRole: "body"
        id: skel
        playback.sources: skelHost.skin.bodySources ?? ({})
        playback.overlays: skelHost.skin.bodyOverlays ?? ({})
        playback.findSource: function(name) {
          for (let i = 0; i < bodies.count; ++i) {
            const layer = bodies.itemAt(i)
            if (layer?.modelData === name) return layer.playback
          }
          return null
        }
        z: skelHost.layerZ((skelHost.skin.atlasBodyFile || "").replace(/\.atlas$/, ""))
        atlasFile: skelHost.fileUrl(skelHost.skin.atlasBodyFile)
        skeletonDataFile: skelHost.fileUrl(skelHost.skin.skelBodyFile)
        skeletonScale: skelHost.skin.renderScale
        spineVersion: SpineVersion.Auto
        premultipliedAlapha: false
        x: root.width * skelHost.skin.bodyXOffset
        y: root.height * skelHost.skin.bodyYOffset
        scale: skelHost.skin.bodyScale * root.height / skelHost.skin.renderScale / 175
        rotation: skelHost.skin.bodyRotation ?? 0
        transformOrigin: Item.TopLeft

        // 只注册不播放：等所有骨架层 onCompleted 后统一起播
        Component.onCompleted: skelHost._registerSkeleton(this,
          skelHost.skin.bodyShownAnim, skelHost.skin.bodyNormalAnim)
      }

      // 同一骨骼可承担多个动作。每个文件只加载一次，切动作不改已有实例的路径。
      Repeater {
        id: bodies
        model: skelHost.skin.extraBody ?? []
        SkinSkeleton {
          required property string modelData
          readonly property var settings: skelHost.skin.layerSettings?.[modelData] ?? ({})
          playback.auxiliary: true
          z: skelHost.layerZ(modelData) || skel.z
          atlasFile: skelHost.fileUrl(modelData + ".atlas")
          skeletonDataFile: skelHost.extraSkeletonFile(modelData)
          skeletonScale: skelHost.skin.renderScale
          spineVersion: SpineVersion.Auto
          premultipliedAlapha: false
          x: root.width * (settings.x_offset ?? skelHost.skin.bodyXOffset)
          y: root.height * (settings.y_offset ?? skelHost.skin.bodyYOffset)
          scale: (settings.scale ?? skelHost.skin.bodyScale) * root.height / skelHost.skin.renderScale / 175
          rotation: settings.body_rotation ?? settings.rotation ?? skel.rotation
          transformOrigin: Item.TopLeft
          Component.onCompleted: skelHost._registerSkeleton(this, "", "")
        }
      }

      Loader {
        z: skelHost.layerZ((skelHost.skin.atlasFrontFile || "").replace(/\.atlas$/, ""))
        sourceComponent: skelHost.skin.atlasFrontFile ? frontSkelCom : null
      }

      Component {
        id: frontSkelCom
        SkinSkeleton {
          animationData: skelHost.skin
          animationRole: "front"
          id: skelFront
          atlasFile: skelHost.fileUrl(skelHost.skin.atlasFrontFile)
          skeletonDataFile: skelHost.fileUrl(skelHost.skin.skelFrontFile)
          skeletonScale: skelHost.skin.renderScale
          spineVersion: SpineVersion.Auto
          premultipliedAlapha: false
          x: root.width * skelHost.skin.frontXOffset
          y: root.height * skelHost.skin.frontYOffset
          scale: skelHost.skin.frontScale * root.height / skelHost.skin.renderScale / 175
          rotation: skelHost.skin.frontRotation ?? 0
          transformOrigin: Item.TopLeft

          // 只注册不播放：等所有骨架层 onCompleted 后统一起播
          Component.onCompleted: skelHost._registerSkeleton(this,
            skelHost.skin.frontShownAnim, skelHost.skin.frontNormalAnim)
        }
      }

      Repeater {
        model: skelHost.skin.extraFront
        SkinSkeleton {
          z: skelHost.layerZ(modelData)
          animationData: skelHost.extraLayer(modelData, "front")
          animationRole: "front"
          required property var modelData
          atlasFile: skelHost.fileUrl(modelData + ".atlas")
          skeletonDataFile: skelHost.extraSkeletonFile(modelData)
          skeletonScale: skelHost.skin.renderScale
          spineVersion: SpineVersion.Auto
          premultipliedAlapha: false
          x: root.width * animationData.frontXOffset
          y: root.height * animationData.frontYOffset
          scale: animationData.frontScale * root.height / skelHost.skin.renderScale / 175
          rotation: animationData.frontRotation ?? 0
          transformOrigin: Item.TopLeft

          // 只注册不播放：等所有骨架层 onCompleted 后统一起播
          Component.onCompleted: skelHost._registerSkeleton(this,
            animationData.frontShownAnim, animationData.frontNormalAnim)
        }
      }

      // 根 Item 的 onCompleted 在所有同步子骨架之后触发（QML 子先父后），
      // 此时大部分骨架已完成注册；启动收集窗口 Timer 收尾，给 Loader 内容
      // （front 等）最后一拍注册机会。之后窗口关闭 → 收窄期望 → 尝试统一播放。
      Component.onCompleted: skeletonCollectTimer.start()
    }
  }
}
