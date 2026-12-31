import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import Qt.labs.folderlistmodel
import Fk
import "Geometry.js" as Geometry
import "SkinConfig.js" as SkinConfig

ApplicationWindow {
    id: root
    objectName: "skinDebuggerWindow"
    title: "新月杀 · 皮肤骨骼调试器"
    width: 1320; height: 900
    minimumWidth: 1080; minimumHeight: 720
    transientParent: null
    visible: true
    color: "#131922"
    palette.window: "#131922"
    palette.windowText: "#dce5f3"
    palette.base: "#111720"
    palette.text: "#dce5f3"
    palette.button: "#28364b"
    palette.buttonText: "#e4edfa"
    palette.highlight: "#4d8ff7"
    palette.accent: "#4d8ff7"
    palette.highlightedText: "#ffffff"
    font.family: "Microsoft YaHei"
    font.pixelSize: 13

    property var layers: [Geometry.newLayer("bg"), Geometry.newLayer("body"), Geometry.newLayer("front")]
    property var layerOrder: []
    readonly property var orderedLayers: Geometry.completeLayerOrder(layerOrder, layers.length)
    property bool backgroundFollowsBody: false
    readonly property bool backgroundAnimationLinked: backgroundFollowsBody && !!layers[1].skeleton
    readonly property var resolvedLayers: Geometry.bodyLayers(backgroundAnimationLinked ? Geometry.linkBackgroundAnimations(layers) : layers)
    readonly property var bodyNames: layers.filter(l => l.skeleton && l.extraSide === "body").map(l => l.rigName)
    property bool detectBodyActions: false
    property int selected: 1
    property var groupedSelection: []
    readonly property var selectedIndices: groupedSelection.length ? groupedSelection : [selected]
    readonly property var current: resolvedLayers[selected]
    readonly property bool canEditAnimations: selected !== 0 || !backgroundAnimationLinked
    readonly property var roleNames: ["背景", "人物", "前景"]
    property real frameWidth: 103
    property real frameHeight: 166
    property real frameRadius: 6
    property real previewZoom: 2.7
    property real renderScale: 1
    property bool paused: false
    property bool showIntro: false
    property int replayKey: 0
    property bool crop: true
    property bool showGuides: true
    property bool showBones: false
    property color backdrop: "#292e39"
    property string message: "选择皮肤文件夹，或拖入、粘贴 Spine 骨骼文件。图集与贴图需配套。"
    property var history: []
    property var future: []
    property var layerStates: ["未导入", "未导入", "未导入"]
    property var layerMetadata: [{animations:[]}, {animations:[]}, {animations:[]}]
    property var layerBusy: [false, false, false]
    property var autoAnimations: ({})
    property var pendingFit: null
    property int fitSerial: 0
    readonly property var currentMetadata: layerMetadata[selected] || ({animations: []})
    readonly property var currentAnimations: currentMetadata.animations || []
    readonly property var missingBackgroundAnimations: {
        const metadata = layerMetadata[0];
        if (!backgroundAnimationLinked || !layers[0].skeleton || !metadata.version || metadata.error) return [];
        const names = Geometry.animationKeys.map(function(key) { return resolvedLayers[0][key]; });
        return Array.from(new Set(names.filter(function(name) {
            return name && Geometry.animationDuration(metadata.animations || [], name) < 0;
        })));
    }
    readonly property bool readyForFit: !!currentMetadata.version && !currentMetadata.error
        && !layerBusy[selected] && !!previewLayer(selected) && previewLayer(selected).loaded
    property real fitPadding: 4
    property bool fitActions: false
    property bool loadingFolder: false
    property string dialogPurpose: "skeleton"
    property string importKind: "extra"
    property var pendingSkinConfig: null
    property var skinResources: ({staticBackground: "", extra: {}})
    readonly property string luaOutput: Geometry.luaExtra(resolvedLayers, renderScale, skinResources.extra, orderedLayers)
    readonly property string rigOutput: SkinConfig.luaFields(layers, luaOutput)
    readonly property string projectOutput: Geometry.project(layers, renderScale, frameWidth, frameHeight, frameRadius,
        backgroundFollowsBody, orderedLayers, skinResources)
    property bool smokeTest: Qt.application.arguments.indexOf("--skin-debugger-smoke-test") !== -1
    property bool actionSmokeTest: Qt.application.arguments.indexOf("--skin-debugger-action-test") !== -1
    property bool quitOnClose: true
    function previewLayer(index) { return layerRepeater.itemAt(index); }
    function layerRoleName(index) {
        const side = layers[index]?.extraSide;
        return roleNames[index] || (side === "body" ? "附加人物" : side === "bg" ? "后景" : side === "front" ? "前景" : "预览");
    }
    function layerName(index) {
        const skeleton = layers[index]?.skeleton;
        return skeleton ? Geometry.basename(skeleton) : "未导入";
    }
    function moveLayer(from, to) {
        if (from === to || from < 0 || to < 0 || from >= orderedLayers.length || to >= orderedLayers.length) return;
        checkpoint();
        const order = orderedLayers.slice();
        const moved = order.splice(from, 1)[0];
        order.splice(to, 0, moved);
        layerOrder = order;
    }
    function capturePreview(callback) { captureRoot.grabToImage(callback); }
    function updateStatus(index, value) { const copy = layerStates.slice(); copy[index] = value; layerStates = copy; }
    function updateBusy(index, value) { const copy = layerBusy.slice(); copy[index] = value; layerBusy = copy; }
    function acceptMetadata(index, result) {
        const copy = layerMetadata.slice(); copy[index] = result; layerMetadata = copy;
        const automatic = autoAnimations[index];
        const layer = layers[index];
        if (!layer || !automatic || automatic.asset !== layer.skeleton + "|" + layer.atlas) return;
        if (result.error) {
            delete autoAnimations[index];
            if (detectBodyActions) Qt.callLater(detectSources);
            const alternate = automatic.alternate;
            if (alternate && localFileExists(alternate)) {
                loadSkeleton(alternate, index, false, layer.atlas);
                message = Geometry.basename(alternate) + " 的 .skel 加载失败，正在读取同名 JSON。";
            }
            return;
        }
        if (!result.animations.length) return;
        delete autoAnimations[index];
        const suggestions = suggestedActions(index, result);
        const settings = {};
        automatic.keys.forEach(function(key) { settings[key] = suggestions[key]; });
        updateLayer(index, settings, false); ++replayKey;
        if (detectBodyActions) Qt.callLater(detectSources);
        if (automatic.fitBody && settings.normal && !pendingFit) {
            const body = layers[1];
            Qt.callLater(function() {
                if (layers[1] === body && !pendingFit && selected === 1
                        && body.x === 0.5 && body.y === 0.5 && body.scale === 1)
                    fitSelected(true, true);
            });
        }
    }
    function suggestedActions(index, result) {
        const names = result.animations.map(function(it) { return it.name; });
        const mingjiang = !!layers[1].mingjiang;
        const idle = names.find(function(name) { return /^(daiji|idle|stand|loop|default)$/i.test(name); });
        const normal = names.indexOf(layers[index].normal) !== -1 ? layers[index].normal
            : (idle || (mingjiang && names.some(n => /^(enter|attack|skill|kill)$/i.test(n)) ? "" : names[0]));
        const enter = mingjiang ? names.find(function(name) { return /^enter$/i.test(name); }) : "";
        const shown = enter || names.find(function(name) { return /^(chuchang|appear|entry|start)$/i.test(name); }) || "";
        const hurtOnly = /shouji|shoushang|hurt|damage|受击|受伤/i.test(Geometry.basename(layers[index].skeleton));
        const attack = names.find(function(name) { return /^(gongji|attack|atk)(?:_\d+)?$/i.test(name); }) || "";
        const skill = names.find(function(name) { return /^(jineng|skill|special|teshu)(?:_\d+)?$/i.test(name); }) || "";
        const hurt = names.find(function(name) { return /^(shouji|shoushang|hurt|damage|hit)(?:_\d+)?$/i.test(name); }) || (hurtOnly ? (names.find(function(n) { return /^play$/i.test(n); }) || names[0]) : "");
        const kill = names.find(name => /^(kill|jisha)$/i.test(name)) || "";
        return {kill:kill, normal:hurtOnly ? "" : normal, shown:hurtOnly ? "" : shown, attack:attack, skill:skill, hurt:hurt};
    }
    function detectSources() {
        if (!detectBodyActions || layers.some((l,i) => (i === 1 || l.extraSide === "body") && autoAnimations[i])) return;
        detectBodyActions = false;
        const sources = {};
        const settings = {};
        Geometry.animationKeys.slice(1).forEach(function(key) {
            if (layers[1][key]) return;
            const candidates = layers.filter(l => l.extraSide === "body" && l[key]);
            if (candidates.length !== 1) return;
            sources[key] = candidates[0].rigName;
            settings[key] = candidates[0][key];
        });
        if (Object.keys(sources).length) {
            updateLayer(1, Object.assign(settings, {bodySources:sources}), false);
            ++replayKey;
        }
    }
    function bodyIndex(name) {
        return name ? layers.findIndex(l => l.extraSide === "body" && l.rigName === name) : 1;
    }
    function animationsFor(key) {
        if (selected !== 1) return currentAnimations;
        return layerMetadata[bodyIndex(current.bodySources?.[key])]?.animations || [];
    }
    function setSource(key, name) {
        const main = layers[1];
        const index = bodyIndex(name);
        if (index < 0 || name === (main.bodySources?.[key] || "")) return;
        detectBodyActions = false;
        const sources = Object.assign({}, main.bodySources);
        const overlays = Object.assign({}, main.bodyOverlays);
        const clips = layerMetadata[index]?.animations || [];
        let clip = "";
        if (name) {
            sources[key] = name;
            clip = layers[index][key] || (clips.find(c => c.name === main[key]) || clips[0])?.name || "";
        } else {
            delete sources[key];
            delete overlays[key];
            if (clips.length) clip = suggestedActions(1, layerMetadata[1])[key];
        }
        updateLayer(1, {bodySources:sources, bodyOverlays:overlays, [key]:clip}, true);
        ++replayKey;
    }
    function setOverlay(key, enabled) {
        const overlays = Object.assign({}, layers[1].bodyOverlays);
        overlays[key] = enabled;
        updateLayer(1, {bodyOverlays:overlays}, true);
    }
    function detachSource(index) {
        if (layers[index].extraSide !== "body") return;
        const main = layers[1];
        const sources = Object.assign({}, main.bodySources);
        const overlays = Object.assign({}, main.bodyOverlays);
        const changes = {bodySources:sources, bodyOverlays:overlays};
        Object.keys(sources).forEach(function(key) {
            if (sources[key] !== layers[index].rigName) return;
            delete sources[key];
            delete overlays[key];
            changes[key] = "";
        });
        updateLayer(1, changes, false);
        ++replayKey;
    }
    function fitContext(index) {
        return JSON.stringify({layer: resolvedLayers[index], width: frameWidth, height: frameHeight,
            renderScale: renderScale, intro: showIntro, padding: fitPadding, actions:fitActions});
    }
    function cancelFit() {
        if (pendingFit) { pendingFit = null; message = "参数已变化，已取消适配；可按当前参数重新测量。"; }
    }
    function fitSelected(whole, automatic) {
        // Effect-only rigs can be transparent throughout Idle. Fit the common
        // origin against the body, excluding the large intro/kill effects.
        const group = !!layers[1].mingjiang && !!layers[1].skeleton;
        const index = group ? 1 : selected;
        const preview = previewLayer(index);
        if (!preview || (!automatic && !preview.loaded) || layerBusy[index]) return;
        const token = String(++fitSerial);
        pendingFit = {token:token, index:index, context:fitContext(index), whole:whole, group:group, automatic:automatic === true};
        if (!preview.requestFit(whole, token, group && (automatic || !fitActions))) {
            pendingFit = null; message = "检测模块未就绪，请稍后重试。"; return;
        }
        if (!automatic) message = "正在测量 " + layerName(index) + (whole ? " 的整段动画范围（30 帧/秒）…" : " 的首帧范围…");
    }
    function acceptFit(index, result) {
        const pending = pendingFit;
        if (!pending || index !== pending.index || result.token !== "fit|" + pending.token) return;
        pendingFit = null;
        if ((!pending.group && selected !== index) || fitContext(index) !== pending.context) {
            message = "测量期间参数发生变化，已取消适配；可按当前参数重新测量。"; return;
        }
        if (result.error) { message = result.error; return; }
        try {
            const fitted = Geometry.fitIntoFrame(result.bounds, frameWidth, frameHeight, fitPadding);
            if (pending.group) {
                if (!pending.automatic) checkpoint();
                layers = layers.map(function(layer, i) {
                    return layer.skeleton && (i < 3 || layer.extraSide) ? Object.assign({}, layer, fitted) : layer;
                });
                message = pending.automatic ? message + " 已按人物待机对齐。" : "已按人物范围对齐名将杀各层。";
                return;
            }
            updateLayer(index, fitted, true);
            message = layerName(index) + " 已按" + (pending.whole ? "整段动画" : "首帧") + "入框，留白 " + fitPadding
                + " 像素；仅调整当前层，可撤销后继续微调。";
        } catch (error) { message = error.message; }
    }
    function animationSummary(key) {
        const name = current[key];
        const optional = key !== "normal";
        if (!name) return optional ? "未配置" : "默认姿势";
        const duration = Geometry.animationDuration(animationsFor(key), name);
        return duration >= 0 ? name + " · " + duration.toFixed(2) + " 秒" : name + "（未在动画列表中找到）";
    }
    function previewBody(clip) {
        const main = previewLayer(1);
        if (!main?.playback.playAlternate(current.rigName, clip, "preview")) {
            message = "请先勾选已加载的附加人物并选择动画。";
            return;
        }
        message = "正在试播 " + current.rigName + " 的 " + clip;
    }
    function previewAction(action) {
        let played = 0;
        for (let i = 0; i < layers.length; ++i) {
            const layer = previewLayer(i);
            if (layer && layer.playAction(action)) ++played;
        }
        const name = {shown:"出场",attack:"攻击",skill:"技能",hurt:"受伤",kill:"击杀"}[action];
        message = played ? "正在试播" + name + "（" + played + " 层），结束后恢复待机；暂停时请点击“继续”。"
            : "没有可试播的" + name + "动画，请选择素材中真实存在的动画名；留空表示不播放。";
    }

    function snapshot() { return { layers: JSON.parse(JSON.stringify(layers)), layerOrder: orderedLayers.slice(), renderScale: renderScale,
        frameWidth: frameWidth, frameHeight: frameHeight, frameRadius: frameRadius,
        backgroundFollowsBody: backgroundFollowsBody, skinResources: skinResources }; }
    function checkpoint() { history = history.concat([snapshot()]).slice(-80); future = []; }
    function restore(state) {
        cancelFit();
        detectBodyActions = false;
        autoAnimations = {};
        if (selected >= state.layers.length) selected = 1;
        if (groupedSelection.some(function(i) { return state.layers[i]?.skeleton !== layers[i].skeleton; }))
            groupedSelection = [];
        layerOrder = state.layerOrder || [];
        skinResources = state.skinResources || {staticBackground: "", extra: {}};
        layers = state.layers; renderScale = state.renderScale;
        frameWidth = state.frameWidth; frameHeight = state.frameHeight;
        frameRadius = state.frameRadius === undefined ? 0 : state.frameRadius;
        backgroundFollowsBody = state.backgroundFollowsBody === true;
        ++replayKey;
    }
    function undo() {
        if (!history.length) return;
        future = future.concat([snapshot()]);
        const states = history.slice(); const previous = states.pop(); history = states; restore(previous);
    }
    function redo() {
        if (!future.length) return;
        history = history.concat([snapshot()]);
        const states = future.slice(); const next = states.pop(); future = states; restore(next);
    }
    function updateLayer(index, values, remember) {
        if (pendingFit && pendingFit.index === index) cancelFit();
        if (values.visible === false && layers[index].extraSide === "body")
            previewLayer(index)?.playback.restoreIdle();
        if (remember) checkpoint();
        const copy = layers.slice();
        if (copy[index].extraSide === "body" && !copy[index].independent &&
                ["x","y","rotation","scale"].some(k => k in values))
            copy[index] = Object.assign({}, resolvedLayers[index], {independent:true});
        copy[index] = Object.assign({}, copy[index], values);
        layers = copy;
    }
    function adjust(values) { updateLayer(selected, values, true); }
    function setBackgroundFollowsBody(enabled) {
        if (enabled === backgroundFollowsBody) return;
        checkpoint();
        backgroundFollowsBody = enabled;
        ++replayKey;
    }
    function setAnimation(key, name) {
        if (!canEditAnimations || (current[key] || "") === name) return;
        detectBodyActions = false;
        adjust({[key]: name});
        ++replayKey;
    }
    function setLayerSelection(indices) {
        selected = indices[indices.length - 1];
        groupedSelection = indices.length > 1 ? indices : [];
    }
    function chooseLayer(index, extend) {
        if (!extend) {
            setLayerSelection([index]);
            return;
        }
        if (!layers[index].skeleton) return;
        const indices = selectedIndices.filter(function(i) { return i !== index && !!layers[i].skeleton; });
        if (!isTransformSelected(index)) indices.push(index);
        if (indices.length) setLayerSelection(indices);
    }
    function isTransformSelected(index) {
        return selectedIndices.indexOf(index) !== -1;
    }
    function transformIndices() {
        const includesBody = selectedIndices.includes(1);
        return selectedIndices.filter(i => !includesBody ||
            layers[i].extraSide !== "body" || layers[i].independent);
    }
    function rotateSelected(angle) {
        const indices = transformIndices().filter(i => resolvedLayers[i].rotation !== angle);
        if (!indices.length) return;
        checkpoint();
        const next = layers.slice();
        indices.forEach(function(i) {
            const layer = layers[i];
            next[i] = layer.extraSide === "body"
                ? Object.assign({}, resolvedLayers[i], {independent:true, rotation:angle})
                : Object.assign({}, layer, {rotation:angle});
        });
        layers = next;
    }
    function transformSelection(dx, dy, factor, remember) {
        const moving = transformIndices();
        const base = layers.slice();
        moving.forEach(function(i) {
            if (layers[i].extraSide === "body") base[i] = Object.assign({}, resolvedLayers[i], {independent:true});
        });
        const next = Geometry.transformLayers(base, moving, dx, dy, factor);
        if (next === base) return;
        if (remember) checkpoint();
        layers = next;
    }
    function scaleSelected(factor, remember) {
        transformSelection(0, 0, factor, remember);
    }
    function clearStaticBackground() {
        if (!skinResources.staticBackground) return;
        const extra = Object.assign({}, skinResources.extra);
        delete extra.static_bg;
        skinResources = {staticBackground: "", extra: extra};
    }
    function assignRole(slot) {
        const from = selected;
        if (slot === from || !current.skeleton) return;
        checkpoint();
        cancelFit();
        detectBodyActions = false;
        detachSource(from);
        if (slot >= 3) {
            updateLayer(from, {extraSide:slot === 3 ? "body" : undefined, visible:slot === 3}, false);
            ++replayKey;
            return;
        }
        if (slot === 0) clearStaticBackground();
        const original = layers.slice();
        const slots = original.map(function(_, index) { return index; });
        slots[from] = slot;
        slots[slot] = from;
        if (from >= roleNames.length && !original[slot].skeleton) slots.splice(from, 1);
        const defaults = {};
        const updated = slots.map(function(previous, index) {
            if (autoAnimations[previous]) defaults[index] = autoAnimations[previous];
            const layer = Object.assign({}, original[previous], {role: original[index].role});
            layer.extraSide = index < 3 ? undefined : (index === from ? original[from].extraSide : original[previous].extraSide);
            if (index !== 1 && layer.bodySources) {
                Object.keys(layer.bodySources).forEach(key => layer[key] = "");
                delete layer.bodySources;
                delete layer.bodyOverlays;
            }
            layer.mingjiang = index === 1 && original[1].mingjiang;
            return layer;
        });
        const order = orderedLayers.map(function(previous) { return slots.indexOf(previous); })
            .filter(function(index) { return index !== -1; });
        autoAnimations = defaults;
        setLayerSelection([slot]);
        layerOrder = order;
        layers = updated;
        ++replayKey;
    }
    function loadSkeleton(url, index, remember, atlas) {
        try {
            url = Geometry.fileUrl(url);
            if (!/\.(skel|json)$/i.test(url)) throw new Error("请选择 .skel 或 Spine 的 .json 骨骼文件。");
            atlas = atlas || Geometry.atlasFor(url);
            const sameFile = layers[index].skeleton === url && layers[index].atlas === atlas;
            if (remember) checkpoint();
            if (!sameFile && layers[index].rigName !== Geometry.basename(url)) detachSource(index);
            if (index === 0) clearStaticBackground();
            autoAnimations[index] = {asset: url + "|" + atlas, keys: Geometry.animationKeys,
                alternate: /\.skel$/i.test(url) ? url.replace(/\.skel$/i, ".json") : ""};
            const metadata = layerMetadata.slice(); metadata[index] = {animations:[]}; layerMetadata = metadata;
            updateLayer(index, newSkeletonSettings(url, atlas), false);
            if (sameFile) previewLayer(index)?.refreshAsset();
            message = "已导入 " + Geometry.basename(url) + "，正在识别版本和动画。";
        } catch (error) { message = String(error.message || error); }
    }
    function newSkeletonSettings(url, atlas) {
        const settings = {skeleton: url, atlas: atlas, rigName: Geometry.basename(url), bodySources:undefined, bodyOverlays:undefined};
        Geometry.animationKeys.forEach(function(key) { settings[key] = ""; });
        return settings;
    }
    function removeSelectedLayer() {
        if (!current.skeleton) return;
        const index = selected;
        const remaining = selectedIndices.filter(function(i) { return i !== index; });
        if (index < roleNames.length) {
            delete autoAnimations[index];
            adjust(newSkeletonSettings("", ""));
            if (remaining.length) setLayerSelection(remaining);
            return;
        }
        checkpoint();
        cancelFit();
        detachSource(index);
        if (remaining.length) {
            setLayerSelection(remaining.map(function(i) { return i > index ? i - 1 : i; }));
        } else {
            setLayerSelection([index - 1]);
        }
        detectBodyActions = false;
        autoAnimations = {};
        layerOrder = orderedLayers.filter(function(i) { return i !== index; }).map(function(i) {
            return i > index ? i - 1 : i;
        });
        layers = layers.filter(function(layer, i) { return i !== index; });
    }
    function loadDropped(urls, remember, atlases) {
        const files = Geometry.skeletonFiles(urls);
        if (remember !== false && !layers.some(function(l) { return !!l.skeleton; }) && Geometry.mingjiangSet(files)) {
            replaceSkeletons(files, atlases);
            return;
        }
        if (!files.length) { message = "请拖入 .skel 或 Spine .json 文件；也可用左侧按钮选择文件夹。"; return; }
        if (remember !== false) checkpoint();
        function load(url, index) {
            const atlas = atlases ? Geometry.clipboardAtlas(url, atlases, files.length === 1) : undefined;
            root.loadSkeleton(url, index, false, atlas);
        }
        const roles = ["bg", "body", "front"];
        // 待机文件优先作为主人物，不依赖文件管理器的排序。
        const idle = files.findIndex(url => /^daiji$/i.test(Geometry.basename(url)));
        if (idle > 0) files.unshift(files.splice(idle, 1)[0]);
        function isBodyFile(url) {
            return Geometry.guessRole(url) === "body" ||
                /^(chuchang|gongji|jineng|teshu|hudong|jisha|enter|attack|skill|kill)$/i.test(Geometry.basename(url));
        }
        const addBody = files.length === 1 && layers[1].skeleton && isBodyFile(files[0])
            && Geometry.localPathKey(files[0]) !== Geometry.localPathKey(layers[1].skeleton);
        if (files.length === 1 && !addBody) {
            const index = roles.indexOf(Geometry.guessRole(files[0]));
            load(files[0], index === -1 ? selected : index);
            return;
        }
        const used = {1:!!addBody};
        const unknown = [];
        const previews = [];
        files.forEach(function(url) {
            const target = roles.indexOf(Geometry.guessRole(url));
            if (target === -1) { unknown.push(url); return; }
            if (used[target]) { previews.push(url); return; }
            used[target] = true; load(url, target);
        });
        // Many packs use a general's initials for the body (e.g. bg.json + zh.json).
        if (unknown.length === 1 && used[0] && !used[1]) load(unknown.pop(), 1);
        const known = new Set(layers.filter(function(layer) { return !!layer.skeleton; })
            .map(function(layer) { return Geometry.localPathKey(layer.skeleton); }));
        const additional = previews.concat(unknown).filter(function(url) {
            return !known.has(Geometry.localPathKey(url));
        });
        const firstPreview = layers.length;
        const order = orderedLayers.slice();
        layers = layers.concat(additional.map(function(url, offset) {
            const layer = Geometry.newLayer("preview");
            const body = !!layers[1].skeleton && isBodyFile(url);
            if (body) {
                layer.extraSide = "body";
                order.splice(order.indexOf(1), 0, firstPreview + offset);
            }
            layer.visible = body;
            return layer;
        }));
        layerOrder = order;
        detectBodyActions = remember === false && layers.some(l => l.extraSide === "body");
        additional.forEach(function(url, offset) {
            load(url, firstPreview + offset);
        });
        selectLoadedLayer();
        message = "已导入骨骼，可在图层列表中选择名称或切换显示。";
    }
    // 一次粘贴是一套新素材。先销毁旧的预览和检测器，再按文件名分配图层。
    function replaceSkeletons(files, atlases) {
        const set = Geometry.mingjiangSet(files);
        if (set?.missingBody) {
            message = "名将杀素材缺少可识别的人物骨骼，请同时复制人物文件。";
            return;
        }
        if (set?.ambiguous) {
            message = "包含多套名将杀骨骼，请一次选择同一套皮肤。";
            return;
        }
        if (set) {
            const bodyAtlas = Geometry.clipboardAtlas(set.slots[1], atlases || [], files.length === 1);
            if (!localFileExists(bodyAtlas)) {
                message = "缺少人物图集 " + Geometry.basename(bodyAtlas) + ".atlas，已保留当前预览。";
                return;
            }
        }
        checkpoint();
        loadingFolder = false;
        cancelFit();
        setLayerSelection([1]);
        layerRows.clear();
        detectBodyActions = false;
        autoAnimations = {};
        layerMetadata = [{animations:[]}, {animations:[]}, {animations:[]}];
        layerBusy = [false, false, false];
        layerStates = ["未导入", "未导入", "未导入"];
        skinResources = {staticBackground: "", extra: {}};
        backgroundFollowsBody = false;
        layerOrder = [];
        layers = [Geometry.newLayer("bg"), Geometry.newLayer("body"), Geometry.newLayer("front")];
        renderScale = 1;
        if (set) {
            const next = layers.slice();
            next[1].mingjiang = true;
            const urls = set.slots.slice();
            set.extras.forEach(function(entry) {
                next.push(Object.assign(Geometry.newLayer("preview"), {extraSide:entry.side}));
                urls.push(entry.url);
            });
            urls.forEach(function(url, i) {
                if (!url) return;
                const atlas = Geometry.clipboardAtlas(url, atlases || [], files.length === 1);
                if (!localFileExists(atlas)) { urls[i] = ""; return; }
                next[i] = Object.assign({}, next[i], newSkeletonSettings(url, atlas));
                autoAnimations[i] = {asset:url+"|"+atlas, keys:Geometry.animationKeys, fitBody:i === 1,
                    alternate:/\.skel$/i.test(url) ? url.replace(/\.skel$/i, ".json") : ""};
            });
            layerOrder = set.order;
            layers = next;
            const selectedLayers = set.order.filter(function(i) { return urls[i] && i !== 1; });
            setLayerSelection(selectedLayers.concat([1]));
            const count = urls.filter(Boolean).length;
            message = "已识别名将杀皮肤，载入 " + count + " 层。"
                + (files.length > count ? "已略过 " + (files.length-count) + " 个未匹配的骨骼。" : "");
        } else {
            loadDropped(files, false, atlases);
            if (files.length === 1) selectLoadedLayer();
            message = "已按三国杀皮肤规则导入，可在图层列表调整。";
        }
    }
    function selectLoadedLayer() {
        if (current.skeleton) return;
        const first = layers.findIndex(function(layer) { return !!layer.skeleton; });
        if (first !== -1) selected = first;
    }
    function importClipboard() {
        if (!clipboardProbe.item) { message = "剪贴板文件读取模块不可用。"; return; }
        const urls = Array.from(clipboardProbe.item.clipboardAssets());
        const atlases = urls.filter(function(url) { return /\.atlas$/i.test(url); });
        const skeletons = Geometry.skeletonFiles(urls);
        if (skeletons.length) {
            replaceSkeletons(skeletons, atlases);
        } else if (atlases.length === 1 && current.skeleton) {
            adjust({atlas: atlases[0]});
            message = "已为 " + layerName(selected) + " 指定图集：" + Geometry.basename(atlases[0]);
        } else {
            message = atlases.length ? "请同时复制配套骨骼，或为已有骨骼的图层粘贴单个图集。"
                : "剪贴板里没有识别到 Spine 文件。请在资源管理器复制 .skel、Spine .json 或配套 .atlas。";
        }
    }
    function importFolder() {
        if (!loadingFolder || folderFiles.status !== FolderListModel.Ready) return;
        const candidates = [];
        for (let i = 0; i < folderFiles.count; ++i) candidates.push(String(folderFiles.get(i, "fileUrl")));
        const directory = Geometry.localPathKey(folderFiles.folder).replace(/\/?$/, "/");
        // A folder change can briefly retain the old ready model until its worker
        // responds. Do not consume those stale entries or close the pending import.
        if (candidates.some(function(url) { return Geometry.localPathKey(url).indexOf(directory) !== 0; })) return;
        loadingFolder = false;
        const atlases = candidates.filter(function(url) { return /\.atlas$/i.test(url); });
        const atlasPaths = new Set(atlases.map(Geometry.localPathKey));
        const files = Geometry.skeletonFiles(candidates).filter(function(url) {
            return !/\.json$/i.test(url) || atlasPaths.has(Geometry.localPathKey(Geometry.atlasFor(url)));
        });
        if (!files.length) { message = "该文件夹没有 .skel / .json 骨骼。"; return; }
        replaceSkeletons(files, atlases);
    }
    function loadFolder(url) {
        loadingFolder = true;
        folderFiles.folder = url;
        Qt.callLater(importFolder);
    }
    function copyText(value) {
        clipboardBuffer.text = value; clipboardBuffer.selectAll(); clipboardBuffer.copy();
        message = "已复制到剪贴板。";
    }
    function copyRigFields() {
        const layer = current.skeleton ? current : layers[1];
        const path = layer?.skeleton ? Geometry.absolutePath(layer.skeleton) : "";
        root.copyText(rigOutput + (path ? "\n-- 当前骨骼：" + path : ""));
    }
    function localFileExists(url) {
        // 新版客户端可直接识别 file:// URL 和本地路径；旧版客户端走 QUrl::path()，需对盘符冒号转义
        const path = Fs.convertUrlToPath(url);
        return Backend.exists(url) || Backend.exists(path) || Backend.exists(path.replace(/^([A-Za-z]):\//, "$1%3A/"));
    }
    function applySkinConfig(config, folder) {
        const data = SkinConfig.resolve(config, folder, localFileExists);
        const previous = layers;
        checkpoint();
        cancelFit();
        loadingFolder = false;
        setLayerSelection([1]);
        detectBodyActions = false;
        autoAnimations = {};
        data.layers.forEach(function(layer, index) {
            const keys = data.animationDefaults[index];
            if (layer.skeleton && keys.length)
                autoAnimations[index] = {asset: layer.skeleton + "|" + layer.atlas, keys: keys};
        });
        skinResources = data.skinResources;
        layerOrder = data.layerOrder;
        layers = data.layers;
        renderScale = data.renderScale;
        backgroundFollowsBody = false;
        data.layers.forEach(function(layer, index) {
            const old = previous[index];
            if (layer.skeleton && old && old.skeleton === layer.skeleton && old.atlas === layer.atlas)
                previewLayer(index)?.refreshAsset();
        });
        ++replayKey;
        pendingSkinConfig = null;
        importDialog.close();
        message = "已按骨骼配置加载 " + (config.skin_name || layerName(1)) + "。";
    }
    function applyImport() {
        try {
            if (importKind === "project") {
                const data = Geometry.parseProject(importText.text); checkpoint();
                restore({layers: data.layers, layerOrder: data.layerOrder, renderScale: data.renderScale, frameWidth: data.frame.width,
                    frameHeight: data.frame.height, frameRadius: data.frame.radius, backgroundFollowsBody: data.backgroundFollowsBody,
                    skinResources: data.skinResources});
            } else {
                const config = SkinConfig.parse(importText.text, layers);
                if (config) {
                    const loaded = layers.find(function(layer) { return !!layer.skeleton; });
                    const folder = loaded ? loaded.skeleton.replace(/[^/]*$/, "") : "";
                    if (folder) {
                        try { applySkinConfig(config, folder); return; } catch (_) {}
                        configFolderDialog.currentFolder = folder;
                    }
                    pendingSkinConfig = config;
                    configFolderDialog.open();
                    return;
                }
                const data = Geometry.parseExtra(importText.text); checkpoint(); cancelFit(); autoAnimations = {};
                detectBodyActions = false;
                const adjusted = Geometry.applyExtra(layers, data);
                delete adjusted[1].bodySources;
                delete adjusted[1].bodyOverlays;
                layers = adjusted; renderScale = data.render_scale === undefined ? 1 : data.render_scale;
                ++replayKey;
            }
            importDialog.close(); message = "参数已应用，可以继续拖动微调。";
        } catch (error) { importError.text = String(error.message || error); }
    }
    function preset(index) {
        checkpoint();
        const presets = [[103,166,6],[136,157,0],[172,227,8]];
        if (index < 3) { frameWidth = presets[index][0]; frameHeight = presets[index][1]; frameRadius = presets[index][2]; }
        Qt.callLater(fitPreview);
    }
    function fitPreview() {
        previewZoom = Math.max(0.5, Math.min(4, (stage.width - 48) / frameWidth, (stage.height - 72) / frameHeight));
    }

    onClosing: if (quitOnClose) Qt.quit()
    onSelectedChanged: {
        groupedSelection = [];
        cancelFit();
    }
    onLayersChanged: {
        if (!layerRows) return;
        while (layerRows.count < layers.length) layerRows.append({slot: layerRows.count});
        if (layerRows.count > layers.length) layerRows.remove(layers.length, layerRows.count - layers.length);
    }
    onResolvedLayersChanged: if (pendingFit && fitContext(pendingFit.index) !== pendingFit.context) cancelFit()
    onFrameWidthChanged: cancelFit()
    onFrameHeightChanged: cancelFit()
    onRenderScaleChanged: cancelFit()
    onShowIntroChanged: cancelFit()
    onFitPaddingChanged: cancelFit()
    onFitActionsChanged: cancelFit()

    ListModel {
        id: layerRows
        ListElement { slot: 0 }
        ListElement { slot: 1 }
        ListElement { slot: 2 }
    }
    Loader {
        active: root.smokeTest || root.actionSmokeTest
        source: active ? Qt.resolvedUrl("../../../test/skin_debugger/" + (root.actionSmokeTest ? "ActionSmoke.qml" : "NativeSmoke.qml")) : ""
        onLoaded: { item.editor = root; item.start(); }
    }
    Shortcut { sequence: "Ctrl+Z"; onActivated: root.undo() }
    Shortcut { sequence: "Ctrl+Shift+Z"; onActivated: root.redo() }
    Shortcut { sequence: "Ctrl+Y"; onActivated: root.redo() }
    Shortcut {
        sequence: "Ctrl+V"
        enabled: !importDialog.visible && (!root.activeFocusItem || root.activeFocusItem.inputMethodHints === undefined)
        onActivated: root.importClipboard()
    }
    Loader { id: clipboardProbe; source: "Probe.qml" }
    TextEdit { id: clipboardBuffer; visible: false }

    FileDialog {
        id: fileDialog
        title: root.dialogPurpose === "atlas" ? "选择当前层的 .atlas 图集" : "选择当前层的骨骼文件"
        nameFilters: root.dialogPurpose === "atlas" ? ["Spine 图集 (*.atlas)"] : ["Spine 骨骼 (*.skel *.json)"]
        onAccepted: {
            if (root.dialogPurpose === "atlas") root.adjust({atlas: String(selectedFile)});
            else root.loadSkeleton(String(selectedFile), root.selected, true);
        }
    }
    FolderDialog {
        id: folderDialog
        title: "选择包含骨骼、图集与 PNG 的文件夹"
        onAccepted: {
            root.loadFolder(selectedFolder);
        }
    }
    FolderDialog {
        id: configFolderDialog
        title: "选择皮肤配置对应的素材文件夹"
        onAccepted: {
            if (!root.pendingSkinConfig) return;
            try { root.applySkinConfig(root.pendingSkinConfig, selectedFolder); }
            catch (error) { importError.text = String(error.message || error); }
            root.pendingSkinConfig = null;
        }
        onRejected: root.pendingSkinConfig = null
    }
    FolderListModel {
        id: folderFiles
        folder: ""
        nameFilters: ["*.skel", "*.json", "*.atlas"]
        showDirs: false; showDotAndDotDot: false
        onStatusChanged: if (status === FolderListModel.Ready) Qt.callLater(root.importFolder)
    }
    Dialog {
        id: importDialog
        objectName: "skinImportDialog"
        title: root.importKind === "project" ? "恢复调试工程 JSON" : "导入骨骼配置"
        anchors.centerIn: parent
        width: Math.min(root.width - 80, 720); height: 540
        modal: true
        standardButtons: Dialog.Cancel
        ColumnLayout {
            anchors.fill: parent
            Label {
                text: root.importKind === "project" ? "粘贴已复制的工程 JSON。"
                    : "粘贴单个骨骼皮肤条目，或仅粘贴 extra_data。"
                color: "#a6b8d0"
            }
            ScrollView {
                Layout.fillWidth: true; Layout.fillHeight: true
                TextArea { id: importText; objectName: "skinImportText"; selectByMouse: true; font.family: "Consolas"; wrapMode: TextEdit.WrapAnywhere }
            }
            Label { id: importError; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: "#ff9d94" }
            ActionButton { text: "应用参数"; onClicked: root.applyImport() }
        }
        onOpened: { importText.text = ""; importError.text = ""; importText.forceActiveFocus(); }
    }

    header: ToolBar {
        height: 68
        background: Rectangle { color: "#1b2431" }
        RowLayout {
            anchors.fill: parent; anchors.margins: 16; spacing: 16
            ColumnLayout {
                spacing: 2
                Label { text: "皮肤骨骼调试器"; font.pixelSize: 21; font.bold: true }
                Label { text: "导入素材、调整图层并复制皮肤配置"; color: "#a6b8d0"; font.pixelSize: 12 }
            }
            Item { Layout.fillWidth: true }
            ActionButton { text: "选择皮肤文件夹"; onClicked: folderDialog.open() }
            ActionButton {
                text: "打开谋庞统示例"
                onClicked: {
                    root.checkpoint();
                    root.layers = [Geometry.newLayer("bg"), Geometry.newLayer("body"), Geometry.newLayer("front")];
                    root.renderScale = 1;
                    const base = Geometry.fileUrl(AppPath + "/assets/lunarltk/skel/1OK0I0/");
                    root.loadSkeleton(base + "beijing.skel", 0, false);
                    root.loadSkeleton(base + "daiji.skel", 1, false);
                    root.layers = Geometry.applyExtra(root.layers, {scale:1.2, x_offset:0, y_offset:0.9, normal_anim:"DaiJi", shown_anim:"ChuChang"});
                    root.message = "谋庞统 · 玉帛雕翎（使用本机已有缓存；未缓存时请手动选择素材目录）。";
                }
            }
        }
    }

    footer: ToolBar {
        height: 48
        background: Rectangle { color: "#1b2431" }
        Label { anchors.fill: parent; anchors.margins: 12; text: root.message; wrapMode: Text.WordWrap; color: "#b2c7df"; font.pixelSize: 12 }
    }

    Rectangle {
        id: captureRoot
        anchors.fill: parent
        color: root.color
    RowLayout {
        id: workspace
        anchors.fill: parent; anchors.margins: 14; spacing: 14
        Pane {
            Layout.preferredWidth: 260; Layout.fillHeight: true
            background: Rectangle { color: "#1b2431"; radius: 10 }
            ScrollView {
                id: assetScroll
                anchors.fill: parent; clip: true
            ColumnLayout {
                width: assetScroll.availableWidth; spacing: 10
                Label { text: "素材与图层"; font.bold: true; font.pixelSize: 15 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 32
                        spacing: 6
                        Label { text: "名称"; Layout.fillWidth: true; color: "#a9bed8" }
                        Label { text: "用途"; Layout.preferredWidth: root.bodyNames.length ? 56 : 34; color: "#a9bed8" }
                        Label { text: "显示"; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignHCenter; color: "#a9bed8" }
                    }
                    ColumnLayout {
                        id: layerList
                        Layout.fillWidth: true
                        spacing: 3
                        property int dragFrom: -1
                        property int dropAt: -1
                        Repeater {
                            id: layerListRows
                            model: layerRows
                            delegate: Rectangle {
                                id: layerRow
                                required property int index
                                readonly property int layerIndex: root.orderedLayers[index] ?? 0
                                property alias nameControl: selectLayer
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 6
                                color: root.isTransformSelected(layerIndex) ? "#294669"
                                    : (selectLayer.hovered || layerToggle.hovered ? "#283950" : "#232e3e")
                                border.color: root.isTransformSelected(layerIndex) ? "#69a6fa" : "transparent"
                                RowLayout {
                                    anchors.fill: parent
                                    spacing: 0
                                    MouseArea {
                                        id: reorderGrip
                                        objectName: "skinLayerGrip" + layerRow.layerIndex
                                        Layout.preferredWidth: 22
                                        Layout.fillHeight: true
                                        hoverEnabled: true
                                        preventStealing: true
                                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                        property real pressY: 0
                                        Label {
                                            anchors.centerIn: parent
                                            text: "⠿"
                                            color: reorderGrip.containsMouse ? "#e4edfa" : "#a9bed8"
                                        }
                                        onPressed: function(mouse) { pressY = mouse.y; }
                                        onPositionChanged: function(mouse) {
                                            if (!pressed || (layerList.dragFrom === -1
                                                && Math.abs(mouse.y - pressY) < Qt.styleHints.startDragDistance)) return;
                                            layerList.dragFrom = layerRow.index;
                                            const y = mapToItem(layerList, mouse.x, mouse.y).y;
                                            const pitch = layerRow.height + layerList.spacing;
                                            layerList.dropAt = Math.max(0, Math.min(root.layers.length - 1, Math.floor(y / pitch)));
                                        }
                                        onReleased: {
                                            const from = layerList.dragFrom;
                                            const to = layerList.dropAt;
                                            layerList.dragFrom = -1;
                                            layerList.dropAt = -1;
                                            root.moveLayer(from, to);
                                        }
                                        onCanceled: {
                                            layerList.dragFrom = -1;
                                            layerList.dropAt = -1;
                                        }
                                        ToolTip.text: "拖动调整叠放顺序"
                                        ToolTip.delay: 650
                                        ToolTip.visible: containsMouse && !pressed
                                    }
                                    ItemDelegate {
                                        id: selectLayer
                                        objectName: "skinLayerName" + layerRow.layerIndex
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        text: root.layerName(layerRow.layerIndex)
                                        Accessible.name: text + "，" + root.layerRoleName(layerRow.layerIndex)
                                        leftPadding: 10
                                        rightPadding: 6
                                        background: Rectangle {
                                            color: "transparent"
                                            radius: 6
                                            border.color: selectLayer.visualFocus ? "#9bc4ff" : "transparent"
                                        }
                                        contentItem: RowLayout {
                                            spacing: 6
                                            Label {
                                                text: selectLayer.text
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                elide: Text.ElideMiddle
                                                color: root.layers[layerRow.layerIndex]?.skeleton ? "#e4edfa" : "#a9bed8"
                                            }
                                            Label {
                                                text: root.layerRoleName(layerRow.layerIndex)
                                                Layout.preferredWidth: root.bodyNames.length ? 56 : 34
                                                color: "#a9bed8"
                                                font.pixelSize: 12
                                            }
                                        }
                                        onClicked: root.chooseLayer(layerRow.layerIndex, false)
                                        MouseArea {
                                            anchors.fill: parent
                                            onPressed: selectLayer.forceActiveFocus(Qt.MouseFocusReason)
                                            onClicked: function(mouse) {
                                                root.chooseLayer(layerRow.layerIndex, !!(mouse.modifiers & Qt.ControlModifier));
                                            }
                                        }
                                        Keys.onPressed: function(event) {
                                            if (event.key === Qt.Key_Space && (event.modifiers & Qt.ControlModifier)) {
                                                if (!event.isAutoRepeat) root.chooseLayer(layerRow.layerIndex, true);
                                                event.accepted = true;
                                                return;
                                            }
                                            if (!(event.modifiers & Qt.AltModifier)) return;
                                            if (event.key !== Qt.Key_Up && event.key !== Qt.Key_Down) return;
                                            const target = layerRow.index + (event.key === Qt.Key_Up ? -1 : 1);
                                            root.moveLayer(layerRow.index, target);
                                            const row = layerListRows.itemAt(target);
                                            if (row) row.nameControl.forceActiveFocus();
                                            event.accepted = true;
                                        }
                                        ToolTip.text: root.layers[layerRow.layerIndex]?.skeleton || ""
                                        ToolTip.visible: hovered && ToolTip.text !== ""
                                        ToolTip.delay: 650
                                    }
                                    CheckBox {
                                        id: layerToggle
                                        objectName: "skinLayerVisible" + layerRow.layerIndex
                                        Layout.preferredWidth: 42
                                        Layout.fillHeight: true
                                        padding: 0
                                        enabled: !!root.layers[layerRow.layerIndex]?.skeleton
                                        checked: enabled && root.layers[layerRow.layerIndex]?.visible
                                        indicator.x: (width - indicator.width) / 2
                                        Accessible.name: "显示 " + selectLayer.text
                                        onClicked: root.updateLayer(layerRow.layerIndex, {visible: checked}, true)
                                    }
                                }
                                Rectangle {
                                    visible: layerList.dropAt === layerRow.index && layerList.dragFrom !== layerRow.index
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    y: layerList.dragFrom < layerRow.index ? parent.height - height : 0
                                    height: 2
                                    color: "#9bc4ff"
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    ActionButton { text: "打开骨骼"; Layout.fillWidth: true; onClicked: { root.dialogPurpose = "skeleton"; fileDialog.open(); } }
                    ActionButton { text: "指定图集"; Layout.fillWidth: true; onClicked: { root.dialogPurpose = "atlas"; fileDialog.open(); } }
                }
                ActionButton {
                    objectName: "skinPasteAssets"
                    text: "粘贴骨骼文件"
                    Layout.fillWidth: true
                    onClicked: root.importClipboard()
                }
                Label { text: "骨骼路径"; color: "#9eafc8" }
                TextField {
                    Layout.fillWidth: true; text: root.current.skeleton; selectByMouse: true; placeholderText: ".skel / .json"
                    onEditingFinished: if (text && text !== root.current.skeleton) root.loadSkeleton(text, root.selected, true)
                }
                Label { text: "图集路径"; color: "#9eafc8" }
                TextField {
                    Layout.fillWidth: true; text: root.current.atlas; selectByMouse: true; placeholderText: ".atlas"
                    onEditingFinished: {
                        try { if (text) root.adjust({atlas: Geometry.fileUrl(text)}); }
                        catch(error) { root.message = error.message; }
                    }
                }
                Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: root.layerStates[root.selected] || "未导入"; color: "#9ed5b9"; font.pixelSize: 12 }
                Label {
                    objectName: "skinInspectionStatus"
                    Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: 12; color: "#a6b8d0"
                    text: root.layerBusy[root.selected] ? "正在检测骨骼…" : (root.currentMetadata.error
                        || (root.currentMetadata.version ? "Spine " + root.currentMetadata.version + " · " + root.currentAnimations.length + " 个动画"
                            : (root.previewLayer(root.selected) ? root.previewLayer(root.selected).inspectionStatus : "")))
                }
                ActionButton { text: "移除当前层"; enabled: !!root.current.skeleton; onClicked: root.removeSelectedLayer() }
                Label { text: "素材不会被移动或修改。\nPNG 由 .atlas 自动读取。\n支持游戏已兼容的 Spine 版本。"; color: "#8296b0"; font.pixelSize: 12; lineHeight: 1.4 }
            }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
            RowLayout {
                Label { text: "02  立绘框预览"; font.bold: true; font.pixelSize: 15; Layout.fillWidth: true }
                ActionButton { text: "适应"; onClicked: root.fitPreview() }
                ActionButton { text: root.paused ? "继续" : "暂停"; onClicked: root.paused = !root.paused }
                ActionButton { text: "重播"; onClicked: ++root.replayKey }
            }
            RowLayout {
                ComboBox {
                    Layout.fillWidth: true
                    model: ["默认界面 · 103 × 166", "OL 界面 · 136 × 157", "十周年 · 172 × 227", "自定义宽高"]
                    onActivated: root.preset(currentIndex)
                }
                NumberField { Layout.preferredWidth: 65; value: root.frameWidth; minimum: 20; maximum: 2000; decimals: 0; onCommitted: function(n) { root.checkpoint(); root.frameWidth = n; } }
                Label { text: "×" }
                NumberField { Layout.preferredWidth: 65; value: root.frameHeight; minimum: 20; maximum: 2000; decimals: 0; onCommitted: function(n) { root.checkpoint(); root.frameHeight = n; } }
            }
            Rectangle {
                id: stage
                objectName: "skinDebuggerStage"
                Layout.fillWidth: true; Layout.fillHeight: true
                color: "#10151d"; radius: 10; border.color: "#303e51"; clip: true
                focus: true
                Keys.onPressed: function(event) {
                    let dx = 0, dy = 0;
                    if (event.key === Qt.Key_Left) dx = -1;
                    else if (event.key === Qt.Key_Right) dx = 1;
                    else if (event.key === Qt.Key_Up) dy = -1;
                    else if (event.key === Qt.Key_Down) dy = 1;
                    else return;
                    const step = event.modifiers & Qt.ShiftModifier ? 10 : 1;
                    root.transformSelection(dx * step / root.frameWidth, dy * step / root.frameHeight, 1, true);
                    event.accepted = true;
                }
                DropArea { anchors.fill: parent; onDropped: function(drop) { if(drop.hasUrls) root.loadDropped(drop.urls); } }
                Item {
                    id: portrait
                    objectName: "skinDebuggerPortrait"
                    width: root.frameWidth * root.previewZoom; height: root.frameHeight * root.previewZoom
                    anchors.centerIn: parent
                    Item {
                        width: root.frameWidth; height: root.frameHeight
                        scale: root.previewZoom; transformOrigin: Item.TopLeft
                        Rectangle { id: frameMask; anchors.fill: parent; radius: root.frameRadius; visible: false; color: "white" }
                        Item {
                            id: artwork
                            // Match the game's supersampled SkinArea/OpacityMask path.
                            // Fractions and height/175 still cancel to the same visible frame.
                            width: parent.width * 4
                            height: parent.height * 4
                            scale: root.crop ? 1 : 0.25
                            transformOrigin: Item.TopLeft
                            visible: !root.crop
                            Rectangle { anchors.fill: parent; color: root.backdrop }
                            Image {
                                anchors.fill: parent
                                source: root.skinResources.staticBackground
                                fillMode: Image.PreserveAspectCrop
                            }
                            Repeater {
                                id: layerRepeater
                                model: layerRows
                                delegate: SkinLayer {
                                    required property int index
                                    anchors.fill: parent
                                    z: root.orderedLayers.length - root.orderedLayers.indexOf(index)
                                    onStatusChanged: root.updateStatus(index, status)
                                    info: root.resolvedLayers[index] || Geometry.newLayer("preview")
                                    playback.findSource: function(name, clip) {
                                        const i = root.bodyIndex(name);
                                        const other = i >= 3 ? root.previewLayer(i) : null;
                                        if (!other?.loaded || !other.info.visible) return null;
                                        const list = other.metadata.animations || [];
                                        return !list.length || Geometry.animationDuration(list, clip) >= 0 ? other.playback : null;
                                    }
                                    onLoadedChanged: {
                                        if (loaded && root.showIntro && info.extraSide === "body"
                                                && root.layers[1].bodySources?.shown === info.rigName)
                                            Qt.callLater(function() { root.previewLayer(1)?.replay(); });
                                    }
                                    renderScale: root.renderScale
                                    paused: root.paused
                                    showIntro: root.showIntro
                                    includeActionsInFit: root.fitActions
                                    replayKey: root.replayKey
                                    debugBones: root.showBones
                                    onInspectingChanged: root.updateBusy(index, inspecting)
                                    onMetadataReady: function(data) { root.acceptMetadata(index, data); }
                                    onFitReady: function(result) { root.acceptFit(index, result); }
                                }
                            }
                        }
                        OpacityMask { anchors.fill: parent; visible: root.crop; source: artwork; maskSource: frameMask }
                        Rectangle { anchors.fill: parent; radius: root.frameRadius; color: "transparent"; border.color: "#7b98bd"; border.width: 1 / root.previewZoom }
                    }
                    Canvas {
                        anchors.fill: parent; visible: root.showGuides
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d"); ctx.clearRect(0,0,width,height);
                            ctx.strokeStyle="#707f9db8"; ctx.lineWidth=1; ctx.setLineDash([4,5]);
                            ctx.beginPath(); ctx.moveTo(width/2,0); ctx.lineTo(width/2,height); ctx.moveTo(0,height/2); ctx.lineTo(width,height/2); ctx.stroke();
                        }
                    }
                    Repeater {
                        model: layerRows
                        delegate: Rectangle {
                            required property int index
                            visible: root.showGuides && index < root.layers.length && root.isTransformSelected(index)
                            width: 10; height: 10; radius: 5; color: "#6caaff"; border.color: "#eef5ff"
                            x: (root.layers[index]?.x ?? 0.5) * portrait.width - width / 2
                            y: (root.layers[index]?.y ?? 0.5) * portrait.height - height / 2
                        }
                    }
                    MouseArea {
                        objectName: "skinDebuggerDragArea"
                        anchors.fill: parent
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        preventStealing: true
                        property real lastX: 0
                        property real lastY: 0
                        property bool moved: false
                        onPressed: function(mouse) {
                            stage.forceActiveFocus();
                            lastX = mouse.x; lastY = mouse.y; moved = false;
                        }
                        onPositionChanged: function(mouse) {
                            if (!pressed) return;
                            const dx = (mouse.x - lastX) / portrait.width;
                            const dy = (mouse.y - lastY) / portrait.height;
                            if (!dx && !dy) return;
                            root.transformSelection(dx, dy, 1, !moved);
                            lastX = mouse.x; lastY = mouse.y; moved = true;
                        }
                        onWheel: function(wheel) {
                            root.scaleSelected(Math.pow(1.08, wheel.angleDelta.y / 120), true);
                            wheel.accepted = true;
                        }
                    }
                }
                Label { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottomMargin: 16; text: "Ctrl + 点击名称多选  拖动移动  滚轮缩放  Shift 加速"; font.pixelSize: 12; color: "#8fa4c0" }
            }
            RowLayout {
                Label { text: "预览倍率"; color: "#9eafc8" }
                Slider { Layout.fillWidth: true; from: 0.5; to: 4; value: root.previewZoom; onMoved: root.previewZoom = value }
                Label { text: root.previewZoom.toFixed(1) + "×"; Layout.preferredWidth: 38 }
                CheckBox { text: "裁剪"; checked: root.crop; onClicked: root.crop = checked }
                CheckBox { text: "参考线"; checked: root.showGuides; onClicked: root.showGuides = checked }
            }
        }

        Pane {
            Layout.preferredWidth: 310; Layout.fillHeight: true
            background: Rectangle { color: "#1b2431"; radius: 10 }
            ScrollView {
                id: inspectorScroll
                anchors.fill: parent
                anchors.bottomMargin: 94
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded
            ColumnLayout {
                width: inspectorScroll.availableWidth
                spacing: 8
                Label { text: "03  调整与导出"; font.bold: true; font.pixelSize: 15 }
                Label { Layout.fillWidth: true; text: root.current.skeleton ? root.layerName(root.selected) : root.layerRoleName(root.selected); elide: Text.ElideMiddle; color: "#9bc4ff" }
                ComboBox {
                    objectName: "skinLayerRole"
                    Layout.fillWidth: true
                    enabled: !!root.current.skeleton
                    model: ["背景 (bg)", "人物 (body)", "前景 (front)"].concat(
                        root.selected >= 3 && (!root.current.extraSide || root.current.extraSide === "body")
                            ? ["附加人物", "仅预览"] : [])
                    currentIndex: root.selected < 3 ? root.selected : root.current.extraSide === "body" ? 3
                        : !root.current.extraSide ? 4 : -1
                    displayText: currentIndex < 0 ? "指定骨骼用途" : currentText
                    Accessible.name: "骨骼用途"
                    onActivated: function(index) { root.assignRole(index); }
                }
                RowLayout {
                    visible: root.current.extraSide === "body"
                    CheckBox {
                        text: "跟随主人物位置"
                        checked: !root.current.independent
                        onClicked: root.adjust(Object.assign({}, root.current, {independent:!checked}))
                    }
                    ActionButton { text: "分配动作"; onClicked: root.chooseLayer(1, false) }
                }
                GridLayout {
                    columns: 2; columnSpacing: 10
                    Label { text: "缩放比例" }
                    NumberField { objectName: "skinScaleField"; Layout.fillWidth: true; value: root.current.scale; minimum: 0.001; maximum: 100; onCommitted: function(n) { root.adjust({scale:n}); } }
                    Label { text: "水平偏移" }
                    NumberField { Layout.fillWidth: true; value: root.current.x; onCommitted: function(n) { root.adjust({x:n}); } }
                    Label { text: "垂直偏移" }
                    NumberField { Layout.fillWidth: true; value: root.current.y; onCommitted: function(n) { root.adjust({y:n}); } }
                    Label { text: "旋转角度（°）" }
                    NumberField {
                        objectName: "skinBodyRotation"
                        Layout.fillWidth: true
                        value: root.current.rotation || 0
                        minimum: -360
                        maximum: 360
                        decimals: 2
                        property bool angleEdited: false
                        onTextEdited: angleEdited = true
                        onCommitted: function(n) {
                            if (angleEdited) root.rotateSelected(n);
                            angleEdited = false;
                        }
                    }
                }
                Label { Layout.fillWidth: true; text: "偏移以框宽 / 框高为 1；0.5 表示中点。预览倍率不会改变这些参数。"; wrapMode: Text.WordWrap; color: "#899fb9"; font.pixelSize: 12 }
                RowLayout {
                    ActionButton { text: "缩小"; onClicked: root.scaleSelected(1/1.1,true) }
                    ActionButton { text: "放大"; onClicked: root.scaleSelected(1.1,true) }
                    ActionButton { text: "复位"; onClicked: root.adjust({x:0.5,y:0.5,scale:1,rotation:0}) }
                }
                RowLayout {
                    ActionButton { objectName: "skinFitFirstFrame"; text: "首帧入框"; enabled: root.readyForFit; onClicked: root.fitSelected(false) }
                    ActionButton { objectName: "skinFitAnimation"; text: "整段动画入框"; enabled: root.readyForFit; onClicked: root.fitSelected(true) }
                }
                RowLayout {
                    Label { text: "入框留白（像素）" }
                    NumberField { Layout.fillWidth: true; value: root.fitPadding; minimum: 0; maximum: Math.max(0, Math.min(root.frameWidth,root.frameHeight)/2-1); decimals: 1; onCommitted: function(n) { root.fitPadding = n; } }
                }
                CheckBox {
                    objectName: "skinBackgroundFollowsBody"
                    text: "背景跟随人物动画"
                    visible: root.selected < 2
                    checked: root.backgroundFollowsBody
                    onClicked: root.setBackgroundFollowsBody(checked)
                }
                Label {
                    Layout.fillWidth: true
                    visible: root.selected < 2 && root.missingBackgroundAnimations.length > 0
                    text: "背景缺少同名动画：" + root.missingBackgroundAnimations.join("、")
                    wrapMode: Text.WordWrap
                    color: "#ffbf8a"
                    font.pixelSize: 12
                }
                RowLayout {
                    visible: root.current.extraSide === "body"
                    ComboBox {
                        id: auxiliaryClip
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Accessible.name: "附加人物动画"
                        model: parent.visible ? root.currentAnimations : []
                        textRole: "name"
                    }
                    ActionButton {
                        text: "单独试播"
                        enabled: !!auxiliaryClip.currentText && root.current.visible
                        onClicked: root.previewBody(auxiliaryClip.currentText)
                    }
                }
                Repeater {
                    model: Geometry.animationKeys
                    delegate: ColumnLayout {
                        id: actionRow
                        required property string modelData
                        required property int index
                        readonly property string title: ["待机","出场","攻击","技能","受伤","击杀"][index]
                        readonly property string rig: root.current.bodySources?.[modelData] || ""
                        Layout.fillWidth: true
                        visible: root.current.extraSide !== "body"
                        RowLayout {
                            Label { text: actionRow.title + "动画" }
                            AnimationField {
                                objectName: "skin" + actionRow.modelData[0].toUpperCase() + actionRow.modelData.slice(1) + "Animation"
                                enabled: root.canEditAnimations
                                emptyText: actionRow.index ? "不播放（留空）" : "默认姿势（留空）"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                animationName: root.current[actionRow.modelData] || ""
                                animations: root.animationsFor(actionRow.modelData)
                                onCommitted: function(name) { root.setAnimation(actionRow.modelData, name); }
                            }
                            ActionButton {
                                visible: actionRow.index > 0
                                text: "试播"
                                onClicked: root.previewAction(actionRow.modelData)
                            }
                        }
                        RowLayout {
                            visible: root.selected === 1 && actionRow.index > 0 && root.bodyNames.length > 0
                            Label { text: "动作来源" }
                            ComboBox {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Accessible.name: actionRow.title + "骨骼"
                                model: [root.layerName(1)].concat(root.bodyNames)
                                currentIndex: root.bodyNames.indexOf(actionRow.rig) + 1
                                onActivated: function(i) { root.setSource(actionRow.modelData, i ? root.bodyNames[i-1] : ""); }
                            }
                            ComboBox {
                                visible: !!actionRow.rig
                                Accessible.name: actionRow.title + "播放方式"
                                model: ["替换","叠加"]
                                currentIndex: root.current.bodyOverlays?.[actionRow.modelData] ? 1 : 0
                                onActivated: function(i) { root.setOverlay(actionRow.modelData, i === 1); }
                            }
                        }
                    }
                }
                GridLayout {
                    columns: 2
                    Label { text: "渲染比例" }
                    NumberField { Layout.fillWidth: true; value: root.renderScale; minimum: 0.01; maximum: 10; onCommitted: function(n) { root.checkpoint(); root.renderScale=n; } }
                }
                Label {
                    Layout.fillWidth: true
                    visible: root.current.extraSide !== "body"
                    text: Geometry.animationKeys.map((key,i) =>
                        ["待机","出场","攻击","技能","受伤","击杀"][i] + "：" + root.animationSummary(key)).join("\n")
                    wrapMode: Text.WordWrap
                    font.pixelSize: 12
                    color: "#899fb9"
                }
                RowLayout {
                    CheckBox { text: "重播时含出场"; checked: root.showIntro; onClicked: root.showIntro=checked }
                    CheckBox { text: "骨骼"; checked: root.showBones; onClicked: root.showBones=checked }
                }
                CheckBox { text: "入框时包含战斗动作"; checked: root.fitActions; onClicked: root.fitActions=checked }
                RowLayout {
                    ActionButton { text: "撤销"; enabled: root.history.length > 0; onClicked: root.undo() }
                    ActionButton { text: "重做"; enabled: root.future.length > 0; onClicked: root.redo() }
                    ActionButton { text: "背景色"; onClicked: root.backdrop = root.backdrop.toString()==="#e4e8ef" ? "#292e39" : "#e4e8ef" }
                }
                Label { text: "复制到皮肤的 extra_data"; font.bold: true }
                ScrollView {
                    Layout.fillWidth: true; Layout.preferredHeight: 170; Layout.minimumHeight: 170
                    TextArea { id: output; objectName: "skinDebuggerOutput"; text: root.luaOutput; readOnly: true; selectByMouse: true; font.family: "Consolas"; font.pixelSize: 12; wrapMode: TextEdit.NoWrap }
                }
            }
            }
            ColumnLayout {
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                spacing: 8
                ActionButton {
                    id: copyButton
                    objectName: "skinDebuggerCopyButton"
                    text: "复制 extra_data"; Layout.fillWidth: true
                    enabled: root.layers.slice(0, 3).some(function(layer){return !!layer.skeleton})
                    background: Rectangle { radius: 4; color: copyButton.enabled ? (copyButton.down ? "#3265b0" : "#4d8ff7") : "#334256" }
                    contentItem: Text { text: copyButton.text; font: copyButton.font; color: "#ffffff"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: root.copyText(root.luaOutput)
                }
                RowLayout {
                    ActionButton { objectName: "skinOpenConfig"; text: "导入配置"; Layout.fillWidth: true; onClicked: {root.importKind="extra"; importDialog.open();} }
                    ActionButton {
                        text: "复制骨骼字段"; Layout.fillWidth: true
                        enabled: !!root.layers[1].skeleton
                        onClicked: root.copyRigFields()
                    }
                }
                RowLayout {
                    ActionButton { text: "复制工程"; Layout.fillWidth: true; onClicked: root.copyText(root.projectOutput) }
                    ActionButton { text: "恢复工程"; Layout.fillWidth: true; onClicked: {root.importKind="project"; importDialog.open();} }
                }
            }
        }
    }
    }
}
