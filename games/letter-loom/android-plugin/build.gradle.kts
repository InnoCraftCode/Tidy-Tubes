// Builds the Godot Android plugins of Purlword (ex Letter Loom) in one .aar: LoomReminders (local
// reminders), PurlwordAds (AdMob: rewarded, interstitial, banner, app open + UMP consent) and
// PurlwordFirebase (Analytics + Crashlytics, only when the game has a google-services.json).
// Not part of the Godot import (.gdignore).
//   .\gradlew.bat assembleRelease assembleDebug   then copy the aars into addons/loom_reminders/bin/
plugins {
    id("com.android.library") version "8.11.1"
}

android {
    namespace = "com.ben.laama.letterloom.reminders"
    compileSdk = 37
    defaultConfig {
        minSdk = 24
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    // Provided by the Godot app at runtime.
    compileOnly("org.godotengine:godot:4.7.2.stable")
    // NotificationCompat and friends: added to the app by the export plugin's _get_android_dependencies.
    compileOnly("androidx.core:core:1.13.1")
    // PurlwordAds: same versions as Knotlight and Tidy Tubes (ADR-001). The app gets them from the
    // export plugin _get_android_dependencies, so they are compileOnly here.
    compileOnly("com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.6.0")
    compileOnly("com.google.android.ump:user-messaging-platform:4.0.0")
    // PurlwordFirebase: same BoM as Knotlight and Tidy Tubes. The app gets the libraries from the
    // export plugin only when the project has a google-services.json.
    compileOnly(platform("com.google.firebase:firebase-bom:35.1.0"))
    compileOnly("com.google.firebase:firebase-analytics")
    compileOnly("com.google.firebase:firebase-crashlytics")
}
