import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

RowLayout {
    id: pluginRoot
    property var compactRoot

    LayoutMirroring.enabled: compactRoot && compactRoot.languageIndex === 1
    LayoutMirroring.childrenInherit: true
    spacing: Kirigami.Units.smallSpacing

    Label {
        Layout.alignment: Qt.AlignVCenter
        font.pointSize: compactRoot ? compactRoot.customFontSize : 10
        font.weight: Font.DemiBold
        color: Kirigami.Theme.textColor
        text: compactRoot ? (compactRoot.toggleViewIsPrayerTime ? compactRoot.nextPrayerName : compactRoot.getCompactRemainingWord()) : ""
    }

    Label {
        Layout.alignment: Qt.AlignVCenter
        font.pointSize: compactRoot ? compactRoot.customFontSize : 10
        font.features: ({ "tnum": 1 })
        font.weight: Font.Medium
        color: (compactRoot && compactRoot.isPrePrayerAlertActive) ? "#FAC05E" : Kirigami.Theme.textColor
        opacity: (compactRoot && compactRoot.isPrePrayerAlertActive) ? 1.0 : 0.85
        text: compactRoot ? (compactRoot.toggleViewIsPrayerTime ? compactRoot.nextPrayerTime : compactRoot.countdownText.substring(0, 5)) : ""
    }
}
