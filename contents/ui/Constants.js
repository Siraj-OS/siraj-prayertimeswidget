.pragma library

// =============================================================================
// CONSTANTS
// =============================================================================

/** All prayer time keys used throughout the widget */
const PRAYER_KEYS = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]

/** Keys for optional extended times (Midnight & Last Third of the night) */
const PRAYER_KEYS_EXTENDED = ["Midnight", "Lastthird"]

/** All prayer keys including extended ones */
const PRAYER_KEYS_ALL = PRAYER_KEYS.concat(PRAYER_KEYS_EXTENDED)

/** Keys for which Adhan is played (prayer times only, not Sunrise/Midnight/Lastthird) */
const PRAYER_KEYS_WITH_ADHAN = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]

/** Prayer key order for computing next prayer (used in highlightActivePrayer) */
const PRAYER_KEYS_CHECK_ORDER = ["Isha", "Maghrib", "Asr", "Dhuhr", "Sunrise", "Fajr"]

/**
 * Single source of truth for calculation methods shared across UI, API requests,
 * and the offline astronomical calculator. Array index matches config ComboBox index
 * and stored Plasmoid.configuration.method value (preserving existing user configs).
 * Parameters verified against https://api.aladhan.com/v1/methods.
 */
const CALCULATION_METHODS = [
    { id: 0,  ar: "الشيعة الاثنا عشرية", en: "Shia Ithna-Ansari", tr: "Şii İsnaaşeriyye", fajrAngle: 16.0, ishaAngle: 14.0, ishaMinutes: null, maghribAngle: 4.0, maghribMinutes: null, midnightMode: "JAFARI", offlineSupported: true },
    { id: 1,  ar: "جامعة العلوم الإسلامية بكراتشي", en: "University of Islamic Sciences, Karachi", tr: "Karaçi İslam İlimleri Üniversitesi", fajrAngle: 18.0, ishaAngle: 18.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 2,  ar: "الجمعية الإسلامية لأمريكا الشمالية", en: "Islamic Society of North America", tr: "Kuzey Amerika İslam Toplumu (ISNA)", fajrAngle: 15.0, ishaAngle: 15.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 3,  ar: "رابطة العالم الإسلامي", en: "Muslim World League", tr: "Dünya İslam Birliği (Rabıta)", fajrAngle: 18.0, ishaAngle: 17.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 4,  ar: "جامعة أم القرى بمكة المكرمة", en: "Umm Al-Qura University, Makkah", tr: "Ümmü'l-Kurâ Üniversitesi, Mekke", fajrAngle: 18.5, ishaAngle: null, ishaMinutes: 90, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 5,  ar: "الهيئة العامة المصرية للمساحة", en: "Egyptian General Authority of Survey", tr: "Mısır Genel Araştırma Kurumu", fajrAngle: 19.5, ishaAngle: 17.5, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 7,  ar: "معهد الجيوفيزياء بجامعة طهران", en: "Institute of Geophysics, University of Tehran", tr: "Tahran Üniversitesi Jeofizik Enstitüsü", fajrAngle: 17.7, ishaAngle: 14.0, ishaMinutes: null, maghribAngle: 4.5, maghribMinutes: null, midnightMode: "JAFARI", offlineSupported: true },
    { id: 8,  ar: "منطقة الخليج", en: "Gulf Region", tr: "Körfez Bölgesi", fajrAngle: 19.5, ishaAngle: null, ishaMinutes: 90, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 9,  ar: "الكويت", en: "Kuwait", tr: "Kuveyt", fajrAngle: 18.0, ishaAngle: 17.5, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 10, ar: "قطر", en: "Qatar", tr: "Katar", fajrAngle: 18.0, ishaAngle: null, ishaMinutes: 90, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 11, ar: "مجلس الشؤون الإسلامية بسنغافورة", en: "Majlis Ugama Islam Singapura, Singapore", tr: "Singapur İslam Meclisi (MUIS)", fajrAngle: 20.0, ishaAngle: 18.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 12, ar: "اتحاد المنظمات الإسلامية بفرنسا", en: "Union Organization islamic de France", tr: "Fransa İslam Kuruluşları Birliği (UOIF)", fajrAngle: 12.0, ishaAngle: 12.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 13, ar: "رئاسة الشؤون الدينية التركية", en: "Diyanet Isleri Baskanligi, Turkey", tr: "Diyanet İşleri Başkanlığı, Türkiye", fajrAngle: 18.0, ishaAngle: 17.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 14, ar: "الإدارة الدينية لمسلمي روسيا", en: "Spiritual Administration of Muslims of Russia", tr: "Rusya Müslümanları Dini İdaresi", fajrAngle: 16.0, ishaAngle: 15.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 21, ar: "المغرب", en: "Morocco", tr: "Fas", fajrAngle: 19.0, ishaAngle: 17.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 16, ar: "دبي", en: "Dubai", tr: "Dubai", fajrAngle: 18.2, ishaAngle: 18.2, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 17, ar: "إدارة التنمية الإسلامية الماليزية", en: "Jabatan Kemajuan Islam Malaysia (JAKIM)", tr: "Malezya İslam Gelişimi Departmanı (JAKIM)", fajrAngle: 20.0, ishaAngle: 18.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 18, ar: "تونس", en: "Tunisia", tr: "Tunus", fajrAngle: 18.0, ishaAngle: 18.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 19, ar: "الجزائر", en: "Algeria", tr: "Cezayir", fajrAngle: 18.0, ishaAngle: 17.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 20, ar: "وزارة الشؤون الدينية في إندونيسيا", en: "Kementerian Agama Republik Indonesia", tr: "Endonezya Din İşleri Bakanlığı", fajrAngle: 20.0, ishaAngle: 18.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: null, midnightMode: "STANDARD", offlineSupported: true },
    { id: 22, ar: "الجماعة الإسلامية في لشبونة (البرتغال)", en: "Comunidade Islamica de Lisboa (Portugal)", tr: "Lizbon İslam Toplumu (Portekiz)", fajrAngle: 18.0, ishaAngle: null, ishaMinutes: 77, maghribAngle: null, maghribMinutes: 3, midnightMode: "STANDARD", offlineSupported: true },
    { id: 23, ar: "وزارة الأوقاف والشؤون والمقدسات الإسلامية الأردنية", en: "Ministry of Awqaf, Jordan", tr: "Ürdün Evkaf Bakanlığı", fajrAngle: 18.0, ishaAngle: 18.0, ishaMinutes: null, maghribAngle: null, maghribMinutes: 5, midnightMode: "STANDARD", offlineSupported: true }
];

/**
 * High-latitude adjustment methods matching AlAdhan latitudeAdjustmentMethod IDs.
 * Index matches the ComboBox index and config value.
 */
const HIGH_LATITUDE_METHODS = [
    { id: 0, ar: "بدون تعديل", en: "None (Strict Angles)", tr: "Ayarlama Yok" },
    { id: 1, ar: "منتصف الليل", en: "Middle of the Night", tr: "Gece Yarısı" },
    { id: 2, ar: "سُبع الليل", en: "One-Seventh of the Night", tr: "Gecenin Yedide Biri" },
    { id: 3, ar: "حسب الزاوية (الافتراضي)", en: "Angle-Based (Default)", tr: "Açı Tabanlı (Varsayılan)" }
];

function configNumber(value, fallback) {
    if (value === undefined || value === null || value === "") return fallback;
    const parsed = Number(value);
    return isNaN(parsed) ? fallback : parsed;
}

function getMethodByIndex(index) {
    const idx = Math.trunc(configNumber(index, 3));
    if (idx < 0 || idx >= CALCULATION_METHODS.length) return null;
    return CALCULATION_METHODS[idx];
}

function getMethodById(methodId) {
    const id = Math.trunc(configNumber(methodId, -1));
    for (let i = 0; i < CALCULATION_METHODS.length; i++) {
        if (CALCULATION_METHODS[i].id === id) return CALCULATION_METHODS[i];
    }
    return null;
}

function getHighLatitudeMethodByIndex(index) {
    const idx = Math.trunc(configNumber(index, 3));
    if (idx < 0 || idx >= HIGH_LATITUDE_METHODS.length) return HIGH_LATITUDE_METHODS[3];
    return HIGH_LATITUDE_METHODS[idx];
}

/**
 * Resolves an Adhan audio path into a playable URL.
 * Empty values and legacy broken paths pointing to contents/ui/contents/audio/Adhan.mp3
 * fall back cleanly to defaultUrl.
 */
function resolveAudioUrl(rawPath, defaultUrl) {
    const cleaned = (rawPath === undefined || rawPath === null) ? "" : String(rawPath).trim();
    if (cleaned === "" || cleaned.indexOf("contents/ui/contents/audio/Adhan.mp3") !== -1) {
        return defaultUrl;
    }
    if (cleaned.startsWith("file://") || cleaned.startsWith("qrc:/") || cleaned.startsWith("http://") || cleaned.startsWith("https://")) {
        return cleaned;
    }
    // Encode path segments safely for local paths containing spaces or Unicode characters.
    const encoded = cleaned.split("/").map(function(part) {
        return encodeURIComponent(part);
    }).join("/");
    return cleaned.startsWith("/") ? ("file://" + encoded) : ("file:///" + encoded);
}

/**
 * Parses comma-separated pre-Adhan minutes into unique positive integers sorted descending.
 */
function parsePreNotificationWindows(rawStr) {
    if (!rawStr || String(rawStr).trim() === "") return [];
    const seen = {};
    const result = [];
    const parts = String(rawStr).split(",");
    for (let i = 0; i < parts.length; i++) {
        const n = parseInt(parts[i].trim(), 10);
        if (!isNaN(n) && n > 0 && !seen[n]) {
            seen[n] = true;
            result.push(n);
        }
    }
    result.sort(function(a, b) { return b - a; });
    return result;
}

/**
 * Formats minutes in natural Arabic singular/dual/plural forms.
 */
function formatArabicMinutes(minutes) {
    const n = Math.max(0, Math.round(Number(minutes) || 0));
    if (n === 1) return "دقيقة واحدة";
    if (n === 2) return "دقيقتان";
    if (n >= 3 && n <= 10) return n + " دقائق";
    return n + " دقيقة";
}

/**
 * Determines which pre-prayer reminders should fire on this tick without bursting
 * missed reminders when the widget starts late or wakes from sleep.
 *
 * Returns { toSend: [{ prayerName, prayerDateKey, targetMinutes, minutesUntil, key }], nextState }.
 */
function evaluatePreNotifications(params) {
    const timings = params.timings || {};
    const nowMs = params.nowMs;
    const windows = parsePreNotificationWindows(params.preNotificationMinutes);
    const notifiedKeys = Object.assign({}, params.notifiedKeys || {});
    const prevRemainingByPrayer = Object.assign({}, params.prevRemainingByPrayer || {});
    const lastCheckMs = params.lastCheckMs || 0;
    const maxNormalGapMs = params.maxNormalGapMs || (2 * 60 * 1000);
    const initialGraceMs = params.initialGraceMs || (60 * 1000);
    const isInitialOrAfterGap = (lastCheckMs <= 0) || (nowMs < lastCheckMs) || ((nowMs - lastCheckMs) > maxNormalGapMs);

    const toSend = [];
    if (windows.length === 0 || !timings.Fajr) {
        return {
            toSend: toSend,
            notifiedKeys: notifiedKeys,
            prevRemainingByPrayer: prevRemainingByPrayer,
            lastCheckMs: nowMs
        };
    }

    const nowDate = new Date(nowMs);
    const formatDateKey = function(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    };
    const parsePrayerDate = function(prayerName, timeStr) {
        if (!timeStr || timeStr === "--:--") return null;
        const parts = String(timeStr).split(":");
        if (parts.length < 2) return null;
        const hh = parseInt(parts[0], 10);
        const mm = parseInt(parts[1], 10);
        if (isNaN(hh) || isNaN(mm)) return null;
        const dt = new Date(nowDate.getFullYear(), nowDate.getMonth(), nowDate.getDate(), hh, mm, 0, 0);
        if (prayerName === "Fajr" && dt.getTime() < nowMs) {
            dt.setDate(dt.getDate() + 1);
        }
        return dt;
    };

    // Prune keys belonging to dates older than today so the persisted map stays tiny.
    const todayKey = formatDateKey(nowDate);
    Object.keys(notifiedKeys).forEach(function(k) {
        const keyDate = k.slice(0, 10);
        if (keyDate.length === 10 && keyDate < todayKey) {
            delete notifiedKeys[k];
        }
    });

    for (let p = 0; p < PRAYER_KEYS_WITH_ADHAN.length; p++) {
        const prayerName = PRAYER_KEYS_WITH_ADHAN[p];
        const prayerDate = parsePrayerDate(prayerName, timings[prayerName]);
        if (!prayerDate) continue;

        const prayerDateKey = formatDateKey(prayerDate);
        const stateKey = prayerDateKey + "|" + prayerName;
        const diffMs = prayerDate.getTime() - nowMs;
        const prevDiffMs = prevRemainingByPrayer[stateKey];

        if (diffMs <= 0) {
            delete prevRemainingByPrayer[stateKey];
            continue;
        }

        const dueCandidates = [];
        for (let w = 0; w < windows.length; w++) {
            const targetMinutes = windows[w];
            const targetMs = targetMinutes * 60 * 1000;
            const notifKey = prayerDateKey + "-" + prayerName + "-" + targetMinutes;

            if (notifiedKeys[notifKey]) continue;

            if (isInitialOrAfterGap || prevDiffMs === undefined) {
                // Skip missed windows; allow only an exact hit within the grace window.
                if (diffMs <= targetMs && diffMs >= (targetMs - initialGraceMs)) {
                    dueCandidates.push({
                        prayerName: prayerName,
                        prayerDateKey: prayerDateKey,
                        targetMinutes: targetMinutes,
                        minutesUntil: Math.max(1, Math.ceil(diffMs / 60000)),
                        key: notifKey
                    });
                } else if (diffMs < (targetMs - initialGraceMs)) {
                    notifiedKeys[notifKey] = true;
                }
            } else {
                // Normal tick: fire when remaining time crosses the target boundary.
                if (prevDiffMs > targetMs && diffMs <= targetMs) {
                    dueCandidates.push({
                        prayerName: prayerName,
                        prayerDateKey: prayerDateKey,
                        targetMinutes: targetMinutes,
                        minutesUntil: Math.max(1, Math.ceil(diffMs / 60000)),
                        key: notifKey
                    });
                }
            }
        }

        if (dueCandidates.length > 0) {
            // If a single tick somehow crossed multiple boundaries, send only the closest one
            // and suppress the older ones so the user never gets duplicate simultaneous alerts.
            dueCandidates.sort(function(a, b) { return a.targetMinutes - b.targetMinutes; });
            const chosen = dueCandidates[0];
            toSend.push(chosen);
            for (let c = 0; c < dueCandidates.length; c++) {
                notifiedKeys[dueCandidates[c].key] = true;
            }
        }

        prevRemainingByPrayer[stateKey] = diffMs;
    }

    // Prune stale prevRemaining entries.
    Object.keys(prevRemainingByPrayer).forEach(function(k) {
        const keyDate = k.slice(0, 10);
        if (keyDate.length === 10 && keyDate < todayKey) {
            delete prevRemainingByPrayer[k];
        }
    });

    return {
        toSend: toSend,
        notifiedKeys: notifiedKeys,
        prevRemainingByPrayer: prevRemainingByPrayer,
        lastCheckMs: nowMs
    };
}

const surahData = [
    ["Al-Fatiha", "الفاتحة", 7], ["Al-Baqarah", "البقرة", 286], ["Al-Imran", "آل عمران", 200], ["An-Nisa", "النساء", 176],
    ["Al-Ma'idah", "المائدة", 120], ["Al-An'am", "الأنعام", 165], ["Al-A'raf", "الأعراف", 206], ["Al-Anfal", "الأنفال", 75],
    ["At-Tawbah", "التوبة", 129], ["Yunus", "يونس", 109], ["Hud", "هود", 123], ["Yusuf", "يوسف", 111],
    ["Ar-Ra'd", "الرعد", 43], ["Ibrahim", "إبراهيم", 52], ["Al-Hijr", "الحجر", 99], ["An-Nahl", "النحل", 128],
    ["Al-Isra", "الإسراء", 111], ["Al-Kahf", "الكهف", 110], ["Maryam", "مريم", 98], ["Ta-Ha", "طه", 135],
    ["Al-Anbiya", "الأنبياء", 112], ["Al-Hajj", "الحج", 78], ["Al-Mu'minun", "المؤمنون", 118], ["An-Nur", "النور", 64],
    ["Al-Furqan", "الفرقان", 77], ["Ash-Shu'ara", "الشعراء", 227], ["An-Naml", "النمل", 93], ["Al-Qasas", "القصص", 88],
    ["Al-Ankabut", "العنكبوت", 69], ["Ar-Rum", "الروم", 60], ["Luqman", "لقمان", 34], ["As-Sajdah", "السجدة", 30],
    ["Al-Ahzab", "الأحزاب", 73], ["Saba", "سبأ", 54], ["Fatir", "فاطر", 45], ["Ya-Sin", "يس", 83],
    ["As-Saffat", "الصافات", 182], ["Sad", "ص", 88], ["Az-Zumar", "الزمر", 75], ["Ghafir", "غافر", 85],
    ["Fussilat", "فصلت", 54], ["Ash-Shura", "الشورى", 53], ["Az-Zukhruf", "الزخرف", 89], ["Ad-Dukhan", "الدخان", 59],
    ["Al-Jathiyah", "الجاثية", 37], ["Al-Ahqaf", "الأحقاف", 35], ["Muhammad", "محمد", 38], ["Al-Fath", "الفتح", 29],
    ["Al-Hujurat", "الحجرات", 18], ["Qaf", "ق", 45], ["Ad-Dhariyat", "الذاريات", 60], ["At-Tur", "الطور", 49],
    ["An-Najm", "النجم", 62], ["Al-Qamar", "القمر", 55], ["Ar-Rahman", "الرحمن", 78], ["Al-Waqi'ah", "الواقعة", 96],
    ["Al-Hadid", "الحديد", 29], ["Al-Mujadila", "المجادلة", 22], ["Al-Hashr", "الحشر", 24], ["Al-Mumtahanah", "الممتحنة", 13],
    ["As-Saff", "الصف", 14], ["Al-Jumu'ah", "الجمعة", 11], ["Al-Munafiqun", "المنافقون", 11], ["At-Taghabun", "التغابن", 18],
    ["At-Talaq", "الطلاق", 12], ["At-Tahrim", "التحريم", 12], ["Al-Mulk", "الملك", 30], ["Al-Qalam", "القلم", 52],
    ["Al-Haqqah", "الحاقة", 52], ["Al-Ma'arij", "المعارج", 44], ["Nuh", "نوح", 28], ["Al-Jinn", "الجن", 28],
    ["Al-Muzzammil", "المزمل", 20], ["Al-Muddaththir", "المدثر", 56], ["Al-Qiyamah", "القيامة", 40], ["Al-Insan", "الإنسان", 31],
    ["Al-Mursalat", "المرسلات", 50], ["An-Naba", "النبأ", 40], ["An-Nazi'at", "النازعات", 46], ["Abasa", "عبس", 42],
    ["At-Takwir", "التكوير", 29], ["Al-Infitar", "الانفطار", 19], ["Al-Mutaffifin", "المطففين", 36], ["Al-Inshiqaq", "الانشقاق", 25],
    ["Al-Buruj", "البروج", 22], ["At-Tariq", "الطارق", 17], ["Al-A'la", "الأعلى", 19], ["Al-Ghashiyah", "الغاشية", 26],
    ["Al-Fajr", "الفجر", 30], ["Al-Balad", "البلد", 20], ["Ash-Shams", "الشمس", 15], ["Al-Layl", "الليل", 21],
    ["Ad-Duha", "الضحى", 11], ["Ash-Sharh", "الشرح", 8], ["At-Tin", "التين", 8], ["Al-Alaq", "العلق", 19],
    ["Al-Qadr", "القدر", 5], ["Al-Bayyinah", "البينة", 8], ["Az-Zalzalah", "الزلزلة", 8], ["Al-Adiyat", "العاديات", 11],
    ["Al-Qari'ah", "القارعة", 11], ["At-Takathur", "التكاثر", 8], ["Al-Asr", "العصر", 3], ["Al-Humazah", "الهمزة", 9],
    ["Al-Fil", "الفيل", 5], ["Quraysh", "قريش", 4], ["Al-Ma'un", "الماعون", 7], ["Al-Kawthar", "الكوثر", 3],
    ["Al-Kafirun", "الكافرون", 6], ["An-Nasr", "النصر", 3], ["Al-Masad", "المسد", 5], ["Al-Ikhlas", "الإخلاص", 4],
    ["Al-Falaq", "الفلق", 5], ["An-Nas", "الناس", 6]
];

const quranReciterIdentifiers = [
    "ar.minshawi", "ar.alafasy", "ar.husary", "ar.abdurrahmaansudais",
    "ar.mahermuaiqly", "ar.shaatree", "ar.abdullahbasfar",
    "ar.abdulbasitmurattal", "ar.hudhaify", "ar.muhammadjibreel",
    "ar.husarymujawwad", "ar.minshawimujawwad", "ar.ahmedajamy"
];

const quranReciterNames = [
    "Minshawi (Murattal)", "Alafasy", "Husary (Murattal)",
    "Abdurrahmaan As-Sudais", "Maher Al Muaiqly", "Abu Bakr Ash-Shaatree",
    "Abdullah Basfar", "Abdulbasit (Murattal)", "Hudhaify", "Muhammad Jibreel",
    "Husary (Mujawwad)", "Minshawi (Mujawwad)", "Ahmed ibn Ali al-Ajamy"
];

const quranReciterNames_ar = [
    "المنشاوي (مرتل)", "العفاسي", "الحصري (مرتل)", "عبد الرحمن السديس",
    "ماهر المعيقلي", "أبو بكر الشاطري", "عبد الله بصفر", "عبد الباسط (مرتل)",
    "الحذيفي", "محمد جبريل",
    "الحصري (مجود)", "المنشاوي (مجود)", "أحمد بن علي العجمي"
];

const quranReciterNames_tr = [
    "Minşavi (Murattal)", "Afasi", "Husari (Murattal)",
    "Abdurrahman es-Sudeys", "Mahir el-Muaykili", "Ebu Bekir eş-Şatri",
    "Abdullah Basfar", "Abdülbasit (Murattal)", "Huzeyfi", "Muhammed Cibril",
    "Husari (Mücevved)", "Minşavi (Mücevved)", "Ahmed el-Acemi"
];

const prayerEmojis = {
    "Fajr": "🕰️",
    "Sunrise": "🌅",
    "Dhuhr": "☀️",
    "Asr": "🌇",
    "Maghrib": "🌆",
    "Isha": "🌙"
};

const everyAyahFolders = {
    "ar.minshawi": "Minshawy_Murattal_128kbps",
    "ar.alafasy": "Alafasy_128kbps",
    "ar.husary": "Husary_128kbps",
    "ar.abdurrahmaansudais": "Abdurrahmaan_As-Sudais_192kbps",
    "ar.mahermuaiqly": "MaherAlMuaiqly128kbps",
    "ar.shaatree": "Abu_Bakr_Ash-Shaatree_128kbps",
    "ar.abdullahbasfar": "Abdullah_Basfar_192kbps",
    "ar.abdulbasitmurattal": "Abdul_Basit_Murattal_192kbps",
    "ar.hudhaify": "Hudhaify_128kbps",
    "ar.muhammadjibreel": "Muhammad_Jibreel_128kbps",
    "ar.husarymujawwad": "Husary_128kbps_Mujawwad",
    "ar.minshawimujawwad": "Minshawy_Mujawwad_192kbps",
    "ar.ahmedajamy": "ahmed_ibn_ali_al_ajamy_128kbps"
};
