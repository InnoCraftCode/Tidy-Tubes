package com.ben.laama.letterloom.reminders;

import android.annotation.SuppressLint;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;
import androidx.core.content.ContextCompat;



/** Fired by a reminder alarm: posts the notification, which opens the game when tapped. */
public final class ReminderReceiver extends BroadcastReceiver {

    private static final int NOTIFICATION_ID = 6900;

    @SuppressLint("MissingPermission") // checked by canPost() just above
    @Override
    public void onReceive(Context context, Intent intent) {
        if (!LoomReminders.canPost(context)) return;
        String title = intent.getStringExtra(LoomReminders.EXTRA_TITLE);
        String body = intent.getStringExtra(LoomReminders.EXTRA_BODY);
        if (title == null || body == null) return;
        LoomReminders.ensureChannel(context);

        Intent open = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
        if (open == null) return;
        open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent tap = PendingIntent.getActivity(context, NOTIFICATION_ID, open,
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        NotificationCompat.Builder builder =
            new NotificationCompat.Builder(context, LoomReminders.CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_loom)
                .setColor(ContextCompat.getColor(context, R.color.loom_reminder_accent))
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(body))
                .setContentIntent(tap)
                .setAutoCancel(true)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setPriority(NotificationCompat.PRIORITY_DEFAULT);
        // One id: a new reminder replaces an unread older one instead of stacking up.
        NotificationManagerCompat.from(context).notify(NOTIFICATION_ID, builder.build());
    }
}
