import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Constants.js" as Logic
import "PrayerTools.js" as Tools

KCM.SimpleKCM {
    id: root

    readonly property int lang: plasmoid.configuration.languageIndex !== undefined ? plasmoid.configuration.languageIndex : 0
    property bool cfg_forceOfflineMode: false
    property bool cfg_isOfflineFallback: false

    // Location & Calculation aliases
    property alias cfg_useCoordinates: useCoordsCheck.checked
    property alias cfg_city: cityField.text
    property alias cfg_country: countryField.text
    property alias cfg_latitude: latField.text
    property alias cfg_longitude: longField.text
    property alias cfg_method: methodCombo.currentIndex
    property alias cfg_highLatitudeMethod: highLatCombo.currentIndex
    property alias cfg_school: schoolCombo.currentIndex

    // Offsets
    property alias cfg_fajrOffsetMinutes: fajrOffset.value
    property alias cfg_sunriseOffsetMinutes: sunriseOffset.value
    property alias cfg_dhuhrOffsetMinutes: dhuhrOffset.value
    property alias cfg_asrOffsetMinutes: asrOffset.value
    property alias cfg_maghribOffsetMinutes: maghribOffset.value
    property alias cfg_ishaOffsetMinutes: ishaOffset.value
    property alias cfg_hijriOffset: hijriOffsetSpin.value

    // Location profiles
    property string cfg_locationProfilesJson: "[]"
    property string cfg_activeProfileId: ""
    property string cfg_defaultProfileId: ""

    // Defaults
    property var cfg_useCoordinatesDefault
    property var cfg_cityDefault
    property var cfg_countryDefault
    property var cfg_latitudeDefault
    property var cfg_longitudeDefault
    property var cfg_methodDefault
    property var cfg_highLatitudeMethodDefault
    property var cfg_schoolDefault
    property var cfg_fajrOffsetMinutesDefault
    property var cfg_sunriseOffsetMinutesDefault
    property var cfg_dhuhrOffsetMinutesDefault
    property var cfg_asrOffsetMinutesDefault
    property var cfg_maghribOffsetMinutesDefault
    property var cfg_ishaOffsetMinutesDefault
    property var cfg_hijriOffsetDefault
    property var cfg_locationProfilesJsonDefault
    property var cfg_activeProfileIdDefault
    property var cfg_defaultProfileIdDefault
    property var cfg_forceOfflineModeDefault
    property var cfg_isOfflineFallbackDefault

    // City search state (network-only, triggered explicitly by user)
    property var searchResults: []
    property bool isSearching: false
    property string searchStatusText: ""
    property string searchSourceBadge: "" // "network" | "saved" | ""

    readonly property var profilesList: Tools.parseLocationProfiles(root.cfg_locationProfilesJson)

    function t(enText, arText, trText) {
        if (root.lang === 1) return arText;
        if (root.lang === 2) return trText;
        return enText;
    }

    function autoSelectMethod(countryCode, countryName) {
        methodCombo.currentIndex = Tools.getMethodIndexForLocation(countryCode, countryName);
    }

    function runCitySearch() {
        const q = citySearchField.text.trim();
        if (q.length < 2) {
            root.searchResults = [];
            root.searchStatusText = t("Enter at least 2 characters.", "اكتب حرفين على الأقل.", "En az 2 karakter girin.");
            root.searchSourceBadge = "";
            return;
        }
        if (plasmoid.configuration.forceOfflineMode) {
            root.searchResults = [];
            root.searchStatusText = t("City search requires internet (disabled in Force Offline Mode).", "البحث عن مدينة يتطلب اتصالاً بالإنترنت.", "Şehir arama internet gerektirir.");
            root.searchSourceBadge = "";
            return;
        }

        root.isSearching = true;
        root.searchStatusText = t("Searching...", "جارٍ البحث...", "Aranıyor...");
        root.searchSourceBadge = "";
        const apiLang = root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en");
        const xhr = new XMLHttpRequest();
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?name=" + encodeURIComponent(q) + "&count=6&language=" + apiLang + "&format=json", true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4) {
                root.isSearching = false;
                if (xhr.status === 200) {
                    try {
                        const data = JSON.parse(xhr.responseText);
                        const list = (data && Array.isArray(data.results)) ? data.results : [];
                        root.searchResults = list;
                        root.searchSourceBadge = "network";
                        root.searchStatusText = list.length > 0
                            ? t("Results from Open-Meteo (network)", "نتائج من الإنترنت (Open-Meteo)", "Çevrimiçi sonuçlar (Open-Meteo)")
                            : t("No matching cities found.", "لم يتم العثور على مدن مطابقة.", "Eşleşen şehir bulunamadı.");
                    } catch (e) {
                        root.searchResults = [];
                        root.searchStatusText = t("Could not parse search response.", "تعذر قراءة نتائج البحث.", "Arama yanıtı okunamadı.");
                    }
                } else {
                    root.searchResults = [];
                    root.searchStatusText = t("Search failed (offline or server error). Enter coordinates manually below.", "فشل البحث (انقطع الاتصال). يمكنك إدخال الإحداثيات يدوياً.", "Arama başarısız. Koordinatları elle girin.");
                }
            }
        };
        xhr.send();
    }

    function lookupCityFromCoords() {
        const lat = latField.text.trim();
        const lon = longField.text.trim();
        if (!lat || !lon || plasmoid.configuration.forceOfflineMode) return;
        const xhr = new XMLHttpRequest();
        xhr.open("GET", "https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=" + encodeURIComponent(lat) + "&longitude=" + encodeURIComponent(lon) + "&localityLanguage=" + (root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en")), true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4 && xhr.status === 200) {
                try {
                    const data = JSON.parse(xhr.responseText);
                    if (data.city || data.locality) cityField.text = data.city || data.locality;
                    if (data.countryName) countryField.text = data.countryName;
                    root.autoSelectMethod(data.countryCode || "", data.countryName || "");
                    root.searchSourceBadge = "network";
                    root.searchStatusText = t("City name updated from coordinates (network).", "تم تحديث اسم المدينة من الإحداثيات (شبكة).", "Şehir adı koordinatlardan güncellendi.");
                } catch (e) {
                    console.log("Reverse geocode error:", e.toString());
                }
            }
        };
        xhr.send();
    }

    function saveCurrentAsProfile() {
        const name = newProfileNameField.text.trim() || cityField.text.trim() || t("Location", "موقع", "Konum");
        const id = "loc_" + Date.now();
        const next = root.profilesList.slice();
        next.push({
            id: id,
            name: name,
            city: cityField.text.trim(),
            country: countryField.text.trim(),
            useCoordinates: useCoordsCheck.checked,
            latitude: latField.text.trim(),
            longitude: longField.text.trim(),
            method: methodCombo.currentIndex,
            school: schoolCombo.currentIndex,
            highLatitudeMethod: highLatCombo.currentIndex
        });
        root.cfg_locationProfilesJson = JSON.stringify(next);
        root.cfg_activeProfileId = id;
        newProfileNameField.text = "";
        root.searchSourceBadge = "saved";
        root.searchStatusText = t("Profile saved locally.", "تم حفظ الموقع محلياً.", "Konum yerel olarak kaydedildi.");
    }

    function loadProfile(profile) {
        if (!profile) return;
        root.cfg_activeProfileId = profile.id;
        cityField.text = profile.city || "";
        countryField.text = profile.country || "";
        useCoordsCheck.checked = profile.useCoordinates === true;
        latField.text = profile.latitude || "";
        longField.text = profile.longitude || "";
        methodCombo.currentIndex = profile.method;
        schoolCombo.currentIndex = profile.school;
        highLatCombo.currentIndex = profile.highLatitudeMethod;
        root.searchSourceBadge = "saved";
        root.searchStatusText = t("Loaded saved profile: ", "تم تحميل الموقع المحفوظ: ", "Kayıtlı konum yüklendi: ") + profile.name;
    }

    function deleteProfile(profileId) {
        const next = root.profilesList.filter(function(p) { return p.id !== profileId; });
        root.cfg_locationProfilesJson = JSON.stringify(next);
        if (root.cfg_activeProfileId === profileId) root.cfg_activeProfileId = "";
        if (root.cfg_defaultProfileId === profileId) root.cfg_defaultProfileId = "";
    }

    Component.onCompleted: {
        root.cfg_forceOfflineMode = plasmoid.configuration.forceOfflineMode === true;
        root.cfg_isOfflineFallback = plasmoid.configuration.isOfflineFallback === true;
    }

    Kirigami.FormLayout {
        LayoutMirroring.enabled: root.lang === 1
        LayoutMirroring.childrenInherit: true

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: root.cfg_isOfflineFallback && !root.cfg_forceOfflineMode
            type: Kirigami.MessageType.Warning
            text: t("Offline fallback active. Enter coordinates below for accurate local calculation, or reconnect.", "وضع عدم الاتصال الاحتياطي مفعّل. أدخل الإحداثيات لحساب المواقيت محلياً بدقة.", "Çevrimdışı yedek etkin. Yerel hesap için koordinat girin.")
        }

        // --- Saved Profiles ---
        Kirigami.Separator { Kirigami.FormData.label: t("Saved Locations", "المواقع المحفوظة", "Kayıtlı Konumlar"); Kirigami.FormData.isSection: true }

        ColumnLayout {
            Kirigami.FormData.label: t("Profiles:", "الملفات:", "Profiller:")
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                TextField {
                    id: newProfileNameField
                    Layout.fillWidth: true
                    placeholderText: t("Profile name (e.g. Home, Work, Travel)", "اسم الموقع (مثال: المنزل، العمل، سفر)", "Profil adı (ör. Ev, İş)")
                }
                Button {
                    text: t("Save Current", "حفظ الحالي", "Mevcut Kaydet")
                    icon.name: "list-add"
                    onClicked: root.saveCurrentAsProfile()
                }
            }

            Repeater {
                model: root.profilesList
                delegate: RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Label {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.weight: modelData.id === root.cfg_activeProfileId ? Font.Bold : Font.Normal
                        text: (modelData.id === root.cfg_activeProfileId ? "✓ " : "")
                            + modelData.name
                            + (modelData.id === root.cfg_defaultProfileId ? t(" (Default)", " (افتراضي)", " (Varsayılan)") : "")
                    }
                    Button {
                        text: t("Use", "تفعيل", "Kullan")
                        onClicked: root.loadProfile(modelData)
                    }
                    Button {
                        text: modelData.id === root.cfg_defaultProfileId ? t("Unset", "إلغاء", "Kaldır") : t("Startup", "بدء", "Başlangıç")
                        onClicked: root.cfg_defaultProfileId = (modelData.id === root.cfg_defaultProfileId ? "" : modelData.id)
                    }
                    Button {
                        icon.name: "edit-delete"
                        onClicked: root.deleteProfile(modelData.id)
                    }
                }
            }
        }

        // --- City Search ---
        Kirigami.Separator { Kirigami.FormData.label: t("City Search (Online)", "البحث عن مدينة (إنترنت)", "Şehir Arama (Çevrimiçi)"); Kirigami.FormData.isSection: true }

        ColumnLayout {
            Kirigami.FormData.label: t("Search City:", "بحث:", "Şehir Ara:")
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                TextField {
                    id: citySearchField
                    Layout.fillWidth: true
                    placeholderText: t("Type a city name (e.g. Cairo, Istanbul, London)", "اكتب اسم المدينة (مثال: القاهرة، الرياض، إسطنبول)", "Şehir adı yazın")
                    enabled: !plasmoid.configuration.forceOfflineMode
                    onAccepted: root.runCitySearch()
                }
                Button {
                    text: t("Search", "بحث", "Ara")
                    icon.name: "system-search"
                    enabled: !plasmoid.configuration.forceOfflineMode && !root.isSearching
                    onClicked: root.runCitySearch()
                }
            }

            Label {
                visible: root.searchStatusText !== ""
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                opacity: 0.78
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                text: (root.searchSourceBadge === "network" ? "[🌐] " : (root.searchSourceBadge === "saved" ? "[💾] " : "")) + root.searchStatusText
            }

            Repeater {
                model: root.searchResults
                delegate: Button {
                    Layout.fillWidth: true
                    text: modelData.name + (modelData.admin1 ? (", " + modelData.admin1) : "") + (modelData.country ? (" — " + modelData.country) : "") + " (" + Number(modelData.latitude).toFixed(2) + ", " + Number(modelData.longitude).toFixed(2) + ")"
                    onClicked: {
                        cityField.text = modelData.name || "";
                        countryField.text = modelData.country || "";
                        latField.text = String(modelData.latitude);
                        longField.text = String(modelData.longitude);
                        useCoordsCheck.checked = true;
                        root.autoSelectMethod(modelData.country_code || "", modelData.country || "");
                        root.searchResults = [];
                        root.searchSourceBadge = "network";
                        root.searchStatusText = t("Selected: ", "تم اختيار: ", "Seçildi: ") + modelData.name;
                    }
                }
            }
        }

        // --- Manual Location ---
        Kirigami.Separator { Kirigami.FormData.label: t("Location", "الموقع اليدوي", "Konum"); Kirigami.FormData.isSection: true }

        CheckBox {
            id: useCoordsCheck
            text: t("Use Exact Coordinates (Recommended / Offline-ready)", "استخدام الإحداثيات الدقيقة (موصى به / يعمل أوفلاين)", "Hassas Koordinatları Kullan (Önerilen)")
            Kirigami.FormData.label: t("Mode:", "طريقة التحديد:", "Yöntem:")
            enabled: !root.cfg_isOfflineFallback && !plasmoid.configuration.forceOfflineMode
        }

        RowLayout {
            visible: useCoordsCheck.checked || plasmoid.configuration.forceOfflineMode
            Kirigami.FormData.label: t("Coordinates:", "الإحداثيات:", "Koordinatlar:")
            TextField {
                id: latField
                placeholderText: t("Latitude", "خط العرض", "Enlem")
                validator: DoubleValidator { bottom: -90.0; top: 90.0; decimals: 15 }
            }
            TextField {
                id: longField
                placeholderText: t("Longitude", "خط الطول", "Boylam")
                validator: DoubleValidator { bottom: -180.0; top: 180.0; decimals: 15 }
            }
            Button {
                text: t("Get Name", "جلب الاسم", "Adı Bul")
                enabled: !plasmoid.configuration.forceOfflineMode && latField.text.length > 0 && longField.text.length > 0
                onClicked: root.lookupCityFromCoords()
            }
        }

        TextField {
            id: cityField
            visible: !useCoordsCheck.checked && !plasmoid.configuration.forceOfflineMode
            Kirigami.FormData.label: t("City:", "المدينة:", "Şehir:")
            placeholderText: t("e.g. Cairo", "مثال: القاهرة", "Örn: İstanbul")
        }
        TextField {
            id: countryField
            visible: !useCoordsCheck.checked && !plasmoid.configuration.forceOfflineMode
            Kirigami.FormData.label: t("Country:", "الدولة:", "Ülke:")
            placeholderText: t("e.g. Egypt", "مثال: مصر", "Örn: Türkiye")
            onEditingFinished: root.autoSelectMethod("", text)
        }

        Button {
            text: t("Auto-Detect Location (IP)", "اكتشاف الموقع تلقائياً (IP)", "Konumu Otomatik Bul (IP)")
            icon.name: "find-location"
            enabled: !root.cfg_isOfflineFallback && !plasmoid.configuration.forceOfflineMode
            Kirigami.FormData.label: ""
            onClicked: {
                const xhr = new XMLHttpRequest();
                xhr.open("GET", "https://freeipapi.com/api/json", true);
                xhr.onreadystatechange = function() {
                    if (xhr.readyState === 4 && xhr.status === 200) {
                        try {
                            const data = JSON.parse(xhr.responseText);
                            cityField.text = data.cityName || "";
                            countryField.text = data.countryName || "";
                            root.autoSelectMethod(data.countryCode || "", data.countryName || "");
                            if (data.latitude && data.longitude) {
                                latField.text = data.latitude.toString();
                                longField.text = data.longitude.toString();
                                useCoordsCheck.checked = true;
                            }
                            root.searchSourceBadge = "network";
                            root.searchStatusText = t("Location detected via IP (network).", "تم اكتشاف الموقع عبر الإنترنت.", "Konum IP ile bulundu.");
                        } catch (e) {
                            console.log("IP detect error:", e.toString());
                        }
                    }
                };
                xhr.send();
            }
        }

        // --- Calculation Parameters ---
        Kirigami.Separator { Kirigami.FormData.label: t("Calculation", "طريقة الحساب", "Hesaplama"); Kirigami.FormData.isSection: true }

        ComboBox {
            id: methodCombo
            Kirigami.FormData.label: t("Method:", "طريقة الحساب:", "Yöntem:")
            textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en")
            model: Logic.CALCULATION_METHODS
        }
        ComboBox {
            id: highLatCombo
            Kirigami.FormData.label: t("High Latitude Rule:", "قاعدة خطوط العرض العليا:", "Yüksek Enlem Kuralı:")
            textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en")
            model: Logic.HIGH_LATITUDE_METHODS
        }
        ComboBox {
            id: schoolCombo
            Kirigami.FormData.label: t("School (Asr):", "المذهب الفقهي (العصر):", "Mezhep (İkindi):")
            textRole: root.lang === 1 ? "ar" : (root.lang === 2 ? "tr" : "en")
            model: [
                { ar: "الشافعي / الحنبلي / المالكي (القياسي)", en: "Shafi (Standard)", tr: "Şafi / Hanbeli / Maliki (Standart)" },
                { ar: "الحنفي", en: "Hanafi", tr: "Hanefi" }
            ]
        }

        // --- Manual Offsets ---
        Kirigami.Separator { Kirigami.FormData.label: t("Manual Adjustments", "التعديلات اليدوية", "Vakit Düzeltmeleri"); Kirigami.FormData.isSection: true }

        GridLayout {
            columns: 4
            rowSpacing: Kirigami.Units.smallSpacing
            columnSpacing: Kirigami.Units.largeSpacing
            Kirigami.FormData.label: t("Minutes (+/-):", "الدقائق (+/-):", "Dakika (+/-):")

            Label { text: t("Fajr:", "الفجر:", "İmsak:") }
            SpinBox { id: fajrOffset; from: -60; to: 60; editable: true }
            Label { text: t("Sunrise:", "الشروق:", "Güneş:") }
            SpinBox { id: sunriseOffset; from: -60; to: 60; editable: true }
            Label { text: t("Dhuhr:", "الظهر:", "Öğle:") }
            SpinBox { id: dhuhrOffset; from: -60; to: 60; editable: true }
            Label { text: t("Asr:", "العصر:", "İkindi:") }
            SpinBox { id: asrOffset; from: -60; to: 60; editable: true }
            Label { text: t("Maghrib:", "المغرب:", "Akşam:") }
            SpinBox { id: maghribOffset; from: -60; to: 60; editable: true }
            Label { text: t("Isha:", "العشاء:", "Yatsı:") }
            SpinBox { id: ishaOffset; from: -60; to: 60; editable: true }
        }

        RowLayout {
            Kirigami.FormData.label: t("Hijri Date Offset:", "تعديل التاريخ الهجري:", "Hicri Tarih Düzeltmesi:")
            SpinBox { id: hijriOffsetSpin; from: -5; to: 5; editable: true }
            Label { text: t("days", "أيام", "gün") }
        }
    }
}
