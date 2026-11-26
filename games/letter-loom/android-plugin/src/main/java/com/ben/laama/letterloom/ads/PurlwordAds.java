package com.ben.laama.letterloom.ads;

import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.atomic.AtomicBoolean;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.view.Gravity;
import android.view.View;
import android.widget.FrameLayout;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import com.google.android.libraries.ads.mobile.sdk.MobileAds;
import com.google.android.libraries.ads.mobile.sdk.appopen.AppOpenAd;
import com.google.android.libraries.ads.mobile.sdk.appopen.AppOpenAdEventCallback;
import com.google.android.libraries.ads.mobile.sdk.banner.AdSize;
import com.google.android.libraries.ads.mobile.sdk.banner.AdView;
import com.google.android.libraries.ads.mobile.sdk.banner.BannerAd;
import com.google.android.libraries.ads.mobile.sdk.banner.BannerAdRequest;
import com.google.android.libraries.ads.mobile.sdk.common.AdLoadCallback;
import com.google.android.libraries.ads.mobile.sdk.common.AdRequest;
import com.google.android.libraries.ads.mobile.sdk.common.FullScreenContentError;
import com.google.android.libraries.ads.mobile.sdk.common.LoadAdError;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration;
import com.google.android.libraries.ads.mobile.sdk.initialization.InitializationConfig;
import com.google.android.libraries.ads.mobile.sdk.interstitial.InterstitialAd;
import com.google.android.libraries.ads.mobile.sdk.interstitial.InterstitialAdEventCallback;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAd;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAdEventCallback;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

/**
 * Godot Android plugin (v2) for AdMob in Purlword: GMA Next-Gen SDK 1.6.0 behind UMP consent.
 * Same flow as Knotlight's ThreadboundAds (consent first, start the SDK only when
 * canRequestAds(), one ad of each format kept loaded with exponential backoff, UI thread),
 * plus the two formats the owner asked for on 2026-11-25: an anchored adaptive banner at the
 * bottom of the screen and an app open ad. When and where they show is the game's decision
 * (GDScript AdPacing); this class only loads, shows and reports.
 *
 * Signals: rewarded_earned, rewarded_closed, interstitial_closed, app_open_closed,
 * banner_loaded(height_px: int), consent_resolved(can_request_ads: bool).
 * API checked with javap on ads-mobile-sdk-1.6.0 (2026-11-25).
 */
public class PurlwordAds extends GodotPlugin {

    private static final String TAG = "PurlwordAds";
    private static final long MAX_RETRY_MS = 64_000L;

    private static final SignalInfo REWARDED_EARNED = new SignalInfo("rewarded_earned");
    private static final SignalInfo REWARDED_CLOSED = new SignalInfo("rewarded_closed");
    private static final SignalInfo INTERSTITIAL_CLOSED = new SignalInfo("interstitial_closed");
    private static final SignalInfo APP_OPEN_CLOSED = new SignalInfo("app_open_closed");
    private static final SignalInfo BANNER_LOADED = new SignalInfo("banner_loaded", Integer.class);
    private static final SignalInfo CONSENT_RESOLVED = new SignalInfo("consent_resolved", Boolean.class);

    private final Handler main = new Handler(Looper.getMainLooper());
    private final AtomicBoolean sdkStarted = new AtomicBoolean();
    private final AtomicBoolean consentReported = new AtomicBoolean();
    private final AtomicBoolean loadingRewarded = new AtomicBoolean();
    private final AtomicBoolean loadingInterstitial = new AtomicBoolean();
    private final AtomicBoolean loadingAppOpen = new AtomicBoolean();

    private volatile ConsentInformation consent;
    private volatile RewardedAd rewarded;
    private volatile InterstitialAd interstitial;
    private volatile AppOpenAd appOpen;
    private volatile int rewardedRetries;
    private volatile int interstitialRetries;
    private volatile int appOpenRetries;
    private volatile int bannerRetries;

    private String appId = "";
    private String rewardedId = "";
    private String interstitialId = "";
    private String bannerId = "";
    private String appOpenId = "";
    private List<String> testDevices = Arrays.asList();

    /** Godot puts this layer over its surface; the banner lives in it, anchored at the bottom. */
    private FrameLayout layer;
    private AdView bannerView;
    private volatile boolean bannerWanted;
    private volatile int bannerHeightPx;

    public PurlwordAds(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "PurlwordAds";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        return new HashSet<>(Arrays.asList(REWARDED_EARNED, REWARDED_CLOSED, INTERSTITIAL_CLOSED,
                APP_OPEN_CLOSED, BANNER_LOADED, CONSENT_RESOLVED));
    }

    @Override
    public View onMainCreate(Activity activity) {
        layer = new FrameLayout(activity);
        layer.setClickable(false);
        layer.setFocusable(false);
        return layer;
    }

    // ------------------------------------------------------------------ setup

    /** Called once by the game. testDeviceIds: comma separated, debug builds only. */
    @UsedByGodot
    public void initialize(String appId, String rewardedId, String interstitialId, String bannerId,
                           String appOpenId, String testDeviceIds) {
        this.appId = appId;
        this.rewardedId = rewardedId;
        this.interstitialId = interstitialId;
        this.bannerId = bannerId;
        this.appOpenId = appOpenId;
        this.testDevices = Arrays.asList(testDeviceIds.isEmpty() ? new String[0] : testDeviceIds.split(","));
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        activity.runOnUiThread(this::gatherConsent);
    }

    private void gatherConsent() {
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        consent = UserMessagingPlatform.getConsentInformation(activity);
        consent.requestConsentInfoUpdate(activity, new ConsentRequestParameters.Builder().build(),
                () -> UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, formError -> {
                    if (formError != null) {
                        Log.w(TAG, "Consent form: " + formError.getMessage());
                    }
                    startSdkIfAllowed();
                    reportConsent();
                }),
                requestError -> {
                    Log.w(TAG, "Consent info update failed: " + requestError.getMessage());
                    startSdkIfAllowed(); // previous session's consent may still allow ads
                    reportConsent();
                });
        startSdkIfAllowed();
    }

    private void reportConsent() {
        if (consent != null && consentReported.compareAndSet(false, true)) {
            emitSignal(CONSENT_RESOLVED.getName(), consent.canRequestAds());
        }
    }

    private void startSdkIfAllowed() {
        Activity activity = getActivity();
        if (activity == null || consent == null || !consent.canRequestAds() || !sdkStarted.compareAndSet(false, true)) {
            return;
        }
        InitializationConfig.Builder init = new InitializationConfig.Builder(appId);
        if (!testDevices.isEmpty()) {
            init.setRequestConfiguration(new RequestConfiguration.Builder().setTestDeviceIds(testDevices).build());
        }
        new Thread(() -> MobileAds.initialize(activity.getApplicationContext(), init.build(), status -> {
            Log.i(TAG, "GMA SDK initialised");
            loadRewarded();
            loadInterstitial();
            loadAppOpen();
            if (bannerWanted) {
                main.post(this::loadBanner);
            }
        }), "ads-init").start();
    }

    // ------------------------------------------------------------------ rewarded

    private void loadRewarded() {
        if (!sdkStarted.get() || rewarded != null || !loadingRewarded.compareAndSet(false, true)) {
            return;
        }
        RewardedAd.load(new AdRequest.Builder(rewardedId).build(), new AdLoadCallback<RewardedAd>() {
            @Override
            public void onAdLoaded(RewardedAd ad) {
                rewarded = ad;
                rewardedRetries = 0;
                loadingRewarded.set(false);
            }

            @Override
            public void onAdFailedToLoad(LoadAdError error) {
                loadingRewarded.set(false);
                main.postDelayed(PurlwordAds.this::loadRewarded, backoff(++rewardedRetries));
                Log.i(TAG, "Rewarded failed to load: " + error.getMessage());
            }
        });
    }

    @UsedByGodot
    public boolean isRewardedReady() {
        return rewarded != null;
    }

    @UsedByGodot
    public void showRewarded() {
        RewardedAd ad = rewarded;
        Activity activity = getActivity();
        if (ad == null || activity == null) {
            emitSignal(REWARDED_CLOSED.getName());
            loadRewarded();
            return;
        }
        rewarded = null; // single use
        AtomicBoolean closed = new AtomicBoolean();
        ad.setImmersiveMode(true);
        ad.setAdEventCallback(new RewardedAdEventCallback() {
            @Override
            public void onAdDismissedFullScreenContent() {
                if (closed.compareAndSet(false, true)) {
                    emitSignal(REWARDED_CLOSED.getName());
                }
                ad.destroy();
                loadRewarded();
            }

            @Override
            public void onAdFailedToShowFullScreenContent(FullScreenContentError error) {
                Log.w(TAG, "Rewarded failed to show: " + error.getMessage());
                if (closed.compareAndSet(false, true)) {
                    emitSignal(REWARDED_CLOSED.getName());
                }
                ad.destroy();
                loadRewarded();
            }
        });
        // earned is reported on its own; the game grants once, after the close.
        activity.runOnUiThread(() -> ad.show(activity, rewardItem -> emitSignal(REWARDED_EARNED.getName())));
    }

    // ------------------------------------------------------------------ interstitial

    private void loadInterstitial() {
        if (!sdkStarted.get() || interstitial != null || !loadingInterstitial.compareAndSet(false, true)) {
            return;
        }
        InterstitialAd.load(new AdRequest.Builder(interstitialId).build(), new AdLoadCallback<InterstitialAd>() {
            @Override
            public void onAdLoaded(InterstitialAd ad) {
                interstitial = ad;
                interstitialRetries = 0;
                loadingInterstitial.set(false);
            }

            @Override
            public void onAdFailedToLoad(LoadAdError error) {
                loadingInterstitial.set(false);
                main.postDelayed(PurlwordAds.this::loadInterstitial, backoff(++interstitialRetries));
                Log.i(TAG, "Interstitial failed to load: " + error.getMessage());
            }
        });
    }

    @UsedByGodot
    public boolean isInterstitialReady() {
        return interstitial != null;
    }

    @UsedByGodot
    public void showInterstitial() {
        InterstitialAd ad = interstitial;
        Activity activity = getActivity();
        if (ad == null || activity == null) {
            emitSignal(INTERSTITIAL_CLOSED.getName());
            loadInterstitial();
            return;
        }
        interstitial = null;
        AtomicBoolean closed = new AtomicBoolean();
        Runnable closeOnce = () -> {
            if (closed.compareAndSet(false, true)) {
                emitSignal(INTERSTITIAL_CLOSED.getName());
                ad.destroy();
                loadInterstitial();
            }
        };
        ad.setImmersiveMode(true);
        ad.setAdEventCallback(new InterstitialAdEventCallback() {
            @Override
            public void onAdDismissedFullScreenContent() {
                closeOnce.run();
            }

            @Override
            public void onAdFailedToShowFullScreenContent(FullScreenContentError error) {
                Log.w(TAG, "Interstitial failed to show: " + error.getMessage());
                closeOnce.run();
            }
        });
        activity.runOnUiThread(() -> ad.show(activity));
    }

    // ------------------------------------------------------------------ app open

    private void loadAppOpen() {
        if (!sdkStarted.get() || appOpenId.isEmpty() || appOpen != null || !loadingAppOpen.compareAndSet(false, true)) {
            return;
        }
        AppOpenAd.load(new AdRequest.Builder(appOpenId).build(), new AdLoadCallback<AppOpenAd>() {
            @Override
            public void onAdLoaded(AppOpenAd ad) {
                appOpen = ad;
                appOpenRetries = 0;
                loadingAppOpen.set(false);
            }

            @Override
            public void onAdFailedToLoad(LoadAdError error) {
                loadingAppOpen.set(false);
                main.postDelayed(PurlwordAds.this::loadAppOpen, backoff(++appOpenRetries));
                Log.i(TAG, "App open failed to load: " + error.getMessage());
            }
        });
    }

    @UsedByGodot
    public boolean isAppOpenReady() {
        return appOpen != null;
    }

    @UsedByGodot
    public void showAppOpen() {
        AppOpenAd ad = appOpen;
        Activity activity = getActivity();
        if (ad == null || activity == null) {
            emitSignal(APP_OPEN_CLOSED.getName());
            loadAppOpen();
            return;
        }
        appOpen = null;
        AtomicBoolean closed = new AtomicBoolean();
        Runnable closeOnce = () -> {
            if (closed.compareAndSet(false, true)) {
                emitSignal(APP_OPEN_CLOSED.getName());
                ad.destroy();
                loadAppOpen();
            }
        };
        ad.setImmersiveMode(true);
        ad.setAdEventCallback(new AppOpenAdEventCallback() {
            @Override
            public void onAdDismissedFullScreenContent() {
                closeOnce.run();
            }

            @Override
            public void onAdFailedToShowFullScreenContent(FullScreenContentError error) {
                Log.w(TAG, "App open failed to show: " + error.getMessage());
                closeOnce.run();
            }
        });
        activity.runOnUiThread(() -> ad.show(activity));
    }

    // ------------------------------------------------------------------ banner

    /** Shows the anchored adaptive banner at the bottom (loads it the first time). */
    @UsedByGodot
    public void showBanner() {
        bannerWanted = true;
        main.post(() -> {
            if (bannerView != null) {
                bannerView.setVisibility(View.VISIBLE);
                return;
            }
            loadBanner();
        });
    }

    @UsedByGodot
    public void hideBanner() {
        bannerWanted = false;
        main.post(() -> {
            if (bannerView != null) {
                bannerView.setVisibility(View.GONE);
            }
        });
    }

    /** Height of the loaded banner in screen pixels, 0 when there is none. */
    @UsedByGodot
    public int getBannerHeightPx() {
        return bannerView != null && bannerWanted ? bannerHeightPx : 0;
    }

    private void loadBanner() {
        Activity activity = getActivity();
        if (activity == null || layer == null || !sdkStarted.get() || bannerId.isEmpty() || bannerView != null) {
            return;
        }
        float density = activity.getResources().getDisplayMetrics().density;
        int widthDp = (int) (activity.getResources().getDisplayMetrics().widthPixels / density);
        AdSize size = AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(activity, widthDp);
        AdView view = new AdView(activity);
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
        layer.addView(view, params);
        bannerView = view;
        view.setVisibility(bannerWanted ? View.VISIBLE : View.GONE);
        view.loadAd(new BannerAdRequest.Builder(bannerId, size).build(), new AdLoadCallback<BannerAd>() {
            @Override
            public void onAdLoaded(BannerAd ad) {
                bannerRetries = 0;
                bannerHeightPx = size.getHeightInPixels(activity);
                emitSignal(BANNER_LOADED.getName(), bannerHeightPx);
            }

            @Override
            public void onAdFailedToLoad(LoadAdError error) {
                Log.i(TAG, "Banner failed to load: " + error.getMessage());
                main.post(() -> {
                    if (bannerView == view) {
                        layer.removeView(view);
                        view.destroy();
                        bannerView = null;
                        bannerHeightPx = 0;
                    }
                    main.postDelayed(PurlwordAds.this::loadBanner, backoff(++bannerRetries));
                });
            }
        });
    }

    // ------------------------------------------------------------------ privacy

    @UsedByGodot
    public boolean isPrivacyOptionsRequired() {
        ConsentInformation c = consent;
        return c != null && c.getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
    }

    @UsedByGodot
    public void showPrivacyOptions() {
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        activity.runOnUiThread(() -> UserMessagingPlatform.showPrivacyOptionsForm(activity, formError -> {
            if (formError != null) {
                Log.w(TAG, "Privacy options form: " + formError.getMessage());
            }
            startSdkIfAllowed();
        }));
    }

    @Override
    public void onMainDestroy() {
        main.removeCallbacksAndMessages(null);
        RewardedAd r = rewarded;
        InterstitialAd i = interstitial;
        AppOpenAd o = appOpen;
        rewarded = null;
        interstitial = null;
        appOpen = null;
        if (r != null) r.destroy();
        if (i != null) i.destroy();
        if (o != null) o.destroy();
        if (bannerView != null) {
            bannerView.destroy();
            bannerView = null;
        }
    }

    private static long backoff(int attempt) {
        return Math.min(MAX_RETRY_MS, 1000L << Math.min(attempt, 6));
    }
}
