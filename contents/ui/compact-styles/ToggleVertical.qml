import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

Label {
    id: pluginRoot
    property var compactRoot

    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    font.pointSize: compactRoot ? Math.max(7.5, compactRoot.customFontSize - 0.5) : 9.5
    fontSizeMode: Text.Fit
    minimumPixelSize: 8
    font.features: ({ "tnum": 1 })
    font.weight: (compactRoot && compactRoot.isPrePrayerAlertActive) ? Font.Bold : Font.DemiBold
    color: (compactRoot && compactRoot.isPrePrayerAlertActive) ? "#FAC05E" : Kirigami.Theme.textColor
    lineHeight: 1.05

    text: {
        if (!compactRoot) return "";
        if (!compactRoot.toggleViewIsPrayerTime) {
            return compactRoot.getTimeLeftText() + "\n" + compactRoot.countdownText.substring(0, 5);
        }
        return compactRoot.nextPrayerName + "\n" + compactRoot.nextPrayerTime;
    }
}
