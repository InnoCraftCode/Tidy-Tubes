package com.ben.laama.letterloom.firebase;

import android.app.Activity;
import android.content.pm.ApplicationInfo;
import android.util.Log;
import android.view.View;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * Godot Android plugin (v2) for Firebase Analytics + Crashlytics (2026-12-02, backlog A-02).
 * The Firebase libraries are added to the app by the export plugin only when the project has a
 * google-services.json, whose values the export plugin writes as manifest meta-data; so this
 * class never touches Firebase classes itself: {@link FirebaseBridge} does, and is loaded only
 * when those values exist (a missing library would otherwise crash the app at start).
 * GDScript side: autoload Telemetry.
 */
public class PurlwordFirebase extends GodotPlugin {

    private static final String TAG = "PurlwordFirebase";

    private volatile FirebaseBridge bridge;

    public PurlwordFirebase(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "PurlwordFirebase";
    }

    @Override
    public View onMainCreate(Activity activity) {
        try {
            bridge = FirebaseBridge.create(activity.getApplicationContext());
        } catch (Throwable t) { // NoClassDefFoundError when the libraries are not in this build
            Log.i(TAG, "Firebase off: " + t);
            bridge = null;
        }
        return null;
    }

    /** True when Firebase is configured in this build and started. */
    @UsedByGodot
    public boolean is_ready() {
        return bridge != null;
    }

    /** Analytics and crash reports together, following the player's "Usage statistics" setting. */
    @UsedByGodot
    public void set_enabled(boolean enabled) {
        FirebaseBridge b = bridge;
        if (b != null) b.setEnabled(enabled);
    }

    /** Logs an analytics event; params: String, int/float/bool values (others become strings). */
    @UsedByGodot
    public void event(String name, Dictionary params) {
        FirebaseBridge b = bridge;
        if (b != null) b.event(name, params);
    }

    /** A breadcrumb attached to the next crash report. */
    @UsedByGodot
    public void log(String message) {
        FirebaseBridge b = bridge;
        if (b != null) b.log(message);
    }

    @UsedByGodot
    public void set_key(String key, String value) {
        FirebaseBridge b = bridge;
        if (b != null) b.setKey(key, value);
    }

    /** A non-fatal error report (for caught GDScript problems worth seeing in the console). */
    @UsedByGodot
    public void record_error(String message) {
        FirebaseBridge b = bridge;
        if (b != null) b.recordError(message);
    }

    /** Debuggable builds only: throws to check that crash reports arrive. */
    @UsedByGodot
    public void test_crash() {
        Activity activity = getActivity();
        if (activity == null) return;
        if ((activity.getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) == 0) return;
        activity.runOnUiThread(() -> {
            throw new RuntimeException("Purlword test crash (debug build)");
        });
    }
}
