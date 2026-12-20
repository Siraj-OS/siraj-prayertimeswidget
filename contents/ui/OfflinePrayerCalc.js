.pragma library

// Mathematical Offline Prayer Time Calculator
// Based on standard astronomical algorithms and canonical AlAdhan method parameters.

function getTimes(date, lat, lng, timeZone, methodSpec, asrSchool, highLatitudeMethod) {
    lat = parseFloat(lat);
    lng = parseFloat(lng);

    var emptyResult = {
        Fajr: "--:--",
        Sunrise: "--:--",
        Dhuhr: "--:--",
        Asr: "--:--",
        Maghrib: "--:--",
        Isha: "--:--",
        Midnight: "--:--",
        Lastthird: "--:--",
        meta: {
            methodSupported: false,
            highLatitudeApplied: false,
            highLatitudeWarning: false
        }
    };

    if (!methodSpec || typeof methodSpec !== "object" || methodSpec.offlineSupported === false || isNaN(methodSpec.fajrAngle)) {
        return emptyResult;
    }

    if (isNaN(lat) || isNaN(lng)) {
        return emptyResult;
    }

    var highLatMode = (highLatitudeMethod === undefined || highLatitudeMethod === null) ? 3 : Math.trunc(Number(highLatitudeMethod));
    if (isNaN(highLatMode) || highLatMode < 0 || highLatMode > 3) {
        highLatMode = 3;
    }

    // Math Helpers
    var dtr = function(d) { return (d * Math.PI) / 180.0; };
    var rtd = function(r) { return (r * 180.0) / Math.PI; };
    var sin = function(d) { return Math.sin(dtr(d)); };
    var cos = function(d) { return Math.cos(dtr(d)); };
    var tan = function(d) { return Math.tan(dtr(d)); };
    var arcsin = function(d) { return rtd(Math.asin(d)); };
    var arccos = function(d) { return rtd(Math.acos(d)); };
    var arccot = function(x) { return rtd(Math.atan(1.0 / x)); };
    var fixangle = function(a) { a = a - 360.0 * Math.floor(a / 360.0); return a < 0 ? a + 360.0 : a; };
    var fixhour = function(a) { a = a - 24.0 * Math.floor(a / 24.0); return a < 0 ? a + 24.0 : a; };

    // Julian Date
    var JDate = function(year, month, day) {
        if (month <= 2) { year -= 1; month += 12; }
        var A = Math.floor(year / 100);
        var B = 2 - A + Math.floor(A / 4);
        var JD = Math.floor(365.25 * (year + 4716)) + Math.floor(30.6001 * (month + 1)) + day + B - 1524.5;
        return JD;
    };

    var jd = JDate(date.getFullYear(), date.getMonth() + 1, date.getDate()) - lng / (15 * 24);

    // Solar Position
    var sunPosition = function(jdVal) {
        var D = jdVal - 2451545.0;
        var g = fixangle(357.529 + 0.98560028 * D);
        var q = fixangle(280.459 + 0.98564736 * D);
        var L = fixangle(q + 1.915 * sin(g) + 0.020 * sin(2 * g));
        var e = 23.439 - 0.00000036 * D;
        var d = arcsin(sin(e) * sin(L));
        var RA = rtd(Math.atan2(cos(e) * sin(L), cos(L))) / 15.0;
        RA = fixhour(RA);
        var eqt = q / 15.0 - RA;
        // Keep equation of time within [-1, 1] hours around 0h/24h wrap.
        if (eqt > 12.0) eqt -= 24.0;
        if (eqt < -12.0) eqt += 24.0;
        return { declination: d, equation: eqt };
    };

    var eqt = sunPosition(jd).equation;

    // Time calculations (returns NaN if sun never reaches angle G)
    var computeTime = function(G, t) {
        var D = sunPosition(jd + t).declination;
        var denom = cos(lat) * cos(D);
        if (Math.abs(denom) < 1e-12) return NaN;
        var cosH = (sin(G) - sin(lat) * sin(D)) / denom;
        if (cosH < -1.0 || cosH > 1.0) return NaN;
        var Z = fixangle(arccos(cosH));
        return Z / 15.0;
    };

    var midDay = fixhour(12 - eqt - lng / 15.0);

    var sunrise = midDay - computeTime(-0.833, -0.25);
    var sunset = midDay + computeTime(-0.833, 0.25);
    var fajr = midDay - computeTime(-methodSpec.fajrAngle, -0.3);

    var maghrib = sunset;
    if (methodSpec.maghribAngle !== null && methodSpec.maghribAngle !== undefined && !isNaN(methodSpec.maghribAngle)) {
        var maghribCalc = midDay + computeTime(-methodSpec.maghribAngle, 0.27);
        maghrib = isNaN(maghribCalc) ? sunset : maghribCalc;
    } else if (methodSpec.maghribMinutes !== null && methodSpec.maghribMinutes !== undefined && !isNaN(methodSpec.maghribMinutes)) {
        maghrib = sunset + (methodSpec.maghribMinutes / 60.0);
    }

    var ishaByMinutes = (methodSpec.ishaMinutes !== null && methodSpec.ishaMinutes !== undefined && !isNaN(methodSpec.ishaMinutes));
    var isha = ishaByMinutes
        ? (maghrib + (methodSpec.ishaMinutes / 60.0))
        : (midDay + computeTime(-methodSpec.ishaAngle, 0.3));

    var asrFactor = asrSchool === 1 ? 2 : 1;
    var asrAlt = arccot(asrFactor + tan(Math.abs(lat - sunPosition(jd + 0.1).declination)));
    var asr = midDay + computeTime(asrAlt, 0.1);

    // High-latitude adjustments for Fajr and angle-based Isha (matching AlAdhan modes 1/2/3).
    var highLatApplied = false;
    var highLatWarning = false;
    var nightBetweenSunsetAndSunrise = (!isNaN(sunrise) && !isNaN(sunset)) ? fixhour((sunrise + 24.0) - sunset) : NaN;

    var nightPortion = function(angle) {
        if (highLatMode === 1) return 0.5;
        if (highLatMode === 2) return 1.0 / 7.0;
        if (highLatMode === 3) return angle / 60.0;
        return null;
    };

    if (!isNaN(nightBetweenSunsetAndSunrise)) {
        if (highLatMode > 0) {
            var fajrPortion = nightPortion(methodSpec.fajrAngle);
            var fajrDiff = fajrPortion * nightBetweenSunsetAndSunrise;
            if (isNaN(fajr) || fixhour(sunrise - fajr) > fajrDiff) {
                fajr = sunrise - fajrDiff;
                highLatApplied = true;
            }
            if (!ishaByMinutes) {
                var ishaPortion = nightPortion(methodSpec.ishaAngle);
                var ishaDiff = ishaPortion * nightBetweenSunsetAndSunrise;
                if (isNaN(isha) || fixhour(isha - sunset) > ishaDiff) {
                    isha = sunset + ishaDiff;
                    highLatApplied = true;
                }
            }
        } else if (isNaN(fajr) || isNaN(isha)) {
            highLatWarning = true;
        }
    } else if (isNaN(sunrise) || isNaN(sunset) || isNaN(fajr) || isNaN(isha)) {
        highLatWarning = true;
    }

    // Recompute minute-based Isha if Maghrib itself was valid
    if (ishaByMinutes && !isNaN(maghrib)) {
        isha = maghrib + (methodSpec.ishaMinutes / 60.0);
    }

    // Formatting
    var formatTime = function(timeVal) {
        if (isNaN(timeVal)) return "--:--";
        var shifted = fixhour(timeVal + timeZone);
        var hours = Math.floor(shifted);
        var minutes = Math.floor((shifted - hours) * 60 + 0.5);
        if (minutes >= 60) { hours += 1; minutes -= 60; }
        hours = Math.floor(fixhour(hours));
        return String(hours).padStart(2, "0") + ":" + String(minutes).padStart(2, "0");
    };

    // Midnight & Last Third (matches online midnightMode=1: sunset to Fajr)
    var midnight = NaN;
    var lastthird = NaN;
    if (!isNaN(sunset) && !isNaN(fajr)) {
        var nightDuration = fixhour((fajr + 24.0) - sunset);
        midnight = sunset + (nightDuration / 2.0);
        lastthird = sunset + (nightDuration * (2.0 / 3.0));
    }

    return {
        Fajr: formatTime(fajr),
        Sunrise: formatTime(sunrise),
        Dhuhr: formatTime(midDay),
        Asr: formatTime(asr),
        Maghrib: formatTime(maghrib),
        Isha: formatTime(isha),
        Midnight: formatTime(midnight),
        Lastthird: formatTime(lastthird),
        meta: {
            methodSupported: true,
            methodId: methodSpec.id,
            highLatitudeMethod: highLatMode,
            highLatitudeApplied: highLatApplied,
            highLatitudeWarning: highLatWarning
        }
    };
}

function getHijriMonthLength(year, month) {
    // Tabular Islamic calendar (Kuwaiti algorithm): odd months = 30, even = 29,
    // month 12 in leap years of 30-year cycle = 30.
    var m = Math.trunc(month);
    var y = Math.trunc(year);
    if (m % 2 === 1) return 30;
    if (m === 12) {
        var leapYears = [2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29];
        var modYear = ((y % 30) + 30) % 30;
        return leapYears.indexOf(modYear) !== -1 ? 30 : 29;
    }
    return 29;
}

/**
 * Applies a day offset once to an unadjusted Hijri date object (from API or cache).
 * Prefers the exact cached Hijri entry for the shifted Gregorian date when available,
 * then the API-provided month.days length, then tabular month lengths.
 */
function applyHijriOffset(hijriDataObject, baseDate, offset, cachedHijriLookup) {
    if (!hijriDataObject || !hijriDataObject.month) return null;

    var day = parseInt(hijriDataObject.day, 10);
    var month = parseInt(hijriDataObject.month.number, 10);
    var year = parseInt(hijriDataObject.year, 10);
    if (isNaN(day) || isNaN(month) || isNaN(year)) return null;

    var intOffset = Math.trunc(Number(offset) || 0);
    if (intOffset === 0) {
        return { day: day, month: month, year: year, source: "base" };
    }

    if (baseDate && typeof cachedHijriLookup === "function") {
        var shiftedDate = new Date(baseDate.getFullYear(), baseDate.getMonth(), baseDate.getDate() + intOffset);
        var cachedHijri = cachedHijriLookup(shiftedDate);
        if (cachedHijri && cachedHijri.month && cachedHijri.day && cachedHijri.year) {
            var cDay = parseInt(cachedHijri.day, 10);
            var cMonth = parseInt(cachedHijri.month.number, 10);
            var cYear = parseInt(cachedHijri.year, 10);
            if (!isNaN(cDay) && !isNaN(cMonth) && !isNaN(cYear)) {
                return { day: cDay, month: cMonth, year: cYear, source: "cache" };
            }
        }
    }

    var baseMonthDays = parseInt(hijriDataObject.month.days, 10);
    var hasBaseMonthDays = (!isNaN(baseMonthDays) && (baseMonthDays === 29 || baseMonthDays === 30));
    var initialMonth = month;
    var initialYear = year;

    var steps = Math.abs(intOffset);
    if (intOffset > 0) {
        for (var i = 0; i < steps; i++) {
            var maxDays = (month === initialMonth && year === initialYear && hasBaseMonthDays)
                ? baseMonthDays
                : getHijriMonthLength(year, month);
            day += 1;
            if (day > maxDays) {
                day = 1;
                month += 1;
                if (month > 12) {
                    month = 1;
                    year += 1;
                }
            }
        }
    } else {
        for (var j = 0; j < steps; j++) {
            day -= 1;
            if (day < 1) {
                month -= 1;
                if (month < 1) {
                    month = 12;
                    year -= 1;
                }
                day = (month === initialMonth && year === initialYear && hasBaseMonthDays)
                    ? baseMonthDays
                    : getHijriMonthLength(year, month);
            }
        }
    }

    return { day: day, month: month, year: year, source: "calculated" };
}

function getHijriDate(date, adjustment) {
    var day = date.getDate();
    var month = date.getMonth() + 1; // 1-12
    var year = date.getFullYear();

    var m = month;
    var y = year;
    if (m < 3) {
        y -= 1;
        m += 12;
    }
    
    var a = Math.floor(y / 100);
    var b = 2 - a + Math.floor(a / 4);
    if (y < 1583) b = 0;
    if (y === 1582) {
        if (m > 10) b = -10;
        if (m === 10) {
            b = 0;
            if (day > 4) b = -10;
        }
    }
    
    var jd = Math.floor(365.25 * (y + 4716)) + Math.floor(30.6001 * (m + 1)) + day + b - 1524;
    jd += Math.floor(adjustment || 0) - 1; // Internal -1 day offset

    b = 0;
    if (jd > 2299160) {
        a = Math.floor((jd - 1867216.25) / 36524.25);
        b = 1 + a - Math.floor(a / 4);
    }
    var bb = jd + b + 1524;
    var cc = Math.floor((bb - 122.1) / 365.25);
    var dd = Math.floor(365.25 * cc);
    var ee = Math.floor((bb - dd) / 30.6001);
    
    day = bb - dd - Math.floor(30.6001 * ee);
    month = ee - 1;
    if (ee > 13) {
        cc += 1;
        month = ee - 13;
    }
    year = cc - 4716;

    var iyear = 10631.0 / 30.0;
    var epochastro = 1948084;
    var shift1 = 8.01 / 60.0;
    var z = jd - epochastro;
    var cyc = Math.floor(z / 10631.0);
    z = z - 10631 * cyc;
    var j = Math.floor((z - shift1) / iyear);
    var iy = 30 * cyc + j;
    z = z - Math.floor(j * iyear + shift1);
    var im = Math.floor((z + 28.5001) / 29.5);
    if (im === 13) im = 12;
    var id = z - Math.floor(29.5001 * im - 29);
    
    return { day: Math.floor(id), month: Math.floor(im), year: Math.floor(iy) };
}
