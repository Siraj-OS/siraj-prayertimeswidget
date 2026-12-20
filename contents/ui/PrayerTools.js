.pragma library

// Pure logic helpers for Phase 2 features:
// - 5.1 Qibla bearing & great-circle distance to the Kaaba
// - 5.2 Countdown formatting with optional seconds
// - 5.3 Monthly schedule generation & RFC 5545 iCalendar (.ics) export + UTF-8 Base64
// - 5.4 Multi-location profiles & isolated cache keys
// - 5.5 Country code -> calculation method index mapping

const KAABA_LAT = 21.422487;
const KAABA_LNG = 39.826206;
const EARTH_RADIUS_KM = 6371.0088;

function toRad(deg) { return (deg * Math.PI) / 180.0; }
function toDeg(rad) { return (rad * 180.0) / Math.PI; }

// =============================================================================
// 5.1 QIBLA BEARING & DISTANCE
// =============================================================================

function getCardinalDirection(deg) {
    const dirs = [
        { ar: "شمال", en: "N", tr: "K" },
        { ar: "شمال شرق", en: "NE", tr: "KD" },
        { ar: "شرق", en: "E", tr: "D" },
        { ar: "جنوب شرق", en: "SE", tr: "GD" },
        { ar: "جنوب", en: "S", tr: "G" },
        { ar: "جنوب غرب", en: "SW", tr: "GB" },
        { ar: "غرب", en: "W", tr: "B" },
        { ar: "شمال غرب", en: "NW", tr: "KB" }
    ];
    const normalized = ((deg % 360) + 360) % 360;
    const idx = Math.round(normalized / 45) % 8;
    return dirs[idx];
}

function computeQibla(latVal, lngVal) {
    const latStr = (latVal === undefined || latVal === null) ? "" : String(latVal).trim();
    const lngStr = (lngVal === undefined || lngVal === null) ? "" : String(lngVal).trim();
    if (latStr === "" || lngStr === "") {
        return { valid: false, reason: "missing" };
    }
    const lat = Number(latStr);
    const lng = Number(lngStr);
    if (isNaN(lat) || isNaN(lng) || lat < -90 || lat > 90 || lng < -180 || lng > 180) {
        return { valid: false, reason: "invalid" };
    }

    const phi1 = toRad(lat);
    const phi2 = toRad(KAABA_LAT);
    const dLambda = toRad(KAABA_LNG - lng);
    const dPhi = toRad(KAABA_LAT - lat);

    // Haversine distance
    const sinHalfDPhi = Math.sin(dPhi / 2.0);
    const sinHalfDLam = Math.sin(dLambda / 2.0);
    const a = sinHalfDPhi * sinHalfDPhi + Math.cos(phi1) * Math.cos(phi2) * sinHalfDLam * sinHalfDLam;
    const c = 2.0 * Math.atan2(Math.sqrt(Math.min(1, a)), Math.sqrt(Math.max(0, 1 - a)));
    const distanceKm = EARTH_RADIUS_KM * c;

    if (distanceKm < 0.05) {
        return { valid: true, bearingDeg: 0, distanceKm: distanceKm, atKaaba: true, cardinal: { ar: "في الحرم", en: "Kaaba", tr: "Kâbe" } };
    }

    // Initial great-circle bearing (clockwise from geographic North)
    const y = Math.sin(dLambda) * Math.cos(phi2);
    const x = Math.cos(phi1) * Math.sin(phi2) - Math.sin(phi1) * Math.cos(phi2) * Math.cos(dLambda);
    const bearingDeg = ((toDeg(Math.atan2(y, x)) % 360) + 360) % 360;

    return {
        valid: true,
        atKaaba: false,
        bearingDeg: bearingDeg,
        distanceKm: distanceKm,
        cardinal: getCardinalDirection(bearingDeg)
    };
}

// =============================================================================
// 5.2 COUNTDOWN SECONDS FORMATTING
// =============================================================================

/**
 * mode: 0 = Off (HH:MM), 1 = Last minute only (HH:MM:SS when <= 60s), 2 = Always HH:MM:SS
 */
function formatCountdownText(diffMs, secondsMode) {
    if (diffMs <= 0) return { text: "00:00", showSeconds: false };
    const mode = Math.trunc(Number(secondsMode) || 0);
    const totalSeconds = Math.floor(diffMs / 1000);
    const showSeconds = (mode === 2) || (mode === 1 && diffMs <= 60000);

    if (showSeconds) {
        const hours = Math.floor(totalSeconds / 3600);
        const mins = Math.floor((totalSeconds % 3600) / 60);
        const secs = totalSeconds % 60;
        return {
            text: String(hours).padStart(2, "0") + ":" + String(mins).padStart(2, "0") + ":" + String(secs).padStart(2, "0"),
            showSeconds: true
        };
    }

    const totalMinutes = Math.floor(totalSeconds / 60);
    const hours = Math.floor(totalMinutes / 60);
    const mins = totalMinutes % 60;
    return {
        text: String(hours).padStart(2, "0") + ":" + String(mins).padStart(2, "0"),
        showSeconds: false
    };
}

// =============================================================================
// 5.3 MONTHLY SCHEDULE & iCALENDAR (.ics) EXPORT
// =============================================================================

function applyMinuteOffset(timeStrHHMM, offsetMins) {
    if (!timeStrHHMM || timeStrHHMM === "--:--") return "--:--";
    const off = Math.trunc(Number(offsetMins) || 0);
    if (off === 0) return timeStrHHMM;
    const parts = String(timeStrHHMM).split(":");
    if (parts.length < 2) return timeStrHHMM;
    const h = parseInt(parts[0], 10);
    const m = parseInt(parts[1], 10);
    if (isNaN(h) || isNaN(m)) return timeStrHHMM;
    const total = (((h * 60) + m + off) % 1440 + 1440) % 1440;
    return String(Math.floor(total / 60)).padStart(2, "0") + ":" + String(total % 60).padStart(2, "0");
}

function formatDateKey(dateObj) {
    return dateObj.getFullYear() + "-" + String(dateObj.getMonth() + 1).padStart(2, "0") + "-" + String(dateObj.getDate()).padStart(2, "0");
}

function buildMonthSchedule(params) {
    const year = Math.trunc(params.year);
    const monthIndex = Math.trunc(params.monthIndex); // 0..11
    const daysInMonth = new Date(year, monthIndex + 1, 0).getDate();
    const todayKey = formatDateKey(params.todayDate || new Date());
    const offsets = params.offsets || {};
    const hijriOffset = Math.trunc(Number(params.hijriOffset) || 0);
    const cacheMap = params.locationCache || {};
    const lat = Number(params.lat);
    const lng = Number(params.lng);
    const methodSpec = params.methodSpec;
    const school = Math.trunc(Number(params.school) || 0);
    const highLatMethod = (params.highLatitudeMethod === undefined || params.highLatitudeMethod === null) ? 3 : Math.trunc(Number(params.highLatitudeMethod));
    const forceOffline = params.forceOffline === true;
    const calcFn = params.calcGetTimes;
    const hijriFn = params.calcGetHijriDate;
    const applyHijriOffsetFn = params.calcApplyHijriOffset;
    const keys = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"];

    const cacheHijriLookup = function(d) {
        const entry = cacheMap[formatDateKey(d)];
        return (entry && entry.hijri) ? entry.hijri : null;
    };

    const rows = [];
    for (let day = 1; day <= daysInMonth; day++) {
        const dateObj = new Date(year, monthIndex, day, 12, 0, 0, 0);
        const dateKey = formatDateKey(dateObj);
        const cachedEntry = (!forceOffline && cacheMap[dateKey]) ? cacheMap[dateKey] : null;
        const tzOffsetHours = -dateObj.getTimezoneOffset() / 60.0;

        let rawTimings = null;
        let highLatWarning = false;
        let usedCache = false;
        if (cachedEntry && cachedEntry.timings && cachedEntry.timings.Fajr) {
            rawTimings = cachedEntry.timings;
            usedCache = true;
        } else if (typeof calcFn === "function" && !isNaN(lat) && !isNaN(lng) && methodSpec) {
            const computed = calcFn(dateObj, lat, lng, tzOffsetHours, methodSpec, school, highLatMethod);
            highLatWarning = !!(computed.meta && computed.meta.highLatitudeWarning);
            rawTimings = computed;
        } else {
            rawTimings = {};
        }

        const timings = {};
        for (let k = 0; k < keys.length; k++) {
            const key = keys[k];
            timings[key] = rawTimings[key] ? applyMinuteOffset(rawTimings[key], offsets[key] || 0) : "--:--";
        }

        let hijri = null;
        if (cachedEntry && cachedEntry.hijri && typeof applyHijriOffsetFn === "function") {
            hijri = applyHijriOffsetFn(cachedEntry.hijri, dateObj, hijriOffset, cacheHijriLookup);
        } else if (typeof hijriFn === "function") {
            hijri = hijriFn(dateObj, hijriOffset);
        }

        const hDay = hijri ? hijri.day : 0;
        const hMonth = hijri ? hijri.month : 0;

        rows.push({
            day: day,
            dateObj: dateObj,
            dateKey: dateKey,
            weekday: dateObj.getDay(),
            timings: timings,
            hijri: hijri,
            isToday: dateKey === todayKey,
            isFriday: dateObj.getDay() === 5,
            isRamadan: hMonth === 9,
            isWhiteDay: (hDay === 13 || hDay === 14 || hDay === 15),
            isEid: (hMonth === 10 && hDay === 1) || (hMonth === 12 && hDay === 10),
            highLatWarning: highLatWarning,
            source: usedCache ? "cache" : "offline"
        });
    }
    return rows;
}

function escapeIcsText(text) {
    return String(text || "")
        .replace(/\\/g, "\\\\")
        .replace(/\r?\n/g, "\\n")
        .replace(/;/g, "\\;")
        .replace(/,/g, "\\,");
}

function formatIcsUtc(dateObj) {
    return dateObj.getUTCFullYear()
        + String(dateObj.getUTCMonth() + 1).padStart(2, "0")
        + String(dateObj.getUTCDate()).padStart(2, "0")
        + "T"
        + String(dateObj.getUTCHours()).padStart(2, "0")
        + String(dateObj.getUTCMinutes()).padStart(2, "0")
        + String(dateObj.getUTCSeconds()).padStart(2, "0")
        + "Z";
}

function generateIcsCalendar(params) {
    const rows = params.rows || [];
    const prayerNameFn = params.prayerNameFn || function(k) { return k; };
    const locationLabel = String(params.locationLabel || "").trim();
    const durationMinutes = Math.max(0, Math.min(180, Math.trunc(Number(params.durationMinutes !== undefined ? params.durationMinutes : 15))));
    const includeSunrise = params.includeSunrise === true;
    const includeIqamah = params.includeIqamah === true;
    const iqamahMinutes = params.iqamahMinutes || {};
    const iqamahLabel = params.iqamahLabel || "Iqamah";
    const stamp = formatIcsUtc(params.nowDate || new Date());
    const keys = includeSunrise
        ? ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
        : ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"];
    const adhanSet = { Fajr: true, Dhuhr: true, Asr: true, Maghrib: true, Isha: true };

    const lines = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//Siraj//Salaat Prayer Times//EN",
        "CALSCALE:GREGORIAN",
        "METHOD:PUBLISH",
        "X-WR-CALNAME:" + escapeIcsText(locationLabel ? ("Prayer Times - " + locationLabel) : "Prayer Times")
    ];

    const addEvent = function(uid, summary, startDate, durMins, description) {
        const endDate = new Date(startDate.getTime() + (durMins * 60000));
        lines.push("BEGIN:VEVENT");
        lines.push("UID:" + uid);
        lines.push("DTSTAMP:" + stamp);
        lines.push("DTSTART:" + formatIcsUtc(startDate));
        lines.push("DTEND:" + formatIcsUtc(endDate));
        lines.push("SUMMARY:" + escapeIcsText(summary));
        if (locationLabel) lines.push("LOCATION:" + escapeIcsText(locationLabel));
        if (description) lines.push("DESCRIPTION:" + escapeIcsText(description));
        lines.push("END:VEVENT");
    };

    for (let i = 0; i < rows.length; i++) {
        const row = rows[i];
        const y = row.dateObj.getFullYear();
        const m = row.dateObj.getMonth();
        const d = row.dateObj.getDate();
        for (let k = 0; k < keys.length; k++) {
            const pKey = keys[k];
            const tStr = row.timings[pKey];
            if (!tStr || tStr === "--:--") continue;
            const parts = String(tStr).split(":");
            if (parts.length < 2) continue;
            const hh = parseInt(parts[0], 10);
            const mm = parseInt(parts[1], 10);
            if (isNaN(hh) || isNaN(mm)) continue;

            const startDate = new Date(y, m, d, hh, mm, 0, 0);
            const pName = prayerNameFn(pKey, row.isFriday);
            const eventDur = (pKey === "Sunrise") ? Math.min(durationMinutes, 5) : durationMinutes;
            addEvent(
                row.dateKey + "-" + pKey.toLowerCase() + "@siraj-prayertimes",
                pName,
                startDate,
                eventDur,
                row.hijri ? (row.hijri.day + "/" + row.hijri.month + "/" + row.hijri.year + " AH") : ""
            );

            if (includeIqamah && adhanSet[pKey]) {
                const iqMins = Math.max(0, Math.trunc(Number(iqamahMinutes[pKey]) || 0));
                const iqStart = new Date(startDate.getTime() + (iqMins * 60000));
                addEvent(
                    row.dateKey + "-" + pKey.toLowerCase() + "-iqamah@siraj-prayertimes",
                    iqamahLabel + " - " + pName,
                    iqStart,
                    Math.max(5, Math.min(durationMinutes, 15)),
                    ""
                );
            }
        }
    }

    lines.push("END:VCALENDAR");
    return lines.join("\r\n") + "\r\n";
}

/**
 * Pure JS UTF-8 safe Base64 encoder (no reliance on btoa, handles Arabic/Unicode paths & text).
 */
function utf8ToBase64(str) {
    const alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    const s = String(str || "");
    const bytes = [];
    for (let i = 0; i < s.length; i++) {
        let code = s.charCodeAt(i);
        if (code < 0x80) {
            bytes.push(code);
        } else if (code < 0x800) {
            bytes.push(0xc0 | (code >> 6), 0x80 | (code & 0x3f));
        } else if (code >= 0xd800 && code <= 0xdbff && i + 1 < s.length) {
            const next = s.charCodeAt(++i);
            const cp = 0x10000 + (((code & 0x3ff) << 10) | (next & 0x3ff));
            bytes.push(
                0xf0 | (cp >> 18),
                0x80 | ((cp >> 12) & 0x3f),
                0x80 | ((cp >> 6) & 0x3f),
                0x80 | (cp & 0x3f)
            );
        } else {
            bytes.push(0xe0 | (code >> 12), 0x80 | ((code >> 6) & 0x3f), 0x80 | (code & 0x3f));
        }
    }

    let out = "";
    for (let j = 0; j < bytes.length; j += 3) {
        const b1 = bytes[j];
        const hasB2 = (j + 1) < bytes.length;
        const hasB3 = (j + 2) < bytes.length;
        const b2 = hasB2 ? bytes[j + 1] : 0;
        const b3 = hasB3 ? bytes[j + 2] : 0;

        out += alphabet[(b1 >> 2) & 0x3f];
        out += alphabet[((b1 & 0x03) << 4) | ((b2 >> 4) & 0x0f)];
        out += hasB2 ? alphabet[((b2 & 0x0f) << 2) | ((b3 >> 6) & 0x03)] : "=";
        out += hasB3 ? alphabet[b3 & 0x3f] : "=";
    }
    return out;
}

// =============================================================================
// 5.4 MULTI-LOCATION PROFILES & PER-LOCATION CACHE KEY
// =============================================================================

function parseLocationProfiles(jsonStr) {
    if (!jsonStr) return [];
    try {
        const arr = JSON.parse(String(jsonStr));
        if (!Array.isArray(arr)) return [];
        const clean = [];
        for (let i = 0; i < arr.length; i++) {
            const p = arr[i];
            if (!p || typeof p !== "object" || !p.id || !p.name) continue;
            clean.push({
                id: String(p.id),
                name: String(p.name),
                city: p.city ? String(p.city) : "",
                country: p.country ? String(p.country) : "",
                useCoordinates: p.useCoordinates === true,
                latitude: (p.latitude !== undefined && p.latitude !== null) ? String(p.latitude) : "",
                longitude: (p.longitude !== undefined && p.longitude !== null) ? String(p.longitude) : "",
                method: (p.method !== undefined && p.method !== null && !isNaN(Number(p.method))) ? Math.trunc(Number(p.method)) : 3,
                school: (p.school !== undefined && p.school !== null && !isNaN(Number(p.school))) ? Math.trunc(Number(p.school)) : 0,
                highLatitudeMethod: (p.highLatitudeMethod !== undefined && p.highLatitudeMethod !== null && !isNaN(Number(p.highLatitudeMethod))) ? Math.trunc(Number(p.highLatitudeMethod)) : 3
            });
        }
        return clean;
    } catch (e) {
        return [];
    }
}

function getLocationCacheKey(cfg) {
    const c = cfg || {};
    const method = (c.method !== undefined && c.method !== null && !isNaN(Number(c.method))) ? Math.trunc(Number(c.method)) : 3;
    const school = (c.school !== undefined && c.school !== null && !isNaN(Number(c.school))) ? Math.trunc(Number(c.school)) : 0;
    const highLat = (c.highLatitudeMethod !== undefined && c.highLatitudeMethod !== null && !isNaN(Number(c.highLatitudeMethod))) ? Math.trunc(Number(c.highLatitudeMethod)) : 3;

    if (c.useCoordinates && c.latitude !== "" && c.longitude !== "" && !isNaN(Number(c.latitude)) && !isNaN(Number(c.longitude))) {
        return "coords|" + Number(c.latitude).toFixed(3) + "," + Number(c.longitude).toFixed(3) + "|m" + method + "|s" + school + "|h" + highLat;
    }
    const city = String(c.city || "Makkah").trim().toLowerCase();
    const country = String(c.country || "Saudi Arabia").trim().toLowerCase();
    return "city|" + city + "," + country + "|m" + method + "|s" + school + "|h" + highLat;
}

// =============================================================================
// 5.5 COUNTRY CODE / NAME -> METHOD INDEX
// =============================================================================

function getMethodIndexForLocation(countryCode, countryName) {
    const code = String(countryCode || "").trim().toUpperCase();
    const codeMap = {
        "EG": 5, "MA": 14,
        "PK": 1, "BD": 1, "IN": 1, "AF": 1,
        "US": 2, "CA": 2,
        "SA": 4, "IR": 6,
        "BH": 7, "OM": 7, "YE": 7,
        "KW": 8, "QA": 9, "SG": 10, "FR": 11,
        "TR": 12, "RU": 13, "AE": 15, "MY": 16,
        "TN": 17, "DZ": 18, "ID": 19, "PT": 20, "JO": 21
    };
    if (code && codeMap[code] !== undefined) return codeMap[code];

    const c = String(countryName || "").toLowerCase();
    if (c.includes("egypt") || c.includes("مصر")) return 5;
    if (c.includes("morocco") || c.includes("المغرب")) return 14;
    if (c.includes("pakistan") || c.includes("bangladesh") || c.includes("india") || c.includes("afghanistan") || c.includes("باكستان") || c.includes("الهند")) return 1;
    if (c.includes("usa") || c.includes("america") || c.includes("canada") || c.includes("united states") || c.includes("الولايات المتحدة") || c.includes("كندا")) return 2;
    if (c.includes("saudi") || c.includes("السعودية")) return 4;
    if (c.includes("iran") || c.includes("إيران")) return 6;
    if (c.includes("gulf") || c.includes("bahrain") || c.includes("oman") || c.includes("yemen") || c.includes("البحرين") || c.includes("عمان") || c.includes("اليمن")) return 7;
    if (c.includes("kuwait") || c.includes("الكويت")) return 8;
    if (c.includes("qatar") || c.includes("قطر")) return 9;
    if (c.includes("singapore") || c.includes("سنغافورة")) return 10;
    if (c.includes("france") || c.includes("فرنسا")) return 11;
    if (c.includes("turkey") || c.includes("turkiye") || c.includes("türkiye") || c.includes("تركيا")) return 12;
    if (c.includes("russia") || c.includes("روسيا")) return 13;
    if (c.includes("uae") || c.includes("united arab emirates") || c.includes("dubai") || c.includes("الإمارات")) return 15;
    if (c.includes("malaysia") || c.includes("ماليزيا")) return 16;
    if (c.includes("tunisia") || c.includes("تونس")) return 17;
    if (c.includes("algeria") || c.includes("الجزائر")) return 18;
    if (c.includes("indonesia") || c.includes("إندونيسيا")) return 19;
    if (c.includes("portugal") || c.includes("البرتغال")) return 20;
    if (c.includes("jordan") || c.includes("الأردن")) return 21;
    return 3; // MWL default
}
