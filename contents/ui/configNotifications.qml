import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtMultimedia
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Constants.js" as Logic

KCM.SimpleKCM {
    id: root

    readonly property int lang: plasmoid.configuration.languageIndex !== undefined ? plasmoid.configuration.languageIndex : 0

    // Main alerts
    property alias cfg_notifications: notificationsCheck.checked
    property alias cfg_preNotificationMinutes: preNotificationTextField.text
    property alias cfg_playPreAdhanSound: preAdhanSoundCheck.checked
    property alias cfg_postNotificationMinutes: postNotificationSpinBox.value
    property alias cfg_playPostAdhanSound: postAdhanSoundCheck.checked

    // Per-prayer Iqamah
    property alias cfg_enablePerPrayerIqamah: enablePerPrayerIqamahCheck.checked
    property alias cfg_iqamahFajrMinutes: iqamahFajrSpin.value
    property alias cfg_iqamahDhuhrMinutes: iqamahDhuhrSpin.value
    property alias cfg_iqamahAsrMinutes: iqamahAsrSpin.value
    property alias cfg_iqamahMaghribMinutes: iqamahMaghribSpin.value
    property alias cfg_iqamahIshaMinutes: iqamahIshaSpin.value
    property alias cfg_iqamahNotifyFajr: iqamahNotifyFajrCheck.checked
    property alias cfg_iqamahNotifyDhuhr: iqamahNotifyDhuhrCheck.checked
    property alias cfg_iqamahNotifyAsr: iqamahNotifyAsrCheck.checked
    property alias cfg_iqamahNotifyMaghrib: iqamahNotifyMaghribCheck.checked
    property alias cfg_iqamahNotifyIsha: iqamahNotifyIshaCheck.checked

    // Global Adhan
    property alias cfg_adhanAudioPath: adhanPathField.text
    property alias cfg_adhanPlaybackMode: adhanModeCombo.currentIndex
    property alias cfg_adhanVolume: adhanVolumeSlider.value
    property alias cfg_playAdhanForFajr: playFajrCheck.checked
    property alias cfg_playAdhanForDhuhr: playDhuhrCheck.checked
    property alias cfg_playAdhanForAsr: playAsrCheck.checked
    property alias cfg_playAdhanForMaghrib: playMaghribCheck.checked
    property alias cfg_playAdhanForIsha: playIshaCheck.checked

    // Per-prayer Adhan overrides (-1 = inherit global)
    property alias cfg_adhanPathFajr: adhanPathFajrField.text
    property alias cfg_adhanPathDhuhr: adhanPathDhuhrField.text
    property alias cfg_adhanPathAsr: adhanPathAsrField.text
    property alias cfg_adhanPathMaghrib: adhanPathMaghribField.text
    property alias cfg_adhanPathIsha: adhanPathIshaField.text
    property int cfg_adhanModeFajr: -1
    property int cfg_adhanModeDhuhr: -1
    property int cfg_adhanModeAsr: -1
    property int cfg_adhanModeMaghrib: -1
    property int cfg_adhanModeIsha: -1
    property real cfg_adhanVolumeFajr: -1.0
    property real cfg_adhanVolumeDhuhr: -1.0
    property real cfg_adhanVolumeAsr: -1.0
    property real cfg_adhanVolumeMaghrib: -1.0
    property real cfg_adhanVolumeIsha: -1.0

    // Do Not Disturb
    property alias cfg_respectPlasmaDnd: respectPlasmaDndCheck.checked
    property alias cfg_respectAppInhibition: respectAppInhibitionCheck.checked
    property alias cfg_respectSoundInhibition: respectSoundInhibitionCheck.checked
    property alias cfg_dndExemptFajr: dndExemptFajrCheck.checked
    property alias cfg_dndExemptDhuhr: dndExemptDhuhrCheck.checked
    property alias cfg_dndExemptAsr: dndExemptAsrCheck.checked
    property alias cfg_dndExemptMaghrib: dndExemptMaghribCheck.checked
    property alias cfg_dndExemptIsha: dndExemptIshaCheck.checked

    // Post-Adhan Dua
    property alias cfg_showPostAdhanDua: showPostAdhanDuaCheck.checked
    property alias cfg_postAdhanDuaMode: postAdhanDuaModeCombo.currentIndex

    // Optional Religious Reminders
    property alias cfg_showRamadanTimes: showRamadanTimesCheck.checked
    property alias cfg_imsakMinutesBeforeFajr: imsakMinutesSpin.value
    property alias cfg_remindRamadanImsak: remindRamadanImsakCheck.checked
    property alias cfg_remindRamadanIftar: remindRamadanIftarCheck.checked
    property alias cfg_remindMondayFast: remindMondayFastCheck.checked
    property alias cfg_remindThursdayFast: remindThursdayFastCheck.checked
    property alias cfg_remindWhiteDays: remindWhiteDaysCheck.checked
    property alias cfg_fastingReminderHour: fastingReminderHourSpin.value
    property alias cfg_remindFridayKahf: remindFridayKahfCheck.checked
    property alias cfg_fridayKahfHour: fridayKahfHourSpin.value
    property alias cfg_showFridayLabel: showFridayLabelCheck.checked
    property alias cfg_remindJumuah: remindJumuahCheck.checked
    property alias cfg_jumuahReminderTime: jumuahReminderTimeField.text
    property alias cfg_showDuhaAndMakruh: showDuhaAndMakruhCheck.checked
    property alias cfg_enableSunriseAlert: enableSunriseAlertCheck.checked
    property alias cfg_includeSunriseInCountdown: includeSunriseInCountdownCheck.checked

    // Defaults
    property var cfg_notificationsDefault
    property var cfg_preNotificationMinutesDefault
    property var cfg_playPreAdhanSoundDefault
    property var cfg_postNotificationMinutesDefault
    property var cfg_playPostAdhanSoundDefault
    property var cfg_enablePerPrayerIqamahDefault
    property var cfg_iqamahFajrMinutesDefault
    property var cfg_iqamahDhuhrMinutesDefault
    property var cfg_iqamahAsrMinutesDefault
    property var cfg_iqamahMaghribMinutesDefault
    property var cfg_iqamahIshaMinutesDefault
    property var cfg_iqamahNotifyFajrDefault
    property var cfg_iqamahNotifyDhuhrDefault
    property var cfg_iqamahNotifyAsrDefault
    property var cfg_iqamahNotifyMaghribDefault
    property var cfg_iqamahNotifyIshaDefault
    property var cfg_adhanAudioPathDefault
    property var cfg_adhanPlaybackModeDefault
    property var cfg_adhanVolumeDefault
    property var cfg_playAdhanForFajrDefault
    property var cfg_playAdhanForDhuhrDefault
    property var cfg_playAdhanForAsrDefault
    property var cfg_playAdhanForMaghribDefault
    property var cfg_playAdhanForIshaDefault
    property var cfg_adhanPathFajrDefault
    property var cfg_adhanPathDhuhrDefault
    property var cfg_adhanPathAsrDefault
    property var cfg_adhanPathMaghribDefault
    property var cfg_adhanPathIshaDefault
    property var cfg_adhanModeFajrDefault
    property var cfg_adhanModeDhuhrDefault
    property var cfg_adhanModeAsrDefault
    property var cfg_adhanModeMaghribDefault
    property var cfg_adhanModeIshaDefault
    property var cfg_adhanVolumeFajrDefault
    property var cfg_adhanVolumeDhuhrDefault
    property var cfg_adhanVolumeAsrDefault
    property var cfg_adhanVolumeMaghribDefault
    property var cfg_adhanVolumeIshaDefault
    property var cfg_respectPlasmaDndDefault
    property var cfg_respectAppInhibitionDefault
    property var cfg_respectSoundInhibitionDefault
    property var cfg_dndExemptFajrDefault
    property var cfg_dndExemptDhuhrDefault
    property var cfg_dndExemptAsrDefault
    property var cfg_dndExemptMaghribDefault
    property var cfg_dndExemptIshaDefault
    property var cfg_showPostAdhanDuaDefault
    property var cfg_postAdhanDuaModeDefault
    property var cfg_showRamadanTimesDefault
    property var cfg_imsakMinutesBeforeFajrDefault
    property var cfg_remindRamadanImsakDefault
    property var cfg_remindRamadanIftarDefault
    property var cfg_remindMondayFastDefault
    property var cfg_remindThursdayFastDefault
    property var cfg_remindWhiteDaysDefault
    property var cfg_fastingReminderHourDefault
    property var cfg_remindFridayKahfDefault
    property var cfg_fridayKahfHourDefault
    property var cfg_showFridayLabelDefault
    property var cfg_remindJumuahDefault
    property var cfg_jumuahReminderTimeDefault
    property var cfg_showDuhaAndMakruhDefault
    property var cfg_enableSunriseAlertDefault
    property var cfg_includeSunriseInCountdownDefault

    property string previewAudioError: ""
    property string pendingAdhanPrayerTarget: ""
    property bool showAdvancedPerPrayerAdhan: false
    readonly property string defaultAdhanPath: Qt.resolvedUrl("../audio/Adhan.mp3").toString()

    function t(enText, arText, trText) {
        if (root.lang === 1) return arText;
        if (root.lang === 2) return trText;
        return enText;
    }

    MediaPlayer {
        id: previewPlayer
        audioOutput: AudioOutput { volume: adhanVolumeSlider.value }
        onPlaybackStateChanged: {
            if (playbackState === MediaPlayer.StoppedState) testAdhanStopTimer.stop();
        }
        onErrorOccurred: function(error, errorString) {
            testAdhanStopTimer.stop();
            root.previewAudioError = t(
                "Could not play audio file: " + (errorString || "file missing or unsupported"),
                "تعذر تشغيل ملف الصوت: تأكد من وجود الملف وصلاحيته.",
                "Ses dosyası çalınamadı: dosyanın mevcut ve geçerli olduğundan emin olun."
            );
        }
    }

    Timer {
        id: testAdhanStopTimer
        repeat: false
        onTriggered: previewPlayer.stop()
    }

    FileDialog {
        id: fileDialog
        title: t("Select Adhan Audio File", "اختر ملف صوت الأذان", "Ezan Ses Dosyası Seç")
        nameFilters: ["Audio files (*.mp3 *.wav *.ogg *.m4a *.flac)", "All files (*)"]
        onAccepted: {
            let path = selectedFile.toString();
            if (path.startsWith("file://")) path = decodeURIComponent(path.substring(7));
            if (root.pendingAdhanPrayerTarget === "Fajr") adhanPathFajrField.text = path;
            else if (root.pendingAdhanPrayerTarget === "Dhuhr") adhanPathDhuhrField.text = path;
            else if (root.pendingAdhanPrayerTarget === "Asr") adhanPathAsrField.text = path;
            else if (root.pendingAdhanPrayerTarget === "Maghrib") adhanPathMaghribField.text = path;
            else if (root.pendingAdhanPrayerTarget === "Isha") adhanPathIshaField.text = path;
            else adhanPathField.text = path;
            root.pendingAdhanPrayerTarget = "";
            root.previewAudioError = "";
        }
        onRejected: root.pendingAdhanPrayerTarget = ""
    }

    Component.onCompleted: {
        if (plasmoid.configuration.adhanAudioPath && plasmoid.configuration.adhanAudioPath.indexOf("contents/ui/contents/audio/Adhan.mp3") !== -1) {
            adhanPathField.text = "";
        }
    }

    Kirigami.FormLayout {
        LayoutMirroring.enabled: root.lang === 1
        LayoutMirroring.childrenInherit: true

        // --- Notifications ---
        Kirigami.Separator { Kirigami.FormData.label: t("Notifications", "التنبيهات", "Bildirimler"); Kirigami.FormData.isSection: true }

        CheckBox {
            id: notificationsCheck
            text: t("Show notification on exact prayer time", "إظهار إشعار عند دخول وقت الصلاة", "Vakit girdiğinde bildirim göster")
            Kirigami.FormData.label: t("Main Alert:", "التنبيه الأساسي:", "Ana Uyarı:")
        }

        ColumnLayout {
            Kirigami.FormData.label: t("Pre-Adhan:", "قبل الأذان:", "Ezandan Önce:")
            spacing: 0
            RowLayout {
                TextField { id: preNotificationTextField; placeholderText: "5, 10, 20" }
                Label { text: t("minutes before", "دقائق قبل الصلاة", "dakika önce") }
            }
            Label {
                text: t("Separate multiple reminders with commas: 5, 10, 15", "لإضافة عدة تنبيهات اكتب: 5, 10, 15", "Birden fazla vakit için virgülle ayırın: 5, 10, 15")
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                opacity: 0.7
            }
            CheckBox {
                id: preAdhanSoundCheck
                text: t("Play notification sound", "تشغيل صوت التنبيه", "Bildirim sesini çal")
                enabled: preNotificationTextField.text.trim().length > 0
            }
        }

        ColumnLayout {
            Kirigami.FormData.label: t("Post-Adhan (Legacy):", "بعد الأذان (عام):", "Ezandan Sonra (Genel):")
            spacing: 0
            RowLayout {
                SpinBox { id: postNotificationSpinBox; from: 0; to: 60 }
                Label { text: t("minutes after", "دقيقة بعد الأذان", "dakika sonra") }
            }
            CheckBox {
                id: postAdhanSoundCheck
                text: t("Play notification sound", "تشغيل صوت التنبيه", "Bildirim sesini çal")
                enabled: postNotificationSpinBox.value > 0
            }
        }

        ColumnLayout {
            Kirigami.FormData.label: t("Per-Prayer Iqamah:", "إقامة مستقلة لكل صلاة:", "Vakit Bazlı Kamet:")
            spacing: 4
            CheckBox {
                id: enablePerPrayerIqamahCheck
                text: t("Enable separate Iqamah times & alerts per prayer", "تفعيل أوقات وتنبيهات إقامة منفصلة لكل صلاة", "Her vakit için ayrı kamet süresi ve bildirimi etkinleştir")
            }
            Label {
                visible: enablePerPrayerIqamahCheck.checked
                text: t("Independent from the legacy post-Adhan reminder above. 0 minutes notifies at Adhan time.", "منفصل عن التنبيه العام أعلاه. القيمة 0 ترسل الإشعار عند وقت الأذان.", "Yukarıdaki genel hatırlatmadan bağımsızdır. 0 değeri ezan vaktinde bildirir.")
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                opacity: 0.7
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            GridLayout {
                visible: enablePerPrayerIqamahCheck.checked
                columns: 3; columnSpacing: Kirigami.Units.largeSpacing; rowSpacing: Kirigami.Units.smallSpacing
                CheckBox { id: iqamahNotifyFajrCheck; text: t("Fajr:", "الفجر:", "İmsak:") }
                SpinBox { id: iqamahFajrSpin; from: 0; to: 120; editable: true }
                Label { text: t("min", "د", "dk"); opacity: 0.75 }
                CheckBox { id: iqamahNotifyDhuhrCheck; text: t("Dhuhr:", "الظهر:", "Öğle:") }
                SpinBox { id: iqamahDhuhrSpin; from: 0; to: 120; editable: true }
                Label { text: t("min", "د", "dk"); opacity: 0.75 }
                CheckBox { id: iqamahNotifyAsrCheck; text: t("Asr:", "العصر:", "İkindi:") }
                SpinBox { id: iqamahAsrSpin; from: 0; to: 120; editable: true }
                Label { text: t("min", "د", "dk"); opacity: 0.75 }
                CheckBox { id: iqamahNotifyMaghribCheck; text: t("Maghrib:", "المغرب:", "Akşam:") }
                SpinBox { id: iqamahMaghribSpin; from: 0; to: 120; editable: true }
                Label { text: t("min", "د", "dk"); opacity: 0.75 }
                CheckBox { id: iqamahNotifyIshaCheck; text: t("Isha:", "العشاء:", "Yatsı:") }
                SpinBox { id: iqamahIshaSpin; from: 0; to: 120; editable: true }
                Label { text: t("min", "د", "dk"); opacity: 0.75 }
            }
        }

        ColumnLayout {
            Kirigami.FormData.label: t("Post-Adhan Dua:", "دعاء ما بعد الأذان:", "Ezan Duası:")
            spacing: 4
            CheckBox {
                id: showPostAdhanDuaCheck
                text: t("Show Dua after Adhan finishes (no extra sound)", "إظهار دعاء ما بعد الأذان بعد انتهائه (بدون صوت إضافي)", "Ezan bittikten sonra dua göster (ek ses yok)")
            }
            ComboBox {
                id: postAdhanDuaModeCombo
                visible: showPostAdhanDuaCheck.checked
                textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en")
                model: [
                    { ar: "إشعار صامت", en: "Silent Notification", tr: "Sessiz Bildirim" },
                    { ar: "بطاقة داخل الودجت", en: "Card in Widget", tr: "Widget İçinde Kart" },
                    { ar: "كلاهما", en: "Both", tr: "Her İkisi" }
                ]
            }
        }

        // --- Optional Religious Reminders ---
        Kirigami.Separator { Kirigami.FormData.label: t("Optional Reminders", "تذكيرات دينية اختيارية", "İsteğe Bağlı Hatırlatmalar"); Kirigami.FormData.isSection: true }

        ColumnLayout {
            Kirigami.FormData.label: t("Ramadan:", "رمضان:", "Ramazan:")
            spacing: 3
            CheckBox { id: showRamadanTimesCheck; text: t("Show Imsak & Iftar times in widget", "عرض الإمساك والإفطار داخل الودجت", "İmsak ve iftar vakitlerini göster") }
            RowLayout {
                visible: showRamadanTimesCheck.checked
                Label { text: t("Precautionary Imsak:", "الإمساك الاحتياطي:", "İhtiyati imsak:"); opacity: 0.85 }
                SpinBox { id: imsakMinutesSpin; from: 0; to: 60; editable: true }
                Label { text: t("min before Fajr", "د قبل الفجر", "dk fecirden önce"); opacity: 0.75 }
            }
            CheckBox { id: remindRamadanImsakCheck; visible: showRamadanTimesCheck.checked; text: t("Notify at Imsak (fasting starts at Fajr)", "تنبيه عند الإمساك (الصوم يبدأ بالفجر)", "İmsak vaktinde bildir (oruç fecirde başlar)") }
            CheckBox { id: remindRamadanIftarCheck; visible: showRamadanTimesCheck.checked; text: t("Notify at Iftar (Maghrib in Ramadan)", "تنبيه عند الإفطار (المغرب في رمضان)", "İftar vaktinde bildir") }
        }

        ColumnLayout {
            Kirigami.FormData.label: t("Fasting & Days:", "الصيام والأيام:", "Oruç ve Günler:")
            spacing: 3
            CheckBox { id: remindMondayFastCheck; text: t("Monday fasting reminder (Sunday evening)", "تذكير صيام الاثنين (مساء الأحد)", "Pazartesi orucu hatırlatması (Pazar akşamı)") }
            CheckBox { id: remindThursdayFastCheck; text: t("Thursday fasting reminder (Wednesday evening)", "تذكير صيام الخميس (مساء الأربعاء)", "Perşembe orucu hatırlatması (Çarşamba akşamı)") }
            CheckBox { id: remindWhiteDaysCheck; text: t("White Days reminder (evening of 12th Hijri)", "تذكير الأيام البيض (مساء ١٢ هجري)", "Eyyam-ı Biyz hatırlatması (Hicri 12 akşamı)") }
            RowLayout {
                visible: remindMondayFastCheck.checked || remindThursdayFastCheck.checked || remindWhiteDaysCheck.checked
                Label { text: t("Evening reminder hour:", "ساعة التذكير المسائي:", "Akşam hatırlatma saati:"); opacity: 0.85 }
                SpinBox { id: fastingReminderHourSpin; from: 12; to: 23; editable: true }
                Label { text: ":00"; opacity: 0.75 }
            }
            CheckBox { id: showFridayLabelCheck; text: t("Label Dhuhr as Jumu'ah on Fridays", "إظهار تسمية الجمعة بجانب الظهر يوم الجمعة", "Cuma günü Öğle vaktini Cuma olarak etiketle") }
            CheckBox { id: remindFridayKahfCheck; text: t("Friday Surah Al-Kahf reminder", "تذكير سورة الكهف يوم الجمعة", "Cuma Kehf Suresi hatırlatması") }
            RowLayout {
                visible: remindFridayKahfCheck.checked
                Label { text: t("Kahf reminder hour:", "ساعة تذكير الكهف:", "Kehf hatırlatma saati:"); opacity: 0.85 }
                SpinBox { id: fridayKahfHourSpin; from: 0; to: 23; editable: true }
                Label { text: ":00"; opacity: 0.75 }
            }
            CheckBox { id: remindJumuahCheck; text: t("Custom Friday Jumu'ah reminder time", "تذكير مخصص لصلاة الجمعة", "Özel Cuma namazı hatırlatması") }
            RowLayout {
                visible: remindJumuahCheck.checked
                TextField { id: jumuahReminderTimeField; placeholderText: "12:15"; Layout.preferredWidth: Kirigami.Units.gridUnit * 5 }
                Label { text: t("24h HH:MM format", "صيغة 24 ساعة (HH:MM)", "24 saat SS:DD"); opacity: 0.7 }
            }
            CheckBox { id: showDuhaAndMakruhCheck; text: t("Show estimated Duha & discouraged (Makruh) windows", "عرض تقديرات وقت الضحى وأوقات الكراهة", "Tahmini Kuşluk ve kerahat vakitlerini göster") }
            CheckBox { id: enableSunriseAlertCheck; text: t("Notify at Sunrise (never plays Adhan)", "تنبيه عند الشروق (بدون أذان)", "Güneş vaktinde bildir (ezan çalmaz)") }
            CheckBox { id: includeSunriseInCountdownCheck; text: t("Include Sunrise in Next Prayer countdown", "إدراج الشروق في عداد الحدث القادم", "Güneş vaktini sıradaki geri sayıma dahil et") }
        }

        // --- Adhan Audio ---
        Kirigami.Separator { Kirigami.FormData.label: t("Adhan Audio", "صوت الأذان", "Ezan Sesi"); Kirigami.FormData.isSection: true }

        RowLayout {
            Kirigami.FormData.label: t("Global Audio File:", "ملف الأذان العام:", "Genel Ezan Dosyası:")
            TextField {
                id: adhanPathField
                Layout.fillWidth: true
                placeholderText: t("Using default adhan...", "استخدام الأذان الافتراضي...", "Varsayılan ezan kullanılıyor...")
                onTextChanged: root.previewAudioError = ""
            }
            Button { text: t("Browse...", "تصفح...", "Gözat..."); icon.name: "document-open"; onClicked: { root.pendingAdhanPrayerTarget = ""; fileDialog.open(); } }
            Button { text: t("Default", "الافتراضي", "Varsayılan"); icon.name: "edit-clear"; enabled: adhanPathField.text.length > 0; onClicked: { adhanPathField.text = ""; root.previewAudioError = ""; } }
        }

        Kirigami.InlineMessage { Layout.fillWidth: true; type: Kirigami.MessageType.Error; visible: root.previewAudioError !== ""; text: root.previewAudioError }

        Button {
            text: previewPlayer.playbackState === MediaPlayer.PlayingState ? t("Stop Adhan", "إيقاف الأذان", "Ezanı Durdur") : t("Test Adhan Sound", "تجربة صوت الأذان", "Ezan Sesini Sına")
            icon.name: previewPlayer.playbackState === MediaPlayer.PlayingState ? "media-playback-stop" : "media-playback-start"
            Kirigami.FormData.label: ""
            enabled: adhanModeCombo.currentIndex > 0
            onClicked: {
                if (previewPlayer.playbackState === MediaPlayer.PlayingState) { previewPlayer.stop(); testAdhanStopTimer.stop(); }
                else {
                    root.previewAudioError = "";
                    const pathString = Logic.resolveAudioUrl(adhanPathField.text, root.defaultAdhanPath);
                    previewPlayer.source = "";
                    previewPlayer.source = pathString;
                    previewPlayer.play();
                    if (adhanModeCombo.currentIndex === 2) { testAdhanStopTimer.interval = 40000; testAdhanStopTimer.start(); }
                    else if (adhanModeCombo.currentIndex === 3) { testAdhanStopTimer.interval = 17000; testAdhanStopTimer.start(); }
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: t("Adhan Volume:", "مستوى صوت الأذان:", "Ezan Ses Düzeyi:")
            Slider { id: adhanVolumeSlider; Layout.fillWidth: true; from: 0.0; to: 1.0; stepSize: 0.05; value: 0.5 }
            Label { text: Math.round(adhanVolumeSlider.value * 100) + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2 }
        }

        ComboBox {
            id: adhanModeCombo
            Kirigami.FormData.label: t("Adhan Playback:", "صيغة التشغيل:", "Ezan Oynatma:")
            textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en")
            model: [
                { ar: "بدون أذان", en: "No Adhan", tr: "Ezan Yok" },
                { ar: "أذان كامل", en: "Full Adhan", tr: "Tam Ezan" },
                { ar: "قصير (40 ثانية)", en: "Short (40s)", tr: "Kısa (40sn)" },
                { ar: "قصير جداً (17 ثانية)", en: "Very Short (17s)", tr: "Çok Kısa (17sn)" }
            ]
        }

        GridLayout {
            columns: 3; Kirigami.FormData.label: t("Play Adhan For:", "تشغيل الأذان لـ:", "Ezanın Okunacağı Vakitler:")
            CheckBox { id: playFajrCheck; text: t("Fajr", "الفجر", "İmsak") }
            CheckBox { id: playDhuhrCheck; text: t("Dhuhr", "الظهر", "Öğle") }
            CheckBox { id: playAsrCheck; text: t("Asr", "العصر", "İkindi") }
            CheckBox { id: playMaghribCheck; text: t("Maghrib", "المغرب", "Akşam") }
            CheckBox { id: playIshaCheck; text: t("Isha", "العشاء", "Yatsı") }
        }

        ColumnLayout {
            Kirigami.FormData.label: t("Fajr Adhan File:", "ملف أذان الفجر:", "Sabah Ezanı Dosyası:")
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                TextField { id: adhanPathFajrField; Layout.fillWidth: true; placeholderText: t("Inherit global Adhan file...", "استخدام الملف العام...", "Genel ezan dosyasını kullan...") }
                Button { text: t("Browse...", "تصفح...", "Gözat..."); icon.name: "document-open"; onClicked: { root.pendingAdhanPrayerTarget = "Fajr"; fileDialog.open(); } }
                Button { text: t("Global", "العام", "Genel"); enabled: adhanPathFajrField.text.length > 0; onClicked: adhanPathFajrField.text = "" }
            }
            Label {
                text: t("Optional file with Fajr wording (e.g. 'prayer is better than sleep'). Audio is never modified automatically.", "اختياري لملف يتضمن عبارة «الصلاة خير من النوم». لا يُعدَّل الملف الصوتي تلقائياً.", "İsteğe bağlı özel sabah ezanı dosyası. Ses otomatik değiştirilmez.")
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize; opacity: 0.7; wrapMode: Text.WordWrap; Layout.fillWidth: true
            }
        }

        CheckBox {
            Kirigami.FormData.label: t("Per-Prayer Overrides:", "تخصيص لكل صلاة:", "Vakit Bazlı Özelleştirme:")
            checked: root.showAdvancedPerPrayerAdhan
            onToggled: root.showAdvancedPerPrayerAdhan = checked
            text: t("Customize Adhan file, mode, or volume per prayer", "تخصيص ملف أو مدة أو صوت الأذان لكل صلاة", "Her vakit için dosya, mod ve ses düzeyini özelleştir")
        }

        ColumnLayout {
            visible: root.showAdvancedPerPrayerAdhan
            Kirigami.FormData.label: ""
            spacing: Kirigami.Units.smallSpacing
            Layout.fillWidth: true

            RowLayout {
                Layout.fillWidth: true
                Label { text: t("Fajr:", "الفجر:", "İmsak:"); Layout.preferredWidth: Kirigami.Units.gridUnit * 4 }
                ComboBox { currentIndex: Math.max(0, Math.min(4, root.cfg_adhanModeFajr + 1)); onActivated: root.cfg_adhanModeFajr = currentIndex - 1; textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en"); model: [{ ar: "افتراضي", en: "Global", tr: "Genel" }, { ar: "بدون", en: "Off", tr: "Kapalı" }, { ar: "كامل", en: "Full", tr: "Tam" }, { ar: "40 ث", en: "40s", tr: "40sn" }, { ar: "17 ث", en: "17s", tr: "17sn" }] }
                CheckBox { text: t("Vol", "صوت", "Ses"); checked: root.cfg_adhanVolumeFajr >= 0; onToggled: root.cfg_adhanVolumeFajr = checked ? adhanVolumeSlider.value : -1.0 }
                SpinBox { enabled: root.cfg_adhanVolumeFajr >= 0; from: 0; to: 100; stepSize: 5; value: root.cfg_adhanVolumeFajr >= 0 ? Math.round(root.cfg_adhanVolumeFajr * 100) : Math.round(adhanVolumeSlider.value * 100); onValueModified: root.cfg_adhanVolumeFajr = value / 100.0 }
                Label { text: "%"; opacity: 0.7 }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                RowLayout { Layout.fillWidth: true; Label { text: t("Dhuhr:", "الظهر:", "Öğle:"); Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } TextField { id: adhanPathDhuhrField; Layout.fillWidth: true; placeholderText: t("Global file...", "الملف العام...", "Genel dosya...") } Button { text: "..."; onClicked: { root.pendingAdhanPrayerTarget = "Dhuhr"; fileDialog.open(); } } Button { text: "×"; enabled: adhanPathDhuhrField.text.length > 0; onClicked: adhanPathDhuhrField.text = "" } }
                RowLayout { Item { Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } ComboBox { currentIndex: Math.max(0, Math.min(4, root.cfg_adhanModeDhuhr + 1)); onActivated: root.cfg_adhanModeDhuhr = currentIndex - 1; textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en"); model: [{ ar: "افتراضي", en: "Global", tr: "Genel" }, { ar: "بدون", en: "Off", tr: "Kapalı" }, { ar: "كامل", en: "Full", tr: "Tam" }, { ar: "40 ث", en: "40s", tr: "40sn" }, { ar: "17 ث", en: "17s", tr: "17sn" }] } CheckBox { text: t("Vol", "صوت", "Ses"); checked: root.cfg_adhanVolumeDhuhr >= 0; onToggled: root.cfg_adhanVolumeDhuhr = checked ? adhanVolumeSlider.value : -1.0 } SpinBox { enabled: root.cfg_adhanVolumeDhuhr >= 0; from: 0; to: 100; stepSize: 5; value: root.cfg_adhanVolumeDhuhr >= 0 ? Math.round(root.cfg_adhanVolumeDhuhr * 100) : Math.round(adhanVolumeSlider.value * 100); onValueModified: root.cfg_adhanVolumeDhuhr = value / 100.0 } Label { text: "%"; opacity: 0.7 } }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                RowLayout { Layout.fillWidth: true; Label { text: t("Asr:", "العصر:", "İkindi:"); Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } TextField { id: adhanPathAsrField; Layout.fillWidth: true; placeholderText: t("Global file...", "الملف العام...", "Genel dosya...") } Button { text: "..."; onClicked: { root.pendingAdhanPrayerTarget = "Asr"; fileDialog.open(); } } Button { text: "×"; enabled: adhanPathAsrField.text.length > 0; onClicked: adhanPathAsrField.text = "" } }
                RowLayout { Item { Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } ComboBox { currentIndex: Math.max(0, Math.min(4, root.cfg_adhanModeAsr + 1)); onActivated: root.cfg_adhanModeAsr = currentIndex - 1; textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en"); model: [{ ar: "افتراضي", en: "Global", tr: "Genel" }, { ar: "بدون", en: "Off", tr: "Kapalı" }, { ar: "كامل", en: "Full", tr: "Tam" }, { ar: "40 ث", en: "40s", tr: "40sn" }, { ar: "17 ث", en: "17s", tr: "17sn" }] } CheckBox { text: t("Vol", "صوت", "Ses"); checked: root.cfg_adhanVolumeAsr >= 0; onToggled: root.cfg_adhanVolumeAsr = checked ? adhanVolumeSlider.value : -1.0 } SpinBox { enabled: root.cfg_adhanVolumeAsr >= 0; from: 0; to: 100; stepSize: 5; value: root.cfg_adhanVolumeAsr >= 0 ? Math.round(root.cfg_adhanVolumeAsr * 100) : Math.round(adhanVolumeSlider.value * 100); onValueModified: root.cfg_adhanVolumeAsr = value / 100.0 } Label { text: "%"; opacity: 0.7 } }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                RowLayout { Layout.fillWidth: true; Label { text: t("Maghrib:", "المغرب:", "Akşam:"); Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } TextField { id: adhanPathMaghribField; Layout.fillWidth: true; placeholderText: t("Global file...", "الملف العام...", "Genel dosya...") } Button { text: "..."; onClicked: { root.pendingAdhanPrayerTarget = "Maghrib"; fileDialog.open(); } } Button { text: "×"; enabled: adhanPathMaghribField.text.length > 0; onClicked: adhanPathMaghribField.text = "" } }
                RowLayout { Item { Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } ComboBox { currentIndex: Math.max(0, Math.min(4, root.cfg_adhanModeMaghrib + 1)); onActivated: root.cfg_adhanModeMaghrib = currentIndex - 1; textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en"); model: [{ ar: "افتراضي", en: "Global", tr: "Genel" }, { ar: "بدون", en: "Off", tr: "Kapalı" }, { ar: "كامل", en: "Full", tr: "Tam" }, { ar: "40 ث", en: "40s", tr: "40sn" }, { ar: "17 ث", en: "17s", tr: "17sn" }] } CheckBox { text: t("Vol", "صوت", "Ses"); checked: root.cfg_adhanVolumeMaghrib >= 0; onToggled: root.cfg_adhanVolumeMaghrib = checked ? adhanVolumeSlider.value : -1.0 } SpinBox { enabled: root.cfg_adhanVolumeMaghrib >= 0; from: 0; to: 100; stepSize: 5; value: root.cfg_adhanVolumeMaghrib >= 0 ? Math.round(root.cfg_adhanVolumeMaghrib * 100) : Math.round(adhanVolumeSlider.value * 100); onValueModified: root.cfg_adhanVolumeMaghrib = value / 100.0 } Label { text: "%"; opacity: 0.7 } }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                RowLayout { Layout.fillWidth: true; Label { text: t("Isha:", "العشاء:", "Yatsı:"); Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } TextField { id: adhanPathIshaField; Layout.fillWidth: true; placeholderText: t("Global file...", "الملف العام...", "Genel dosya...") } Button { text: "..."; onClicked: { root.pendingAdhanPrayerTarget = "Isha"; fileDialog.open(); } } Button { text: "×"; enabled: adhanPathIshaField.text.length > 0; onClicked: adhanPathIshaField.text = "" } }
                RowLayout { Item { Layout.preferredWidth: Kirigami.Units.gridUnit * 4 } ComboBox { currentIndex: Math.max(0, Math.min(4, root.cfg_adhanModeIsha + 1)); onActivated: root.cfg_adhanModeIsha = currentIndex - 1; textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en"); model: [{ ar: "افتراضي", en: "Global", tr: "Genel" }, { ar: "بدون", en: "Off", tr: "Kapalı" }, { ar: "كامل", en: "Full", tr: "Tam" }, { ar: "40 ث", en: "40s", tr: "40sn" }, { ar: "17 ث", en: "17s", tr: "17sn" }] } CheckBox { text: t("Vol", "صوت", "Ses"); checked: root.cfg_adhanVolumeIsha >= 0; onToggled: root.cfg_adhanVolumeIsha = checked ? adhanVolumeSlider.value : -1.0 } SpinBox { enabled: root.cfg_adhanVolumeIsha >= 0; from: 0; to: 100; stepSize: 5; value: root.cfg_adhanVolumeIsha >= 0 ? Math.round(root.cfg_adhanVolumeIsha * 100) : Math.round(adhanVolumeSlider.value * 100); onValueModified: root.cfg_adhanVolumeIsha = value / 100.0 } Label { text: "%"; opacity: 0.7 } }
            }
        }

        // --- Do Not Disturb ---
        Kirigami.Separator { Kirigami.FormData.label: t("Do Not Disturb", "عدم الإزعاج", "Rahatsız Etmeyin"); Kirigami.FormData.isSection: true }

        ColumnLayout {
            Kirigami.FormData.label: t("Auto-Mute:", "كتم تلقائي:", "Otomatik Susturma:")
            spacing: 2
            CheckBox { id: respectPlasmaDndCheck; text: t("Mute Adhan when Plasma Do Not Disturb is active", "كتم الأذان عند تفعيل وضع عدم الإزعاج في Plasma", "Plasma Rahatsız Etmeyin etkinken ezanı sustur") }
            CheckBox { id: respectAppInhibitionCheck; text: t("Mute Adhan when an app inhibits notifications (fullscreen/screen share)", "كتم الأذان عند كتم التطبيقات للإشعارات (ملء الشاشة/مشاركة الشاشة)", "Uygulama bildirimleri engellerken sustur") }
            CheckBox { id: respectSoundInhibitionCheck; text: t("Mute Adhan when Plasma notification sounds are muted", "كتم الأذان عند كتم أصوات الإشعارات في Plasma", "Bildirim sesleri kapalıyken ezanı sustur") }
            Label {
                text: t("Reads Plasma NotificationManager state only (read-only); never changes system DND.", "يقرأ حالة عدم الإزعاج من Plasma فقط (للقراءة فقط) ولا يغيّر إعدادات النظام.", "Yalnızca Plasma durumunu okur; sistem ayarını değiştirmez.")
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize; opacity: 0.7; wrapMode: Text.WordWrap; Layout.fillWidth: true
            }
            Label {
                visible: respectPlasmaDndCheck.checked || respectAppInhibitionCheck.checked || respectSoundInhibitionCheck.checked
                text: t("Exempt prayers (still play Adhan):", "صلوات مستثناة (يُشغَّل لها الأذان):", "İstisna vakitler:")
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize; opacity: 0.85
            }
            GridLayout {
                visible: respectPlasmaDndCheck.checked || respectAppInhibitionCheck.checked || respectSoundInhibitionCheck.checked
                columns: 3
                CheckBox { id: dndExemptFajrCheck; text: t("Fajr", "الفجر", "İmsak") }
                CheckBox { id: dndExemptDhuhrCheck; text: t("Dhuhr", "الظهر", "Öğle") }
                CheckBox { id: dndExemptAsrCheck; text: t("Asr", "العصر", "İkindi") }
                CheckBox { id: dndExemptMaghribCheck; text: t("Maghrib", "المغرب", "Akşam") }
                CheckBox { id: dndExemptIshaCheck; text: t("Isha", "العشاء", "Yatsı") }
            }
        }
    }
}
