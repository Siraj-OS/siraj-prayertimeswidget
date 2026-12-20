import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Constants.js" as Logic

KCM.SimpleKCM {
    id: root

    readonly property int lang: plasmoid.configuration.languageIndex !== undefined ? plasmoid.configuration.languageIndex : 0

    property alias cfg_enableQuran: enableQuranCheck.checked
    property alias cfg_showCompactMediaButton: showCompactMediaCheck.checked
    property alias cfg_quranReciterIndex: reciterCombo.currentIndex

    property var cfg_enableQuranDefault
    property var cfg_showCompactMediaButtonDefault
    property var cfg_quranReciterIndexDefault
    property var cfg_quranVolume
    property var cfg_quranVolumeDefault

    function t(enText, arText, trText) {
        if (root.lang === 1) return arText;
        if (root.lang === 2) return trText;
        return enText;
    }

    Kirigami.FormLayout {
        LayoutMirroring.enabled: root.lang === 1
        LayoutMirroring.childrenInherit: true

        Kirigami.Separator { Kirigami.FormData.label: t("Quran Player", "مشغل القرآن الكريم", "Kur'an Oynatıcı"); Kirigami.FormData.isSection: true }

        CheckBox {
            id: enableQuranCheck
            text: t("Enable Quran Player & Daily Verse", "تفعيل مشغل القرآن والآية اليومية", "Kur'an Oynatıcıyı ve Günün Ayetini etkinleştir")
            Kirigami.FormData.label: t("Quran:", "القرآن الكريم:", "Kur'an-ı Kerim:")
        }

        CheckBox {
            id: showCompactMediaCheck
            text: t("Show Play/Pause button in compact panel", "إظهار زر التشغيل/الإيقاف في الشريط", "Panelde Oynat/Duraklat düğmesini göster")
            enabled: enableQuranCheck.checked
            Kirigami.FormData.label: ""
        }

        ComboBox {
            id: reciterCombo
            Kirigami.FormData.label: t("Quran Reciter:", "القارئ:", "Kur'an Okuyucusu:")
            enabled: enableQuranCheck.checked
            model: root.lang === 1 ? Logic.quranReciterNames_ar : (root.lang === 2 ? Logic.quranReciterNames_tr : Logic.quranReciterNames)
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
            text: t(
                "Note: Quran recitation and verse fetching require an internet connection (AlQuran Cloud & EveryAyah). Prayer times work fully offline.",
                "ملاحظة: تشغيل التلاوة وجلب الآيات يتطلب اتصالاً بالإنترنت (AlQuran Cloud وEveryAyah). مواقيت الصلاة واتجاه القبلة يعملان أوفلاين بالكامل.",
                "Not: Kur'an tilaveti ve ayet getirme internet gerektirir. Namaz vakitleri çevrimdışı çalışır."
            )
        }
    }
}
