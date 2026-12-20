.pragma library

// Pure logic helpers for Phase 1 features:
// - Per-prayer Iqamah times
// - Per-prayer Adhan audio/mode/volume resolution
// - Quick mute state & Do Not Disturb evaluation
// - Post-Adhan Dua texts
// - Optional religious reminders (Ramadan, Mon/Thu, White Days, Friday, Duha/Makruh, Sunrise)

const ADHAN_PRAYERS = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"];

const POST_ADHAN_DUA = {
    ar: "اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ",
    en: "O Allah, Lord of this perfect call and established prayer, grant Muhammad al-Wasilah and excellence, and raise him to the praised station that You have promised him.",
    tr: "Ey bu eksiksiz davetin ve kılınacak namazın Rabbi olan Allah'ım! Muhammed'e vesileyi ve fazileti ver ve onu kendisine vadettiğin Makam-ı Mahmud'a ulaştır.",
    source: {
        ar: "صحيح البخاري (٦١٤)",
        en: "Sahih al-Bukhari (614)",
        tr: "Sahih-i Buhari (614)"
    }
};

function parseMinutesOfDay(timeStr) {
    if (!timeStr || timeStr === "--:--") return null;
    const parts = String(timeStr).split(":");
    if (parts.length < 2) return null;
    const h = parseInt(parts[0], 10);
    const m = parseInt(parts[1], 10);
    if (isNaN(h) || isNaN(m)) return null;
    return (h * 60) + m;
}

function formatMinutesOfDay(totalMinutes) {
    const wrapped = ((Math.trunc(totalMinutes) % 1440) + 1440) % 1440;
    const h = Math.floor(wrapped / 60);
    const m = wrapped % 60;
    return String(h).padStart(2, "0") + ":" + String(m).padStart(2, "0");
}

function addMinutesToTime(timeStr, deltaMinutes) {
    const base = parseMinutesOfDay(timeStr);
    if (base === null) return "--:--";
    const delta = Math.trunc(Number(deltaMinutes) || 0);
    return formatMinutesOfDay(base + delta);
}

function toValidNumber(val, fallback) {
    if (val === undefined || val === null || val === "") return fallback;
    const n = Number(val);
    return isNaN(n) ? fallback : n;
}

function formatDateKey(dateObj) {
    return dateObj.getFullYear() + "-" + String(dateObj.getMonth() + 1).padStart(2, "0") + "-" + String(dateObj.getDate()).padStart(2, "0");
}

/**
 * Computes Iqamah times per prayer (independent of legacy global postNotificationMinutes).
 * Zero minutes is valid (Iqamah at the exact Adhan time).
 */
function computeIqamahTimes(displayTimes, iqamahMinutesByPrayer) {
    const result = {};
    if (!displayTimes) return result;
    const minsMap = iqamahMinutesByPrayer || {};
    for (let i = 0; i < ADHAN_PRAYERS.length; i++) {
        const key = ADHAN_PRAYERS[i];
        const base = displayTimes[key];
        if (!base || base === "--:--") {
            result[key] = "--:--";
            continue;
        }
        const offset = Math.max(0, Math.min(120, Math.trunc(toValidNumber(minsMap[key], 0))));
        result[key] = addMinutesToTime(base, offset);
    }
    return result;
}

/**
 * Resolves effective Adhan settings for a specific prayer, falling back to global defaults
 * whenever per-prayer overrides are empty or negative (-1 = inherit).
 */
function resolvePrayerAdhanConfig(prayerKey, cfg, defaultUrl, resolveUrlFn) {
    const c = cfg || {};
    const enabledMap = c.enabledByPrayer || {};
    const shouldPlay = (prayerKey === "Test") ? true : (enabledMap[prayerKey] !== false);

    const globalMode = Math.trunc(toValidNumber(c.globalMode, 3));
    const prayerModeRaw = c.modeByPrayer ? toValidNumber(c.modeByPrayer[prayerKey], -1) : -1;
    const effectiveMode = (prayerKey === "Test")
        ? (globalMode > 0 ? globalMode : 3)
        : (prayerModeRaw >= 0 ? Math.trunc(prayerModeRaw) : globalMode);

    const globalVolume = Math.max(0.0, Math.min(1.0, toValidNumber(c.globalVolume, 0.5)));
    const prayerVolumeRaw = c.volumeByPrayer ? toValidNumber(c.volumeByPrayer[prayerKey], -1.0) : -1.0;
    const effectiveVolume = (prayerVolumeRaw >= 0.0)
        ? Math.max(0.0, Math.min(1.0, prayerVolumeRaw))
        : globalVolume;

    const globalPath = (c.globalPath !== undefined && c.globalPath !== null) ? String(c.globalPath).trim() : "";
    const prayerPath = (c.pathByPrayer && c.pathByPrayer[prayerKey] !== undefined && c.pathByPrayer[prayerKey] !== null)
        ? String(c.pathByPrayer[prayerKey]).trim()
        : "";

    const rawToUse = (prayerPath !== "") ? prayerPath : globalPath;
    const url = typeof resolveUrlFn === "function"
        ? resolveUrlFn(rawToUse, defaultUrl)
        : (rawToUse !== "" ? rawToUse : defaultUrl);

    return {
        shouldPlay: shouldPlay && effectiveMode > 0 && !!url,
        mode: effectiveMode,
        volume: effectiveVolume,
        url: url,
        isCustomPath: prayerPath !== "",
        isCustomMode: prayerModeRaw >= 0,
        isCustomVolume: prayerVolumeRaw >= 0.0
    };
}

// =============================================================================
// QUICK MUTE & DO NOT DISTURB
// =============================================================================

function isAdhanMuted(mutedUntilMs, nowMs) {
    const until = Number(mutedUntilMs) || 0;
    return until > nowMs;
}

function getMuteUntilForMinutes(minutes, nowMs) {
    const mins = Math.max(1, Math.trunc(Number(minutes) || 0));
    return nowMs + (mins * 60 * 1000);
}

function getMuteUntilTomorrow(nowMs) {
    const d = new Date(nowMs);
    const tomorrow = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1, 0, 0, 0, 0);
    return tomorrow.getTime();
}

/**
 * Evaluates whether Adhan audio should be suppressed based on Plasma's reported
 * read-only DND / inhibition state and the user's per-prayer exemption choices.
 */
function shouldSuppressAdhanForDnd(prayerKey, cfg, dndState, nowMs) {
    if (prayerKey === "Test") return { suppressed: false, reason: "" };
    const c = cfg || {};
    const dnd = dndState || {};
    const exemptMap = c.exemptPrayers || {};

    if (exemptMap[prayerKey] === true) {
        return { suppressed: false, reason: "" };
    }

    if (c.respectPlasmaDnd === true) {
        const untilMs = Number(dnd.inhibitedUntilMs) || 0;
        if (untilMs > nowMs) {
            return { suppressed: true, reason: "dnd" };
        }
    }

    if (c.respectAppInhibition === true && dnd.inhibitedByApplication === true) {
        return { suppressed: true, reason: "app" };
    }

    if (c.respectSoundInhibition === true && dnd.soundsInhibited === true) {
        return { suppressed: true, reason: "sound" };
    }

    return { suppressed: false, reason: "" };
}

// =============================================================================
// EXTRA TIMES (RAMADAN IMSAK/IFTAR, DUHA, MAKRUH)
// =============================================================================

/**
 * Computes precautionary Imsak, Iftar (Maghrib), and estimated Duha/Makruh windows.
 * Notes: Duha and Makruh are approximate astronomical estimates linked to Sunrise/Dhuhr/Maghrib,
 * not a single unified juristic ruling.
 */
function computeExtraSunTimes(displayTimes, imsakMinutesBeforeFajr) {
    const t = displayTimes || {};
    const imsakMins = Math.max(0, Math.min(60, Math.trunc(toValidNumber(imsakMinutesBeforeFajr, 10))));
    const valid = function(v) { return v && v !== "--:--"; };

    const imsak = valid(t.Fajr) ? addMinutesToTime(t.Fajr, -imsakMins) : "--:--";
    const iftar = valid(t.Maghrib) ? t.Maghrib : "--:--";

    const duhaStart = valid(t.Sunrise) ? addMinutesToTime(t.Sunrise, 15) : "--:--";
    const duhaEnd = valid(t.Dhuhr) ? addMinutesToTime(t.Dhuhr, -10) : "--:--";

    const makruhAfterSunrise = valid(t.Sunrise)
        ? { start: t.Sunrise, end: addMinutesToTime(t.Sunrise, 15) }
        : null;
    const makruhZenith = valid(t.Dhuhr)
        ? { start: addMinutesToTime(t.Dhuhr, -10), end: t.Dhuhr }
        : null;
    const makruhBeforeSunset = valid(t.Maghrib)
        ? { start: addMinutesToTime(t.Maghrib, -15), end: t.Maghrib }
        : null;

    return {
        imsak: imsak,
        iftar: iftar,
        imsakMinutesBeforeFajr: imsakMins,
        duhaStart: duhaStart,
        duhaEnd: duhaEnd,
        makruhAfterSunrise: makruhAfterSunrise,
        makruhZenith: makruhZenith,
        makruhBeforeSunset: makruhBeforeSunset
    };
}

/**
 * Returns localized prayer display label, optionally marking Dhuhr as Jumu'ah on Friday.
 */
function getPrayerDisplayLabel(langIndex, prayerKey, baseLabel, isFriday, showFridayLabel) {
    if (showFridayLabel && isFriday && prayerKey === "Dhuhr") {
        if (langIndex === 1) return "الجمعة (الظهر)";
        if (langIndex === 2) return "Cuma (Öğle)";
        return "Jumu'ah (Dhuhr)";
    }
    return baseLabel;
}

/**
 * Evaluates optional Phase 1 reminders safely on a periodic tick without firing stale missed alerts.
 * Returns { toSend: [{ kind, key, prayerName?, timeStr? }], notifiedKeys, lastCheckMs }.
 */
function evaluateExtraReminders(params) {
    const nowMs = params.nowMs;
    const nowDate = new Date(nowMs);
    const todayKey = formatDateKey(nowDate);
    const timings = params.timings || {};
    const cfg = params.cfg || {};
    const hijriDay = Math.trunc(toValidNumber(params.hijriDay, 0));
    const hijriMonth = Math.trunc(toValidNumber(params.hijriMonth, 0));
    const lastCheckMs = Number(params.lastCheckMs) || 0;
    const maxGraceMs = params.maxGraceMs || (2 * 60 * 1000);
    const isInitialOrAfterGap = (lastCheckMs <= 0) || (nowMs < lastCheckMs) || ((nowMs - lastCheckMs) > maxGraceMs);
    const notifiedKeys = Object.assign({}, params.notifiedKeys || {});

    // Prune older date keys.
    Object.keys(notifiedKeys).forEach(function(k) {
        const keyDate = k.slice(0, 10);
        if (keyDate.length === 10 && keyDate < todayKey) {
            delete notifiedKeys[k];
        }
    });

    const toSend = [];
    const buildTodayDate = function(timeStr) {
        const mins = parseMinutesOfDay(timeStr);
        if (mins === null) return null;
        return new Date(nowDate.getFullYear(), nowDate.getMonth(), nowDate.getDate(), Math.floor(mins / 60), mins % 60, 0, 0);
    };

    const checkEvent = function(kind, keySuffix, targetDate, payload) {
        if (!targetDate) return;
        const fullKey = todayKey + "-" + keySuffix;
        if (notifiedKeys[fullKey]) return;

        const targetMs = targetDate.getTime();
        const elapsedMs = nowMs - targetMs;
        if (elapsedMs < 0) return;

        if (isInitialOrAfterGap) {
            // Only fire if right on time (within 60s); otherwise mark missed without buzzing.
            if (elapsedMs <= 60000) {
                toSend.push(Object.assign({ kind: kind, key: fullKey }, payload || {}));
            }
            notifiedKeys[fullKey] = true;
        } else if (elapsedMs <= maxGraceMs) {
            toSend.push(Object.assign({ kind: kind, key: fullKey }, payload || {}));
            notifiedKeys[fullKey] = true;
        } else {
            notifiedKeys[fullKey] = true;
        }
    };

    // 1. Per-prayer Iqamah alerts (separate from legacy postNotificationMinutes)
    if (cfg.enablePerPrayerIqamah === true) {
        const iqamahTimes = computeIqamahTimes(timings, cfg.iqamahMinutesByPrayer);
        const iqamahNotifyMap = cfg.iqamahNotifyByPrayer || {};
        for (let i = 0; i < ADHAN_PRAYERS.length; i++) {
            const p = ADHAN_PRAYERS[i];
            if (iqamahNotifyMap[p] === false) continue;
            const iTime = iqamahTimes[p];
            if (!iTime || iTime === "--:--") continue;
            const mins = Math.max(0, Math.trunc(toValidNumber(cfg.iqamahMinutesByPrayer ? cfg.iqamahMinutesByPrayer[p] : 0, 0)));
            checkEvent("iqamah", "iqamah-" + p, buildTodayDate(iTime), {
                prayerName: p,
                timeStr: iTime,
                offsetMinutes: mins
            });
        }
    }

    // 2. Sunrise alert (no Adhan)
    if (cfg.enableSunriseAlert === true && timings.Sunrise && timings.Sunrise !== "--:--") {
        checkEvent("sunrise", "sunrise", buildTodayDate(timings.Sunrise), {
            prayerName: "Sunrise",
            timeStr: timings.Sunrise
        });
    }

    // 3. Ramadan Imsak & Iftar alerts (Hijri month 9)
    if (hijriMonth === 9) {
        const extras = computeExtraSunTimes(timings, cfg.imsakMinutesBeforeFajr);
        if (cfg.remindRamadanImsak === true && extras.imsak !== "--:--") {
            checkEvent("ramadan_imsak", "ramadan-imsak", buildTodayDate(extras.imsak), {
                timeStr: extras.imsak,
                fajrTime: timings.Fajr
            });
        }
        if (cfg.remindRamadanIftar === true && extras.iftar !== "--:--") {
            checkEvent("ramadan_iftar", "ramadan-iftar", buildTodayDate(extras.iftar), {
                timeStr: extras.iftar
            });
        }
    }

    // 4. Evening fasting reminders (Monday fast -> Sunday evening, Thursday fast -> Wednesday evening, White Days -> 12th evening)
    const fastingHour = Math.max(0, Math.min(23, Math.trunc(toValidNumber(cfg.fastingReminderHour, 20))));
    const fastingTarget = new Date(nowDate.getFullYear(), nowDate.getMonth(), nowDate.getDate(), fastingHour, 0, 0, 0);
    const dayOfWeek = nowDate.getDay(); // 0=Sun, 3=Wed, 5=Fri

    if (cfg.remindMondayFast === true && dayOfWeek === 0) {
        checkEvent("fast_monday", "fast-monday", fastingTarget, {});
    }
    if (cfg.remindThursdayFast === true && dayOfWeek === 3) {
        checkEvent("fast_thursday", "fast-thursday", fastingTarget, {});
    }
    if (cfg.remindWhiteDays === true && hijriDay === 12) {
        checkEvent("fast_white_days", "fast-white-days", fastingTarget, {});
    }

    // 5. Friday reminders: Surah Al-Kahf & optional Jumu'ah user-configured time
    if (dayOfWeek === 5) {
        if (cfg.remindFridayKahf === true) {
            const kahfHour = Math.max(0, Math.min(23, Math.trunc(toValidNumber(cfg.fridayKahfHour, 9))));
            const kahfTarget = new Date(nowDate.getFullYear(), nowDate.getMonth(), nowDate.getDate(), kahfHour, 0, 0, 0);
            checkEvent("friday_kahf", "friday-kahf", kahfTarget, {});
        }
        if (cfg.remindJumuah === true && cfg.jumuahReminderTime && cfg.jumuahReminderTime.trim() !== "") {
            checkEvent("friday_jumuah", "friday-jumuah", buildTodayDate(cfg.jumuahReminderTime.trim()), {
                timeStr: cfg.jumuahReminderTime.trim()
            });
        }
    }

    return {
        toSend: toSend,
        notifiedKeys: notifiedKeys,
        lastCheckMs: nowMs
    };
}
