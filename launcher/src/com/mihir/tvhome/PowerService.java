package com.mihir.tvhome;

import android.accessibilityservice.AccessibilityService;
import android.content.ComponentName;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityNodeInfo;
import android.widget.Toast;

/**
 * Restart / power off without system privileges. An app can't call reboot() itself, but an accessibility
 * service may open the system power menu and tap its entries. The launcher already holds
 * WRITE_SECURE_SETTINGS (granted over ADB), so it switches this service on by itself the first time.
 */
public class PowerService extends AccessibilityService {
    private static final Handler UI = new Handler(Looper.getMainLooper());
    private static final long GIVE_UP_MS = 4000;

    private static volatile PowerService instance;
    /** null = nothing pending, TRUE = tap Restart, FALSE = tap Power off. */
    private static volatile Boolean pendingRestart;

    /** Opens the system power menu and taps Restart (true) or Power off (false) in it. */
    public static void request(Context ctx, boolean restart) {
        final Context app = ctx.getApplicationContext();
        enable(app);
        pendingRestart = restart;
        UI.postDelayed(() -> pendingRestart = null, GIVE_UP_MS);
        openWhenConnected(app, 0);
    }

    private static void openWhenConnected(Context app, int attempt) {
        PowerService s = instance;
        if (s != null) {
            if (!s.performGlobalAction(GLOBAL_ACTION_POWER_DIALOG)) fail(app);
        } else if (attempt < 10) {
            UI.postDelayed(() -> openWhenConnected(app, attempt + 1), 300);
        } else {
            fail(app);
        }
    }

    private static void fail(Context app) {
        pendingRestart = null;
        Toast.makeText(app, "Couldn't open the power menu", Toast.LENGTH_LONG).show();
    }

    private static void enable(Context app) {
        try {
            String me = new ComponentName(app, PowerService.class).flattenToString();
            String cur = Settings.Secure.getString(app.getContentResolver(), Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES);
            if (cur != null && cur.contains(me)) return;
            Settings.Secure.putString(app.getContentResolver(), Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
                    cur == null || cur.isEmpty() ? me : cur + ":" + me);
            Settings.Secure.putInt(app.getContentResolver(), Settings.Secure.ACCESSIBILITY_ENABLED, 1);
        } catch (SecurityException e) {
            // WRITE_SECURE_SETTINGS not granted; the user can still switch it on in Accessibility settings.
        }
    }

    /**
     * Does a power-menu entry's label mean the action we want? Wording differs between firmwares
     * ("Restart", "Reboot", "Power off", "Shut down"...), so this is the one place to tune per TV.
     * Compare in a case-insensitive way; labels may carry extra words such as "Power off TV".
     */
    static boolean labelMatches(String label, boolean restart) {
        String s = label.toLowerCase(java.util.Locale.ROOT);
        boolean isRestart = s.contains("restart") || s.contains("reboot");
        if (restart) return isRestart;
        // Check restart first so a label like "Power off and restart" never counts as power off.
        return !isRestart && (s.contains("power off") || s.contains("shut down")
                || s.contains("shutdown") || s.contains("turn off"));
    }

    @Override protected void onServiceConnected() { instance = this; }

    @Override public boolean onUnbind(android.content.Intent intent) {
        instance = null;
        return super.onUnbind(intent);
    }

    @Override public void onAccessibilityEvent(AccessibilityEvent event) {
        Boolean want = pendingRestart;
        if (want == null) return;
        AccessibilityNodeInfo root = getRootInActiveWindow();
        if (root == null) return;
        AccessibilityNodeInfo hit = find(root, want);
        if (hit == null) return;
        pendingRestart = null;
        for (AccessibilityNodeInfo n = hit; n != null; n = n.getParent()) {
            if (n.isClickable() && n.performAction(AccessibilityNodeInfo.ACTION_CLICK)) return;
        }
    }

    private AccessibilityNodeInfo find(AccessibilityNodeInfo n, boolean restart) {
        CharSequence t = n.getText();
        if (t != null && labelMatches(t.toString(), restart)) return n;
        for (int i = 0; i < n.getChildCount(); i++) {
            AccessibilityNodeInfo c = n.getChild(i);
            if (c == null) continue;
            AccessibilityNodeInfo r = find(c, restart);
            if (r != null) return r;
        }
        return null;
    }

    @Override public void onInterrupt() { }
}
