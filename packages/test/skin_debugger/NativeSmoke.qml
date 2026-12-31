import QtQuick
import "../../Fk/Tools/SkinDebugger/Geometry.js" as Geometry

Item {
    id: root
    property var editor
    property var importTest
    property int step: 0
    property int ticks: 0
    property string outputDir: Qt.application.arguments.filter(function(arg) { return arg.indexOf("--skin-debugger-output=") === 0; }).join("").replace("--skin-debugger-output=", "")
    function assertTrue(condition, message) {
        if (!condition) { console.error("SKIN_DEBUGGER_FAIL", message); Qt.exit(1); throw new Error(message); }
    }
    function start() {
        if (Qt.application.arguments.indexOf("--mingjiang") >= 0) {
            const component = Qt.createComponent(Qt.resolvedUrl("MingjiangSmoke.qml"));
            assertTrue(component.status === Component.Ready, component.errorString());
            importTest = component.createObject(root, {editor:editor}); importTest.start(); return;
        }
        if (Qt.application.arguments.some(function(arg) { return arg.indexOf("--skin-debugger-import-assets=") === 0; })) {
            const component = Qt.createComponent(Qt.resolvedUrl("ZhonghuiSmoke.qml"));
            assertTrue(component.status === Component.Ready, component.errorString());
            importTest = component.createObject(root, {editor:editor}); importTest.start(); return;
        }
        const base = Geometry.fileUrl(AppPath + "/assets/lunarltk/skel/1OK0I0/");
        editor.loadFolder(base);
        poll.start();
    }
    // 用本机骨骼走真实粘贴入口，不改系统剪贴板。
    function testPaste() {
        const loader = Array.from(editor.contentItem.children).find(item => String(item.source).endsWith("Probe.qml"));
        assertTrue(!!loader, "clipboard probe");
        loader.sourceComponent = fakeClipboard;
        clipboardFiles = [editor.layers[0].skeleton, editor.layers[1].skeleton,
            Geometry.fileUrl(AppPath + "/assets/lunarltk/skel/3C5sK2/daiji.skel")];
        editor.importClipboard();
        step = 4;
    }
    property var clipboardFiles: []
    Component {
        id: fakeClipboard
        Item { function clipboardAssets() { return root.clipboardFiles; } }
    }
    Timer { interval: 30000; running: true; onTriggered: root.assertTrue(false, "watchdog timeout") }
    Timer {
        id: poll
        interval: 150; repeat: true
        onTriggered: {
            ++root.ticks;
            if (root.ticks > 150) { root.assertTrue(false, "Timed out waiting for native skin layers"); return; }
            if (root.step === 0) {
                if (!root.editor.previewLayer(0).loaded || !root.editor.previewLayer(1).loaded
                    || !root.editor.currentMetadata.version || root.editor.layerBusy[1]) return;
                root.assertTrue(root.editor.currentMetadata.version === "4.0", "native metadata version");
                root.assertTrue(root.editor.currentAnimations.length === 2, "native animation list");
                root.editor.layers = Geometry.applyExtra(root.editor.layers, {scale:1.2,x_offset:0,y_offset:0.9,normal_anim:"DaiJi",shown_anim:"ChuChang"});
                root.assertTrue(root.editor.previewLayer(0).status.indexOf("已加载") === 0, "background status");
                root.assertTrue(root.editor.previewLayer(1).status.indexOf("已加载") === 0, "body status");
                root.assertTrue(root.editor.previewLayer(0).isPlaying() && root.editor.previewLayer(1).isPlaying(), "native animations started");
                root.editor.paused = true;
                root.editor.adjust({x:0.123456,y:0.876543,scale:1.35});
                const data = Geometry.parseExtra(root.editor.luaOutput);
                root.assertTrue(data.body_x_offset === 0.123456 && data.body_scale === 1.35, "Lua export");
                root.editor.undo();
                root.assertTrue(root.editor.current.x === 0 && root.editor.current.scale === 1.2, "undo");
                root.editor.redo();
                root.assertTrue(root.editor.current.x === 0.123456, "redo");
                const project = Geometry.parseProject(root.editor.projectOutput);
                root.assertTrue(project.layers[1].x === 0.123456, "project round trip");
                root.editor.undo();
                console.log("SKIN_DEBUGGER_NATIVE_LAYERS_OK");
                root.editor.fitSelected(false);
                root.assertTrue(!!root.editor.pendingFit, "first frame fit started");
                root.step = 10;
                return;
            }
            if (root.step === 10) {
                if (root.editor.pendingFit) return;
                root.assertTrue(root.editor.message.indexOf("已按首帧") !== -1, "first frame fit applied: " + root.editor.message);
                root.assertTrue(root.editor.current.scale > 0 && root.editor.current.scale !== 1.2, "fitted geometry");
                root.editor.undo();
                root.assertTrue(root.editor.current.x === 0 && root.editor.current.scale === 1.2, "fit undo");
                root.editor.showIntro = true;
                root.editor.fitSelected(true);
                root.assertTrue(!!root.editor.pendingFit, "animation fit started");
                root.step = 11;
                return;
            }
            if (root.step === 11) {
                if (root.editor.pendingFit) return;
                root.assertTrue(root.editor.message.indexOf("已按整段动画") !== -1, "whole animation fit applied: " + root.editor.message);
                const fitData = Geometry.parseExtra(root.editor.luaOutput);
                root.assertTrue(fitData.body_scale > 0 && fitData.body_scale !== 1.2, "fitted export");
                root.editor.undo();
                root.editor.showIntro = false;
                console.log("SKIN_DEBUGGER_METADATA_AND_FIT_OK");
                root.editor.loadSkeleton(Geometry.fileUrl(AppPath + "/assets/lunarltk/skel/1OK0I0/missing.skel"), 2, false);
                root.editor.renderScale = 0.5;
                root.step = 1;
                return;
            }
            if (root.step === 1) {
                if (!root.editor.layerMetadata[2].error || root.editor.previewLayer(2).loaded
                    || !root.editor.previewLayer(0).loaded || !root.editor.previewLayer(1).loaded) return;
                root.assertTrue(root.editor.previewLayer(1).isPlaying(), "reload after changing render scale");
                root.editor.updateLayer(2, {skeleton:"", atlas:""}, false);
                root.editor.renderScale = 1;
                root.step = 2;
                console.log("SKIN_DEBUGGER_FAILURE_AND_RELOAD_OK");
                return;
            }
            if (root.step === 2) {
                if (!root.editor.previewLayer(0).loaded || !root.editor.previewLayer(1).loaded) return;
                if (root.outputDir) {
                    console.log("SKIN_DEBUGGER_CAPTURE_START");
                    root.editor.capturePreview(function(result) {
                        root.assertTrue(result.saveToFile(root.outputDir + "/debugger-native.png"), "native screenshot");
                        root.testPaste();
                    });
                    root.step = 3;
                } else root.testPaste();
            }
            if (root.step === 4) {
                if (!root.editor.previewLayer(3)?.loaded) return;
                root.editor.updateLayer(3, {visible: true}, false);
                root.editor.setLayerSelection([0, 3]);
                root.clipboardFiles = [root.clipboardFiles[2]];
                root.editor.importClipboard();
                root.assertTrue(root.editor.layers.length === 3 && !root.editor.layers[0].skeleton
                    && !root.editor.previewLayer(3) && !root.editor.groupedSelection.length, "paste clears all old layers");
                root.step = 5;
            }
            if (root.step === 5) {
                if (!root.editor.previewLayer(1)?.loaded) return;
                root.assertTrue(!root.editor.previewLayer(0).loaded && root.editor.selected === 1
                    && root.editor.current.skeleton === root.clipboardFiles[0]
                    && root.editor.currentAnimations.length > 0, "only pasted body is loaded");
                root.editor.undo();
                root.assertTrue(root.editor.layers.length === 4 && root.editor.layers[3].visible, "undo paste");
                poll.stop();
                console.log("SKIN_DEBUGGER_NATIVE_PASS"); Qt.quit();
            }
        }
    }
}
