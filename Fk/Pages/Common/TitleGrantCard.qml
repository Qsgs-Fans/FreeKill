// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Fk

// 每条独立走大厅 Toast 队列。进房时暂停，回到大厅后继续。
Timer {
  property bool canShow: false
  interval: 1100
  repeat: true
  running: canShow
  onTriggered: {
    const grant = Config.pendingTitleGrants[0];
    if (!canShow || !grant) return;
    App.showToast("获得新称号「" + grant.title + "」");
    Config.shiftTitleGrant();
  }
}
