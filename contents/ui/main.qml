import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid
import org.kde.notification
import QtCore
import QtMultimedia
import org.kde.plasma.core as PlasmaCore
import "Constants.js" as Logic
import "OfflinePrayerCalc.js" as OfflineCalc
import "PrayerReminders.js" as Reminders
import "PrayerTools.js" as Tools
PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: (Plasmoid.configuration.showBackground === undefined || Plasmoid.configuration.showBackground) ? PlasmaCore.Types.StandardBackground : PlasmaCore.Types.NoBackground




    // =========================================================================
    // PROPERTIES & DATA
    // =========================================================================

    property var surahData: Logic.surahData

    // --- Widget State ---
    property var times: ({})
    property var displayPrayerTimes: ({})
    property var rawHijriDataFromApi: null
    property var rawHijriBaseDate: null
    property string hijriDateDisplay: "..."
    property string specialIslamicDateMessage: ""
    property string offlineWarningMessage: ""

    // --- Retry & Resume Logic ---
    property int retryResumePosition: 0
    property bool isRetrySeekPending: false
    property int lastKnownPosA: 0
    property int lastKnownPosB: 0

    // --- Adhan Restore Logic ---
    property string storedQuranUrl: ""
    property int storedQuranPos: 0
    property bool storedWasPlayerA: true
    property bool storedContinuousActive: false
    property bool storedWasPlaying: false

    property var previousPrayerDateTime: null
    property var nextPrayerDateTime: null
    property string timeUntilNextPrayer: ""
    property bool blockAdhanOnFetch: false
    property string nextPrayerKey: ""
    property string nextPrayerNameForDisplay: ""
    property string nextPrayerTimeForDisplay: ""

    property string lastActivePrayer: ""
    property string activePrayer: ""
    property var preNotifiedPrayers: ({})
    property var postNotifiedPrayers: ({})
    property var extraNotifiedPrayers: ({})
    property var postAdhanDuaNotified: ({})
    property var preNotificationPrevRemaining: ({})
    property real preNotificationLastCheckMs: 0
    property real extraNotificationLastCheckMs: 0
    property bool isAdhanStoppingInternally: false
    property bool isStoppingForSwitch: false
    property bool isUpdatingCoordsFromApi: false
    property bool isApplyingProfile: false
    property string activeAdhanPrayerName: ""
    property real activeAdhanVolume: 0.5
    property bool adhanStoppedManually: false
    property bool showPostAdhanDuaCard: false
    property bool duaCopiedFeedback: false
    property int currentDayOfWeek: new Date().getDay()
    property real adhanMutedUntilMs: 0
    property real muteCheckNowMs: Date.now()
    property var dndSettingsObj: null
    property var iqamahTimes: ({})
    property var extraSunTimes: ({})
    property string ramadanImsakCountdown: ""
    property string ramadanIftarCountdown: ""
    property real currentCycleProgress: 0.0
    readonly property var locationProfiles: Tools.parseLocationProfiles(Plasmoid.configuration.locationProfilesJson)
    readonly property var activeProfileObj: {
        let targetId = Plasmoid.configuration.activeProfileId || "";
        for (let i = 0; i < root.locationProfiles.length; i++) {
            if (root.locationProfiles[i].id === targetId) return root.locationProfiles[i];
        }
        return null;
    }
    readonly property var qiblaInfo: Tools.computeQibla(root.latitude, root.longitude)
    readonly property string qiblaBadgeText: {
        if (!root.qiblaInfo || !root.qiblaInfo.valid) return "";
        return root.toNativeDigits(Math.round(root.qiblaInfo.bearingDeg) + "°");
    }
    readonly property string activeLocationCacheKey: Tools.getLocationCacheKey({
        useCoordinates: root.useCoordinates,
        latitude: root.latitude,
        longitude: root.longitude,
        city: Plasmoid.configuration.city,
        country: Plasmoid.configuration.country,
        method: Plasmoid.configuration.method,
        school: Plasmoid.configuration.school,
        highLatitudeMethod: Plasmoid.configuration.highLatitudeMethod
    })
    readonly property bool isAdhanMuted: Reminders.isAdhanMuted(root.adhanMutedUntilMs, root.muteCheckNowMs)
    readonly property string adhanMutedUntilDisplay: {
        if (!root.isAdhanMuted) return "";
        let d = new Date(root.adhanMutedUntilMs);
        let hhmm = String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0");
        return root.to12HourTime(hhmm, Plasmoid.configuration.hourFormat);
    }

    property int currentHijriDay: 0
    property int currentHijriMonth: 0
    property int currentHijriYear: 0

    // --- Verse Data ---
    property string dailyVerseArabic: i18n("Loading...")
    property string dailyVerseTranslation: ""
    property string dailyVerseReference: ""
    property string dailyVerseAudioUrl: ""
    property int dailyVerseGlobalAyahNumber: 0
    property bool isFetchingVerse: false
    property bool continuousPlayActive: false

    property int currentSurahNumber: 1
    property int currentAyahNumber: 1

    // --- Queue ---
    property string nextQueuedArabic: ""
    property string nextQueuedTranslation: ""
    property string nextQueuedReference: ""
    property int nextQueuedSurahNumber: 0
    property int nextQueuedAyahNumber: 0

    // --- Audio State ---
    property bool isPlayerA_the_active_verse_player: true
    property bool isAdhanPlaying: false
    property int audioRetryCount: 0
    property int maxAudioRetries: 2
    property var playerToRetry: null

    property bool isAnyAudioPlaying: (playerA.playbackState === MediaPlayer.PlayingState || playerB.playbackState === MediaPlayer.PlayingState)

    function togglePlayback() {
        var activePlayer = root.isPlayerA_the_active_verse_player ? playerA : playerB
        if (activePlayer.playbackState === MediaPlayer.PlayingState) activePlayer.pause()
            else activePlayer.play()
    }

    property bool isPlayingBasmalahGap: false
    property bool nextTrackIsBasmalah: false
    property string storedVerseUrlForAfterBasmalah: ""

    // --- Config ---
    property bool isSmall: width < (Kirigami.Units.gridUnit * 10) || height < (Kirigami.Units.gridUnit * 10)
    property int languageIndex: Plasmoid.configuration.languageIndex !== undefined ? Plasmoid.configuration.languageIndex : 0
    property bool useCoordinates: Plasmoid.configuration.useCoordinates || false
    property string latitude: Plasmoid.configuration.latitude || ""
    property string longitude: Plasmoid.configuration.longitude || ""

    property real quranVolume: Logic.configNumber(Plasmoid.configuration.quranVolume, 0.7)
    property int adhanPlaybackMode: Math.trunc(Logic.configNumber(Plasmoid.configuration.adhanPlaybackMode, 3))
    property real adhanVolume: Logic.configNumber(Plasmoid.configuration.adhanVolume, 0.5)
    property bool playPreAdhanSound: Plasmoid.configuration.playPreAdhanSound !== undefined ? Plasmoid.configuration.playPreAdhanSound : true

    function setQuranVolume(val) {
        let clamped = Math.max(0.0, Math.min(1.0, Logic.configNumber(val, 0.7)));
        Plasmoid.configuration.quranVolume = clamped;
    }

    property bool playAdhanForFajr: Plasmoid.configuration.playAdhanForFajr !== undefined ? Plasmoid.configuration.playAdhanForFajr : true
    property bool playAdhanForDhuhr: Plasmoid.configuration.playAdhanForDhuhr !== undefined ? Plasmoid.configuration.playAdhanForDhuhr : true
    property bool playAdhanForAsr: Plasmoid.configuration.playAdhanForAsr !== undefined ? Plasmoid.configuration.playAdhanForAsr : true
    property bool playAdhanForMaghrib: Plasmoid.configuration.playAdhanForMaghrib !== undefined ? Plasmoid.configuration.playAdhanForMaghrib : true
    property bool playAdhanForIsha: Plasmoid.configuration.playAdhanForIsha !== undefined ? Plasmoid.configuration.playAdhanForIsha : true

    readonly property string defaultAdhanPath: Qt.resolvedUrl("../audio/Adhan.mp3").toString()
    readonly property string adhanAudioPath: Logic.resolveAudioUrl(Plasmoid.configuration.adhanAudioPath, defaultAdhanPath)

    property var quranReciterIdentifiers: Logic.quranReciterIdentifiers
    property var quranReciterNames: Logic.quranReciterNames
    property var quranReciterNames_ar: Logic.quranReciterNames_ar
    property var quranReciterNames_tr: Logic.quranReciterNames_tr

    property int quranReciterIndex: Plasmoid.configuration.quranReciterIndex || 0
    property string activeReciterIdentifier: quranReciterIdentifiers[quranReciterIndex]

    property string activeReciterName: {
        if (root.languageIndex === 1) return quranReciterNames_ar[quranReciterIndex]
        if (root.languageIndex === 2) return quranReciterNames_tr[quranReciterIndex]
        return quranReciterNames[quranReciterIndex]
    }

    Component { id: notificationComponent; Notification { componentName: "plasma_workspace"; eventId: "notification"; autoDelete: true } }

    Component {
        id: prayerNotificationComponent
        Notification {
            componentName: "plasma_workspace"
            eventId: "notification"
            autoDelete: true
            actions: [
                NotificationAction {
                    label: root.languageIndex === 1 ? "إيقاف الأذان" : (root.languageIndex === 2 ? "Ezanı Durdur" : "Stop Adhan")
                    onActivated: root.stopAdhanManually()
                },
                NotificationAction {
                    label: root.languageIndex === 1 ? "كتم 30 دقيقة" : (root.languageIndex === 2 ? "30 dk Sustur" : "Mute 30 min")
                    onActivated: root.muteAdhanForMinutes(30)
                }
            ]
        }
    }

    TextEdit {
        id: clipboardHelper
        visible: false
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.languageIndex === 1 ? "إيقاف الأذان" : (root.languageIndex === 2 ? "Ezanı Durdur" : "Stop Adhan")
            icon.name: "media-playback-stop"
            visible: root.isAdhanPlaying
            onTriggered: root.stopAdhanManually()
        },
        PlasmaCore.Action {
            text: root.languageIndex === 1 ? "كتم الأذان 30 دقيقة" : (root.languageIndex === 2 ? "Ezanı 30 dk sustur" : "Mute Adhan for 30 min")
            icon.name: "audio-volume-muted"
            onTriggered: root.muteAdhanForMinutes(30)
        },
        PlasmaCore.Action {
            text: root.languageIndex === 1 ? "كتم الأذان ساعتين" : (root.languageIndex === 2 ? "Ezanı 2 saat sustur" : "Mute Adhan for 2 hours")
            icon.name: "audio-volume-muted"
            onTriggered: root.muteAdhanForMinutes(120)
        },
        PlasmaCore.Action {
            text: root.languageIndex === 1 ? "كتم الأذان حتى الغد" : (root.languageIndex === 2 ? "Yarına kadar sustur" : "Mute Adhan until tomorrow")
            icon.name: "audio-volume-muted"
            onTriggered: root.muteAdhanUntilTomorrow()
        },
        PlasmaCore.Action {
            text: root.languageIndex === 1 ? "إلغاء كتم الأذان" : (root.languageIndex === 2 ? "Susturmayı kaldır" : "Unmute Adhan")
            icon.name: "audio-volume-high"
            visible: root.isAdhanMuted
            onTriggered: root.unmuteAdhan()
        }
    ]

    Settings {
        id: cacheSettings
        category: "PrayerCache"
        property string cacheData: "{}"
        property string cacheDataByLocation: "{}"
        property real lastCacheUpdate: 0
        property int cacheVersion: 0
        property string verseCacheData: "{}"
        property string verseCacheDate: ""
        property string preNotifiedData: "{}"
        property string postNotifiedData: "{}"
        property string extraNotifiedData: "{}"
        property string postAdhanDuaData: "{}"
        property real adhanMutedUntilMs: 0
    }

    property var allLocationCaches: {
        try { return JSON.parse(cacheSettings.cacheDataByLocation || "{}") }
        catch (e) { return {} }
    }

    property var cachedData: {
        let bucket = root.allLocationCaches[root.activeLocationCacheKey];
        if (bucket && typeof bucket === "object") return bucket;
        return {};
    }

    function saveLocationCacheBucket(locKey, bucketObj) {
        let all = Object.assign({}, root.allLocationCaches);
        all[locKey] = bucketObj;
        cacheSettings.cacheDataByLocation = JSON.stringify(all);
        if (locKey === root.activeLocationCacheKey) {
            cacheSettings.cacheData = JSON.stringify(bucketObj);
        }
    }

    function getActiveLocationCache() {
        return root.cachedData || {};
    }

    function getActiveLocationLabel() {
        if (root.activeProfileObj && root.activeProfileObj.name) return root.activeProfileObj.name;
        if (Plasmoid.configuration.city) return Plasmoid.configuration.city;
        if (root.useCoordinates && root.latitude && root.longitude) {
            return Number(root.latitude).toFixed(2) + ", " + Number(root.longitude).toFixed(2);
        }
        return "";
    }

    function getAllPrayerOffsets() {
        return {
            Fajr: Math.trunc(Logic.configNumber(Plasmoid.configuration.fajrOffsetMinutes, 0)),
            Sunrise: Math.trunc(Logic.configNumber(Plasmoid.configuration.sunriseOffsetMinutes, 0)),
            Dhuhr: Math.trunc(Logic.configNumber(Plasmoid.configuration.dhuhrOffsetMinutes, 0)),
            Asr: Math.trunc(Logic.configNumber(Plasmoid.configuration.asrOffsetMinutes, 0)),
            Maghrib: Math.trunc(Logic.configNumber(Plasmoid.configuration.maghribOffsetMinutes, 0)),
            Isha: Math.trunc(Logic.configNumber(Plasmoid.configuration.ishaOffsetMinutes, 0))
        };
    }

    function getHijriOffset() { return Math.trunc(Logic.configNumber(Plasmoid.configuration.hijriOffset, 0)); }
    function getMethodIndex() { return Math.trunc(Logic.configNumber(Plasmoid.configuration.method, 3)); }
    function getSchoolIndex() { return Math.trunc(Logic.configNumber(Plasmoid.configuration.school, 0)); }
    function getHighLatitudeIndex() { return Math.trunc(Logic.configNumber(Plasmoid.configuration.highLatitudeMethod, 3)); }
    function isForceOffline() { return Plasmoid.configuration.forceOfflineMode === true; }

    function getPrayerNameForDate(langIndex, prayerKey, isFriday) {
        return Reminders.getPrayerDisplayLabel(
            langIndex,
            prayerKey,
            getPrayerName(langIndex, prayerKey),
            isFriday === true,
            Plasmoid.configuration.showFridayLabel !== false
        );
    }

    function applyLocationProfile(profileId) {
        let target = null;
        for (let i = 0; i < root.locationProfiles.length; i++) {
            if (root.locationProfiles[i].id === profileId) {
                target = root.locationProfiles[i];
                break;
            }
        }
        if (!target) return;

        root.isApplyingProfile = true;
        root.blockAdhanOnFetch = true;
        resetPreNotifications();
        Plasmoid.configuration.activeProfileId = target.id;
        Plasmoid.configuration.city = target.city || "";
        Plasmoid.configuration.country = target.country || "";
        Plasmoid.configuration.useCoordinates = target.useCoordinates === true;
        Plasmoid.configuration.latitude = target.latitude || "";
        Plasmoid.configuration.longitude = target.longitude || "";
        Plasmoid.configuration.method = target.method;
        Plasmoid.configuration.school = target.school;
        Plasmoid.configuration.highLatitudeMethod = target.highLatitudeMethod;
        root.isApplyingProfile = false;

        if (Plasmoid.configuration.forceOfflineMode) {
            configDebounceTimer.stop();
            loadFromCache();
        } else {
            // Load this profile's cached day immediately if available, then refresh online.
            if (Object.keys(root.getActiveLocationCache()).length > 0) {
                loadFromCache();
            }
            configDebounceTimer.restart();
        }
    }

    function updateCountdownFromNow() {
        if (!root.nextPrayerDateTime) {
            root.currentCycleProgress = 0.0;
            return;
        }
        let nowMs = Date.now();
        let diffMs = root.nextPrayerDateTime.getTime() - nowMs;
        if (diffMs < 0) {
            root.timeUntilNextPrayer = i18n("Prayer time!");
            root.currentCycleProgress = 1.0;
            root.fetchTimes();
            return;
        }
        let secondsMode = Math.trunc(Logic.configNumber(Plasmoid.configuration.countdownSecondsMode, 0));
        let formatted = Tools.formatCountdownText(diffMs, secondsMode);
        root.timeUntilNextPrayer = root.toNativeDigits(formatted.text);

        if (root.previousPrayerDateTime) {
            let total = root.nextPrayerDateTime.getTime() - root.previousPrayerDateTime.getTime();
            if (total > 0) {
                root.currentCycleProgress = Math.max(0.0, Math.min(1.0, (nowMs - root.previousPrayerDateTime.getTime()) / total));
            } else {
                root.currentCycleProgress = 0.0;
            }
        } else {
            root.currentCycleProgress = 0.0;
        }
    }

    Timer {
        id: startupTimer
        interval: 0; repeat: false
        onTriggered: {
            root.fetchTimes();
            root.fetchDailyVerse();
        }
    }

    Timer {
        id: configDebounceTimer
        interval: 500; repeat: false
        onTriggered: {
            root.fetchTimes();
        }
    }

    Timer {
        interval: 30000; running: true; repeat: true;
        onTriggered: {
            root.muteCheckNowMs = Date.now();
            root.currentDayOfWeek = new Date().getDay();
            if (root.times && Object.keys(root.times).length > 0 && root.displayPrayerTimes.apiGregorianDate && getFormattedDate(new Date()) === root.displayPrayerTimes.apiGregorianDate) {
                if (Object.keys(root.displayPrayerTimes).length > 0) {
                    root.highlightActivePrayer(root.displayPrayerTimes);
                    root.checkPreNotifications(root.displayPrayerTimes);
                    root.checkPostNotifications(root.displayPrayerTimes);
                    root.checkExtraReminders(root.displayPrayerTimes);
                    root.updateRamadanCountdowns();
                } else if (Object.keys(root.times).length > 0) processRawTimesAndApplyOffsets();
            } else {
                root.fetchTimes();
                root.fetchDailyVerse();
            }
        }
    }

    Timer {
        id: duaCopiedResetTimer
        interval: 2000; repeat: false
        onTriggered: root.duaCopiedFeedback = false
    }

    Timer {
        id: countdownTimer
        interval: 1000; repeat: true
        running: root.nextPrayerDateTime !== null
        onTriggered: {
            root.updateCountdownFromNow();
            if (!root.nextPrayerDateTime) return;
            let mode = Math.trunc(Logic.configNumber(Plasmoid.configuration.countdownSecondsMode, 0));
            let remainingMs = root.nextPrayerDateTime.getTime() - Date.now();
            let wantOneSec = (mode === 2) || (mode === 1 && remainingMs <= 90000);
            let nextInterval = wantOneSec ? 1000 : 10000;
            if (countdownTimer.interval !== nextInterval) {
                countdownTimer.interval = nextInterval;
            }
        }
    }

    Timer {
        id: adhanStopTimer
        interval: 40000; repeat: false
        onTriggered: {
            console.log("Adhan stopped after timeout")
            restoreAfterAdhan()
        }
    }

    Timer {
        id: retryTimer
        interval: 10
        repeat: false
        onTriggered: {
            if (root.playerToRetry) {
                console.log("Retry: Reloading same player...");
                var currentUrl = root.playerToRetry.source;
                var resumePos = Math.max(0, root.retryResumePosition);

                root.playerToRetry.source = "";
                root.playerToRetry.source = currentUrl;
                root.isRetrySeekPending = true;

                root.playerToRetry.position = resumePos;
                root.playerToRetry.play();
            }
        }
    }

    function resetRetryCounter() {
        if (root.audioRetryCount > 0) {
            root.audioRetryCount = 0;
            console.log("Connection stabilized.");
        }
    }

    function onVerseFinished(nextPlayer) {
        if (root.continuousPlayActive) {
            var isSwitchingToBasmalah = false;
            if (root.nextTrackIsBasmalah) {
                root.isPlayingBasmalahGap = true;
                root.nextTrackIsBasmalah = false;
                isSwitchingToBasmalah = true;
            } else if (root.isPlayingBasmalahGap) {
                root.isPlayingBasmalahGap = false;
                root.dailyVerseGlobalAyahNumber++;
            } else {
                root.dailyVerseGlobalAyahNumber++;
            }

            if (!isSwitchingToBasmalah && root.nextQueuedArabic !== "") {
                root.dailyVerseArabic = root.nextQueuedArabic
                root.dailyVerseTranslation = root.nextQueuedTranslation
                root.dailyVerseReference = root.nextQueuedReference
                root.currentSurahNumber = root.nextQueuedSurahNumber
                root.currentAyahNumber = root.nextQueuedAyahNumber
                root.nextQueuedArabic = ""
            }
            root.isPlayerA_the_active_verse_player = (nextPlayer === playerA);
            nextPlayer.play();
        }
    }

    // =========================================================================
    // AUDIO PLAYERS
    // =========================================================================
    MediaDevices {
        id: mediaDevices
    }

    Connections {
        target: mediaDevices
        function onDefaultAudioOutputChanged() {
            console.log("System Default Changed. Updating outputs...")

            var wasPlayingA = (playerA.playbackState === MediaPlayer.PlayingState)


            audioOutputA.device = mediaDevices.defaultAudioOutput

            if (wasPlayingA) playerA.play()

                var wasPlayingB = (playerB.playbackState === MediaPlayer.PlayingState)


                audioOutputB.device = mediaDevices.defaultAudioOutput

                if (wasPlayingB) playerB.play()
        }
    }



    MediaPlayer {
        id: playerA
        audioOutput: audioOutputA
        objectName: "playerA"

        onPositionChanged: {
            if (playerA.playbackState === MediaPlayer.PlayingState && playerA.position > 100) {
                if (!root.isRetrySeekPending) root.lastKnownPosA = playerA.position
            }
        }

        onPlaybackStateChanged: function(state) {
            if (state === MediaPlayer.PlayingState) {
                if (root.isRetrySeekPending && root.playerToRetry === playerA) {
                    var resumePos = Math.max(0, root.retryResumePosition);
                    if (Math.abs(playerA.position - resumePos) > 2000) {
                        console.log("Correction Jump (A) to " + resumePos);
                        playerA.position = resumePos;
                    }
                    root.isRetrySeekPending = false;
                }

                if (!root.isRetrySeekPending && position > 2000) root.resetRetryCounter();

                if (root.continuousPlayActive && !root.isRetrySeekPending) {
                    if (root.isPlayingBasmalahGap) playerB.source = root.storedVerseUrlForAfterBasmalah;
                    else prefetchNextVerse(playerB, root.dailyVerseGlobalAyahNumber + 1);
                }
            }
            else if (state === MediaPlayer.StoppedState) {
                root.lastKnownPosA = 0
                if (root.isAdhanPlaying) {
                    if (!root.isAdhanStoppingInternally && playerA.error === MediaPlayer.NoError) {
                        restoreAfterAdhan()
                    }
                } else if (!root.isStoppingForSwitch && playerA.error === MediaPlayer.NoError) {
                    onVerseFinished(playerB)
                }
            }
        }

        onErrorOccurred: function(error, errorString) {
            console.log("PlayerA Error:", error, errorString);
            if (root.isAdhanPlaying) {
                root.adhanStoppedManually = true;
                notifyAdhanError(errorString);
                restoreAfterAdhan();
                return;
            }
            if (root.audioRetryCount < root.maxAudioRetries) {
                var resumePos = Math.max(0, root.lastKnownPosA - 1000);
                root.retryResumePosition = resumePos;
                root.audioRetryCount++;
                root.playerToRetry = playerA;
                root.isStoppingForSwitch = true;
                playerA.stop();
                root.isStoppingForSwitch = false;
                retryTimer.start();
                return;
            }
            handleAudioFailure();
        }
    }
    AudioOutput {
        id: audioOutputA
        volume: root.isAdhanPlaying ? root.activeAdhanVolume : root.quranVolume
        device: mediaDevices.defaultAudioOutput
    }
    MediaPlayer {
        id: playerB
        audioOutput: audioOutputB
        objectName: "playerB"

        onPositionChanged: {
            if (playerB.playbackState === MediaPlayer.PlayingState && playerB.position > 100) {
                if (!root.isRetrySeekPending) root.lastKnownPosB = playerB.position
            }
        }

        onPlaybackStateChanged: function(state) {
            if (state === MediaPlayer.PlayingState) {
                if (root.isRetrySeekPending && root.playerToRetry === playerB) {
                    var resumePos = Math.max(0, root.retryResumePosition);
                    if (Math.abs(playerB.position - resumePos) > 2000) {
                        console.log("Correction Jump (B) to " + resumePos);
                        playerB.position = resumePos;
                    }
                    root.isRetrySeekPending = false;
                }

                if (!root.isRetrySeekPending && position > 2000) root.resetRetryCounter()

                    if (root.continuousPlayActive && !root.isRetrySeekPending) {
                        if (root.isPlayingBasmalahGap) playerA.source = root.storedVerseUrlForAfterBasmalah;
                        else prefetchNextVerse(playerA, root.dailyVerseGlobalAyahNumber + 1);
                    }
            }
            else if (state === MediaPlayer.StoppedState && !root.isStoppingForSwitch && playerB.error === MediaPlayer.NoError) {
                root.lastKnownPosB = 0
                onVerseFinished(playerA)
            }
        }

        onErrorOccurred: function(error, errorString) {
            console.log("PlayerB Error:", errorString);
            if (root.audioRetryCount < root.maxAudioRetries) {
                var resumePos = Math.max(0, root.lastKnownPosB - 1000);
                root.retryResumePosition = resumePos;
                root.audioRetryCount++;
                root.playerToRetry = playerB;
                root.isStoppingForSwitch = true;
                playerB.stop();
                root.isStoppingForSwitch = false;
                retryTimer.start();
                return;
            }
            handleAudioFailure();
        }
    }
    AudioOutput {
        id: audioOutputB
        volume: root.quranVolume
        device: mediaDevices.defaultAudioOutput
    }
    function notifyAdhanError(errorString) {
        var notification = notificationComponent.createObject(root);
        if (root.languageIndex === 1) {
            notification.title = i18n("تعذر تشغيل الأذان");
            notification.text = i18n("تحقق من وجود ملف الصوت أو أعد اختياره من الإعدادات.");
        } else if (root.languageIndex === 2) {
            notification.title = i18n("Ezan çalınamadı");
            notification.text = i18n("Ses dosyasının mevcut olduğunu kontrol edin veya ayarlardan yeniden seçin.");
        } else {
            notification.title = i18n("Failed to play Adhan");
            notification.text = errorString ? errorString : i18n("Check that the audio file exists or choose another file in settings.");
        }
        notification.sendEvent();
    }

    function handleAudioFailure() {
        console.log("Skipping verse...");
        var notification = notificationComponent.createObject(root);
        notification.title = i18n("Network Error");
        notification.text = i18n("Skipping verse after %1 attempts.", root.maxAudioRetries);
        notification.sendEvent();
        root.resetRetryCounter();
        if (root.isAdhanPlaying) root.isAdhanPlaying = false;

        if (root.playerToRetry) {
            root.isStoppingForSwitch = true;
            root.playerToRetry.stop();
            root.isStoppingForSwitch = false;
        }

        if (root.continuousPlayActive) {
            root.isRetrySeekPending = false;
            if (root.isPlayerA_the_active_verse_player) onVerseFinished(playerB);
            else onVerseFinished(playerA);
        }
    }

    // =========================================================================
    // VISUAL REPRESENTATIONS
    // =========================================================================

    preferredRepresentation: isSmall ? compactRepresentation : fullRepresentation

    compactRepresentation: CompactRepresentation {
        nextPrayerName: root.nextPrayerNameForDisplay
        nextPrayerTime: root.nextPrayerTimeForDisplay
        countdownText: root.timeUntilNextPrayer
        cycleProgress: root.currentCycleProgress
        qiblaBadgeText: root.qiblaBadgeText
        plasmoidItem: root
        languageIndex: root.languageIndex
        hourFormat: Plasmoid.configuration.hourFormat
        compactStyle: Plasmoid.configuration.compactStyle !== undefined ? Plasmoid.configuration.compactStyle : 1
    }

    fullRepresentation: Item {
        id: fullView

        Shortcut { sequence: StandardKey.MediaTogglePlayPause; onActivated: root.togglePlayback() }
        Shortcut { sequence: StandardKey.MediaPlay; onActivated: { var p = root.isPlayerA_the_active_verse_player ? playerA : playerB; p.play() } }
        Shortcut { sequence: StandardKey.MediaPause; onActivated: { var p = root.isPlayerA_the_active_verse_player ? playerA : playerB; p.pause() } }
        Shortcut {
            sequence: StandardKey.MediaStop
            onActivated: {
                root.continuousPlayActive = false
                root.adhanStoppedManually = true
                root.isStoppingForSwitch = true
                root.isAdhanStoppingInternally = true
                playerA.stop()
                playerB.stop()
                root.isAdhanPlaying = false
                root.isAdhanStoppingInternally = false
                root.isStoppingForSwitch = false
            }
        }

        onVisibleChanged: {
            if (visible) {
                root.muteCheckNowMs = Date.now();
                root.currentDayOfWeek = new Date().getDay();
                root.updateRamadanCountdowns();
                if (Object.keys(root.displayPrayerTimes).length > 0) root.highlightActivePrayer(root.displayPrayerTimes);
            }
        }
        Layout.minimumWidth: Kirigami.Units.gridUnit * 22
        Layout.minimumHeight: mainColumn.implicitHeight
        Layout.preferredWidth: Kirigami.Units.gridUnit * 24
        Layout.preferredHeight: mainColumn.implicitHeight

        readonly property real cycleProgress: root.currentCycleProgress

        ColumnLayout {
            id: mainColumn
            width: parent.width
            LayoutMirroring.enabled: root.languageIndex === 1
            LayoutMirroring.childrenInherit: true
            spacing: Kirigami.Units.smallSpacing * 1.5

            // --- Header: Salawat, Hijri Date & Location Pill ---
            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: Qt.resolvedUrl("../icons/mosque.svg")
                        isMask: true
                        color: Kirigami.Theme.highlightColor
                        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    }

                    Label {
                        text: root.languageIndex === 1 ? "صلِّ على محمد ﷺ" : (root.languageIndex === 2 ? "Namaz Vakitleri" : "Prayer Times")
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2
                        font.weight: Font.Bold
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        radius: 6
                        color: locMouse.containsMouse && root.locationProfiles.length > 0
                            ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.16)
                            : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
                        implicitWidth: locLabel.implicitWidth + 14
                        implicitHeight: locLabel.implicitHeight + 6
                        visible: locLabel.text !== ""

                        Label {
                            id: locLabel
                            anchors.centerIn: parent
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            opacity: 0.85
                            text: {
                                let offlineTag = (Plasmoid.configuration.forceOfflineMode || Plasmoid.configuration.isOfflineFallback)
                                    ? (root.languageIndex === 1 ? " • محلي" : " • Offline")
                                    : "";
                                let baseLoc = root.getActiveLocationLabel();
                                if (baseLoc !== "") return baseLoc + (root.locationProfiles.length > 0 ? " ▾" : "") + offlineTag;
                                return offlineTag.replace(" • ", "");
                            }
                        }

                        MouseArea {
                            id: locMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.locationProfiles.length > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (root.locationProfiles.length > 0) profileMenu.open();
                            }
                        }

                        Menu {
                            id: profileMenu
                            Repeater {
                                model: root.locationProfiles
                                delegate: MenuItem {
                                    text: (modelData.id === Plasmoid.configuration.activeProfileId ? "✓ " : "") + modelData.name
                                    onTriggered: root.applyLocationProfile(modelData.id)
                                }
                            }
                        }
                    }

                    PlasmaComponents.ToolButton {
                        id: quickMuteBtn
                        icon.name: root.isAdhanMuted ? "audio-volume-muted" : "audio-volume-high"
                        onClicked: quickMuteMenu.open()
                        PlasmaComponents.ToolTip {
                            text: root.isAdhanMuted
                                ? (root.languageIndex === 1 ? "الأذان مكتوم حتى " + root.adhanMutedUntilDisplay : (root.languageIndex === 2 ? root.adhanMutedUntilDisplay + " saatine kadar susturuldu" : "Adhan muted until " + root.adhanMutedUntilDisplay))
                                : (root.languageIndex === 1 ? "كتم مؤقت للأذان" : (root.languageIndex === 2 ? "Ezanı geçici sustur" : "Quick mute Adhan"))
                        }
                        Menu {
                            id: quickMuteMenu
                            MenuItem {
                                text: root.languageIndex === 1 ? "إيقاف الأذان الآن" : (root.languageIndex === 2 ? "Ezanı şimdi durdur" : "Stop Adhan now")
                                icon.name: "media-playback-stop"
                                visible: root.isAdhanPlaying
                                onTriggered: root.stopAdhanManually()
                            }
                            MenuItem {
                                text: root.languageIndex === 1 ? "كتم 30 دقيقة" : (root.languageIndex === 2 ? "30 dakika sustur" : "Mute for 30 minutes")
                                onTriggered: root.muteAdhanForMinutes(30)
                            }
                            MenuItem {
                                text: root.languageIndex === 1 ? "كتم ساعتين" : (root.languageIndex === 2 ? "2 saat sustur" : "Mute for 2 hours")
                                onTriggered: root.muteAdhanForMinutes(120)
                            }
                            MenuItem {
                                text: root.languageIndex === 1 ? "كتم حتى الغد" : (root.languageIndex === 2 ? "Yarına kadar sustur" : "Mute until tomorrow")
                                onTriggered: root.muteAdhanUntilTomorrow()
                            }
                            MenuItem {
                                text: root.languageIndex === 1 ? "إلغاء الكتم" : (root.languageIndex === 2 ? "Susturmayı kaldır" : "Unmute now")
                                visible: root.isAdhanMuted
                                onTriggered: root.unmuteAdhan()
                            }
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    text: root.hijriDateDisplay
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 0.5
                    font.weight: Font.Medium
                    opacity: 0.8
                    elide: Text.ElideRight
                }
            }

            // --- Special Islamic Date Pill (when active) ---
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                visible: root.specialIslamicDateMessage !== ""
                radius: 8
                color: Qt.rgba(0.35, 0.80, 0.56, 0.16)
                border.width: 1
                border.color: Qt.rgba(0.35, 0.80, 0.56, 0.35)
                implicitHeight: specialMsgLabel.implicitHeight + 12

                Label {
                    id: specialMsgLabel
                    anchors.fill: parent
                    anchors.margins: 6
                    text: root.specialIslamicDateMessage
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }

            // --- Offline / Calculation Warning Banner ---
            Kirigami.InlineMessage {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                type: Kirigami.MessageType.Warning
                visible: root.offlineWarningMessage !== ""
                text: root.offlineWarningMessage
            }

            // --- Quick Stop / Mute Status Banner ---
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                visible: root.isAdhanPlaying || root.isAdhanMuted
                radius: 8
                color: root.isAdhanPlaying
                    ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.16)
                    : Qt.rgba(0.95, 0.68, 0.25, 0.16)
                border.width: 1
                border.color: root.isAdhanPlaying
                    ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.35)
                    : Qt.rgba(0.95, 0.68, 0.25, 0.4)
                implicitHeight: statusRow.implicitHeight + 10

                RowLayout {
                    id: statusRow
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    anchors.topMargin: 5
                    anchors.bottomMargin: 5
                    spacing: Kirigami.Units.smallSpacing

                    Label {
                        Layout.fillWidth: true
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        text: root.isAdhanPlaying
                            ? (root.languageIndex === 1 ? "جارٍ تشغيل الأذان..." : (root.languageIndex === 2 ? "Ezan okunuyor..." : "Adhan is playing..."))
                            : (root.languageIndex === 1 ? ("الأذان مكتوم حتى " + root.adhanMutedUntilDisplay) : (root.languageIndex === 2 ? ("Ezan " + root.adhanMutedUntilDisplay + " saatine kadar susturuldu") : ("Adhan muted until " + root.adhanMutedUntilDisplay)))
                    }

                    PlasmaComponents.Button {
                        flat: true
                        text: root.isAdhanPlaying
                            ? (root.languageIndex === 1 ? "إيقاف" : (root.languageIndex === 2 ? "Durdur" : "Stop"))
                            : (root.languageIndex === 1 ? "إلغاء الكتم" : (root.languageIndex === 2 ? "Aç" : "Unmute"))
                        onClicked: {
                            if (root.isAdhanPlaying) root.stopAdhanManually();
                            else root.unmuteAdhan();
                        }
                    }
                }
            }

            // --- Ramadan Imsak & Iftar Card ---
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                visible: root.currentHijriMonth === 9 && Plasmoid.configuration.showRamadanTimes && root.extraSunTimes && root.extraSunTimes.imsak && root.extraSunTimes.imsak !== "--:--"
                radius: 8
                color: Qt.rgba(0.30, 0.72, 0.52, 0.14)
                border.width: 1
                border.color: Qt.rgba(0.30, 0.72, 0.52, 0.32)
                implicitHeight: ramadanCol.implicitHeight + 14

                ColumnLayout {
                    id: ramadanCol
                    anchors.fill: parent
                    anchors.margins: 7
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.largeSpacing

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label {
                                text: root.languageIndex === 1 ? "الإمساك (احتياطي)" : (root.languageIndex === 2 ? "İmsak (ihtiyati)" : "Imsak (precautionary)")
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                opacity: 0.78
                            }
                            Label {
                                text: root.to12HourTime(root.extraSunTimes.imsak, Plasmoid.configuration.hourFormat) + (root.ramadanImsakCountdown ? (" • -" + root.ramadanImsakCountdown) : "")
                                font.weight: Font.Bold
                                font.features: ({ "tnum": 1 })
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label {
                                text: root.languageIndex === 1 ? "الإفطار (المغرب)" : (root.languageIndex === 2 ? "İftar (Akşam)" : "Iftar (Maghrib)")
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                opacity: 0.78
                            }
                            Label {
                                text: root.to12HourTime(root.extraSunTimes.iftar, Plasmoid.configuration.hourFormat) + (root.ramadanIftarCountdown ? (" • -" + root.ramadanIftarCountdown) : "")
                                font.weight: Font.Bold
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        font.pointSize: Kirigami.Theme.smallFont.pointSize - 0.5
                        opacity: 0.7
                        wrapMode: Text.WordWrap
                        text: root.languageIndex === 1
                            ? "الفجر هو حد الصوم الشرعي؛ وقت الإمساك احتياطي ويمكن ضبطه من الإعدادات."
                            : (root.languageIndex === 2
                                ? "Oruç fecir vaktinde başlar; imsak süresi ihtiyati olup ayarlardan değiştirilebilir."
                                : "Fajr is the start of fasting; Imsak is a precautionary reminder.")
                    }
                }
            }

            // --- Next Prayer Hero Card ---
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                radius: 10
                color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.14)
                border.width: 1
                border.color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.30)
                implicitHeight: heroCol.implicitHeight + (Kirigami.Units.mediumSpacing * 2)

                ColumnLayout {
                    id: heroCol
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.mediumSpacing
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Label {
                                text: root.languageIndex === 1 ? "الصلاة القادمة" : (root.languageIndex === 2 ? "Sıradaki Vakit" : "Next Prayer")
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                opacity: 0.78
                            }

                            Label {
                                text: root.nextPrayerNameForDisplay + (root.nextPrayerTimeForDisplay ? (" • " + root.nextPrayerTimeForDisplay) : "")
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2.5
                                font.weight: Font.Bold
                                font.features: ({ "tnum": 1 })
                            }
                        }

                        Label {
                            visible: root.timeUntilNextPrayer !== ""
                            text: root.timeUntilNextPrayer === i18n("Prayer time!")
                                ? root.timeUntilNextPrayer
                                : ("-" + root.timeUntilNextPrayer)
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 4
                            font.weight: Font.Bold
                            font.features: ({ "tnum": 1 })
                            color: Kirigami.Theme.highlightColor
                        }
                    }

                    // Slim cycle progress indicator
                    Rectangle {
                        Layout.fillWidth: true
                        height: 4
                        radius: 2
                        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)
                        visible: root.timeUntilNextPrayer !== "" && root.timeUntilNextPrayer !== i18n("Prayer time!")

                        Rectangle {
                            width: Math.max(4, parent.width * fullView.cycleProgress)
                            height: parent.height
                            radius: 2
                            color: Kirigami.Theme.highlightColor
                        }
                    }
                }
            }

            // --- Daily Prayer Schedule ---
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                spacing: 4

                Repeater {
                    model: {
                        let base = Logic.PRAYER_KEYS.slice();
                        if (Plasmoid.configuration.showMidnight) base.push("Midnight");
                        if (Plasmoid.configuration.showLastThird) base.push("Lastthird");
                        return base;
                    }
                    delegate: Rectangle {
                        id: prayerRow
                        readonly property bool isActive: root.activePrayer === modelData
                        readonly property bool isNext: root.nextPrayerKey === modelData

                        Layout.fillWidth: true
                        height: (Plasmoid.configuration.enablePerPrayerIqamah && root.iqamahTimes[modelData] && root.iqamahTimes[modelData] !== "--:--")
                            ? (Kirigami.Units.gridUnit * 2.85)
                            : (Kirigami.Units.gridUnit * 2.25)
                        radius: 8

                        color: isActive
                            ? Kirigami.Theme.highlightColor
                            : (rowHover.hovered ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.025))

                        border.width: isNext && !isActive ? 1 : 0
                        border.color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.45)

                        HoverHandler {
                            id: rowHover
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Kirigami.Units.mediumSpacing
                            anchors.rightMargin: Kirigami.Units.mediumSpacing
                            spacing: Kirigami.Units.smallSpacing

                            Rectangle {
                                width: 6
                                height: 6
                                radius: 3
                                visible: prayerRow.isActive || prayerRow.isNext
                                color: prayerRow.isActive ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.highlightColor
                            }

                            Label {
                                text: root.getDisplayPrayerLabel(root.languageIndex, modelData) + (Plasmoid.configuration.showEmojis ? " " + (Logic.prayerEmojis[modelData] || "") : "")
                                color: prayerRow.isActive ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                                font.weight: (prayerRow.isActive || prayerRow.isNext) ? Font.Bold : Font.Medium
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1.5
                                Layout.fillWidth: true
                            }

                            ColumnLayout {
                                spacing: 0
                                Layout.alignment: Qt.AlignVCenter

                                Label {
                                    Layout.alignment: Qt.AlignRight
                                    text: root.to12HourTime(root.displayPrayerTimes[modelData], Plasmoid.configuration.hourFormat)
                                    color: prayerRow.isActive ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                                    font.weight: (prayerRow.isActive || prayerRow.isNext) ? Font.Bold : Font.Normal
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1.5
                                    font.features: ({ "tnum": 1 })
                                }

                                Label {
                                    Layout.alignment: Qt.AlignRight
                                    visible: Plasmoid.configuration.enablePerPrayerIqamah && root.iqamahTimes[modelData] && root.iqamahTimes[modelData] !== "--:--"
                                    text: (root.languageIndex === 1 ? "الإقامة " : (root.languageIndex === 2 ? "Kamet " : "Iqamah ")) + root.to12HourTime(root.iqamahTimes[modelData], Plasmoid.configuration.hourFormat)
                                    color: prayerRow.isActive ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                                    opacity: prayerRow.isActive ? 0.88 : 0.68
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize - 0.5
                                    font.features: ({ "tnum": 1 })
                                }
                            }
                        }
                    }
                }
            }

            // --- Estimated Duha & Makruh Windows Card ---
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                visible: Plasmoid.configuration.showDuhaAndMakruh && root.extraSunTimes && root.extraSunTimes.duhaStart && root.extraSunTimes.duhaStart !== "--:--"
                radius: 8
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.04)
                border.width: 1
                border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)
                implicitHeight: duhaCol.implicitHeight + 14

                ColumnLayout {
                    id: duhaCol
                    anchors.fill: parent
                    anchors.margins: 7
                    spacing: 3

                    Label {
                        Layout.fillWidth: true
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: Font.DemiBold
                        text: root.languageIndex === 1
                            ? ("الضحى (تقديري): " + root.to12HourTime(root.extraSunTimes.duhaStart, Plasmoid.configuration.hourFormat) + " – " + root.to12HourTime(root.extraSunTimes.duhaEnd, Plasmoid.configuration.hourFormat))
                            : (root.languageIndex === 2
                                ? ("Kuşluk (tahmini): " + root.to12HourTime(root.extraSunTimes.duhaStart, Plasmoid.configuration.hourFormat) + " – " + root.to12HourTime(root.extraSunTimes.duhaEnd, Plasmoid.configuration.hourFormat))
                                : ("Duha (est.): " + root.to12HourTime(root.extraSunTimes.duhaStart, Plasmoid.configuration.hourFormat) + " – " + root.to12HourTime(root.extraSunTimes.duhaEnd, Plasmoid.configuration.hourFormat)))
                    }

                    Label {
                        Layout.fillWidth: true
                        font.pointSize: Kirigami.Theme.smallFont.pointSize - 0.5
                        opacity: 0.78
                        wrapMode: Text.WordWrap
                        text: {
                            let s1 = root.extraSunTimes.makruhAfterSunrise;
                            let s2 = root.extraSunTimes.makruhZenith;
                            let s3 = root.extraSunTimes.makruhBeforeSunset;
                            if (!s1 || !s2 || !s3) return "";
                            let fmt = function(r) { return root.to12HourTime(r.start, Plasmoid.configuration.hourFormat) + "–" + root.to12HourTime(r.end, Plasmoid.configuration.hourFormat); };
                            if (root.languageIndex === 1) return "أوقات الكراهة (تقديرية): " + fmt(s1) + " • " + fmt(s2) + " • " + fmt(s3);
                            if (root.languageIndex === 2) return "Kerahat (tahmini): " + fmt(s1) + " • " + fmt(s2) + " • " + fmt(s3);
                            return "Discouraged (est.): " + fmt(s1) + " • " + fmt(s2) + " • " + fmt(s3);
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        font.pointSize: Kirigami.Theme.smallFont.pointSize - 1
                        opacity: 0.62
                        wrapMode: Text.WordWrap
                        text: root.languageIndex === 1
                            ? "تقديرات فلكية تقريبية (+15 د بعد الشروق، -10 د قبل الظهر، -15 د قبل المغرب) وليست حكماً فقهياً موحداً."
                            : (root.languageIndex === 2
                                ? "Yaklaşık tahminlerdir (güneşten +15 dk, öğleden -10 dk, akşamdan -15 dk); tek tip fıkhi hüküm değildir."
                                : "Approximate estimates (+15m post-sunrise, -10m pre-dhuhr, -15m pre-sunset), not a single uniform ruling.")
                    }
                }
            }

            // --- Post-Adhan Dua Card (optional) ---
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                visible: root.showPostAdhanDuaCard
                radius: 8
                color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.10)
                border.width: 1
                border.color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.28)
                implicitHeight: duaCol.implicitHeight + 16

                ColumnLayout {
                    id: duaCol
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6

                    Label {
                        Layout.fillWidth: true
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: Font.Bold
                        text: root.languageIndex === 1 ? "دعاء ما بعد الأذان" : (root.languageIndex === 2 ? "Ezan Duası" : "Dua After Adhan")
                    }

                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize
                        text: root.languageIndex === 1 ? Reminders.POST_ADHAN_DUA.ar : (root.languageIndex === 2 ? Reminders.POST_ADHAN_DUA.tr : Reminders.POST_ADHAN_DUA.en)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            font.pointSize: Kirigami.Theme.smallFont.pointSize - 0.5
                            opacity: 0.7
                            text: root.languageIndex === 1 ? Reminders.POST_ADHAN_DUA.source.ar : (root.languageIndex === 2 ? Reminders.POST_ADHAN_DUA.source.tr : Reminders.POST_ADHAN_DUA.source.en)
                        }
                        PlasmaComponents.Button {
                            flat: true
                            icon.name: "edit-copy"
                            text: root.duaCopiedFeedback
                                ? (root.languageIndex === 1 ? "تم النسخ" : (root.languageIndex === 2 ? "Kopyalandı" : "Copied"))
                                : (root.languageIndex === 1 ? "نسخ" : (root.languageIndex === 2 ? "Kopyala" : "Copy"))
                            onClicked: root.copyPostAdhanDua()
                        }
                        PlasmaComponents.Button {
                            flat: true
                            icon.name: "window-close"
                            text: root.languageIndex === 1 ? "إغلاق" : (root.languageIndex === 2 ? "Kapat" : "Dismiss")
                            onClicked: root.showPostAdhanDuaCard = false
                        }
                    }
                }
            }

            // --- Quick Tools & Quran Footer ---
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents.Button {
                    Layout.fillWidth: true
                    visible: Plasmoid.configuration.enableQuran
                    icon.name: "book-open-variant"
                    text: root.languageIndex === 1 ? "القرآن الكريم" : (root.languageIndex === 2 ? "Kur'an-ı Kerim" : "Quran")
                    onClicked: {
                        let quranComp = Qt.createComponent("QuranDialog.qml");
                        if (quranComp.status === Component.Ready) {
                            let dialog = quranComp.createObject(fullView, {
                                widgetRoot: root,
                                playerA: playerA,
                                playerB: playerB,
                                adhanStopTimer: adhanStopTimer
                            });
                            if (dialog) dialog.open();
                            else console.error("Failed to create Quran dialog");
                        } else if (quranComp.status === Component.Error) {
                            console.error("Error loading Quran Dialog component:", quranComp.errorString());
                        }
                    }
                }

                PlasmaComponents.ToolButton {
                    visible: Plasmoid.configuration.enableQuran && (playerA.source.toString() !== "" || playerB.source.toString() !== "")
                    icon.name: root.isAnyAudioPlaying ? "media-playback-pause" : "media-playback-start"
                    onClicked: root.togglePlayback()
                    PlasmaComponents.ToolTip {
                        text: root.isAnyAudioPlaying
                            ? (root.languageIndex === 1 ? "إيقاف التلاوة" : "Pause recitation")
                            : (root.languageIndex === 1 ? "تشغيل التلاوة" : "Play recitation")
                    }
                }

                PlasmaComponents.Button {
                    Layout.fillWidth: !Plasmoid.configuration.enableQuran
                    icon.name: "compass"
                    text: Plasmoid.configuration.enableQuran ? "" : (root.languageIndex === 1 ? "القبلة" : (root.languageIndex === 2 ? "Kıble" : "Qibla"))
                    PlasmaComponents.ToolTip {
                        text: root.languageIndex === 1 ? "اتجاه القبلة والمسافة لمكة" : (root.languageIndex === 2 ? "Kıble yönü ve mesafe" : "Qibla direction & distance")
                    }
                    onClicked: {
                        let qiblaComp = Qt.createComponent("QiblaDialog.qml");
                        if (qiblaComp.status === Component.Ready) {
                            let dialog = qiblaComp.createObject(fullView, { widgetRoot: root });
                            if (dialog) dialog.open();
                        } else if (qiblaComp.status === Component.Error) {
                            console.error("Error loading QiblaDialog:", qiblaComp.errorString());
                        }
                    }
                }

                PlasmaComponents.Button {
                    Layout.fillWidth: !Plasmoid.configuration.enableQuran
                    icon.name: "view-calendar"
                    text: Plasmoid.configuration.enableQuran ? "" : (root.languageIndex === 1 ? "التقويم" : (root.languageIndex === 2 ? "Takvim" : "Calendar"))
                    PlasmaComponents.ToolTip {
                        text: root.languageIndex === 1 ? "الجدول الشهري وتصدير .ics" : (root.languageIndex === 2 ? "Aylık takvim ve .ics dışa aktar" : "Monthly calendar & .ics export")
                    }
                    onClicked: {
                        let calComp = Qt.createComponent("MonthlyCalendarDialog.qml");
                        if (calComp.status === Component.Ready) {
                            let dialog = calComp.createObject(fullView, { widgetRoot: root });
                            if (dialog) dialog.open();
                        } else if (calComp.status === Component.Error) {
                            console.error("Error loading MonthlyCalendarDialog:", calComp.errorString());
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // POPUP DIALOG
    // =========================================================================

    // Moved quoteDialogComponent into QuranDialog.qml

    // =========================================================================
    // LOGIC & HELPER FUNCTIONS
    // =========================================================================

    function playSpecificVerse(surahNum, ayahNum) {
        if (root.isFetchingVerse) return;
        root.isFetchingVerse = true;

        console.log("Fetching Surah " + surahNum + " Verse " + ayahNum)
        let targetReciter = root.activeReciterIdentifier
        
        let finalUrl = getPredictableAudioUrl(targetReciter, surahNum, ayahNum)
        if (ayahNum === 1 && surahNum !== 1 && surahNum !== 9) {
            let basmalahUrl = getPredictableAudioUrl(targetReciter, 1, 1);
            root.storedVerseUrlForAfterBasmalah = finalUrl;
            root.isPlayingBasmalahGap = true;
            playerA.source = basmalahUrl;
        } else {
            root.isPlayingBasmalahGap = false;
            playerA.source = finalUrl;
        }

        root.continuousPlayActive = true;
        root.isPlayerA_the_active_verse_player = true;
        playerA.play();

        let URL = `https://api.alquran.cloud/v1/ayah/${surahNum}:${ayahNum}/editions/quran-uthmani,en.sahih`

        let xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4) {
                root.isFetchingVerse = false;
                if (xhr.status === 200) {
                    try {
                        let data = JSON.parse(xhr.responseText).data
                        let arabicData = data.find(ed => ed.edition.identifier === "quran-uthmani")
                        let translationData = data.find(ed => ed.edition.identifier === "en.sahih")

                        if (arabicData) {
                            root.dailyVerseArabic = arabicData.text
                            root.dailyVerseTranslation = translationData ? translationData.text : ""
                            root.dailyVerseReference = "Surah " + arabicData.surah.englishName + " (" + arabicData.surah.number + ":" + arabicData.numberInSurah + ")"
                            root.dailyVerseGlobalAyahNumber = arabicData.number

                            root.currentSurahNumber = arabicData.surah.number
                            root.currentAyahNumber = arabicData.numberInSurah
                        }
                    } catch (e) { console.log("Error parsing specific verse text:", e.toString()) }
                }
            }
        }
        xhr.open("GET", URL, true); xhr.send()
    }

    function formatTime(ms) {
        if (ms <= 0) return root.toNativeDigits("00:00")
            let totalSeconds = Math.floor(ms / 1000)
            let minutes = Math.floor(totalSeconds / 60)
            let seconds = totalSeconds % 60
            return root.toNativeDigits(String(minutes).padStart(2, '0') + ":" + String(seconds).padStart(2, '0'))
    }

    function initCache() { console.log("Prayer Times Widget: Cache initialized.") }

    function toNativeDigits(numStr) {
        if (root.languageIndex !== 1 || !Plasmoid.configuration.useArabicNumbers) return numStr;
        let arabicDigits = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"];
        return String(numStr).replace(/[0-9]/g, function(w) { return arabicDigits[+w]; });
    }

    function to12HourTime(timeString, isActive) {
        if (!timeString || timeString === "--:--") return "--:--"
            if (isActive) {
                let parts = timeString.split(':')
                let hours = parseInt(parts[0], 10)
                let minutes = parseInt(parts[1], 10)
                let period = hours >= 12 ? (root.languageIndex === 1 ? "م" : (root.languageIndex === 2 ? "ÖS" : "PM")) : (root.languageIndex === 1 ? "ص" : (root.languageIndex === 2 ? "ÖÖ" : "AM"))
                hours = hours % 12 || 12
                return root.toNativeDigits(`${hours}:${String(minutes).padStart(2, '0')}`) + ` ${period}`
            }
            return root.toNativeDigits(timeString)
    }

    function parseTime(timeString) {
        if (!timeString || timeString === "--:--") return new Date(0)
            let parts = timeString.split(':')
            let dateObj = new Date()
            dateObj.setHours(parseInt(parts[0], 10))
            dateObj.setMinutes(parseInt(parts[1], 10))
            dateObj.setSeconds(0)
            dateObj.setMilliseconds(0)
            return dateObj
    }

    function getPrayerName(langIndex, prayerKey) {
        if (langIndex === 1) {
            const arabicPrayers = {
                "Fajr": "الفجر", "Sunrise": "الشروق", "Dhuhr": "الظهر",
                "Asr": "العصر", "Maghrib": "المغرب", "Isha": "العشاء",
                "Midnight": "منتصف الليل", "Lastthird": "الثلث الأخير"
            }
            return arabicPrayers[prayerKey] || prayerKey
        } else if (langIndex === 2) {
            const turkishPrayers = {
                "Fajr": "İmsak", "Sunrise": "Güneş", "Dhuhr": "Öğle",
                "Asr": "İkindi", "Maghrib": "Akşam", "Isha": "Yatsı",
                "Midnight": "Gece Yarısı", "Lastthird": "Son Üçte Bir"
            }
            return turkishPrayers[prayerKey] || prayerKey
        }
        if (prayerKey === "Lastthird") return "Last Third";
        return prayerKey;
    }

    function getDisplayPrayerLabel(langIndex, prayerKey) {
        let baseLabel = getPrayerName(langIndex, prayerKey);
        return Reminders.getPrayerDisplayLabel(
            langIndex,
            prayerKey,
            baseLabel,
            root.currentDayOfWeek === 5,
            Plasmoid.configuration.showFridayLabel !== false
        );
    }

    function getIqamahMinutesMap() {
        return {
            Fajr: Math.trunc(Logic.configNumber(Plasmoid.configuration.iqamahFajrMinutes, 20)),
            Dhuhr: Math.trunc(Logic.configNumber(Plasmoid.configuration.iqamahDhuhrMinutes, 15)),
            Asr: Math.trunc(Logic.configNumber(Plasmoid.configuration.iqamahAsrMinutes, 15)),
            Maghrib: Math.trunc(Logic.configNumber(Plasmoid.configuration.iqamahMaghribMinutes, 5)),
            Isha: Math.trunc(Logic.configNumber(Plasmoid.configuration.iqamahIshaMinutes, 15))
        };
    }

    function getIqamahNotifyMap() {
        return {
            Fajr: Plasmoid.configuration.iqamahNotifyFajr !== false,
            Dhuhr: Plasmoid.configuration.iqamahNotifyDhuhr !== false,
            Asr: Plasmoid.configuration.iqamahNotifyAsr !== false,
            Maghrib: Plasmoid.configuration.iqamahNotifyMaghrib !== false,
            Isha: Plasmoid.configuration.iqamahNotifyIsha !== false
        };
    }

    function getPerPrayerAdhanConfig() {
        return {
            globalPath: Plasmoid.configuration.adhanAudioPath || "",
            globalMode: Math.trunc(Logic.configNumber(Plasmoid.configuration.adhanPlaybackMode, 3)),
            globalVolume: Logic.configNumber(Plasmoid.configuration.adhanVolume, 0.5),
            enabledByPrayer: {
                Fajr: root.playAdhanForFajr,
                Dhuhr: root.playAdhanForDhuhr,
                Asr: root.playAdhanForAsr,
                Maghrib: root.playAdhanForMaghrib,
                Isha: root.playAdhanForIsha
            },
            pathByPrayer: {
                Fajr: Plasmoid.configuration.adhanPathFajr || "",
                Dhuhr: Plasmoid.configuration.adhanPathDhuhr || "",
                Asr: Plasmoid.configuration.adhanPathAsr || "",
                Maghrib: Plasmoid.configuration.adhanPathMaghrib || "",
                Isha: Plasmoid.configuration.adhanPathIsha || ""
            },
            modeByPrayer: {
                Fajr: Logic.configNumber(Plasmoid.configuration.adhanModeFajr, -1),
                Dhuhr: Logic.configNumber(Plasmoid.configuration.adhanModeDhuhr, -1),
                Asr: Logic.configNumber(Plasmoid.configuration.adhanModeAsr, -1),
                Maghrib: Logic.configNumber(Plasmoid.configuration.adhanModeMaghrib, -1),
                Isha: Logic.configNumber(Plasmoid.configuration.adhanModeIsha, -1)
            },
            volumeByPrayer: {
                Fajr: Logic.configNumber(Plasmoid.configuration.adhanVolumeFajr, -1.0),
                Dhuhr: Logic.configNumber(Plasmoid.configuration.adhanVolumeDhuhr, -1.0),
                Asr: Logic.configNumber(Plasmoid.configuration.adhanVolumeAsr, -1.0),
                Maghrib: Logic.configNumber(Plasmoid.configuration.adhanVolumeMaghrib, -1.0),
                Isha: Logic.configNumber(Plasmoid.configuration.adhanVolumeIsha, -1.0)
            }
        };
    }

    function readPlasmaDndState() {
        let state = { inhibitedUntilMs: 0, inhibitedByApplication: false, soundsInhibited: false };
        if (!root.dndSettingsObj) return state;
        try {
            let untilVal = root.dndSettingsObj.notificationsInhibitedUntil;
            if (untilVal && typeof untilVal.getTime === "function" && !isNaN(untilVal.getTime())) {
                state.inhibitedUntilMs = untilVal.getTime();
            }
            state.inhibitedByApplication = root.dndSettingsObj.notificationsInhibitedByApplication === true;
            state.soundsInhibited = root.dndSettingsObj.notificationSoundsInhibited === true;
        } catch (e) {
            console.log("Failed to read Plasma DND state:", e.toString());
        }
        return state;
    }

    function muteAdhanForMinutes(minutes) {
        let nowMs = Date.now();
        let until = Reminders.getMuteUntilForMinutes(minutes, nowMs);
        root.adhanMutedUntilMs = until;
        root.muteCheckNowMs = nowMs;
        cacheSettings.adhanMutedUntilMs = until;
        if (root.isAdhanPlaying) {
            root.stopAdhanManually();
        }
    }

    function muteAdhanUntilTomorrow() {
        let nowMs = Date.now();
        let until = Reminders.getMuteUntilTomorrow(nowMs);
        root.adhanMutedUntilMs = until;
        root.muteCheckNowMs = nowMs;
        cacheSettings.adhanMutedUntilMs = until;
        if (root.isAdhanPlaying) {
            root.stopAdhanManually();
        }
    }

    function unmuteAdhan() {
        root.adhanMutedUntilMs = 0;
        root.muteCheckNowMs = Date.now();
        cacheSettings.adhanMutedUntilMs = 0;
    }

    function stopAdhanManually() {
        if (!root.isAdhanPlaying) return;
        root.adhanStoppedManually = true;
        restoreAfterAdhan();
    }

    function copyPostAdhanDua() {
        clipboardHelper.text = root.languageIndex === 1
            ? Reminders.POST_ADHAN_DUA.ar + " — " + Reminders.POST_ADHAN_DUA.source.ar
            : (root.languageIndex === 2
                ? Reminders.POST_ADHAN_DUA.tr + " — " + Reminders.POST_ADHAN_DUA.source.tr
                : Reminders.POST_ADHAN_DUA.en + " — " + Reminders.POST_ADHAN_DUA.source.en);
        clipboardHelper.selectAll();
        clipboardHelper.copy();
        root.duaCopiedFeedback = true;
        duaCopiedResetTimer.restart();
    }

    function maybeShowPostAdhanDua(prayerName) {
        if (!Plasmoid.configuration.showPostAdhanDua) return;
        if (!prayerName || prayerName === "Test" || prayerName === "Sunrise") return;

        let todayKey = getYYYYMMDD(new Date());
        Object.keys(root.postAdhanDuaNotified).forEach(function(k) {
            if (k.slice(0, 10) < todayKey) delete root.postAdhanDuaNotified[k];
        });

        let duaKey = todayKey + "-" + prayerName;
        if (root.postAdhanDuaNotified[duaKey]) return;

        root.postAdhanDuaNotified[duaKey] = true;
        cacheSettings.postAdhanDuaData = JSON.stringify(root.postAdhanDuaNotified);

        let mode = Math.trunc(Logic.configNumber(Plasmoid.configuration.postAdhanDuaMode, 0));
        if (mode === 1 || mode === 2) {
            root.showPostAdhanDuaCard = true;
        }
        if (mode === 0 || mode === 2) {
            let n = notificationComponent.createObject(root);
            n.title = root.languageIndex === 1 ? "دعاء ما بعد الأذان" : (root.languageIndex === 2 ? "Ezan Duası" : "Dua After Adhan");
            n.text = root.languageIndex === 1
                ? Reminders.POST_ADHAN_DUA.ar
                : (root.languageIndex === 2 ? Reminders.POST_ADHAN_DUA.tr : Reminders.POST_ADHAN_DUA.en);
            n.eventId = "notification";
            n.sendEvent();
        }
    }

    function refreshDerivedPrayerTimes() {
        root.iqamahTimes = Reminders.computeIqamahTimes(root.displayPrayerTimes, getIqamahMinutesMap());
        root.extraSunTimes = Reminders.computeExtraSunTimes(
            root.displayPrayerTimes,
            Logic.configNumber(Plasmoid.configuration.imsakMinutesBeforeFajr, 10)
        );
        updateRamadanCountdowns();
    }

    function updateRamadanCountdowns() {
        if (root.currentHijriMonth !== 9 || !root.extraSunTimes) {
            root.ramadanImsakCountdown = "";
            root.ramadanIftarCountdown = "";
            return;
        }
        let now = new Date();
        let fmtCountdown = function(timeStr) {
            if (!timeStr || timeStr === "--:--") return "";
            let dt = parseTime(timeStr);
            if (dt <= now) return "";
            let totalMins = Math.floor((dt.getTime() - now.getTime()) / 60000);
            let h = Math.floor(totalMins / 60);
            let m = totalMins % 60;
            return root.toNativeDigits(String(h).padStart(2, "0") + ":" + String(m).padStart(2, "0"));
        };
        root.ramadanImsakCountdown = fmtCountdown(root.extraSunTimes.imsak);
        root.ramadanIftarCountdown = fmtCountdown(root.extraSunTimes.iftar);
    }

    function checkExtraReminders(currentTimingsToUse) {
        if (!currentTimingsToUse || !currentTimingsToUse.Fajr) return;
        let evalResult = Reminders.evaluateExtraReminders({
            nowMs: Date.now(),
            timings: currentTimingsToUse,
            hijriDay: root.currentHijriDay,
            hijriMonth: root.currentHijriMonth,
            notifiedKeys: root.extraNotifiedPrayers,
            lastCheckMs: root.extraNotificationLastCheckMs,
            cfg: {
                enablePerPrayerIqamah: Plasmoid.configuration.enablePerPrayerIqamah === true,
                iqamahMinutesByPrayer: getIqamahMinutesMap(),
                iqamahNotifyByPrayer: getIqamahNotifyMap(),
                enableSunriseAlert: Plasmoid.configuration.enableSunriseAlert === true,
                imsakMinutesBeforeFajr: Logic.configNumber(Plasmoid.configuration.imsakMinutesBeforeFajr, 10),
                remindRamadanImsak: Plasmoid.configuration.remindRamadanImsak === true,
                remindRamadanIftar: Plasmoid.configuration.remindRamadanIftar === true,
                remindMondayFast: Plasmoid.configuration.remindMondayFast === true,
                remindThursdayFast: Plasmoid.configuration.remindThursdayFast === true,
                remindWhiteDays: Plasmoid.configuration.remindWhiteDays === true,
                fastingReminderHour: Logic.configNumber(Plasmoid.configuration.fastingReminderHour, 20),
                remindFridayKahf: Plasmoid.configuration.remindFridayKahf === true,
                fridayKahfHour: Logic.configNumber(Plasmoid.configuration.fridayKahfHour, 9),
                remindJumuah: Plasmoid.configuration.remindJumuah === true,
                jumuahReminderTime: Plasmoid.configuration.jumuahReminderTime || ""
            }
        });

        root.extraNotifiedPrayers = evalResult.notifiedKeys;
        root.extraNotificationLastCheckMs = evalResult.lastCheckMs;
        cacheSettings.extraNotifiedData = JSON.stringify(root.extraNotifiedPrayers);

        for (let i = 0; i < evalResult.toSend.length; i++) {
            let item = evalResult.toSend[i];
            let n = notificationComponent.createObject(root);
            n.eventId = "notification";

            if (item.kind === "iqamah") {
                let pName = root.getDisplayPrayerLabel(root.languageIndex, item.prayerName);
                if (root.languageIndex === 1) {
                    n.title = i18n("حان وقت إقامة صلاة %1", pName);
                    n.text = i18n("(%1 بعد الأذان)", Logic.formatArabicMinutes(item.offsetMinutes));
                } else if (root.languageIndex === 2) {
                    n.title = i18n("%1 kamet vakti", pName);
                    n.text = i18n("Ezandan %1 dakika sonra", item.offsetMinutes);
                } else {
                    n.title = i18n("Iqamah for %1", pName);
                    n.text = i18n("%1 minutes after Adhan", item.offsetMinutes);
                }
            } else if (item.kind === "sunrise") {
                n.title = root.languageIndex === 1 ? "حان وقت الشروق" : (root.languageIndex === 2 ? "Güneş doğdu" : "Sunrise time");
                n.text = root.to12HourTime(item.timeStr, Plasmoid.configuration.hourFormat);
            } else if (item.kind === "ramadan_imsak") {
                n.title = root.languageIndex === 1 ? "وقت الإمساك (احتياطي)" : (root.languageIndex === 2 ? "İmsak vakti (ihtiyati)" : "Imsak reminder (precautionary)");
                n.text = root.languageIndex === 1
                    ? ("الفجر الساعة " + root.to12HourTime(item.fajrTime, Plasmoid.configuration.hourFormat) + " (بداية الصوم الشرعي)")
                    : (root.languageIndex === 2
                        ? ("Fecir saati " + root.to12HourTime(item.fajrTime, Plasmoid.configuration.hourFormat))
                        : ("Fajr at " + root.to12HourTime(item.fajrTime, Plasmoid.configuration.hourFormat) + " (fasting starts at Fajr)"));
            } else if (item.kind === "ramadan_iftar") {
                n.title = root.languageIndex === 1 ? "حان وقت الإفطار" : (root.languageIndex === 2 ? "İftar vakti girdi" : "Time for Iftar");
                n.text = root.languageIndex === 1 ? "اللهم لك صمت وعلى رزقك أفطرت" : (root.languageIndex === 2 ? "Hayırlı iftarlar" : "Maghrib has entered");
            } else if (item.kind === "fast_monday") {
                n.title = root.languageIndex === 1 ? "تذكير بصيام الاثنين" : (root.languageIndex === 2 ? "Pazartesi orucu hatırlatması" : "Monday Fasting Reminder");
                n.text = root.languageIndex === 1 ? "غداً يوم الاثنين، لا تنسَ نية الصيام" : (root.languageIndex === 2 ? "Yarın Pazartesi sünnet orucu" : "Tomorrow is Monday (Sunnah fast)");
            } else if (item.kind === "fast_thursday") {
                n.title = root.languageIndex === 1 ? "تذكير بصيام الخميس" : (root.languageIndex === 2 ? "Perşembe orucu hatırlatması" : "Thursday Fasting Reminder");
                n.text = root.languageIndex === 1 ? "غداً يوم الخميس، لا تنسَ نية الصيام" : (root.languageIndex === 2 ? "Yarın Perşembe sünnet orucu" : "Tomorrow is Thursday (Sunnah fast)");
            } else if (item.kind === "fast_white_days") {
                n.title = root.languageIndex === 1 ? "تذكير بالأيام البيض" : (root.languageIndex === 2 ? "Eyyam-ı Biyz hatırlatması" : "White Days Reminder");
                n.text = root.languageIndex === 1 ? "غداً تبدأ الأيام البيض (١٣، ١٤، ١٥ من الشهر الهجري)" : (root.languageIndex === 2 ? "Yarın Eyyam-ı Biyz günleri (13, 14, 15) başlıyor" : "White Days (13th, 14th, 15th) begin tomorrow");
            } else if (item.kind === "friday_kahf") {
                n.title = root.languageIndex === 1 ? "تذكير سورة الكهف" : (root.languageIndex === 2 ? "Kehf Suresi hatırlatması" : "Surah Al-Kahf Reminder");
                n.text = root.languageIndex === 1 ? "لا تنسَ قراءة سورة الكهف اليوم والإكثار من الصلاة على النبي ﷺ" : (root.languageIndex === 2 ? "Cuma günü Kehf Suresi'ni okumayı unutmayın" : "Reminder to read Surah Al-Kahf today");
            } else if (item.kind === "friday_jumuah") {
                n.title = root.languageIndex === 1 ? "تذكير صلاة الجمعة" : (root.languageIndex === 2 ? "Cuma namazı hatırlatması" : "Jumu'ah Prayer Reminder");
                n.text = root.to12HourTime(item.timeStr, Plasmoid.configuration.hourFormat);
            }
            n.sendEvent();
        }
    }

    function playAdhanAudio(prayerName) {
        let nowMs = Date.now();
        if (prayerName !== "Test" && Reminders.isAdhanMuted(root.adhanMutedUntilMs, nowMs)) {
            console.log("Adhan muted until", new Date(root.adhanMutedUntilMs).toISOString());
            return;
        }

        let dndCheck = Reminders.shouldSuppressAdhanForDnd(
            prayerName,
            {
                respectPlasmaDnd: Plasmoid.configuration.respectPlasmaDnd === true,
                respectAppInhibition: Plasmoid.configuration.respectAppInhibition === true,
                respectSoundInhibition: Plasmoid.configuration.respectSoundInhibition === true,
                exemptPrayers: {
                    Fajr: Plasmoid.configuration.dndExemptFajr === true,
                    Dhuhr: Plasmoid.configuration.dndExemptDhuhr === true,
                    Asr: Plasmoid.configuration.dndExemptAsr === true,
                    Maghrib: Plasmoid.configuration.dndExemptMaghrib === true,
                    Isha: Plasmoid.configuration.dndExemptIsha === true
                }
            },
            readPlasmaDndState(),
            nowMs
        );
        if (dndCheck.suppressed) {
            console.log("Adhan suppressed by Plasma DND/inhibition:", dndCheck.reason);
            return;
        }

        let resolved = Reminders.resolvePrayerAdhanConfig(
            prayerName,
            getPerPrayerAdhanConfig(),
            root.defaultAdhanPath,
            Logic.resolveAudioUrl
        );
        if (!resolved.shouldPlay) return;

        let activeP = root.isPlayerA_the_active_verse_player ? playerA : playerB;
        root.storedWasPlaying = (activeP.playbackState === MediaPlayer.PlayingState);

        root.storedQuranUrl = activeP.source.toString();
        root.storedQuranPos = activeP.position;
        root.storedWasPlayerA = root.isPlayerA_the_active_verse_player;
        root.storedContinuousActive = root.continuousPlayActive;

        root.continuousPlayActive = false;
        root.isStoppingForSwitch = true;
        root.isAdhanStoppingInternally = true;
        playerA.stop();
        playerB.stop();
        root.isAdhanStoppingInternally = false;
        root.isStoppingForSwitch = false;

        root.isRetrySeekPending = false;
        adhanStopTimer.stop();

        root.activeAdhanVolume = resolved.volume;
        root.activeAdhanPrayerName = prayerName;
        root.adhanStoppedManually = false;

        console.log("Playing Adhan (" + prayerName + "):", resolved.url, "mode:", resolved.mode, "vol:", resolved.volume);
        playerA.source = resolved.url;
        root.isAdhanPlaying = true;
        playerA.play();

        if (resolved.mode === 2) {
            adhanStopTimer.interval = 40000;
            adhanStopTimer.start();
        } else if (resolved.mode === 3) {
            adhanStopTimer.interval = 17000;
            adhanStopTimer.start();
        }
    }

    function restoreAfterAdhan() {
        adhanStopTimer.stop();

        if (root.isAdhanPlaying) {
            let finishedPrayer = root.activeAdhanPrayerName;
            let endedManually = root.adhanStoppedManually;
            root.activeAdhanPrayerName = "";
            root.adhanStoppedManually = false;

            console.log("Adhan finished. Auto-resuming Quran...");
            root.isAdhanStoppingInternally = true;
            root.isStoppingForSwitch = true;
            playerA.stop();
            root.isAdhanPlaying = false;
            root.isAdhanStoppingInternally = false;

            root.isPlayerA_the_active_verse_player = root.storedWasPlayerA;
            root.continuousPlayActive = root.storedContinuousActive;

            let quranUrl = root.storedQuranUrl;
            let quranPos = root.storedQuranPos;
            let shouldResume = root.storedWasPlaying;
            root.storedQuranUrl = "";
            root.storedQuranPos = 0;
            root.storedWasPlaying = false;

            if (quranUrl !== "") {
                let quranPlayer = root.storedWasPlayerA ? playerA : playerB;
                if (root.storedWasPlayerA) {
                    quranPlayer.source = "";
                    quranPlayer.source = quranUrl;
                }
                quranPlayer.position = quranPos;
                if (shouldResume) {
                    console.log("Resuming Quran...");
                    quranPlayer.play();
                } else {
                    console.log("Quran was paused before Adhan. Staying paused.");
                }
            }
            root.isStoppingForSwitch = false;

            if (!endedManually) {
                maybeShowPostAdhanDua(finishedPrayer);
            }
        }
    }

    function checkPreNotifications(currentTimingsToUse) {
        let evalResult = Logic.evaluatePreNotifications({
            timings: currentTimingsToUse,
            nowMs: Date.now(),
            preNotificationMinutes: Plasmoid.configuration.preNotificationMinutes,
            notifiedKeys: root.preNotifiedPrayers,
            prevRemainingByPrayer: root.preNotificationPrevRemaining,
            lastCheckMs: root.preNotificationLastCheckMs
        });

        root.preNotifiedPrayers = evalResult.notifiedKeys;
        root.preNotificationPrevRemaining = evalResult.prevRemainingByPrayer;
        root.preNotificationLastCheckMs = evalResult.lastCheckMs;
        cacheSettings.preNotifiedData = JSON.stringify(root.preNotifiedPrayers);

        for (let i = 0; i < evalResult.toSend.length; i++) {
            const item = evalResult.toSend[i];
            var notification = notificationComponent.createObject(root);

            if (root.languageIndex === 1) {
                notification.title = i18n("باقي %1 على صلاة %2", Logic.formatArabicMinutes(item.minutesUntil), getPrayerName(root.languageIndex, item.prayerName));
                notification.text = i18n("تذكير بقرب موعد الأذان");
            } else if (root.languageIndex === 2) {
                notification.title = i18n("%1 vaktine %2 dakika kaldı", getPrayerName(root.languageIndex, item.prayerName), item.minutesUntil);
                notification.text = i18n("Yaklaşan ezan vakti hatırlatması");
            } else {
                notification.title = i18n("%1 in %2 minutes", getPrayerName(root.languageIndex, item.prayerName), item.minutesUntil);
                notification.text = i18n("Prayer time reminder");
            }

            notification.eventId = "notification";
            if (root.playPreAdhanSound && !root.isAdhanMuted) {
                notification.hints = { "sound-name": "message-new-instant" };
            }

            notification.sendEvent();
        }
    }

    function checkPostNotifications(currentTimingsToUse) {
        if (!Plasmoid.configuration.postNotificationMinutes || Plasmoid.configuration.postNotificationMinutes <= 0) return;
        if (!currentTimingsToUse || !currentTimingsToUse.Fajr) return;

        const now = new Date();
        const todayKey = getYYYYMMDD(now);
        const notificationWindow = Plasmoid.configuration.postNotificationMinutes;

        // Prune keys belonging to older dates.
        Object.keys(root.postNotifiedPrayers).forEach(function(k) {
            const keyDate = k.slice(0, 10);
            if (keyDate.length === 10 && keyDate < todayKey) {
                delete root.postNotifiedPrayers[k];
            }
        });

        let changed = false;
        for (const prayerName of Logic.PRAYER_KEYS_WITH_ADHAN) {
            const prayerTimeStr = currentTimingsToUse[prayerName];
            if (!prayerTimeStr || prayerTimeStr === "--:--") continue;

            let prayerTime = parseTime(prayerTimeStr);
            if (now < prayerTime) continue;

            let diffMs = now.getTime() - prayerTime.getTime();
            const minutesSince = Math.floor(diffMs / (1000 * 60));

            if (minutesSince === notificationWindow) {
                const notificationKey = todayKey + "-" + prayerName + "-post-" + notificationWindow;

                if (!root.postNotifiedPrayers[notificationKey]) {
                    var notification = notificationComponent.createObject(root);

                    if (root.languageIndex === 1) {
                        notification.title = i18n("مرت %1 على صلاة %2", Logic.formatArabicMinutes(notificationWindow), getPrayerName(root.languageIndex, prayerName));
                        notification.text = i18n("تذكير: موعد الإقامة");
                    } else if (root.languageIndex === 2) {
                        notification.title = i18n("%1 vaktinden %2 dakika geçti", getPrayerName(root.languageIndex, prayerName), notificationWindow);
                        notification.text = i18n("Hatırlatma: Kamet / Namaz vakti");
                    } else {
                        notification.title = i18n("%1 was %2 minutes ago", getPrayerName(root.languageIndex, prayerName), notificationWindow);
                        notification.text = i18n("Reminder: Time for Iqamah");
                    }

                    notification.eventId = "notification";
                    if (Plasmoid.configuration.playPostAdhanSound && !root.isAdhanMuted) {
                        notification.hints = { "sound-name": "message-new-instant" };
                    }

                    notification.sendEvent();
                    root.postNotifiedPrayers[notificationKey] = true;
                    changed = true;
                }
            }
        }
        if (changed) {
            cacheSettings.postNotifiedData = JSON.stringify(root.postNotifiedPrayers);
        }
    }

    /**
     * Determines which prayer time is currently active by comparing
     * the current time against all prayer timings. Also triggers
     * Adhan playback when transitioning to a new prayer.
     */
    function highlightActivePrayer(currentTimingsToUse) {
        if (!currentTimingsToUse || !currentTimingsToUse.Fajr) {
            root.activePrayer = ""; return
        }
        var newActivePrayer = ""
        let now = new Date()
        let foundActive = false

        for (const prayer of Logic.PRAYER_KEYS_CHECK_ORDER) {
            if (currentTimingsToUse[prayer] && currentTimingsToUse[prayer] !== "--:--" && now >= parseTime(currentTimingsToUse[prayer])) {
                newActivePrayer = prayer; foundActive = true; break
            }
        }

        if (!foundActive && currentTimingsToUse["Fajr"] !== "--:--") newActivePrayer = "Isha"
            else if (!foundActive) newActivePrayer = ""

                if (root.activePrayer !== newActivePrayer) {
                    root.lastActivePrayer = root.activePrayer
                    root.activePrayer = newActivePrayer

                    if (root.lastActivePrayer !== "" && root.activePrayer !== "") {
                        if (root.blockAdhanOnFetch) {
                            console.log("Config changed, suppressing Adhan for new location")
                        } else {
                            if (Plasmoid.configuration.notifications) {
                                var notification = prayerNotificationComponent.createObject(root)
                                let pLabel = root.getDisplayPrayerLabel(root.languageIndex, root.activePrayer)
                                if (root.languageIndex === 1) {
                                    notification.title = i18n("حان الآن موعد صلاة %1", pLabel)
                                    notification.text = i18n("حي على الصلاة")
                                } else if (root.languageIndex === 2) {
                                    notification.title = i18n("%1 vakti girdi", pLabel)
                                    notification.text = i18n("Haydi namaza")
                                } else {
                                    notification.title = i18n("It's %1 time", pLabel)
                                    notification.text = i18n("Time to pray")
                                }
                                notification.sendEvent()
                            }
                            if (root.activePrayer !== "Sunrise") playAdhanAudio(root.activePrayer)
                        }
                    }
                }
        if (root.blockAdhanOnFetch) root.blockAdhanOnFetch = false
    }

    function resetPreNotifications() {
        root.preNotificationPrevRemaining = ({});
        root.preNotificationLastCheckMs = 0;
    }

    function parseApiGregorianDate(dateStr) {
        if (!dateStr) return new Date();
        let parts = String(dateStr).split("-");
        if (parts.length === 3) {
            let day = parseInt(parts[0], 10);
            let month = parseInt(parts[1], 10);
            let year = parseInt(parts[2], 10);
            if (!isNaN(day) && !isNaN(month) && !isNaN(year)) {
                return new Date(year, month - 1, day, 12, 0, 0, 0);
            }
        }
        return new Date();
    }

    function lookupCachedHijri(dateObj) {
        let key = getYYYYMMDD(dateObj);
        let entry = cachedData[key];
        return (entry && entry.hijri) ? entry.hijri : null;
    }

    function formatHijriDateParts(day, month, year) {
        let arMonths = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"];
        let enMonths = ["Muharram", "Safar", "Rabi Al-Awwal", "Rabi Al-Thani", "Jumada Al-Awwal", "Jumada Al-Thani", "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhu Al-Qi'dah", "Dhu Al-Hijjah"];
        let trMonths = ["Muharrem", "Sefer", "Rebiülevvel", "Rebiülahir", "Cemaziyelevvel", "Cemaziyelahir", "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce"];

        let mIndex = Math.max(0, Math.min(11, month - 1));
        let monthName = (root.languageIndex === 1) ? arMonths[mIndex] : ((root.languageIndex === 2) ? trMonths[mIndex] : enMonths[mIndex]);
        let eraSuffix = (root.languageIndex === 1) ? " هـ" : ((root.languageIndex === 2) ? " H." : " AH");
        return root.toNativeDigits(day) + " " + monthName + " " + root.toNativeDigits(year) + eraSuffix;
    }

    function refreshHijriDisplay() {
        if (root.rawHijriDataFromApi) {
            _setProcessedHijriData(root.rawHijriDataFromApi, root.rawHijriBaseDate || new Date());
        } else {
            let hAdj = Math.trunc(Logic.configNumber(Plasmoid.configuration.hijriOffset, 0));
            let hDate = OfflineCalc.getHijriDate(root.rawHijriBaseDate || new Date(), hAdj);
            root.currentHijriDay = hDate.day;
            root.currentHijriMonth = hDate.month;
            root.currentHijriYear = hDate.year;
            root.hijriDateDisplay = formatHijriDateParts(hDate.day, hDate.month, hDate.year);
            updateSpecialIslamicDateMessage();
        }
        updateRamadanCountdowns();
    }

    function refreshLocalizedDisplay() {
        refreshHijriDisplay();
        calculateNextPrayer();
        updateCountdownFromNow();
    }
    function getYYYYMMDD(dateObj) {
        let year = dateObj.getFullYear()
        let month = String(dateObj.getMonth() + 1).padStart(2, '0')
        let day = String(dateObj.getDate()).padStart(2, '0')
        return `${year}-${month}-${day}`
    }
    function getFormattedDate(givenDate) {
        const day = String(givenDate.getDate()).padStart(2, "0")
        const month = String(givenDate.getMonth() + 1).padStart(2, "0")
        const year = givenDate.getFullYear()
        return `${day}-${month}-${year}`
    }

    function applyOffsetToTime(timeStrHHMM, offsetMins) {
        if (!timeStrHHMM || timeStrHHMM === "--:--" || typeof offsetMins !== 'number' || offsetMins === 0) return timeStrHHMM
            let parts = timeStrHHMM.split(':')
            let hours = parseInt(parts[0], 10)
            let minutes = parseInt(parts[1], 10)
            if (isNaN(hours) || isNaN(minutes)) return timeStrHHMM
                let totalMinutes = (hours * 60) + minutes + offsetMins
                totalMinutes = ((totalMinutes % 1440) + 1440) % 1440
                let finalHours = Math.floor(totalMinutes / 60)
                let finalMinutes = totalMinutes % 60
                return String(finalHours).padStart(2, '0') + ":" + String(finalMinutes).padStart(2, '0')
    }

    /**
     * Computes which prayer is next and how much time remains until it.
     * Also handles day-boundary logic for Fajr (next day after Isha).
     */
    function calculateNextPrayer() {
        const prayerData = root.displayPrayerTimes
        if (!prayerData || !prayerData.Fajr || prayerData.Fajr === "--:--") {
            root.nextPrayerDateTime = null; root.timeUntilNextPrayer = "";
            root.nextPrayerNameForDisplay = i18n("N/A"); root.nextPrayerTimeForDisplay = "";
            return
        }
        const now = new Date()
        const currentTimeStr = ("0" + now.getHours()).slice(-2) + ":" + ("0" + now.getMinutes()).slice(-2)

        let nextPrayerKey = "", nextPrayerRawTime = "", prevPrayerRawTime = "";
        let keys = Plasmoid.configuration.includeSunriseInCountdown ? Logic.PRAYER_KEYS : Logic.PRAYER_KEYS_WITH_ADHAN;
        for (let idx = 0; idx < keys.length; idx++) {
            const key = keys[idx];
            if (prayerData[key] && prayerData[key] !== "--:--" && prayerData[key] > currentTimeStr) {
                nextPrayerKey = key;
                nextPrayerRawTime = prayerData[key];
                if (idx > 0) prevPrayerRawTime = prayerData[keys[idx - 1]] || "";
                break;
            }
        }
        if (nextPrayerKey === "" && prayerData["Fajr"] && prayerData["Fajr"] !== "--:--") {
            nextPrayerKey = "Fajr";
            nextPrayerRawTime = prayerData["Fajr"];
            prevPrayerRawTime = prayerData["Isha"] || "";
        } else if (nextPrayerKey === "") {
            root.nextPrayerDateTime = null;
            root.previousPrayerDateTime = null;
            root.nextPrayerKey = "";
            return;
        }

        root.nextPrayerKey = nextPrayerKey;
        root.nextPrayerNameForDisplay = root.getDisplayPrayerLabel(root.languageIndex, nextPrayerKey);
        root.nextPrayerTimeForDisplay = to12HourTime(nextPrayerRawTime, Plasmoid.configuration.hourFormat);

        let nextPrayerDateObj = parseTime(nextPrayerRawTime);
        if (nextPrayerDateObj) {
            if (nextPrayerKey === "Fajr" && now > nextPrayerDateObj) nextPrayerDateObj.setDate(nextPrayerDateObj.getDate() + 1);
            root.nextPrayerDateTime = nextPrayerDateObj;
        } else {
            root.nextPrayerDateTime = null;
        }

        let prevPrayerDateObj = prevPrayerRawTime ? parseTime(prevPrayerRawTime) : null;
        if (!prevPrayerDateObj && nextPrayerKey === "Fajr" && prayerData["Isha"] && prayerData["Isha"] !== "--:--") {
            prevPrayerDateObj = parseTime(prayerData["Isha"]);
        }
        if (prevPrayerDateObj && root.nextPrayerDateTime) {
            if (prevPrayerDateObj > root.nextPrayerDateTime || prevPrayerDateObj > now) {
                prevPrayerDateObj.setDate(prevPrayerDateObj.getDate() - 1);
            }
            root.previousPrayerDateTime = prevPrayerDateObj;
        } else {
            root.previousPrayerDateTime = null;
        }
    }

    /**
     * Applies user-configured minute offsets to the raw prayer times 
     * and constructs the final object used for the UI display.
     */
    function processRawTimesAndApplyOffsets() {
        const defaultTimesStructure = { Fajr: "--:--", Sunrise: "--:--", Dhuhr: "--:--", Asr: "--:--", Maghrib: "--:--", Isha: "--:--", Midnight: "--:--", Lastthird: "--:--", apiGregorianDate: getFormattedDate(new Date()) }
        if (!root.times || Object.keys(root.times).length === 0 || !root.times.Fajr) {
            root.displayPrayerTimes = Object.assign({}, defaultTimesStructure, { apiGregorianDate: (root.times && root.times.apiGregorianDate) || defaultTimesStructure.apiGregorianDate })
        } else {
            let newDisplayTimes = {}
            for (const key of Logic.PRAYER_KEYS_ALL) {
                let offset = Plasmoid.configuration[key.toLowerCase() + "OffsetMinutes"] || 0
                newDisplayTimes[key] = root.times[key] ? applyOffsetToTime(root.times[key], offset) : "--:--"
            }
            if (root.times.apiGregorianDate) newDisplayTimes.apiGregorianDate = root.times.apiGregorianDate
                root.displayPrayerTimes = newDisplayTimes
        }
        root.highlightActivePrayer(root.displayPrayerTimes)
        calculateNextPrayer()
        refreshDerivedPrayerTimes()
    }

    /**
     * Processes raw Hijri date data from the API (or cache), applies
     * the user-configured day offset, adjusts month/year boundaries,
     * and updates the display and special Islamic date messages.
     */
    function _setProcessedHijriData(hijriDataObject, baseDate) {
        let adjusted = OfflineCalc.applyHijriOffset(
            hijriDataObject,
            baseDate || root.rawHijriBaseDate || new Date(),
            Logic.configNumber(Plasmoid.configuration.hijriOffset, 0),
            lookupCachedHijri
        );
        if (!adjusted) {
            root.hijriDateDisplay = i18n("Date unavailable")
            root.currentHijriDay = 0; root.currentHijriMonth = 0; root.currentHijriYear = 0
        } else {
            root.currentHijriDay = adjusted.day
            root.currentHijriMonth = adjusted.month
            root.currentHijriYear = adjusted.year
            root.hijriDateDisplay = formatHijriDateParts(adjusted.day, adjusted.month, adjusted.year)
        }
        updateSpecialIslamicDateMessage()
    }

    function updateSpecialIslamicDateMessage() {
        let day = root.currentHijriDay;
        let month = root.currentHijriMonth;
        let message = ""

        if (month === 0 || day === 0) {
            root.specialIslamicDateMessage = "";
            return
        }

        if (month === 9) message = (root.languageIndex === 1) ? "شهر رمضان" : (root.languageIndex === 2 ? "Ramazan Ayı" : "Month of Ramadan")
            else if (month === 10 && day === 1) message = (root.languageIndex === 1) ? "عيد الفطر" : (root.languageIndex === 2 ? "Ramazan Bayramı" : "Eid al-Fitr")
                else if (month === 12) {
                    if (day >= 1 && day <= 10) {
                        message = (root.languageIndex === 1) ? "العشر الأوائل من ذي الحجة" : (root.languageIndex === 2 ? "Zilhicce'nin İlk 10 Günü" : "First 10 Days of Dhu al-Hijjah")
                        if (day === 9) message = (root.languageIndex === 1) ? "يوم عرفة" : (root.languageIndex === 2 ? "Arefe Günü" : "Day of Arafah")
                            if (day === 10) message = (root.languageIndex === 1) ? "عيد الأضحى" : (root.languageIndex === 2 ? "Kurban Bayramı" : "Eid al-Adha")
                    } else if (day >= 11 && day <= 13) message = (root.languageIndex === 1) ? "أيام التشريق" : (root.languageIndex === 2 ? "Teşrik Günleri" : "Days of Tashreeq")
                }
                else if (month === 1 && day === 1) message = (root.languageIndex === 1) ? "رأس السنة الهجرية" : (root.languageIndex === 2 ? "Hicri Yılbaşı" : "Islamic New Year")
                    else if (month === 1 && day === 10) message = (root.languageIndex === 1) ? "يوم عاشوراء" : (root.languageIndex === 2 ? "Aşure Günü" : "Day of Ashura")

                        if (message === "") {
                            if (day === 13 || day === 14 || day === 15) message = (root.languageIndex === 1) ? "الأيام البيض" : (root.languageIndex === 2 ? "Eyyam-ı Biyz (Aydınlık Günler)" : "Ayyām al-Bīḍ (The White Days)")
                                else if (day === 12) message = (root.languageIndex === 1) ? "غداً تبدأ الأيام البيض" : (root.languageIndex === 2 ? "Eyyam-ı Biyz Yarın Başlıyor" : "White Days begin tomorrow")
                                    else if (day === 11) message = (root.languageIndex === 1) ? "باقي يومان على الأيام البيض" : (root.languageIndex === 2 ? "Eyyam-ı Biyz'e 2 Gün Kaldı" : "2 days until White Days")

                                        if (message === "" && (month === 1 || month === 7 || month === 11 || month === 12)) {
                                            message = (root.languageIndex === 1) ? "الأشهر الحرم" : (root.languageIndex === 2 ? "Haram Aylar" : "Al-Ashhur al-Ḥurum (The Sacred Months)");
                                        }
                        }

                        root.specialIslamicDateMessage = message
    }

    /**
     * Fetches prayer times from the AlAdhan API, or falls back to offline calculation.
     * Supports both coordinates-based and city-based lookups.
     * Results are cached locally for offline use.
     */
    function fetchTimes() {
        if (Plasmoid.configuration.forceOfflineMode) {
            loadFromCache();
            return;
        }

        let todayForAPI = getFormattedDate(new Date())
        let configIndex = Math.trunc(Logic.configNumber(Plasmoid.configuration.method, 3))
        let methodSpec = Logic.getMethodByIndex(configIndex)
        let method = methodSpec ? methodSpec.id : 3
        let school = Math.trunc(Logic.configNumber(Plasmoid.configuration.school, 0))
        let highLat = Logic.getHighLatitudeMethodByIndex(Plasmoid.configuration.highLatitudeMethod)

        let URL = ""

        if (root.useCoordinates && root.latitude && root.longitude) {
            URL = `https://api.aladhan.com/v1/timings/${todayForAPI}?latitude=${encodeURIComponent(root.latitude)}&longitude=${encodeURIComponent(root.longitude)}&method=${method}&school=${school}&latitudeAdjustmentMethod=${highLat.id}&midnightMode=1`
        } else {
            URL = `https://api.aladhan.com/v1/timingsByCity/${todayForAPI}?city=${encodeURIComponent(Plasmoid.configuration.city || "Makkah")}&country=${encodeURIComponent(Plasmoid.configuration.country || "Saudi Arabia")}&method=${method}&school=${school}&latitudeAdjustmentMethod=${highLat.id}&midnightMode=1`
        }

        let xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4) {
                if (xhr.status === 200) {
                    try {
                        let responseData = JSON.parse(xhr.responseText).data
                        root.times = responseData.timings
                        root.times.apiGregorianDate = responseData.date.gregorian.date
                        root.offlineWarningMessage = ""

                        if (responseData.meta && responseData.meta.latitude && responseData.meta.longitude) {
                            if (!Plasmoid.configuration.useCoordinates || !Plasmoid.configuration.latitude) {
                                root.isUpdatingCoordsFromApi = true
                                Plasmoid.configuration.latitude = responseData.meta.latitude.toString()
                                Plasmoid.configuration.longitude = responseData.meta.longitude.toString()
                                root.isUpdatingCoordsFromApi = false
                            }
                        }

                        // Store unadjusted Hijri data from API; apply user offset locally once.
                        root.rawHijriDataFromApi = responseData.date.hijri
                        root.rawHijriBaseDate = parseApiGregorianDate(responseData.date.gregorian.date)

                        processRawTimesAndApplyOffsets()
                        _setProcessedHijriData(root.rawHijriDataFromApi, root.rawHijriBaseDate)

                        update30DayCache()
                        Plasmoid.configuration.isOfflineFallback = false
                    } catch (e) {
                        console.log("Error parsing prayer times API response:", e.toString())
                        loadFromCache()
                    }
                } else {
                    loadFromCache()
                }
            }
        }
        xhr.open("GET", URL, true)
        xhr.send()
    }
    function saveTodayToCache() {
        if (!root.times || !root.times.Fajr || !root.rawHijriDataFromApi) return
            let todayKey = getYYYYMMDD(new Date())
            let cleanTimings = {}
            Logic.PRAYER_KEYS_ALL.forEach(function(pKey) { if (root.times[pKey]) cleanTimings[pKey] = root.times[pKey] })
            if (Object.keys(cleanTimings).length === 0) return
                let locKey = root.activeLocationCacheKey
                let updatedCache = Object.assign({}, root.allLocationCaches[locKey] || {})
                updatedCache[todayKey] = { timings: cleanTimings, hijri: root.rawHijriDataFromApi }
                saveLocationCacheBucket(locKey, updatedCache)
    }

    /**
     * Pre-fetches a full year of prayer times from AlAdhan API
     * and caches them locally per location key. Runs at most once every 30 days
     * to ensure offline availability without excessive API calls.
     */
    function update30DayCache() {
        const now = new Date()
        const cacheKey = "last_30day_update"
        const locKey = root.activeLocationCacheKey
        const existingBucket = root.allLocationCaches[locKey] || {}
        const lastUpdate = Number(existingBucket[cacheKey] || 0)
        const daysSinceUpdate = (now.getTime() - lastUpdate) / (1000 * 60 * 60 * 24)

        if (daysSinceUpdate >= 30 || Object.keys(existingBucket).length <= 1) {
            const year = now.getFullYear()
            let configIndex = Math.trunc(Logic.configNumber(Plasmoid.configuration.method, 3))
            let methodSpec = Logic.getMethodByIndex(configIndex)
            const method = methodSpec ? methodSpec.id : 3
            const school = Math.trunc(Logic.configNumber(Plasmoid.configuration.school, 0))
            const highLat = Logic.getHighLatitudeMethodByIndex(Plasmoid.configuration.highLatitudeMethod)
            let URL = ""
            if (root.useCoordinates && root.latitude && root.longitude) {
                URL = `https://api.aladhan.com/v1/calendar/${year}?latitude=${encodeURIComponent(root.latitude)}&longitude=${encodeURIComponent(root.longitude)}&method=${method}&school=${school}&latitudeAdjustmentMethod=${highLat.id}&midnightMode=1`
            } else {
                if (!Plasmoid.configuration.city || !Plasmoid.configuration.country) { saveTodayToCache(); return }
                URL = `https://api.aladhan.com/v1/calendarByCity/${year}?city=${encodeURIComponent(Plasmoid.configuration.city)}&country=${encodeURIComponent(Plasmoid.configuration.country)}&method=${method}&school=${school}&latitudeAdjustmentMethod=${highLat.id}&midnightMode=1`
            }
            const xhr = new XMLHttpRequest()
            xhr.onreadystatechange = function() {
                if (xhr.readyState === 4 && xhr.status === 200) {
                    try {
                        const annualData = JSON.parse(xhr.responseText).data
                        if (annualData) {
                            const updatedCache = Object.assign({}, root.allLocationCaches[locKey] || {})
                            for (let m = 1; m <= 12; m++) {
                                let monthlyData = annualData[m.toString()]
                                if (!monthlyData) continue
                                for (let i = 0; i < monthlyData.length; i++) {
                                    const dayData = monthlyData[i]
                                    if (!dayData || !dayData.date || !dayData.date.gregorian || !dayData.date.hijri || !dayData.timings) continue
                                    const parts = dayData.date.gregorian.date.split('-'); if (parts.length !== 3) continue
                                    const dateKey = `${parts[2]}-${parts[1]}-${parts[0]}`
                                    const cleanTimings = {}
                                    for (const pKey of Logic.PRAYER_KEYS_ALL) { if (dayData.timings[pKey]) cleanTimings[pKey] = dayData.timings[pKey] }
                                    if (Object.keys(cleanTimings).length > 0) updatedCache[dateKey] = { timings: cleanTimings, hijri: dayData.date.hijri }
                                }
                            }
                            updatedCache[cacheKey] = now.getTime()
                            saveLocationCacheBucket(locKey, updatedCache)
                            cacheSettings.lastCacheUpdate = now.getTime()
                        }
                    } catch (e) { console.log("Annual cache parse error:", e.toString()) }
                }
            }
            xhr.open("GET", URL, true); xhr.send()
        }
        saveTodayToCache()
    }

    /**
     * Loads prayer times from local cache. If not available and
     * offline mode is enabled, falls back to astronomical calculation
     * via OfflinePrayerCalc.js.
     */
    function loadFromCache() {
        const now = new Date()
        const todayKey = getYYYYMMDD(now); let loaded = false
        if (!Plasmoid.configuration.forceOfflineMode && cachedData[todayKey]) {
            try {
                const cachedEntry = cachedData[todayKey]
                root.times = cachedEntry.timings
                root.times.apiGregorianDate = getFormattedDate(now)
                root.rawHijriDataFromApi = cachedEntry.hijri
                root.rawHijriBaseDate = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 12, 0, 0, 0)
                root.offlineWarningMessage = ""
                processRawTimesAndApplyOffsets()
                _setProcessedHijriData(root.rawHijriDataFromApi, root.rawHijriBaseDate)
                loaded = true
            } catch (err) { console.log("Error loading from cache:", err.toString()) }
        }
        Plasmoid.configuration.isOfflineFallback = (!loaded && !Plasmoid.configuration.forceOfflineMode);
        if (!loaded) {
            let latStr = root.latitude !== undefined ? root.latitude.toString() : ""
            let lngStr = root.longitude !== undefined ? root.longitude.toString() : ""
            let lat = parseFloat(latStr); if (isNaN(lat)) lat = 21.4225
            let lng = parseFloat(lngStr); if (isNaN(lng)) lng = 39.8262

            let timeZoneOffset = -now.getTimezoneOffset() / 60
            let methodIndex = Math.trunc(Logic.configNumber(Plasmoid.configuration.method, 3))
            let methodSpec = Logic.getMethodByIndex(methodIndex)
            let school = Math.trunc(Logic.configNumber(Plasmoid.configuration.school, 0))
            let highLat = Logic.getHighLatitudeMethodByIndex(Plasmoid.configuration.highLatitudeMethod)

            let calcResult = OfflineCalc.getTimes(now, lat, lng, timeZoneOffset, methodSpec, school, highLat.id)
            if (calcResult.meta && calcResult.meta.methodSupported === false) {
                root.offlineWarningMessage = root.languageIndex === 1
                    ? "طريقة الحساب المختارة غير مدعومة في الحساب المحلي."
                    : (root.languageIndex === 2
                        ? "Seçilen hesaplama yöntemi çevrimdışı hesaplamada desteklenmiyor."
                        : "The selected calculation method is not supported offline.")
            } else if (calcResult.meta && calcResult.meta.highLatitudeWarning) {
                root.offlineWarningMessage = root.languageIndex === 1
                    ? "لا يمكن حساب الفجر أو العشاء بالزاوية الصارمة عند خط العرض هذا. اختر قاعدة لخطوط العرض العليا."
                    : (root.languageIndex === 2
                        ? "Bu enlemde kesin açıyla İmsak/Yatsı hesaplanamıyor. Yüksek enlem kuralı seçin."
                        : "Fajr or Isha cannot be solved with strict angles at this latitude. Choose a high-latitude rule.")
            } else {
                root.offlineWarningMessage = ""
            }

            delete calcResult.meta
            root.times = calcResult
            root.times.apiGregorianDate = getFormattedDate(now)
            processRawTimesAndApplyOffsets()

            root.rawHijriDataFromApi = null
            root.rawHijriBaseDate = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 12, 0, 0, 0)
            refreshHijriDisplay()
        }
    }

    // =========================================================================
    // QURAN AUDIO PREDICTIVE ROUTING HELPERS
    // =========================================================================
    
    function padZero(num) {
        var s = num + "";
        while (s.length < 3) s = "0" + s;
        return s;
    }

    function getPredictableAudioUrl(reciterId, surahIdx, ayahNum) {
        let folder = Logic.everyAyahFolders[reciterId];
        if (!folder) folder = "Abdul_Basit_Murattal_192kbps";
        return "https://everyayah.com/data/" + folder + "/" + padZero(surahIdx) + padZero(ayahNum) + ".mp3";
    }

    function globalAyahToSurahAyah(globalAyahIndex) {
        let remaining = globalAyahIndex;
        for (let i = 0; i < root.surahData.length; i++) {
            let limit = root.surahData[i][2];
            if (remaining <= limit) {
                return { surahNumber: i + 1, ayahNumber: remaining };
            }
            remaining -= limit;
        }
        return { surahNumber: 114, ayahNumber: 6 };
    }

    function fetchDailyVerse() {
        let today = getYYYYMMDD(new Date())
        if (cacheSettings.verseCacheDate === today && cacheSettings.verseCacheData) {
            try {
                let cached = JSON.parse(cacheSettings.verseCacheData)
                root.dailyVerseArabic = cached.arabic
                root.dailyVerseTranslation = cached.translation
                root.dailyVerseReference = cached.reference
                root.dailyVerseAudioUrl = cached.audioUrl || ""
                root.dailyVerseGlobalAyahNumber = cached.globalAyah || 0
                root.currentSurahNumber = cached.surahNumber || 1
                root.currentAyahNumber = cached.ayahNumber || 1
                console.log("Loaded verse from cache for date:", today)
                return
            } catch (e) { console.log("Failed to parse cached verse, fetching new one.") }
        }
        console.log("Fetching new daily verse...")
        let randomAyahNumber = Math.floor(Math.random() * 6236) + 1
        let URL = `https://api.alquran.cloud/v1/ayah/${randomAyahNumber}/editions/quran-uthmani,en.sahih`
        let xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4) {
                if (xhr.status === 200) {
                    try {
                        let data = JSON.parse(xhr.responseText).data
                        let arabicData = data.find(ed => ed.edition.identifier === "quran-uthmani")
                        let translationData = data.find(ed => ed.edition.identifier === "en.sahih")

                        root.dailyVerseArabic = arabicData.text
                        root.dailyVerseTranslation = translationData.text
                        root.dailyVerseReference = "Surah " + arabicData.surah.englishName + " (" + arabicData.surah.number + ":" + arabicData.numberInSurah + ")"
                        root.dailyVerseGlobalAyahNumber = arabicData.number
                        root.currentSurahNumber = arabicData.surah.number
                        root.currentAyahNumber = arabicData.numberInSurah
                        root.dailyVerseAudioUrl = getPredictableAudioUrl(root.activeReciterIdentifier, root.currentSurahNumber, root.currentAyahNumber)

                        let cachePayload = JSON.stringify({
                            arabic: root.dailyVerseArabic,
                            translation: root.dailyVerseTranslation,
                            reference: root.dailyVerseReference,
                            audioUrl: root.dailyVerseAudioUrl,
                            globalAyah: root.dailyVerseGlobalAyahNumber,
                            surahNumber: root.currentSurahNumber,
                            ayahNumber: root.currentAyahNumber
                        })
                        cacheSettings.verseCacheData = cachePayload
                        cacheSettings.verseCacheDate = today
                        console.log("Fetched and cached new verse for:", today)
                    } catch (e) {
                        console.log("Error parsing verse API response:", e.toString())
                        _loadVerseFallback()
                    }
                } else {
                    _loadVerseFallback()
                }
            }
        }
        xhr.open("GET", URL, true); xhr.send()
    }

    function _loadVerseFallback() {
        if (cacheSettings.verseCacheData) {
            try {
                let cached = JSON.parse(cacheSettings.verseCacheData)
                root.dailyVerseArabic = cached.arabic
                root.dailyVerseTranslation = cached.translation
                root.dailyVerseReference = cached.reference
                root.dailyVerseAudioUrl = cached.audioUrl || ""
                root.dailyVerseGlobalAyahNumber = cached.globalAyah || 0
                root.currentSurahNumber = cached.surahNumber || 1
                root.currentAyahNumber = cached.ayahNumber || 1
                console.log("Loaded fallback verse from cache.")
                return
            } catch (e) { }
        }
        root.dailyVerseArabic = "وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا"
        root.dailyVerseTranslation = "And whoever fears Allah - He will make for him a way out"
        root.dailyVerseReference = "Surah At-Talaq (65:2)"
        root.dailyVerseAudioUrl = ""
        root.dailyVerseGlobalAyahNumber = 5507
        root.currentSurahNumber = 65
        root.currentAyahNumber = 2
    }

    function prefetchNextVerse(standbyPlayer, ayahNumber) {
        if (!root.continuousPlayActive) return
        if (ayahNumber > 6236) {
            root.continuousPlayActive = false;
            console.log("Reached end of Quran.");
            return
        }
        let targetReciter = root.activeReciterIdentifier
        
        let coords = globalAyahToSurahAyah(ayahNumber);
        let sNum = coords.surahNumber;
        let aNum = coords.ayahNumber;
        
        let finalUrl = getPredictableAudioUrl(targetReciter, sNum, aNum);
        
        if (aNum === 1 && sNum !== 1 && sNum !== 9) {
            root.storedVerseUrlForAfterBasmalah = finalUrl;
            root.nextTrackIsBasmalah = true;
            let basmalahUrl = getPredictableAudioUrl(targetReciter, 1, 1);
            standbyPlayer.source = basmalahUrl;
        } else {
            root.nextTrackIsBasmalah = false;
            console.log("Prefetching fresh Predictable URL instantly:", finalUrl)
            standbyPlayer.source = finalUrl;
        }

        let URL = `https://api.alquran.cloud/v1/ayah/${ayahNumber}/editions/quran-uthmani,en.sahih`

        let xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4) {
                if (xhr.status === 200) {
                    try {
                        let data = JSON.parse(xhr.responseText).data
                        let arabicData = data.find(ed => ed.edition.identifier === "quran-uthmani")
                        let translationData = data.find(ed => ed.edition.identifier === "en.sahih")

                        if (arabicData && translationData) {
                            root.nextQueuedArabic = arabicData.text
                            root.nextQueuedTranslation = translationData.text
                            root.nextQueuedReference = "Surah " + arabicData.surah.englishName + " (" + arabicData.surah.number + ":" + arabicData.numberInSurah + ")"
                            root.nextQueuedSurahNumber = arabicData.surah.number
                            root.nextQueuedAyahNumber = arabicData.numberInSurah
                        }
                    } catch(e) { console.log("Error parsing prefetch text", e.toString()) }
                } else {
                    console.log("Prefetch text API error:", xhr.status)
                }
            }
        }
        xhr.open("GET", URL, true); xhr.send()
    }

    Component.onCompleted: {
        initCache()

        try {
            root.preNotifiedPrayers = JSON.parse(cacheSettings.preNotifiedData || "{}");
        } catch (e) {
            root.preNotifiedPrayers = ({});
        }
        try {
            root.postNotifiedPrayers = JSON.parse(cacheSettings.postNotifiedData || "{}");
        } catch (e) {
            root.postNotifiedPrayers = ({});
        }
        try {
            root.extraNotifiedPrayers = JSON.parse(cacheSettings.extraNotifiedData || "{}");
        } catch (e) {
            root.extraNotifiedPrayers = ({});
        }
        try {
            root.postAdhanDuaNotified = JSON.parse(cacheSettings.postAdhanDuaData || "{}");
        } catch (e) {
            root.postAdhanDuaNotified = ({});
        }
        root.adhanMutedUntilMs = Number(cacheSettings.adhanMutedUntilMs) || 0;
        root.muteCheckNowMs = Date.now();

        // Optional read-only probe for Plasma 6 Do Not Disturb / inhibition status.
        try {
            root.dndSettingsObj = Qt.createQmlObject(
                'import org.kde.notificationmanager as NM; NM.Settings {}',
                root,
                "dndSettingsProbe"
            );
        } catch (e) {
            console.log("Plasma NotificationManager.Settings unavailable:", e.toString());
            root.dndSettingsObj = null;
        }

        // One-time migration: older versions stored API-adjusted Hijri date in today's cache entry.
        if (cacheSettings.cacheVersion < 2) {
            if (!Plasmoid.configuration.forceOfflineMode) {
                cacheSettings.cacheData = "{}";
                cacheSettings.cacheDataByLocation = "{}";
                cacheSettings.lastCacheUpdate = 0;
            }
            cacheSettings.cacheVersion = 2;
        } else if (cacheSettings.cacheDataByLocation === "{}" && cacheSettings.cacheData && cacheSettings.cacheData !== "{}") {
            // Migrate legacy single-location cache into isolated per-location storage.
            try {
                let legacyBucket = JSON.parse(cacheSettings.cacheData);
                if (legacyBucket && Object.keys(legacyBucket).length > 0) {
                    saveLocationCacheBucket(root.activeLocationCacheKey, legacyBucket);
                }
            } catch (e) {
                console.log("Failed to migrate legacy cache:", e.toString());
            }
        }

        // Apply default saved location profile on startup if configured.
        if (Plasmoid.configuration.defaultProfileId && Plasmoid.configuration.defaultProfileId !== "") {
            let defId = Plasmoid.configuration.defaultProfileId;
            if (Plasmoid.configuration.activeProfileId !== defId) {
                root.applyLocationProfile(defId);
            }
        }

        if (!Plasmoid.configuration.forceOfflineMode && !Plasmoid.configuration.useCoordinates && (Plasmoid.configuration.city === "" || Plasmoid.configuration.city === undefined)) {
            console.log("First run detected. Auto-detecting location from IP...");
            let xhr = new XMLHttpRequest();
            xhr.open("GET", "https://freeipapi.com/api/json", true);
            xhr.onreadystatechange = function() {
                if (xhr.readyState === 4 && xhr.status === 200) {
                    try {
                        let data = JSON.parse(xhr.responseText);
                        if (data.cityName) Plasmoid.configuration.city = data.cityName;
                        if (data.countryName) {
                            Plasmoid.configuration.country = data.countryName;
                            
                            let c = data.countryName.toLowerCase();
                            let methodIndex = 3; // Default to MWL
                            
                            if (c.includes("egypt")) methodIndex = 5;
                            else if (c.includes("morocco")) methodIndex = 14;
                            else if (c.includes("pakistan") || c.includes("bangladesh") || c.includes("india") || c.includes("afghanistan")) methodIndex = 1;
                            else if (c.includes("usa") || c.includes("america") || c.includes("canada") || c.includes("united states")) methodIndex = 2;
                            else if (c.includes("saudi")) methodIndex = 4;
                            else if (c.includes("iran")) methodIndex = 6;
                            else if (c.includes("gulf") || c.includes("bahrain") || c.includes("oman") || c.includes("yemen")) methodIndex = 7;
                            else if (c.includes("kuwait")) methodIndex = 8;
                            else if (c.includes("qatar")) methodIndex = 9;
                            else if (c.includes("singapore")) methodIndex = 10;
                            else if (c.includes("france")) methodIndex = 11;
                            else if (c.includes("turkey") || c.includes("turkiye")) methodIndex = 12;
                            else if (c.includes("russia")) methodIndex = 13;
                            else if (c.includes("uae") || c.includes("united arab emirates") || c.includes("dubai")) methodIndex = 15;
                            else if (c.includes("malaysia")) methodIndex = 16;
                            else if (c.includes("tunisia")) methodIndex = 17;
                            else if (c.includes("algeria")) methodIndex = 18;
                            else if (c.includes("indonesia")) methodIndex = 19;
                            else if (c.includes("portugal")) methodIndex = 20;
                            else if (c.includes("jordan")) methodIndex = 21;
                            
                            Plasmoid.configuration.method = methodIndex;
                        }
                        if (data.latitude && data.longitude) {
                            Plasmoid.configuration.latitude = data.latitude.toString();
                            Plasmoid.configuration.longitude = data.longitude.toString();
                            Plasmoid.configuration.useCoordinates = true;
                        }
                    } catch (e) { console.log("Error during first run IP fetch:", e.toString()) }
                }
            }
            xhr.send();
        }

        startupTimer.start()
        Plasmoid.configuration.valueChanged.connect(function(key) {
            if (key.endsWith("OffsetMinutes")) {
                if (Object.keys(root.times).length > 0) {
                    processRawTimesAndApplyOffsets()
                }
            } else if (key === "hijriOffset") {
                refreshHijriDisplay()
            } else if (key === "languageIndex" || key === "useArabicNumbers") {
                refreshLocalizedDisplay()
            } else if (key === "hourFormat" || key === "includeSunriseInCountdown" || key === "showFridayLabel" || key === "countdownSecondsMode") {
                calculateNextPrayer()
                refreshDerivedPrayerTimes()
                updateCountdownFromNow()
            } else if (key.startsWith("iqamah") || key === "enablePerPrayerIqamah" || key === "imsakMinutesBeforeFajr" || key === "showRamadanTimes" || key === "showDuhaAndMakruh") {
                refreshDerivedPrayerTimes()
            } else if (key === "forceOfflineMode") {
                root.blockAdhanOnFetch = true
                if (Plasmoid.configuration.forceOfflineMode) {
                    configDebounceTimer.stop()
                    loadFromCache()
                } else {
                    configDebounceTimer.restart()
                }
            } else if (key === "city" || key === "country" ||
                key === "method" || key === "school" || key === "highLatitudeMethod" ||
                key === "useCoordinates" || key === "latitude" || key === "longitude") {

                if (root.isApplyingProfile) return
                if (root.isUpdatingCoordsFromApi && (key === "latitude" || key === "longitude")) {
                    return
                }
                resetPreNotifications()
                root.blockAdhanOnFetch = true
                if (Plasmoid.configuration.forceOfflineMode) {
                    configDebounceTimer.stop()
                    loadFromCache()
                } else {
                    // Per-location cache keeps other profiles intact; debounce network fetch.
                    configDebounceTimer.restart()
                }
            }
        })
    }

    onQuranReciterIndexChanged: {
        console.log("Reciter index changed to:", root.quranReciterIndex)
        // property activeReciterIdentifier automatically updates due to binding
        console.log("New identifier:", root.activeReciterIdentifier)
        cacheSettings.verseCacheData = "{}"
        cacheSettings.verseCacheDate = ""
        fetchDailyVerse()
    }
}
