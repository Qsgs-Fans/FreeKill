pragma Singleton
import QtQuick

Item {
  id: root

  property bool newAccountGuidePending: false

  signal commandGot(variant sender, string command, variant data)

  Connections {
    target: GlobalChat
    function onSendRequested(text) {
      Cpp.notifyServer("GlobalChat", { msg: text });
    }
  }

  Connections {
    target: Backend
    function onNotifyUI(command, data) {
      if (command === "Setup") {
        Config.resetTitleSession();
        Config.resetCloudBanSession();
        TitleBank.refresh();
      } else if (command === "BackToStart") {
        if (!(data && data.preserveSession === true)) {
          Config.resetTitleSession();
          Config.resetCloudBanSession();
          Config.consoleStartRequested = false;
        }
      } else if (command === "SetServerSettings") {
        Config.resetGeneralUpdates(Cpp.self?.id || RoomInvites.accountId);
        Config.resetTitleSession();
        Config.resetCloudBanSession();
        TitleBank.refresh();
        const features = JSON.parse(JSON.stringify(data[2] || []));
        Config.titleServerSupported = Array.isArray(features) && features.includes("PlayerTitles");
        Config.cloudBanSupported = Array.isArray(features) && features.includes("CloudBanSchemes");
        if (Config.consoleStartRequested || Config.titleServerSupported) Config.requestTitleProfile();
        if (Config.consoleStartRequested || Config.cloudBanSupported) Config.requestCloudBanSchemes();
        // 普通单机不请求测试服战功。首次 LobbyTask 会在收包期间初始化房间线程。
        if (Config.consoleStartRequested && typeof ClientInstance !== "undefined" && ClientInstance
            && Lua.ev("Fk.packages.player_achievements and Fk.packages.player_achievements.testMode == true") === true) {
          ClientInstance.notifyServer("LobbyTask", ["player_achievements.test_console", { action: "profile" }]);
        }
      } else if (command === "GeneralUpdates") {
        Config.applyGeneralUpdates(data);
      } else if (command === "TitleProfile") {
        Config.applyTitleProfile(data);
      } else if (command === "CloudBanSchemeLimits") {
        Config.applyCloudBanLimits(data);
      } else if (command === "CloudBanSchemes") {
        Config.applyCloudBanSchemes(data);
      } else if (command === "TitleGranted") {
        Config.applyTitleGranted(data);
      } else if (command === "AchievementProfile") {
        const d = JSON.parse(JSON.stringify(data || {}));
        if (d.supported === true && typeof d.playerId === "number" && typeof d.points === "number") {
          Config.applyPlayerAchievementPoints(d.playerId, d.points);
        }
        if (Config.consoleStartRequested && !Config.titleTestEdition && Array.isArray(d.unlockedRewards)) {
          Config.syncConsoleUnlockedTitles(d.unlockedRewards);
        }
      } else if (command === "PlayerTitle") {
        Config.applyPlayerTitle(data);
      } else if (command === "PlayerTitlesSnapshot") {
        const titles = JSON.parse(JSON.stringify(data));
        if (Array.isArray(titles)) for (const title of titles) Config.applyPlayerTitle(title);
      }
      root.notify(null, command, data);
    }
  }

  function notify(sender, command, data) {
    if (command === "EnterLobby" || command === "EnterRoom") {
      GlobalChat.currentRoomId = Number(data?.[2]?.roomId) || 0;
      GlobalChat.playing = false;
    } else if (command === "RoomOwner" && data?.[1]) {
      GlobalChat.currentRoomId = Number(data[1]);
    } else if (command === "StartGame" || command === "ResetRoomPage") {
      GlobalChat.playing = command === "StartGame";
    }
    if (command === "GlobalChat") {
      GlobalChat.receive(data);
      return;
    }
    // Entering the lobby also clears old pages, while retaining the authenticated session.
    if (command === "BackToStart" && !(data && data.preserveSession === true)) {
      newAccountGuidePending = false;
      GlobalChat.reset();
      Config.resetGeneralUpdates(0);
      RoomInvites.reset();
    } else if (command === "Setup") {
      newAccountGuidePending = false;
      const accountId = Math.floor(data[0] || 0);
      // A seated/observing transition also sends Setup for the same account.
      if (accountId > 0 && RoomInvites.accountId > 0 && RoomInvites.accountId !== accountId) {
        GlobalChat.reset();
        RoomInvites.reset();
      }
      if (accountId > 0) RoomInvites.accountId = accountId;
    } else if (command === "EnterRoom") RoomInvites.setRoom(true);
    else if (command === "EnterLobby") RoomInvites.setRoom(false);
    else if (command === "SetServerSettings") {
      const accountId = RoomInvites.accountId;
      RoomInvites.reset();
      RoomInvites.accountId = accountId;
      const features = JSON.parse(JSON.stringify(data[2] || []));
      // 旧协议的第四项表示能否修改房间，仅新版功能数组后才有新账号标记。
      newAccountGuidePending = !!data[2] && Array.isArray(features) && data[3] === true;
      GlobalChat.supported = Array.isArray(features) && features.includes("GlobalChat");
      GlobalChat.invitesSupported = GlobalChat.supported && features.includes("GlobalRoomInvite");
      RoomInvites.supported = Array.isArray(features) && features.includes("RoomInvitations");
    } else if (command.startsWith("RoomInvite") || command === "RoomInvitation" || command === "RoomInvitationClosed") {
      RoomInvites.handle(command, data);
    }
    commandGot(sender, command, data);
  }
}
