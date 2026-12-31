// SPDX-License-Identifier: GPL-3.0-or-later

package org.notify.FreeKill;

import java.util.*;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import android.content.ContentResolver;
import android.content.res.AssetFileDescriptor;
import android.database.Cursor;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.net.Uri;
import android.provider.OpenableColumns;
import android.provider.Settings;
import android.app.Activity;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import android.media.MediaPlayer;
import android.media.MediaPlayer.OnCompletionListener;

import androidx.annotation.NonNull;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;

public class Helper {
  private static Activity m_activity = null;

  public static void SetActivity(Activity activity) {
    m_activity = activity;
  }

  public static String InitView() {
    Activity activity = m_activity;

    // 使用当前 Android 用户的应用目录，不能假定始终在主用户的 /storage/emulated/0。
    File files = activity.getExternalFilesDir(null);

    activity.runOnUiThread(new Runnable() {
      @Override
      public void run() {
        Window window = activity.getWindow();
        View decorView = window.getDecorView();

        // by ChatGPT

        // ========= 1. CUTOUT 刘海区设置 =========
        WindowManager.LayoutParams lp = window.getAttributes();
        lp.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
        window.setAttributes(lp);

        // ========= 2. 让内容延伸到全屏 =========
        WindowCompat.setDecorFitsSystemWindows(window, false);

        // ========= 3. 使用 WindowInsetsController =========
        WindowInsetsControllerCompat controller =
                WindowCompat.getInsetsController(window, decorView);

        if (controller != null) {
          controller.setSystemBarsBehavior(
                  WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);

          controller.hide(WindowInsetsCompat.Type.statusBars()
                  | WindowInsetsCompat.Type.navigationBars());
        }

        // 保持屏幕常亮
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
      }
    });
    return files == null ? "" : files.getAbsolutePath();
  }

  // 直接读取应用的外部文件目录，保留文件名原文，不经 URL 或 Qt 文件过滤器。
  public static String ListResourcePacks() {
    File files = m_activity.getExternalFilesDir(null);
    if (files == null) return "";
    File root = new File(files, "resource_pak");
    try {
      if (!root.isDirectory() && !root.mkdirs() && !root.isDirectory()) return "";
      File[] entries = root.listFiles();
      if (entries == null) return "";
      ArrayList<String> names = new ArrayList<>();
      for (File entry : entries) {
        if (entry.isDirectory() && !entry.isHidden()) names.add(entry.getName());
      }
      Collections.sort(names, String.CASE_INSENSITIVE_ORDER);
      return new org.json.JSONArray(names).toString();
    } catch (SecurityException e) {
      return "";
    }
  }

  public static String GetSerial() {
    Activity activity = m_activity;
    return Settings.Secure.getString(
      activity.getContentResolver(),
      Settings.Secure.ANDROID_ID
    );
  }

  @NonNull
  public static String GetLocaleCode() {
    return java.util.Locale.getDefault().toString();
  }

  // MediaPlayer 实例池：有限个常驻复用，既允许并发/连播（不掐断旧音频），
  // 又避免每音效新建导致文件句柄无限泄漏。
  static final int SOUND_POOL_SIZE = 8;
  static MediaPlayer[] sPlayers = new MediaPlayer[SOUND_POOL_SIZE];
  static int sNext = 0;

  public static void PlaySound(String path, float vol) {
    // 找一个空闲槽（未创建 或 不在播放）；全忙时轮转覆盖最旧那个
    int slot = -1;
    for (int i = 0; i < SOUND_POOL_SIZE; i++) {
      int s = (sNext + i) % SOUND_POOL_SIZE;
      MediaPlayer p = sPlayers[s];
      if (p == null || !p.isPlaying()) {
        slot = s;
        break;
      }
    }
    if (slot < 0) slot = sNext;
    sNext = (slot + 1) % SOUND_POOL_SIZE;

    MediaPlayer player = sPlayers[slot];
    if (player == null) {
      player = new MediaPlayer();
      // 播完仅 reset 以便复用（不 release，释放交给池）
      player.setOnCompletionListener(new OnCompletionListener() {
        @Override
        public void onCompletion(MediaPlayer p) {
          try {
            p.reset();
          } catch (Exception ignored) {
          }
        }
      });
      sPlayers[slot] = player;
    }

    try {
      player.reset();
      player.setDataSource(path);
      player.setVolume(vol, vol);
      player.prepare();
      player.start();
    } catch (Exception e) {
      e.printStackTrace();
      try {
        player.reset();
      } catch (Exception ignored) {
      }
    }
  }

  private static String sanitizeMeta(String s) {
    if (s == null) return "";
    return s.replace("|", "_").replace("\r", "").replace("\n", "").trim();
  }

  // 直接通过 Android ContentResolver.openInputStream 拷贝文件管理器/相册返回的 URI，
  // 兼容不支持 openFileDescriptor 的国产文件管理器及虚拟文档提供者。
  public static String CopyContentUri(String uriStr, String destPath) {
    Activity activity = m_activity;
    if (activity == null) {
      return "ERR|activity is null";
    }
    if (uriStr == null || uriStr.isEmpty() || destPath == null || destPath.isEmpty()) {
      return "ERR|empty uri or dest";
    }

    File dstFile = new File(destPath);
    InputStream in = null;
    OutputStream out = null;
    try {
      ContentResolver resolver = activity.getContentResolver();
      Uri uri = Uri.parse(uriStr);
      String scheme = uri.getScheme();

      if (uriStr.startsWith("/")) {
        in = new FileInputStream(new File(uriStr));
      } else if ("file".equalsIgnoreCase(scheme)) {
        String p = uri.getPath();
        if (p == null || p.isEmpty()) {
          return "ERR|empty file path";
        }
        in = new FileInputStream(new File(p));
      } else {
        Throwable openErr = null;
        try {
          in = resolver.openInputStream(uri);
        } catch (Throwable t) {
          openErr = t;
        }
        if (in == null) {
          try {
            AssetFileDescriptor afd = resolver.openAssetFileDescriptor(uri, "r");
            if (afd != null) {
              in = afd.createInputStream();
            }
          } catch (Throwable t) {
            if (openErr == null) openErr = t;
          }
        }
        if (in == null) {
          if (openErr != null) throw openErr;
          return "ERR|openInputStream returned null";
        }
      }

      File parent = dstFile.getParentFile();
      if (parent != null && !parent.exists()) {
        parent.mkdirs();
      }

      out = new FileOutputStream(dstFile);
      byte[] buf = new byte[256 * 1024];
      long total = 0;
      int n;
      while ((n = in.read(buf)) > 0) {
        out.write(buf, 0, n);
        total += n;
      }
      out.flush();

      if (total <= 0) {
        dstFile.delete();
        return "ERR|empty stream";
      }

      String mime = "";
      String displayName = "";
      if (!uriStr.startsWith("/") && !"file".equalsIgnoreCase(scheme)) {
        try {
          String t = resolver.getType(uri);
          if (t != null) mime = t;
        } catch (Throwable ignored) {
        }
        Cursor cursor = null;
        try {
          cursor = resolver.query(uri, new String[]{OpenableColumns.DISPLAY_NAME}, null, null, null);
          if (cursor != null && cursor.moveToFirst()) {
            int idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
            if (idx >= 0) {
              String name = cursor.getString(idx);
              if (name != null) displayName = name;
            }
          }
        } catch (Throwable ignored) {
        } finally {
          if (cursor != null) {
            try {
              cursor.close();
            } catch (Throwable ignored) {
            }
          }
        }
      } else {
        String p = uriStr.startsWith("/") ? uriStr : uri.getPath();
        if (p != null) {
          displayName = new File(p).getName();
        }
      }

      return "OK|" + sanitizeMeta(mime) + "|" + sanitizeMeta(displayName);
    } catch (Throwable e) {
      if (dstFile.exists()) {
        dstFile.delete();
      }
      return "ERR|" + e.getClass().getSimpleName() + ": " + e.getMessage();
    } finally {
      if (in != null) {
        try {
          in.close();
        } catch (Throwable ignored) {
        }
      }
      if (out != null) {
        try {
          out.close();
        } catch (Throwable ignored) {
        }
      }
    }
  }

  // 将 Android 原生支持但 Qt 插件未内置的图片格式（如 HEIC/HEIF/AVIF）转为 JPEG 以便 QML 显示。
  public static boolean TranscodeImageToJpeg(String srcPath, String dstPath) {
    Bitmap bmp = null;
    OutputStream out = null;
    try {
      bmp = BitmapFactory.decodeFile(srcPath);
      if (bmp == null) return false;
      out = new FileOutputStream(dstPath);
      boolean ok = bmp.compress(Bitmap.CompressFormat.JPEG, 92, out);
      out.flush();
      return ok;
    } catch (Throwable e) {
      new File(dstPath).delete();
      return false;
    } finally {
      if (out != null) {
        try {
          out.close();
        } catch (Throwable ignored) {
        }
      }
      if (bmp != null) {
        bmp.recycle();
      }
    }
  }
}
