import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "Constants.js" as Logic
import "OfflinePrayerCalc.js" as OfflineCalc
import "PrayerTools.js" as Tools

Dialog {
    id: calDialog
    property var widgetRoot

    readonly property int lang: calDialog.widgetRoot ? calDialog.widgetRoot.languageIndex : 0
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth() // 0..11
    property var monthRows: []
    property bool hasHighLatWarning: false
    property string exportStatusText: ""
    property bool exportIsError: false
    property string pendingIcsContent: ""
    property var execSource: null

    title: calDialog.lang === 1 ? "الجدول الشهري والتصدير" : (calDialog.lang === 2 ? "Aylık Takvim ve Dışa Aktarma" : "Monthly Calendar & Export")
    modal: true
    standardButtons: Dialog.Close
    width: Overlay.overlay ? Math.min(Kirigami.Units.gridUnit * 34, Math.round(Overlay.overlay.width * 0.96)) : Kirigami.Units.gridUnit * 32
    height: Overlay.overlay ? Math.min(Kirigami.Units.gridUnit * 30, Math.round(Overlay.overlay.height * 0.90)) : Kirigami.Units.gridUnit * 28
    anchors.centerIn: Overlay.overlay
    padding: Kirigami.Units.mediumSpacing

    function getMonthTitle() {
        const arMonths = ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"];
        const enMonths = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
        const trMonths = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"];
        const mName = calDialog.lang === 1 ? arMonths[viewMonth] : (calDialog.lang === 2 ? trMonths[viewMonth] : enMonths[viewMonth]);
        const yStr = calDialog.widgetRoot ? calDialog.widgetRoot.toNativeDigits(viewYear) : String(viewYear);
        return mName + " " + yStr;
    }

    function rebuildMonth() {
        if (!calDialog.widgetRoot) return;
        const r = calDialog.widgetRoot;
        const rows = Tools.buildMonthSchedule({
            year: calDialog.viewYear,
            monthIndex: calDialog.viewMonth,
            todayDate: new Date(),
            offsets: r.getAllPrayerOffsets(),
            hijriOffset: r.getHijriOffset(),
            locationCache: r.getActiveLocationCache(),
            lat: r.latitude,
            lng: r.longitude,
            methodSpec: Logic.getMethodByIndex(r.getMethodIndex()),
            school: r.getSchoolIndex(),
            highLatitudeMethod: r.getHighLatitudeIndex(),
            forceOffline: r.isForceOffline(),
            calcGetTimes: OfflineCalc.getTimes,
            calcGetHijriDate: OfflineCalc.getHijriDate,
            calcApplyHijriOffset: OfflineCalc.applyHijriOffset
        });
        calDialog.monthRows = rows;
        let warn = false;
        for (let i = 0; i < rows.length; i++) {
            if (rows[i].highLatWarning) { warn = true; break; }
        }
        calDialog.hasHighLatWarning = warn;
    }

    function buildIcsString() {
        const r = calDialog.widgetRoot;
        return Tools.generateIcsCalendar({
            rows: calDialog.monthRows,
            prayerNameFn: function(key, isFriday) {
                return r.getPrayerNameForDate(r.languageIndex, key, isFriday);
            },
            locationLabel: r.getActiveLocationLabel(),
            durationMinutes: durationSpin.value,
            includeSunrise: includeSunriseCheck.checked,
            includeIqamah: includeIqamahCheck.checked,
            iqamahMinutes: r.getIqamahMinutesMap(),
            iqamahLabel: calDialog.lang === 1 ? "الإقامة" : (calDialog.lang === 2 ? "Kamet" : "Iqamah"),
            nowDate: new Date()
        });
    }

    function ensureExecSource() {
        if (calDialog.execSource) return true;
        try {
            calDialog.execSource = Qt.createQmlObject(
                'import org.kde.plasma.plasma5support as P5; P5.DataSource { engine: "executable"; onNewData: function(sourceName, data) { calDialog.handleWriteFinished(sourceName, data); } }',
                calDialog,
                "icsWriteExec"
            );
            return true;
        } catch (e) {
            console.log("plasma5support executable unavailable:", e.toString());
            return false;
        }
    }

    function handleWriteFinished(sourceName, data) {
        if (calDialog.execSource) {
            calDialog.execSource.disconnectSource(sourceName);
        }
        const exitCode = (data && data["exit code"] !== undefined) ? data["exit code"] : -1;
        if (exitCode === 0) {
            calDialog.exportIsError = false;
            calDialog.exportStatusText = calDialog.lang === 1
                ? "تم تصدير ملف التقويم (.ics) بنجاح."
                : (calDialog.lang === 2 ? "Takvim dosyası (.ics) başarıyla dışa aktarıldı." : "Calendar (.ics) exported successfully.");
        } else {
            calDialog.exportIsError = true;
            calDialog.exportStatusText = calDialog.lang === 1
                ? "تعذر حفظ الملف. يمكنك استخدام زر النسخ بدلاً منه."
                : (calDialog.lang === 2 ? "Dosya kaydedilemedi. Kopyala düğmesini kullanabilirsiniz." : "Could not save file. You can use Copy .ics instead.");
        }
    }

    function writeIcsToPath(filePath, content) {
        if (!ensureExecSource()) {
            calDialog.exportIsError = true;
            calDialog.exportStatusText = calDialog.lang === 1
                ? "النظام لا يتيح الحفظ المباشر هنا. استخدم زر نسخ .ics."
                : (calDialog.lang === 2 ? "Doğrudan kayıt kullanılamıyor. .ics kopyala düğmesini kullanın." : "Direct file export unavailable here. Use Copy .ics instead.");
            return;
        }
        const pathB64 = Tools.utf8ToBase64(filePath);
        const contentB64 = Tools.utf8ToBase64(content);
        const cmd = "python3 -c 'import base64,sys; open(base64.b64decode(sys.argv[1]).decode(\"utf-8\"),\"wb\").write(base64.b64decode(sys.argv[2]))' " + pathB64 + " " + contentB64;
        calDialog.execSource.connectSource(cmd);
    }

    TextEdit {
        id: icsCopyHelper
        visible: false
    }

    FileDialog {
        id: saveIcsDialog
        fileMode: FileDialog.SaveFile
        title: calDialog.lang === 1 ? "حفظ جدول الصلوات (.ics)" : (calDialog.lang === 2 ? "Namaz takvimini kaydet (.ics)" : "Save Prayer Calendar (.ics)")
        nameFilters: ["iCalendar (*.ics)", "All files (*)"]
        defaultSuffix: "ics"
        onAccepted: {
            let path = selectedFile.toString();
            if (path.startsWith("file://")) path = decodeURIComponent(path.substring(7));
            if (!path.toLowerCase().endsWith(".ics")) path += ".ics";
            calDialog.writeIcsToPath(path, calDialog.pendingIcsContent);
            calDialog.pendingIcsContent = "";
        }
    }

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        LayoutMirroring.enabled: calDialog.lang === 1
        LayoutMirroring.childrenInherit: true

        // Month navigation bar
        RowLayout {
            Layout.fillWidth: true
            PlasmaComponents.ToolButton {
                icon.name: calDialog.lang === 1 ? "go-next" : "go-previous"
                onClicked: {
                    if (calDialog.viewMonth === 0) { calDialog.viewMonth = 11; calDialog.viewYear -= 1; }
                    else calDialog.viewMonth -= 1;
                    calDialog.rebuildMonth();
                }
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.weight: Font.Bold
                font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                text: calDialog.getMonthTitle()
            }
            PlasmaComponents.ToolButton {
                icon.name: calDialog.lang === 1 ? "go-previous" : "go-next"
                onClicked: {
                    if (calDialog.viewMonth === 11) { calDialog.viewMonth = 0; calDialog.viewYear += 1; }
                    else calDialog.viewMonth += 1;
                    calDialog.rebuildMonth();
                }
            }
            PlasmaComponents.Button {
                flat: true
                text: calDialog.lang === 1 ? "اليوم" : (calDialog.lang === 2 ? "Bugün" : "Today")
                onClicked: {
                    const now = new Date();
                    calDialog.viewYear = now.getFullYear();
                    calDialog.viewMonth = now.getMonth();
                    calDialog.rebuildMonth();
                }
            }
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Warning
            visible: calDialog.hasHighLatWarning
            text: calDialog.lang === 1
                ? "بعض أيام هذا الشهر لا تحقق زاوية الفجر/العشاء بالوضع الصارم. اختر قاعدة لخطوط العرض العليا من الإعدادات."
                : (calDialog.lang === 2
                    ? "Bazı günler kesin açıyla hesaplanamıyor. Ayarlardan yüksek enlem kuralı seçin."
                    : "Some days cannot be solved with strict angles. Choose a high-latitude rule in settings.")
        }

        // Column headers
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            PlasmaComponents.Label { Layout.preferredWidth: Kirigami.Units.gridUnit * 2.2; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.smallFont.pointSize; text: calDialog.lang === 1 ? "اليوم" : (calDialog.lang === 2 ? "Gün" : "Day") }
            PlasmaComponents.Label { Layout.preferredWidth: Kirigami.Units.gridUnit * 3.0; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.smallFont.pointSize; text: calDialog.lang === 1 ? "هجري" : (calDialog.lang === 2 ? "Hicri" : "Hijri") }
            Repeater {
                model: ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
                delegate: PlasmaComponents.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    font.weight: Font.Bold
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    text: calDialog.widgetRoot ? calDialog.widgetRoot.getPrayerName(calDialog.lang, modelData) : modelData
                }
            }
        }

        // Scrollable month table
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ListView {
                id: monthList
                model: calDialog.monthRows
                spacing: 2
                delegate: Rectangle {
                    id: dayRow
                    readonly property var rowData: modelData
                    width: monthList.width
                    height: Kirigami.Units.gridUnit * 1.65
                    radius: 4
                    color: dayRow.rowData.isToday
                        ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.22)
                        : (dayRow.rowData.isEid
                            ? Qt.rgba(0.35, 0.80, 0.56, 0.20)
                            : ((dayRow.rowData.isWhiteDay || dayRow.rowData.isRamadan)
                                ? Qt.rgba(0.35, 0.80, 0.56, 0.08)
                                : (index % 2 === 0 ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.03) : "transparent")))
                    border.width: dayRow.rowData.isToday ? 1 : 0
                    border.color: Kirigami.Theme.highlightColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 4
                        anchors.rightMargin: 4
                        spacing: 4

                        PlasmaComponents.Label {
                            Layout.preferredWidth: Kirigami.Units.gridUnit * 2.2
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            font.weight: (dayRow.rowData.isToday || dayRow.rowData.isFriday) ? Font.Bold : Font.Normal
                            font.features: ({ "tnum": 1 })
                            text: calDialog.widgetRoot.toNativeDigits(dayRow.rowData.day) + (dayRow.rowData.isFriday ? " ★" : "")
                        }
                        PlasmaComponents.Label {
                            Layout.preferredWidth: Kirigami.Units.gridUnit * 3.0
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            opacity: 0.8
                            font.features: ({ "tnum": 1 })
                            text: dayRow.rowData.hijri ? calDialog.widgetRoot.toNativeDigits(dayRow.rowData.hijri.day + "/" + dayRow.rowData.hijri.month) : "—"
                        }
                        Repeater {
                            model: ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
                            delegate: PlasmaComponents.Label {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                font.weight: dayRow.rowData.isToday ? Font.DemiBold : Font.Normal
                                font.features: ({ "tnum": 1 })
                                text: calDialog.widgetRoot.to12HourTime(dayRow.rowData.timings[modelData], false)
                            }
                        }
                    }
                }
            }
        }

        // Export options & controls
        Kirigami.Separator { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            CheckBox {
                id: includeSunriseCheck
                text: calDialog.lang === 1 ? "الشروق" : (calDialog.lang === 2 ? "Güneş" : "Sunrise")
            }
            CheckBox {
                id: includeIqamahCheck
                text: calDialog.lang === 1 ? "الإقامة" : (calDialog.lang === 2 ? "Kamet" : "Iqamah")
            }
            Item { Layout.fillWidth: true }
            PlasmaComponents.Label {
                text: calDialog.lang === 1 ? "المدة:" : (calDialog.lang === 2 ? "Süre:" : "Duration:")
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            SpinBox {
                id: durationSpin
                from: 0; to: 120; stepSize: 5; value: 15
                editable: true
            }
            PlasmaComponents.Label {
                text: calDialog.lang === 1 ? "د" : (calDialog.lang === 2 ? "dk" : "m")
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.75
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            PlasmaComponents.Button {
                icon.name: "document-save"
                text: calDialog.lang === 1 ? "تصدير .ics" : (calDialog.lang === 2 ? ".ics Dışa Aktar" : "Export .ics")
                onClicked: {
                    calDialog.exportStatusText = "";
                    calDialog.pendingIcsContent = calDialog.buildIcsString();
                    saveIcsDialog.open();
                }
            }
            PlasmaComponents.Button {
                icon.name: "edit-copy"
                text: calDialog.lang === 1 ? "نسخ .ics" : (calDialog.lang === 2 ? ".ics Kopyala" : "Copy .ics")
                onClicked: {
                    icsCopyHelper.text = calDialog.buildIcsString();
                    icsCopyHelper.selectAll();
                    icsCopyHelper.copy();
                    calDialog.exportIsError = false;
                    calDialog.exportStatusText = calDialog.lang === 1
                        ? "تم نسخ محتوى .ics إلى الحافظة."
                        : (calDialog.lang === 2 ? ".ics içeriği panoya kopyalandı." : "Copied .ics content to clipboard.");
                }
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                color: calDialog.exportIsError ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.positiveTextColor
                elide: Text.ElideRight
                text: calDialog.exportStatusText
            }
        }
    }

    onOpened: {
        const now = new Date();
        calDialog.viewYear = now.getFullYear();
        calDialog.viewMonth = now.getMonth();
        calDialog.exportStatusText = "";
        calDialog.rebuildMonth();
    }
}
