package com.ben.laama.letterloom.firebase;

import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.util.Log;

import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.analytics.FirebaseAnalytics;
import com.google.firebase.crashlytics.FirebaseCrashlytics;

import java.util.Map;

/**
 * The only class that references Firebase. Starts the default FirebaseApp by hand from the
 * manifest meta-data the export plugin wrote out of google-services.json (the Godot gradle
 * build has no google-services plugin), then exposes Analytics and Crashlytics.
 * Same technique as Knotlight's FirebaseBridge (verified on a device on 2026-11-12).
 */
final class FirebaseBridge {

    private static final String TAG = "PurlwordFirebase";
    static final String META_APP_ID = "purlword.firebase.app_id";
    static final String META_API_KEY = "purlword.firebase.api_key";
    static final String META_PROJECT_ID = "purlword.firebase.project_id";
    static final String META_SENDER_ID = "purlword.firebase.sender_id";
    static final String META_BUCKET = "purlword.firebase.storage_bucket";

    private final FirebaseAnalytics analytics;
    private final FirebaseCrashlytics crashlytics;

    private FirebaseBridge(FirebaseAnalytics analytics, FirebaseCrashlytics crashlytics) {
        this.analytics = analytics;
        this.crashlytics = crashlytics;
    }

    /** @return the bridge, or null when this build carries no Firebase configuration */
    static FirebaseBridge create(Context context) throws PackageManager.NameNotFoundException {
        ApplicationInfo info = context.getPackageManager()
            .getApplicationInfo(context.getPackageName(), PackageManager.GET_META_DATA);
        Bundle meta = info.metaData;
        String appId = meta != null ? meta.getString(META_APP_ID, "") : "";
        if (appId == null || appId.isEmpty()) {
            Log.i(TAG, "No Firebase configuration in the manifest: analytics and crash reports off");
            return null;
        }
        if (FirebaseApp.getApps(context).isEmpty()) {
            FirebaseOptions.Builder options = new FirebaseOptions.Builder()
                .setApplicationId(appId)
                .setApiKey(meta.getString(META_API_KEY, ""))
                .setProjectId(meta.getString(META_PROJECT_ID, ""))
                .setGcmSenderId(meta.getString(META_SENDER_ID, ""));
            String bucket = meta.getString(META_BUCKET, "");
            if (bucket != null && !bucket.isEmpty()) options.setStorageBucket(bucket);
            FirebaseApp.initializeApp(context, options.build());
        }
        Log.i(TAG, "Firebase started (" + meta.getString(META_PROJECT_ID, "") + ")");
        return new FirebaseBridge(FirebaseAnalytics.getInstance(context), FirebaseCrashlytics.getInstance());
    }

    void setEnabled(boolean enabled) {
        analytics.setAnalyticsCollectionEnabled(enabled);
        crashlytics.setCrashlyticsCollectionEnabled(enabled);
    }

    void event(String name, Map<String, Object> params) {
        if (name == null || name.isEmpty() || name.length() > 40) {
            Log.w(TAG, "Dropped event with a bad name: " + name);
            return;
        }
        Bundle bundle = new Bundle();
        if (params != null) {
            for (Map.Entry<String, Object> e : params.entrySet()) {
                Object v = e.getValue();
                if (v instanceof Boolean) {
                    bundle.putLong(e.getKey(), (Boolean) v ? 1L : 0L);
                } else if (v instanceof Integer || v instanceof Long) {
                    bundle.putLong(e.getKey(), ((Number) v).longValue());
                } else if (v instanceof Float || v instanceof Double) {
                    bundle.putDouble(e.getKey(), ((Number) v).doubleValue());
                } else if (v != null) {
                    bundle.putString(e.getKey(), String.valueOf(v));
                }
            }
        }
        analytics.logEvent(name, bundle);
    }

    void log(String message) {
        crashlytics.log(message);
    }

    void setKey(String key, String value) {
        crashlytics.setCustomKey(key, value);
    }

    void recordError(String message) {
        crashlytics.recordException(new RuntimeException(message));
    }
}
