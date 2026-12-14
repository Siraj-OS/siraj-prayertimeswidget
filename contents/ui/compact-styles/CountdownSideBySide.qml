import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

RowLayout {
    id: pluginRoot
    property var compactRoot

    LayoutMirroring.enabled: compactRoot && compactRoot.languageIndex === 1
    LayoutMirroring.childrenInherit: true
    spacing: Kirigami.Units.smallSpacing * 1.5

    Label {
        Layout.alignment: Qt.AlignVCenter
        Layout.fillHeight: true
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter

        font.pointSize: compactRoot ? Math.max(7.5, compactRoot.customFontSize - 0.5) : 9.5
        fontSizeMode: Text.Fit
        minimumPixelSize: 8
        font.features: ({ "tnum": 1 })
        font.weight: Font.DemiBold
        color: Kirigami.Theme.textColor
        lineHeight: 1.05

        text: compactRoot ? (compactRoot.nextPrayerName + "\n" + compactRoot.nextPrayerTime) : ""
    }

    Rectangle {
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        color: Kirigami.Theme.textColor
        opacity: 0.25
    }

    Label {
        Layout.alignment: Qt.AlignVCenter
        Layout.fillHeight: true
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter

        font.pointSize: compactRoot ? Math.max(7.5, compactRoot.customFontSize - 0.5) : 9.5
        fontSizeMode: Text.Fit
        minimumPixelSize: 8
        font.features: ({ "tnum": 1 })
        font.weight: (compactRoot && compactRoot.isPrePrayerAlertActive) ? Font.Bold : Font.Medium
        color: (compactRoot && compactRoot.isPrePrayerAlertActive) ? "#FAC05E" : Kirigami.Theme.textColor
        opacity: (compactRoot && compactRoot.isPrePrayerAlertActive) ? 1.0 : 0.85
        lineHeight: 1.05

        text: compactRoot ? (compactRoot.getRemainingText() + "\n" + compactRoot.countdownText.substring(0, 5)) : ""
    }
}
