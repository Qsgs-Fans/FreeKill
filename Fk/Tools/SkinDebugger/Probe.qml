import QtQuick
import "native/SkinInspector" as Native

Item {
    id: root
    readonly property bool busy: probe.busy
    signal completed(var result)
    function clipboardAssets() { return probe.clipboardAssets(); }
    function inspect(skeleton, atlas, animations, whole, token, rotation) {
        probe.inspect(skeleton, atlas, animations, whole, token, rotation || 0);
    }
    Native.SkeletonProbe { id: probe; onCompleted: function(result) { root.completed(result); } }
}
