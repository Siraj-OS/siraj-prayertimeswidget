import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

Dialog {
    id: qiblaDialog
    property var widgetRoot

    title: qiblaDialog.widgetRoot
        ? (qiblaDialog.widgetRoot.languageIndex === 1 ? "اتجاه القبلة" : (qiblaDialog.widgetRoot.languageIndex === 2 ? "Kıble Yönü" : "Qibla Direction"))
        : "Qibla Direction"
    modal: true
    standardButtons: Dialog.Close
    width: Overlay.overlay ? Math.min(Kirigami.Units.gridUnit * 22, Math.round(Overlay.overlay.width * 0.92)) : Kirigami.Units.gridUnit * 22
    anchors.centerIn: Overlay.overlay
    padding: Kirigami.Units.largeSpacing

    readonly property var qiblaInfo: qiblaDialog.widgetRoot ? qiblaDialog.widgetRoot.qiblaInfo : ({ valid: false })
    readonly property int lang: qiblaDialog.widgetRoot ? qiblaDialog.widgetRoot.languageIndex : 0

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.mediumSpacing
        LayoutMirroring.enabled: qiblaDialog.lang === 1
        LayoutMirroring.childrenInherit: true

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Information
            visible: !qiblaDialog.qiblaInfo || !qiblaDialog.qiblaInfo.valid
            text: qiblaDialog.lang === 1
                ? "يرجى إدخال إحداثيات موقعك (خط العرض والطول) في الإعدادات لحساب اتجاه القبلة محلياً."
                : (qiblaDialog.lang === 2
                    ? "Kıble yönünü yerel olarak hesaplamak için lütfen ayarlardan enlem ve boylam girin."
                    : "Please set your latitude and longitude in settings to calculate Qibla direction locally.")
        }

        // Compass Canvas (static geographic north at top; not a live sensor)
        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.gridUnit * 11
            Layout.preferredHeight: Kirigami.Units.gridUnit * 11
            visible: qiblaDialog.qiblaInfo && qiblaDialog.qiblaInfo.valid

            Canvas {
                id: compassCanvas
                anchors.fill: parent
                readonly property real bearingDeg: (qiblaDialog.qiblaInfo && qiblaDialog.qiblaInfo.valid) ? qiblaDialog.qiblaInfo.bearingDeg : 0
                readonly property color strokeCol: Kirigami.Theme.textColor
                readonly property color accentCol: Kirigami.Theme.highlightColor

                onBearingDegChanged: requestPaint()
                onStrokeColChanged: requestPaint()
                onAccentColChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const cx = width / 2;
                    const cy = height / 2;
                    const r = Math.min(cx, cy) - 18;

                    // Outer circle
                    ctx.beginPath();
                    ctx.arc(cx, cy, r, 0, Math.PI * 2);
                    ctx.strokeStyle = Qt.rgba(strokeCol.r, strokeCol.g, strokeCol.b, 0.25);
                    ctx.lineWidth = 2;
                    ctx.stroke();

                    // Inner subtle ring
                    ctx.beginPath();
                    ctx.arc(cx, cy, r * 0.72, 0, Math.PI * 2);
                    ctx.strokeStyle = Qt.rgba(strokeCol.r, strokeCol.g, strokeCol.b, 0.10);
                    ctx.lineWidth = 1;
                    ctx.stroke();

                    // Cardinal & intercardinal ticks
                    for (let deg = 0; deg < 360; deg += 30) {
                        const rad = ((deg - 90) * Math.PI) / 180;
                        const inner = (deg % 90 === 0) ? r - 10 : r - 5;
                        ctx.beginPath();
                        ctx.moveTo(cx + Math.cos(rad) * inner, cy + Math.sin(rad) * inner);
                        ctx.lineTo(cx + Math.cos(rad) * r, cy + Math.sin(rad) * r);
                        ctx.strokeStyle = Qt.rgba(strokeCol.r, strokeCol.g, strokeCol.b, deg % 90 === 0 ? 0.65 : 0.25);
                        ctx.lineWidth = deg % 90 === 0 ? 2 : 1;
                        ctx.stroke();
                    }

                    // Cardinal labels (geographic)
                    const labels = qiblaDialog.lang === 1
                        ? ["ش", "ق", "ج", "غ"]
                        : (qiblaDialog.lang === 2 ? ["K", "D", "G", "B"] : ["N", "E", "S", "W"]);
                    ctx.font = "bold 12px sans-serif";
                    ctx.textAlign = "center";
                    ctx.textBaseline = "middle";
                    ctx.fillStyle = strokeCol;
                    ctx.fillText(labels[0], cx, cy - r - 11);
                    ctx.fillText(labels[1], cx + r + 11, cy);
                    ctx.fillText(labels[2], cx, cy + r + 11);
                    ctx.fillText(labels[3], cx - r - 11, cy);

                    // Qibla arc from North
                    const qRad = ((bearingDeg - 90) * Math.PI) / 180;
                    ctx.beginPath();
                    ctx.arc(cx, cy, r * 0.42, -Math.PI / 2, qRad, false);
                    ctx.strokeStyle = Qt.rgba(accentCol.r, accentCol.g, accentCol.b, 0.45);
                    ctx.lineWidth = 3;
                    ctx.stroke();

                    // Qibla arrow
                    ctx.save();
                    ctx.translate(cx, cy);
                    ctx.rotate((bearingDeg * Math.PI) / 180);
                    ctx.beginPath();
                    ctx.moveTo(0, -(r - 8));
                    ctx.lineTo(9, 6);
                    ctx.lineTo(0, -2);
                    ctx.lineTo(-9, 6);
                    ctx.closePath();
                    ctx.fillStyle = accentCol;
                    ctx.fill();
                    ctx.restore();

                    // Center dot
                    ctx.beginPath();
                    ctx.arc(cx, cy, 4, 0, Math.PI * 2);
                    ctx.fillStyle = strokeCol;
                    ctx.fill();
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: qiblaDialog.qiblaInfo && qiblaDialog.qiblaInfo.valid

            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.pointSize: Kirigami.Theme.defaultFont.pointSize + 3
                font.weight: Font.Bold
                font.features: ({ "tnum": 1 })
                text: {
                    if (!qiblaDialog.qiblaInfo || !qiblaDialog.qiblaInfo.valid) return "";
                    const deg = qiblaDialog.qiblaInfo.bearingDeg.toFixed(1) + "°";
                    const card = qiblaDialog.lang === 1
                        ? qiblaDialog.qiblaInfo.cardinal.ar
                        : (qiblaDialog.lang === 2 ? qiblaDialog.qiblaInfo.cardinal.tr : qiblaDialog.qiblaInfo.cardinal.en);
                    return qiblaDialog.widgetRoot.toNativeDigits(deg) + " (" + card + ")";
                }
            }

            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                opacity: 0.85
                text: {
                    if (!qiblaDialog.qiblaInfo || !qiblaDialog.qiblaInfo.valid) return "";
                    const km = qiblaDialog.widgetRoot.toNativeDigits(Math.round(qiblaDialog.qiblaInfo.distanceKm).toString());
                    if (qiblaDialog.lang === 1) return "المسافة التقريبية إلى مكة: " + km + " كم";
                    if (qiblaDialog.lang === 2) return "Mekke'ye yaklaşık mesafe: " + km + " km";
                    return "Approx. distance to Makkah: " + km + " km";
                }
            }

            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.65
                wrapMode: Text.WordWrap
                text: qiblaDialog.lang === 1
                    ? "زاوية محسوبة محلياً باتجاه الشمال الجغرافي من إحداثياتك (لا يستخدم حساس بوصلة)."
                    : (qiblaDialog.lang === 2
                        ? "Koordinatlarınızdan coğrafi kuzeye göre hesaplanır (donanım pusulası kullanılmaz)."
                        : "Bearing computed locally from coordinates relative to geographic North (no compass sensor).")
            }
        }
    }

    onOpened: {
        compassCanvas.requestPaint();
    }
}
