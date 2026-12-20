import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: root

    property alias cfg_compactStyle: compactStyleCombo.currentIndex
    property alias cfg_compactAutoWidth: compactAutoWidthCheck.checked
    property alias cfg_compactMinWidth: compactMinWidthSpin.value
    property alias cfg_compactFontScale: compactFontScaleSlider.value
    property alias cfg_showCompactIcon: showCompactIconCheck.checked
    property alias cfg_languageIndex: languageCombo.currentIndex
    property alias cfg_useArabicNumbers: useArabicNumbersCheck.checked
    property alias cfg_hourFormat: hourFormatCheck.checked
    property alias cfg_countdownSecondsMode: countdownSecondsCombo.currentIndex
    property alias cfg_panelProgressMode: panelProgressCombo.currentIndex
    property alias cfg_showQiblaInPanel: showQiblaInPanelCheck.checked
    property alias cfg_showEmojis: showEmojisCheck.checked
    property alias cfg_enablePrePrayerGlow: enablePrePrayerGlowCheck.checked
    property alias cfg_showBackground: showBackgroundCheck.checked
    property alias cfg_showMidnight: showMidnightCheck.checked
    property alias cfg_showLastThird: showLastThirdCheck.checked

    // Defaults
    property var cfg_compactStyleDefault
    property var cfg_compactAutoWidthDefault
    property var cfg_compactMinWidthDefault
    property var cfg_compactFontScaleDefault
    property var cfg_showCompactIconDefault
    property var cfg_languageIndexDefault
    property var cfg_useArabicNumbersDefault
    property var cfg_hourFormatDefault
    property var cfg_countdownSecondsModeDefault
    property var cfg_panelProgressModeDefault
    property var cfg_showQiblaInPanelDefault
    property var cfg_showEmojisDefault
    property var cfg_enablePrePrayerGlowDefault
    property var cfg_showBackgroundDefault
    property var cfg_showMidnightDefault
    property var cfg_showLastThirdDefault

    function t(enText, arText, trText) {
        if (languageCombo.currentIndex === 1) return arText;
        if (languageCombo.currentIndex === 2) return trText;
        return enText;
    }

    Kirigami.FormLayout {
        LayoutMirroring.enabled: languageCombo.currentIndex === 1
        LayoutMirroring.childrenInherit: true

        Kirigami.Separator { Kirigami.FormData.label: t("Panel Appearance", "مظهر الشريط", "Panel Görünümü"); Kirigami.FormData.isSection: true }

        ComboBox {
            id: compactStyleCombo
            Kirigami.FormData.label: t("Compact View Style:", "شكل العرض المصغر:", "Panel Görünüm Stili:")
            textRole: languageCombo.currentIndex === 1 ? "ar" : (languageCombo.currentIndex === 2 ? "tr" : "en")
            model: [
                { ar: "رأسي (قياسي)", en: "Vertical Standard", tr: "Dikey (Standart)" },
                { ar: "جنبا إلى جنب", en: "Side by Side", tr: "Yan Yana" },
                { ar: "تبديل رأسي", en: "Toggle Vertical", tr: "Dikey Dönüşümlü" },
                { ar: "تبديل أفقي", en: "Toggle Horizontal", tr: "Yatay Dönüşümlü" },
                { ar: "أفقي متبقي", en: "Horizontal Remaining", tr: "Yatay Kalan Süre" },
                { ar: "أفقي(قياسي)", en: "Horizontal Single Line", tr: "Yatay Tek Satır" }
            ]
        }

        CheckBox {
            id: showCompactIconCheck
            text: t("Show mosque icon in panel", "إظهار أيقونة المسجد في الشريط", "Panelde cami simgesini göster")
            Kirigami.FormData.label: ""
        }

        CheckBox {
            id: compactAutoWidthCheck
            text: t("Auto-fit panel width to text", "توسيع العرض تلقائياً ليناسب النص", "Panel genişliğini metne göre otomatik ayarla")
            Kirigami.FormData.label: t("Panel Sizing:", "حجم الإضافة في الشريط:", "Panel Boyutu:")
        }

        RowLayout {
            Kirigami.FormData.label: t("Minimum Panel Width:", "الحد الأدنى للعرض:", "En Az Panel Genişliği:")
            SpinBox { id: compactMinWidthSpin; from: 80; to: 420; stepSize: 10; editable: true }
            Label { text: "px"; opacity: 0.75 }
        }

        RowLayout {
            Kirigami.FormData.label: t("Panel Text Scale:", "حجم خط الشريط:", "Panel Yazı Ölçeği:")
            Slider { id: compactFontScaleSlider; Layout.fillWidth: true; from: 75; to: 150; stepSize: 5 }
            Label { text: Math.round(compactFontScaleSlider.value) + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 2.5 }
        }

        ComboBox {
            id: panelProgressCombo
            Kirigami.FormData.label: t("Panel Progress Indicator:", "مؤشر التقدم في الشريط:", "Panel İlerleme Göstergesi:")
            textRole: languageCombo.currentIndex === 1 ? "ar" : (languageCombo.currentIndex === 2 ? "tr" : "en")
            model: [
                { ar: "إيقاف", en: "None", tr: "Yok" },
                { ar: "شريط سفلي رفيع (الوقت المنقضي)", en: "Bottom Bar (Elapsed)", tr: "Alt Çubuk (Geçen Süre)" },
                { ar: "حلقة دائرية صغيرة (الوقت المنقضي)", en: "Progress Ring (Elapsed)", tr: "Daire Halka (Geçen Süre)" }
            ]
        }

        CheckBox {
            id: showQiblaInPanelCheck
            text: t("Show compact Qibla bearing angle in panel", "إظهار زاوية القبلة باختصار في الشريط", "Panelde kısa kıble açısını göster")
            Kirigami.FormData.label: ""
        }

        Kirigami.Separator { Kirigami.FormData.label: t("Language & Format", "اللغة وتنسيق الوقت", "Dil ve Biçim"); Kirigami.FormData.isSection: true }

        ComboBox {
            id: languageCombo
            Kirigami.FormData.label: t("Language:", "اللغة:", "Dil:")
            model: ["English", "العربية (Arabic)", "Türkçe (Turkish)"]
        }

        CheckBox {
            id: useArabicNumbersCheck
            text: t("Use Arabic-Indic Numerals for dates and times", "تدوين الأرقام بالصيغة العربية (٠١٢٣٤٥٦٧٨٩)", "Arapça rakamları kullan")
            Kirigami.FormData.label: ""
            visible: languageCombo.currentIndex === 1
        }

        CheckBox {
            id: hourFormatCheck
            text: t("Use 12-hour format (AM/PM)", "نظام 12 ساعة (ص/م)", "12 saat biçimini kullan (ÖÖ/ÖS)")
            Kirigami.FormData.label: t("Time Format:", "تنسيق الوقت:", "Saat Biçimi:")
        }

        ComboBox {
            id: countdownSecondsCombo
            Kirigami.FormData.label: t("Countdown Seconds:", "الثواني في العدّاد:", "Geri Sayım Saniyeleri:")
            textRole: languageCombo.currentIndex === 1 ? "ar" : (languageCombo.currentIndex === 2 ? "tr" : "en")
            model: [
                { ar: "إخفاء (ساعات:دقائق فقط)", en: "Off (HH:MM only)", tr: "Kapalı (SS:DD)" },
                { ar: "في الدقيقة الأخيرة فقط", en: "Last Minute Only", tr: "Sadece Son Dakika" },
                { ar: "إظهار دائماً (ساعات:دقائق:ثوانٍ)", en: "Always (HH:MM:SS)", tr: "Her Zaman (SS:DD:ss)" }
            ]
        }

        Kirigami.Separator { Kirigami.FormData.label: t("Popup Display", "عرض القائمة المنسدلة", "Açılır Görünüm"); Kirigami.FormData.isSection: true }

        CheckBox {
            id: showEmojisCheck
            text: t("Show emojis in prayer list", "إظهار الرموز التعبيرية للصلوات في القائمة", "Vakit listesinde emojileri göster")
            Kirigami.FormData.label: ""
        }

        CheckBox {
            id: enablePrePrayerGlowCheck
            text: t("Enable 5-minute pre-prayer yellow glow", "تفعيل الوميض الأصفر قبل الصلاة بـ 5 دقائق", "Vakitten 5 dk önce sarı uyarı parlaması")
            Kirigami.FormData.label: ""
        }

        CheckBox {
            id: showMidnightCheck
            text: t("Show Midnight", "إظهار منتصف الليل", "Gece Yarısını Göster")
            Kirigami.FormData.label: t("Extra Times:", "أوقات إضافية:", "Ek Vakitler:")
        }

        CheckBox {
            id: showLastThirdCheck
            text: t("Show Last Third of Night", "إظهار الثلث الأخير من الليل", "Gecenin Son Üçte Birini Göster")
            Kirigami.FormData.label: ""
        }

        CheckBox {
            id: showBackgroundCheck
            text: t("Show widget background", "إظهار خلفية الودجت", "Arka planı göster")
            Kirigami.FormData.label: ""
        }
    }
}
