import QtQuick
import Fk
import LunarLtk
import "../../LunarLtk/Components/Photo" as Photo
import "../../Fk/Tools/SkinDebugger/Geometry.js" as Geometry
import "../../Fk/Tools/SkinDebugger/SkinConfig.js" as SkinConfig
Item {
    id: root
    property var editor
    property var urls: []
    property string folder: Geometry.fileUrl("E:/名将杀皮肤/白起/苍隼破穹/")
    Photo.SkinArea { id:gameSkin; width:103; height:166 }
    property var gameModel
    property var exportedSkin
    property int step: 0
    property string stem: "hero_baiqi_cangsunpoqiong_"
    function check(ok, why) {
        if (!ok) { console.error("MJS_FAIL",why);Qt.exit(1);throw new Error(why) }
    }
    Component {
        id: clipboard
        Item { function clipboardAssets() { return root.urls; } }
    }
    function start() {
        const loader = Array.from(editor.contentItem.children).find(item => String(item.source).endsWith("Probe.qml"));
        loader.sourceComponent = clipboard
        urls = ["VxBack","BgFront","Ren","BgBack","VxFront"].map(n=>folder+stem+n+".skel")
        editor.importClipboard()
        check(editor.layers.length===5 && editor.selected===1, "import: "+editor.message)
        poll.start()
    }
    Timer { interval:42000;running:true;onTriggered:{
        const e=root.editor
        console.log("MJS_DIAG",root.step,e.message,JSON.stringify(e.layerStates),JSON.stringify(e.layers.map((l,i)=>[l.kill,l.normal,l.scale,e.previewLayer(i)?.loaded,e.previewLayer(i)?.inspectionStatus])))
        Qt.exit(2)
    }}
    Timer {
        id:poll
        repeat:true;interval:150
        onTriggered:{
            const e=root.editor
            if(root.step===0){
                if(!e.layers.every((l,i)=>e.previewLayer(i)?.loaded && l.kill) || e.pendingFit)return
                console.log("MJS_LOADED", e.message, JSON.stringify(e.orderedLayers))
                root.check(e.orderedLayers.join(",")==="4,2,1,3,0","order")
                root.check(e.layers.every(l=>l.normal==="Idle" && l.shown==="Enter" && l.attack==="Attack" && l.skill==="Skill" && l.kill==="Kill" && l.visible),"animation")
                root.check(e.current.scale<1 && e.selectedIndices.length===5,"automatic fit")
                e.fitSelected(true)
                root.step=1
            }else if(root.step===1){
                if(e.pendingFit)return
                root.check(e.layers.every(l=>l.scale===e.current.scale && l.scale<1),"fit: "+e.message)
                console.log("MJS_FIT",e.current.scale,e.current.x,e.current.y,typeof Backend.supportsSpine42Sequences)
                e.previewAction("kill")
                root.check(e.layers.every((l,i)=>e.previewLayer(i).activeAction==="kill"),"kill")
                root.step=2
            }else if(root.step===2){
                if(e.layers.some((l,i)=>e.previewLayer(i).activeAction!==""))return
                e.updateLayer(3,{x:0.137,skill:""},false)
                e.moveLayer(0,1)
                const cfg=SkinConfig.parse(e.rigOutput)
                root.check(SkinConfig.parse(e.luaOutput,e.layers).body===cfg.body,"extra_data import")
                root.check(cfg.body===root.stem+"Ren" && cfg.extra_data.extra_bg[0]===root.stem+"VxBack" && cfg.extra_data.extra_front[0]===root.stem+"VxFront","export")
                const r=SkinConfig.resolve(cfg,root.folder,e.localFileExists)
                root.check(r.layers[3].x===0.137 && r.layers[3].skill==="" && r.layers[3].kill==="Kill" && r.layerOrder.join(",")==="2,4,1,3,0","round trip")
                root.check(Geometry.parseProject(e.projectOutput).layers[4].kill==="Kill","project")
                console.log("MJS_KILL_ROUNDTRIP")
                cfg.path="fixture"
                cfg.files=e.layers.map(l=>l.rigName+".skel")
                cfg.is_skel=true
                root.exportedSkin=Ltk.resolveSkeletonSkin(cfg)
                root.exportedSkin.path=root.folder
                root.gameModel=Array.from(gameSkin.children).find(o=>typeof o.itemAt==="function")
                root.check(!!root.gameModel,"game model")
                root.urls=[Geometry.fileUrl(AppPath+"/assets/lunarltk/skel/1OK0I0/daiji.skel")]
                e.importClipboard()
                root.check(e.layers.length===3 && !e.layers[1].mingjiang && !e.luaOutput.includes("extra_front"),"clear")
                root.step=3
            }else if(root.step===3){
                if(!e.previewLayer(1)?.loaded || !e.current.normal)return
                console.log("MJS_LEGACY",e.current.normal)
                root.step=30
                root.gameModel.model=[root.exportedSkin]
            }else if(root.step===30){
                const host=root.gameModel.itemAt(0)
                if(!host?._skeletonsStarted)return
                root.check(host._layers.length===5 && host._layers.every(l=>l.loadOk),"all layers loaded")
                root.check(host._layers.some(l=>l.x===103*0.137),"position override")
                root.check(gameSkin.playAction("kill") && host._layers.every(l=>l.activeAction==="kill"),"core kill")
                const zs=host._layers.map(l=>l.z || l.parent.z).sort()
                root.check(zs.join(",")==="1,2,3,4,5" && host.layerZ(root.stem+"BgFront")===5,"layer order")
                console.log("MJS_CORE_OK",zs)
                root.step=31
            }else if(root.step===31){
                if(root.gameModel.itemAt(0)._layers.some(l=>l.activeAction))return
                root.gameModel.model=[]
                e.loadFolder(root.folder)
                root.step=4
            }else if(root.step===4){
                if(e.layers.length!==5 || !e.layers.every((l,i)=>e.previewLayer(i)?.loaded && l.kill))return
                e.loadFolder(Geometry.fileUrl("E:/名将杀皮肤/刘弗陵/少帝鸿威/"))
                root.step=5
            }else if(root.step===5){
                if(e.layers.length!==4 || !e.layers.every((l,i)=>e.previewLayer(i)?.loaded))return
                console.log("MJS_FOUR",e.current.normal,e.current.shown,e.current.kill)
                e.loadFolder(Geometry.fileUrl("E:/名将杀皮肤/simazhong/原画/"))
                root.step=6
            }else if(root.step===6){
                if(e.layers.length!==3 || !e.previewLayer(1)?.loaded || !e.current.normal)return
                console.log("MJS_SINGLE",e.current.normal,e.current.shown,e.current.kill)
                e.loadFolder(Geometry.fileUrl("E:/名将杀皮肤/刘备/三军听令/"))
                root.step=7
            }else if(root.step===7){
                if(e.layers.length!==6 || !e.layers.every((l,i)=>e.previewLayer(i)?.loaded))return
                root.check(e.layers[2].rigName.endsWith("BgFront1") && e.layers[4].rigName.endsWith("BgFront2"),"numbered fronts")
                console.log("MJS_SIX",e.current.normal,e.current.shown,e.current.kill)
                const cfg={"extra_data": {"skill_anim": "Skill", "scale": 0.039259, "normal_anim": "Idle", "kill_anim": "Kill", "shown_anim": "Enter", "attack_anim": "Attack", "x_offset": 0.46926, "y_offset": 0.387403, "extra_bg": ["hero_baiqi_cangsunpoqiong_VxBack"], "extra_front": ["hero_baiqi_cangsunpoqiong_VxFront"]}, "name": "苍隼破穹", "path": "https://cnb.cool/Rem-2026/pic/-/git/raw/master/skels/白起_苍隼破穹/", "files": ["hero_baiqi_cangsunpoqiong_BgBack.skel", "hero_baiqi_cangsunpoqiong_BgBack.atlas", "hero_baiqi_cangsunpoqiong_BgBack.png", "hero_baiqi_cangsunpoqiong_VxBack.skel", "hero_baiqi_cangsunpoqiong_VxBack.atlas", "hero_baiqi_cangsunpoqiong_VxBack.png", "hero_baiqi_cangsunpoqiong_Ren.skel", "hero_baiqi_cangsunpoqiong_Ren.atlas", "hero_baiqi_cangsunpoqiong_Ren.png", "hero_baiqi_cangsunpoqiong_BgFront.skel", "hero_baiqi_cangsunpoqiong_BgFront.atlas", "hero_baiqi_cangsunpoqiong_BgFront.png", "hero_baiqi_cangsunpoqiong_VxFront.skel", "hero_baiqi_cangsunpoqiong_VxFront.atlas", "hero_baiqi_cangsunpoqiong_VxFront.png"], "is_skel": true, "body": "hero_baiqi_cangsunpoqiong_Ren", "front": "hero_baiqi_cangsunpoqiong_BgFront", "bg": "hero_baiqi_cangsunpoqiong_BgBack"}
                root.check(SkinCache.missing(cfg).length===0,"15 cached files: "+SkinCache.directory(cfg))
                const old=Config.reduceMjsEffects
                Config.reduceMjsEffects=false
                const full=Ltk.resolveSkeletonSkin(cfg)
                Config.reduceMjsEffects=true
                const light=Ltk.resolveSkeletonSkin(cfg)
                Config.reduceMjsEffects=old
                root.check(full.extraBg.length===1 && full.extraFront.length===1 && !light.extraBg.length && !light.extraFront.length, "effects")
                root.exportedSkin=light
                root.gameModel.model=[full]
                root.step=8
            }else if(root.step===8 || root.step===9){
                const host=root.gameModel.itemAt(0)
                if(!host?._skeletonsStarted)return
                root.check(host.bodyReady && host._layers.length===(root.step===8?5:3) && host._layers.every(l=>l.loadOk),"registered layers")
                root.check(gameSkin.playAction("attack") && host._layers.every(l=>l.activeAction==="attack"),"registered actions")
                console.log("MJS_REGISTERED",host.skin.path,host._layers.length)
                if(root.step===8){
                    root.step=9
                    root.gameModel.model=[root.exportedSkin]
                    return
                }
                console.log("MJS_PASS")
                poll.stop();Qt.quit()
            }
        }
    }
}
