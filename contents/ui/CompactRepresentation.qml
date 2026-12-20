import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: root

    // --- User Preferences & Toggles ---
    property bool quranEnabled: Plasmoid.configuration.enableQuran !== undefined ? Plasmoid.configuration.enableQuran : true
    property bool mediaBtnEnabled: Plasmoid.configuration.showCompactMediaButton !== undefined ? Plasmoid.configuration.showCompactMediaButton : false
    property bool showMediaBtn: quranEnabled && mediaBtnEnabled
    property bool showCompactIcon: Plasmoid.configuration.showCompactIcon !== undefined ? Plasmoid.configuration.showCompactIcon : true
    property bool compactAutoWidth: Plasmoid.configuration.compactAutoWidth !== undefined ? Plasmoid.configuration.compactAutoWidth : true
    property int configuredMinWidth: Plasmoid.configuration.compactMinWidth !== undefined ? Plasmoid.configuration.compactMinWidth : 170
    property int fontScalePercent: Plasmoid.configuration.compactFontScale !== undefined ? Plasmoid.configuration.compactFontScale : 100

    property real customFontSize: Math.max(7.5, Kirigami.Theme.defaultFont.pointSize * (fontScalePercent / 100.0))

    // --- Properties passed from main.qml ---
    property var prayerTimesData: ({})
    property PlasmoidItem plasmoidItem
    property string nextPrayerName: ""
    property string nextPrayerTime: ""
    property string countdownText: ""
    property real cycleProgress: 0.0
    property string qiblaBadgeText: ""
    property int compactStyle: 1
    readonly property int panelProgressMode: Plasmoid.configuration.panelProgressMode !== undefined ? Plasmoid.configuration.panelProgressMode : 0
    readonly property bool showQiblaInPanel: Plasmoid.configuration.showQiblaInPanel === true

    // --- Properties for language and format ---
    property int languageIndex: 0
    property bool hourFormat: false

    // --- Internal Properties ---
    property bool isPrePrayerAlertActive: false
    property bool toggleViewIsPrayerTime: true
    readonly property bool isVerticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // Compute natural content width so Plasma panels never crush the widget to 0px
    readonly property real naturalContentWidth: Math.ceil(contentRow.implicitWidth + (Kirigami.Units.largeSpacing * 1.5))
    readonly property real effectivePanelWidth: compactAutoWidth
        ? Math.max(configuredMinWidth, naturalContentWidth)
        : Math.max(80, configuredMinWidth)
    readonly property real effectivePanelHeight: Math.max(Kirigami.Units.gridUnit * 2, Math.ceil(contentRow.implicitHeight + Kirigami.Units.smallSpacing))

    implicitWidth: effectivePanelWidth
    implicitHeight: effectivePanelHeight

    Layout.minimumWidth: isVerticalPanel ? Kirigami.Units.gridUnit * 2 : effectivePanelWidth
    Layout.preferredWidth: isVerticalPanel ? -1 : effectivePanelWidth
    Layout.maximumWidth: isVerticalPanel ? -1 : (compactAutoWidth ? effectivePanelWidth + Kirigami.Units.gridUnit * 2 : effectivePanelWidth)

    Layout.minimumHeight: isVerticalPanel ? Math.max(Kirigami.Units.gridUnit * 2.5, effectivePanelHeight) : Kirigami.Units.gridUnit * 1.6
    Layout.preferredHeight: isVerticalPanel ? Layout.minimumHeight : -1
    Layout.fillHeight: !isVerticalPanel
    Layout.fillWidth: isVerticalPanel

    // --- Localized helper strings ---
    function getRemainingText() {
        if (languageIndex === 1) return "بعد";
        if (languageIndex === 2) return "Sonra";
        return i18n("After");
    }

    function getTimeLeftText() {
        if (languageIndex === 1) return "المتبقي";
        if (languageIndex === 2) return "Kalan";
        return i18n("Left");
    }

    function getCompactRemainingWord() {
        if (languageIndex === 1) return "متبقي";
        if (languageIndex === 2) return "kaldı";
        return "left";
    }

    function parseTimeToDate(timeString) {
        if (!timeString || timeString === "--:--") return null;

        let normalizedTime = timeString.replace(/[٠١٢٣٤٥٦٧٨٩]/g, function(d) {
            return "٠١٢٣٤٥٦٧٨٩".indexOf(d);
        });

        let cleanTime = normalizedTime.replace(/\s*(AM|PM|am|pm|ص|م|ÖÖ|ÖS|öö|ös)\s*/g, '');
        let parts = cleanTime.split(':');
        if (parts.length < 2) return null;

        let hours = parseInt(parts[0], 10);
        let minutes = parseInt(parts[1], 10);

        if ((timeString.toLowerCase().includes('pm') || timeString.includes('م') || timeString.toUpperCase().includes('ÖS')) && hours !== 12) {
            hours += 12;
        } else if ((timeString.toLowerCase().includes('am') || timeString.includes('ص') || timeString.toUpperCase().includes('ÖÖ')) && hours === 12) {
            hours = 0;
        }

        let dateObj = new Date();
        dateObj.setHours(hours);
        dateObj.setMinutes(minutes);
        dateObj.setSeconds(0);
        dateObj.setMilliseconds(0);

        return dateObj;
    }

    // --- Timer for 5-minute pre-prayer alert ---
    Timer {
        id: prePrayerAlertTimer
        interval: 1000
        running: Plasmoid.configuration.enablePrePrayerGlow !== false
        repeat: true
        onTriggered: {
            if (!nextPrayerName || !nextPrayerTime || nextPrayerTime === "--:--" || Plasmoid.configuration.enablePrePrayerGlow === false) {
                root.isPrePrayerAlertActive = false;
                return;
            }

            let prayerTimeObj = parseTimeToDate(nextPrayerTime);
            if (!prayerTimeObj) {
                root.isPrePrayerAlertActive = false;
                return;
            }

            let now = new Date();
            if (prayerTimeObj < now && (nextPrayerName === "Fajr" || nextPrayerName === "الفجر" || nextPrayerName === "İmsak")) {
                prayerTimeObj.setDate(prayerTimeObj.getDate() + 1);
            }

            let timeDiff = prayerTimeObj.getTime() - now.getTime();
            let fiveMinutesInMs = 5 * 60 * 1000;
            root.isPrePrayerAlertActive = (timeDiff > 0 && timeDiff <= fiveMinutesInMs);
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onValueChanged(key) {
            if (key === "enablePrePrayerGlow" && Plasmoid.configuration.enablePrePrayerGlow === false) {
                root.isPrePrayerAlertActive = false;
            }
        }
    }

    // --- Timers for Toggle Mode ---
    readonly property int toggleDisplayDurationMs: 18000
    readonly property int toggleRemainingDurationMs: 8000
    Timer {
        id: toggleTimer
        interval: root.toggleDisplayDurationMs
        running: root.compactStyle === 2 || root.compactStyle === 3
        repeat: true
        onTriggered: {
            root.toggleViewIsPrayerTime = false;
            toggleReturnTimer.start();
        }
    }

    Timer {
        id: toggleReturnTimer
        interval: root.toggleRemainingDurationMs
        repeat: false
        onTriggered: {
            root.toggleViewIsPrayerTime = true;
        }
    }

    // --- Hover & Subtle Pre-Prayer Pill Background ---
    Rectangle {
        id: surfacePill
        anchors.fill: parent
        anchors.margins: 2
        radius: 6

        readonly property color alertTint: Qt.rgba(0.98, 0.75, 0.37, 0.22)
        readonly property color hoverTint: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.14)
        readonly property color expandedTint: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.22)

        color: root.isPrePrayerAlertActive
            ? alertTint
            : ((root.plasmoidItem && root.plasmoidItem.expanded)
                ? expandedTint
                : (mouseArea.containsMouse ? hoverTint : "transparent"))

        border.width: root.isPrePrayerAlertActive ? 1 : 0
        border.color: Qt.rgba(0.98, 0.75, 0.37, 0.55)

        Behavior on color {
            ColorAnimation { duration: 180 }
        }

        SequentialAnimation on opacity {
            running: root.isPrePrayerAlertActive
            loops: Animation.Infinite
            onRunningChanged: if (!running) surfacePill.opacity = 1.0
            NumberAnimation { from: 1.0; to: 0.65; duration: 1400; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.65; to: 1.0; duration: 1400; easing.type: Easing.InOutSine }
        }
    }

    // --- Thin elapsed-progress bar at bottom of panel pill (mode 1) ---
    Rectangle {
        visible: root.panelProgressMode === 1 && root.nextPrayerName !== ""
        anchors.left: surfacePill.left
        anchors.right: surfacePill.right
        anchors.bottom: surfacePill.bottom
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        anchors.bottomMargin: 1
        height: 2.5
        radius: 1.5
        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14)

        Rectangle {
            width: Math.max(2, parent.width * Math.max(0.0, Math.min(1.0, root.cycleProgress)))
            height: parent.height
            radius: 1.5
            color: root.isPrePrayerAlertActive ? "#FAC05E" : Kirigami.Theme.highlightColor
        }
    }

    // --- Click / Hover Interaction ---
    MouseArea {
        id: mouseArea
        property bool wasExpanded: false
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onPressed: wasExpanded = root.plasmoidItem ? root.plasmoidItem.expanded : false
        onClicked: {
            if (root.plasmoidItem) {
                root.plasmoidItem.expanded = !wasExpanded;
            }
        }
    }

    function getStyleSource(index) {
        switch (index) {
            case 0: return Qt.resolvedUrl("compact-styles/VerticalStandard.qml");
            case 1: return Qt.resolvedUrl("compact-styles/CountdownSideBySide.qml");
            case 2: return Qt.resolvedUrl("compact-styles/ToggleVertical.qml");
            case 3: return Qt.resolvedUrl("compact-styles/ToggleHorizontal.qml");
            case 4: return Qt.resolvedUrl("compact-styles/HorizontalRemaining.qml");
            case 5: return Qt.resolvedUrl("compact-styles/HorizontalSingleLine.qml");
            default: return Qt.resolvedUrl("compact-styles/CountdownSideBySide.qml");
        }
    }

    // --- Main Panel Row ---
    RowLayout {
        id: contentRow
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        spacing: Kirigami.Units.smallSpacing
        LayoutMirroring.enabled: root.languageIndex === 1
        LayoutMirroring.childrenInherit: true

        Kirigami.Icon {
            id: mosqueIcon
            visible: root.showCompactIcon && (root.compactAutoWidth || root.configuredMinWidth >= 110)
            source: Qt.resolvedUrl("../icons/mosque.svg")
            isMask: true
            color: root.isPrePrayerAlertActive ? "#FAC05E" : Kirigami.Theme.textColor
            Layout.preferredWidth: Math.min(Kirigami.Units.iconSizes.smallMedium, Math.max(14, root.height * 0.55))
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignVCenter
        }

        // Small circular elapsed-progress ring (mode 2)
        Canvas {
            id: progressRing
            visible: root.panelProgressMode === 2 && root.nextPrayerName !== ""
            Layout.preferredWidth: Math.min(20, Math.max(14, root.height * 0.55))
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignVCenter
            readonly property real progress: Math.max(0.0, Math.min(1.0, root.cycleProgress))
            readonly property color trackColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2)
            readonly property color fillColor: root.isPrePrayerAlertActive ? "#FAC05E" : Kirigami.Theme.highlightColor
            onProgressChanged: requestPaint()
            onFillColorChanged: requestPaint()
            onTrackColorChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const cx = width / 2;
                const cy = height / 2;
                const r = Math.max(3, (Math.min(width, height) / 2) - 2.5);
                ctx.beginPath();
                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                ctx.strokeStyle = trackColor;
                ctx.lineWidth = 2.4;
                ctx.stroke();

                if (progress > 0) {
                    ctx.beginPath();
                    ctx.arc(cx, cy, r, -Math.PI / 2, (-Math.PI / 2) + (Math.PI * 2 * progress), false);
                    ctx.strokeStyle = fillColor;
                    ctx.lineWidth = 2.4;
                    ctx.lineCap = "round";
                    ctx.stroke();
                }
            }
        }

        Loader {
            id: layoutSwitcher
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: item ? Math.ceil(item.implicitWidth) : Kirigami.Units.gridUnit * 4
            Layout.preferredWidth: item ? Math.ceil(item.implicitWidth) : Kirigami.Units.gridUnit * 6
            Layout.alignment: Qt.AlignVCenter

            source: getStyleSource(root.compactStyle)

            onLoaded: {
                if (item) {
                    item.compactRoot = root;
                }
            }
        }

        Label {
            visible: root.showQiblaInPanel && root.qiblaBadgeText !== ""
            Layout.alignment: Qt.AlignVCenter
            font.pointSize: Math.max(7.0, root.customFontSize - 1.5)
            font.features: ({ "tnum": 1 })
            opacity: 0.78
            text: root.qiblaBadgeText
        }

        ToolButton {
            id: mediaButton
            visible: root.showMediaBtn
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            Layout.alignment: Qt.AlignVCenter

            flat: true
            hoverEnabled: true
            focusPolicy: Qt.NoFocus

            property bool isAudioActive: (root.plasmoidItem && root.plasmoidItem.isAnyAudioPlaying)
            opacity: (isAudioActive || mouseArea.containsMouse || hovered) ? 1.0 : 0.45
            Behavior on opacity { NumberAnimation { duration: 150 } }

            icon.name: isAudioActive ? "media-playback-pause" : "media-playback-start"

            onClicked: {
                if (root.plasmoidItem) root.plasmoidItem.togglePlayback();
            }
        }
    }

    // --- Helpful Tooltip on Hover ---
    ToolTip {
        id: panelTooltip
        visible: mouseArea.containsMouse && root.nextPrayerName !== ""
        delay: 450
        text: {
            if (root.isPrePrayerAlertActive) {
                if (root.languageIndex === 1) return "تنبيه: اقتربت صلاة " + root.nextPrayerName + " (" + root.nextPrayerTime + ")";
                if (root.languageIndex === 2) return "Uyarı: " + root.nextPrayerName + " vakti yaklaştı (" + root.nextPrayerTime + ")";
                return "Soon: " + root.nextPrayerName + " at " + root.nextPrayerTime;
            }
            let leftStr = root.countdownText ? (" • " + root.countdownText) : "";
            return root.nextPrayerName + " — " + root.nextPrayerTime + leftStr;
        }
    }
}
