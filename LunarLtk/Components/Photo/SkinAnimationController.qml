import QtQuick

QtObject {
  id: root
  property var target: null
  property bool ready: false
  property string normalAnim: ""
  property string shownAnim: ""
  property string attackAnim: ""
  property string skillAnim: ""
  property string hurtAnim: ""
  property string killAnim: ""
  property string activeAction: ""
  property double actionStartedAt: 0
  property int priorityProtectionMs: 800
  property int generation: 0
  // 每个人物骨骼拥有独立轨道。主人物只在替换动作确实起播后才让位。
  property bool auxiliary: false
  property var sources: ({})
  property var overlays: ({})
  property var findSource: null
  property var alternate: null
  readonly property bool covered: !!alternate?.activeAction && !overlays[alternate.activeAction]
  readonly property bool rendered: auxiliary ? !!activeAction : !covered
  readonly property bool eventOnly: !normalAnim && !shownAnim && !!(attackAnim || skillAnim || hurtAnim || killAnim)
  readonly property bool artworkEnabled: !eventOnly || !!activeAction

  function stopAlternate() {
    const previous = alternate;
    alternate = null;
    if (previous?.activeAction) previous.restoreIdle();
  }
  function restoreIdle() {
    stopAlternate();
    ++generation;
    activeAction = "";
    actionStartedAt = 0;
    if (!target || !ready) return;
    target.clearTracks();
    target.setToSetupPose();
    target.visible = auxiliary || !eventOnly;
    if (!auxiliary && normalAnim) target.setAnimation(0, normalAnim, true);
  }
  function playOnce(name, action) {
    if (!target || !ready || !name) return false;
    ++generation;
    target.clearTracks();
    target.setToSetupPose();
    target.visible = true;
    target.setAnimation(0, name, false);
    if (!target.isPlaying(0)) { restoreIdle(); return false; }
    activeAction = action;
    actionStartedAt = Date.now();
    if (!auxiliary && normalAnim) target.addAnimation(0, normalAnim, true, 0);
    return true;
  }
  function start(includeShown) {
    if (auxiliary) return;
    restoreIdle();
    if (includeShown && shownAnim) playAction("shown");
  }
  function playAlternate(source, clip, action) {
    const other = findSource && findSource(source, clip);
    if (!other?.auxiliary || !other.playOnce(clip, action)) return false;
    if (alternate !== other) stopAlternate();
    if (activeAction) restoreIdle();
    alternate = other;
    return true;
  }
  function playAction(action) {
    if (auxiliary) return false;
    const names = {shown: shownAnim, attack: attackAnim, skill: skillAnim, hurt: hurtAnim, kill: killAnim};
    const priority = {shown: 0, attack: 1, skill: 2, hurt: 3, kill: 4};
    if (!names[action] || !ready) return false;
    // 保护窗内按优先级拦截低优先级覆盖；过窗后允许后发动作接管；kill 保持全程保护。
    const current = alternate?.activeAction || activeAction;
    const currentStartedAt = alternate?.activeAction ? alternate.actionStartedAt : actionStartedAt;
    const isProtected = current === "kill" || (Date.now() - currentStartedAt < priorityProtectionMs);
    if (current && isProtected && priority[action] < priority[current]) return false;
    const source = sources[action];
    if (source) return playAlternate(source, names[action], action);
    stopAlternate();
    return playOnce(names[action], action);
  }
  onTargetChanged: { ++generation; activeAction = ""; actionStartedAt = 0; }
  onReadyChanged: if (!ready) { ++generation; activeAction = ""; actionStartedAt = 0; stopAlternate(); }
  property Connections completion: Connections {
    target: root.target
    ignoreUnknownSignals: true
    function onComplete(trackIndex, loopCount) {
      if (trackIndex !== 0 || !root.activeAction) return;
      const expected = root.generation;
      // Do not mutate Spine tracks inside its animation-completion callback.
      Qt.callLater(function() {
        if (expected !== root.generation || !root.target || !root.ready) return;
        if (!root.auxiliary && root.normalAnim) {
          root.activeAction = "";
          root.actionStartedAt = 0;
        }
        else root.restoreIdle();
      });
    }
  }
}
