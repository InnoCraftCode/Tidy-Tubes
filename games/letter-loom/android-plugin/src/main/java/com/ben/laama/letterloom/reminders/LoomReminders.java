package com.ben.laama.letterloom.reminders;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;

import androidx.core.app.NotificationManagerCompat;
import androidx.core.content.ContextCompat;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;




import java.util.ArrayList;
import java.util.List;

/**
 * Godot Android plugin (v2) of Letter Loom: the daily-puzzle reminder, no server. GDScript
 * (autoload Reminders) decides what to say and when; this class only delivers: inexact,
 * Doze-friendly alarms ({@link AlarmManager#setAndAllowWhileIdle}, no exact-alarm permission)
 * that fire {@link ReminderReceiver}, which posts the notification on the "reminders" channel.
 * The plan is kept in private preferences so {@link BootReceiver} re-arms it after a reboot.
 * The POST_NOTIFICATIONS prompt itself goes through Godot OS.request_permission.
 * Adapted 2026-11-25 from Knotlight (same workspace, same technique).
 */
public class LoomReminders extends GodotPlugin {

    static final String CHANNEL_ID = "reminders";
    static final String EXTRA_SLOT = "slot";
    static final String EXTRA_TITLE = "title";
    static final String EXTRA_BODY = "body";
    static final int MAX_SCHEDULED = 12;

    private static final String PREFS = "loom_reminders";
    private static final String KEY_PLAN = "plan";
    private static final char FIELD = '\u001F';
    private static final char RECORD = '\u001E';
    private static final int REQUEST_BASE = 6800;
    private static final long NUDGE_WINDOW_MS = 10L * 60L * 1000L;

    public LoomReminders(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "LoomReminders";
    }

    private Context context() {
        Activity a = getActivity();
        return a != null ? a.getApplicationContext() : null;
    }

    /** Whether the system currently lets the app post notifications (permission + channel). */
    @UsedByGodot
    public boolean has_permission() {
        Context c = context();
        return c != null && canPost(c);
    }

    /** Opens the system notification settings of the app (after a permanent denial). */
    @UsedByGodot
    public void open_settings() {
        Activity activity = getActivity();
        if (activity == null) return;
        Intent intent;
        if (Build.VERSION.SDK_INT >= 26) {
            intent = new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, activity.getPackageName());
        } else {
            intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", activity.getPackageName(), null));
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        activity.runOnUiThread(() -> activity.startActivity(intent));
    }

    /**
     * Replaces every scheduled reminder. Slot 0 is the short "come back" nudge (tight window);
     * the others are hours away (inexact, delivered even in Doze).
     */
    @UsedByGodot
    public void schedule(long[] atMillis, String[] titles, String[] bodies) {
        Context c = context();
        if (c == null) return;
        ensureChannel(c);
        cancelAlarms(c);
        StringBuilder plan = new StringBuilder();
        int n = Math.min(MAX_SCHEDULED, Math.min(atMillis.length, Math.min(titles.length, bodies.length)));
        for (int slot = 0; slot < n; slot++) {
            arm(c, slot, atMillis[slot], titles[slot], bodies[slot]);
            plan.append(slot).append(FIELD).append(atMillis[slot]).append(FIELD)
                .append(titles[slot]).append(FIELD).append(bodies[slot]).append(RECORD);
        }
        prefs(c).edit().putString(KEY_PLAN, plan.toString()).apply();
    }

    /** Cancels every scheduled reminder and clears the ones already shown. */
    @UsedByGodot
    public void cancel_all() {
        Context c = context();
        if (c == null) return;
        cancelAlarms(c);
        prefs(c).edit().remove(KEY_PLAN).apply();
        NotificationManagerCompat.from(c).cancelAll();
    }

    // ---------------------------------------------------------- static helpers

    static boolean canPost(Context context) {
        if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(context,
            Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            return false;
        }
        return NotificationManagerCompat.from(context).areNotificationsEnabled();
    }

    static void ensureChannel(Context context) {
        if (Build.VERSION.SDK_INT < 26) return;
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (manager == null || manager.getNotificationChannel(CHANNEL_ID) != null) return;
        NotificationChannel channel = new NotificationChannel(CHANNEL_ID,
            context.getString(R.string.loom_reminder_channel), NotificationManager.IMPORTANCE_DEFAULT);
        channel.setDescription(context.getString(R.string.loom_reminder_channel_desc));
        manager.createNotificationChannel(channel);
    }

    /** Re-arms the saved plan after a reboot, skipping what is already in the past. */
    static void restore(Context context) {
        String plan = prefs(context).getString(KEY_PLAN, "");
        long now = System.currentTimeMillis();
        for (String record : split(plan, RECORD)) {
            List<String> f = split(record, FIELD);
            if (f.size() != 4) continue;
            try {
                long at = Long.parseLong(f.get(1));
                if (at > now) {
                    arm(context, Integer.parseInt(f.get(0)), at, f.get(2), f.get(3));
                }
            } catch (NumberFormatException ignored) {
                // a corrupt record is just skipped
            }
        }
    }

    private static void arm(Context context, int slot, long atMillis, String title, String body) {
        AlarmManager alarms = context.getSystemService(AlarmManager.class);
        if (alarms == null) return;
        Intent intent = new Intent(context, ReminderReceiver.class)
            .putExtra(EXTRA_SLOT, slot).putExtra(EXTRA_TITLE, title).putExtra(EXTRA_BODY, body);
        PendingIntent pending = PendingIntent.getBroadcast(context, REQUEST_BASE + slot, intent,
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        if (slot == 0) {
            alarms.setWindow(AlarmManager.RTC_WAKEUP, atMillis, NUDGE_WINDOW_MS, pending);
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pending);
        }
    }

    private static void cancelAlarms(Context context) {
        AlarmManager alarms = context.getSystemService(AlarmManager.class);
        if (alarms == null) return;
        for (int slot = 0; slot < MAX_SCHEDULED; slot++) {
            PendingIntent pending = PendingIntent.getBroadcast(context, REQUEST_BASE + slot,
                new Intent(context, ReminderReceiver.class),
                PendingIntent.FLAG_NO_CREATE | PendingIntent.FLAG_IMMUTABLE);
            if (pending != null) {
                alarms.cancel(pending);
                pending.cancel();
            }
        }
    }

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    private static List<String> split(String text, char separator) {
        List<String> parts = new ArrayList<>();
        if (text == null || text.isEmpty()) return parts;
        int start = 0;
        for (int i = 0; i < text.length(); i++) {
            if (text.charAt(i) == separator) {
                parts.add(text.substring(start, i));
                start = i + 1;
            }
        }
        if (start < text.length()) parts.add(text.substring(start));
        return parts;
    }
}
