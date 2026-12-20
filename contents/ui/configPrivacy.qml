import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: root

    readonly property int lang: plasmoid.configuration.languageIndex !== undefined ? plasmoid.configuration.languageIndex : 0

    property alias cfg_forceOfflineMode: forceOfflineCheck.checked
    property var cfg_forceOfflineModeDefault
    property var cfg_isOfflineFallback
    property var cfg_isOfflineFallbackDefault

    function t(enText, arText, trText) {
        if (root.lang === 1) return arText;
        if (root.lang === 2) return trText;
        return enText;
    }

    Kirigami.FormLayout {
        LayoutMirroring.enabled: root.lang === 1
        LayoutMirroring.childrenInherit: true

        Kirigami.Separator { Kirigami.FormData.label: t("Privacy & Offline Mode", "الخصوصية والعمل دون إنترنت", "Gizlilik ve Çevrimdışı Mod"); Kirigami.FormData.isSection: true }

        CheckBox {
            id: forceOfflineCheck
            text: t("Force Offline Mode (Strictly Mathematical)", "فرض وضع عدم الاتصال (حساب رياضي فقط)", "Çevrimdışı Modu Zorla (Yalnızca Matematiksel)")
            Kirigami.FormData.label: ""
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Information
            visible: true
            text: t(
                "Saved location profiles and prayer caches stay local on your device. Coordinates are only sent to external services when you explicitly use City Search, IP Auto-Detect, Name Lookup, or online AlAdhan prayer fetching.",
                "تُحفظ ملفات المواقع وذاكرة المواقيت محلياً على جهازك فقط. لا تُرسل إحداثياتك لأي خدمة خارجية إلا عند اختيار البحث عن مدينة أو اكتشاف الموقع أو جلب الاسم أو الجلب عبر AlAdhan.",
                "Kayıtlı konumlar ve önbellek cihazınızda yerel olarak saklanır. Koordinatlarınız yalnızca seçtiğiniz çevrimiçi özelliklerde gönderilir."
            )
        }
    }
}
