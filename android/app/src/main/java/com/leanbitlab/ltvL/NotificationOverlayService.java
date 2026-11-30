package com.omeda.arc;

import android.app.Notification;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.PixelFormat;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.service.notification.NotificationListenerService;
import android.service.notification.StatusBarNotification;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.WindowManager;
import android.widget.TextView;

public final class NotificationOverlayService extends NotificationListenerService {
    private static final String ENABLED = "enabled";
    private static final long DISPLAY_MILLIS = 3500;

    private final Handler main = new Handler(Looper.getMainLooper());
    private final Runnable dismiss = this::removeBanner;
    private final SharedPreferences.OnSharedPreferenceChangeListener preferenceListener =
            (preferences, key) -> {
                if (ENABLED.equals(key) && !isEnabled(this)) removeBanner();
            };

    private SharedPreferences preferences;
    private WindowManager windows;
    private TextView banner;
    private boolean connected;

    private static SharedPreferences preferences(Context context) {
        return context.getSharedPreferences("notification_overlay", Context.MODE_PRIVATE);
    }

    static boolean isEnabled(Context context) {
        return preferences(context).getBoolean(ENABLED, false);
    }

    static void setEnabled(Context context, boolean enabled) {
        preferences(context).edit().putBoolean(ENABLED, enabled).apply();
    }

    @Override
    public void onCreate() {
        super.onCreate();
        windows = getSystemService(WindowManager.class);
        preferences = preferences(this);
        preferences.registerOnSharedPreferenceChangeListener(preferenceListener);
    }

    @Override
    public void onListenerConnected() {
        connected = true;
    }

    @Override
    public void onListenerDisconnected() {
        connected = false;
        removeBanner();
    }

    @Override
    public void onDestroy() {
        connected = false;
        preferences.unregisterOnSharedPreferenceChangeListener(preferenceListener);
        removeBanner();
        super.onDestroy();
    }

    @Override
    public void onNotificationPosted(StatusBarNotification entry) {
        Notification notification = entry.getNotification();
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !connected
                || windows == null || !isEnabled(this) || !Settings.canDrawOverlays(this)
                || notification == null || entry.isOngoing()
                || (notification.flags & Notification.FLAG_GROUP_SUMMARY) != 0
                || notification.visibility == Notification.VISIBILITY_SECRET
                || getPackageName().equals(entry.getPackageName())) {
            return;
        }

        // Render the app name only. Never copy notification text, actions or codes.
        String label;
        try {
            PackageManager packages = getPackageManager();
            label = packages.getApplicationLabel(
                    packages.getApplicationInfo(entry.getPackageName(), 0)).toString();
        } catch (PackageManager.NameNotFoundException ignored) {
            return;
        }

        removeBanner();
        TextView view = new TextView(this);
        view.setText(label);
        view.setTextColor(Color.WHITE);
        view.setTextSize(18);
        view.setSingleLine();
        view.setEllipsize(TextUtils.TruncateAt.END);
        view.setMaxWidth(dp(340));
        view.setPadding(dp(18), dp(12), dp(18), dp(12));
        GradientDrawable background = new GradientDrawable();
        background.setColor(0xee202124);
        background.setCornerRadius(dp(10));
        view.setBackground(background);

        WindowManager.LayoutParams layout = new WindowManager.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT, WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE,
                PixelFormat.TRANSLUCENT);
        layout.alpha = 0.78f;
        layout.gravity = Gravity.TOP | Gravity.END;
        layout.x = dp(24);
        layout.y = dp(45);
        try {
            windows.addView(view, layout);
            banner = view;
            main.postDelayed(dismiss, DISPLAY_MILLIS);
        } catch (WindowManager.BadTokenException | SecurityException ignored) {
            // Overlay access can change after canDrawOverlays().
        }
    }

    private void removeBanner() {
        main.removeCallbacks(dismiss);
        if (banner != null) {
            if (banner.isAttachedToWindow() || banner.getParent() != null) {
                windows.removeViewImmediate(banner);
            }
            banner = null;
        }
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
