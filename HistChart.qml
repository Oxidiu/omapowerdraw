import QtQuick
import qs.Commons
import qs.Commons as Commons

// Histogram of {label, tip, value} entries. Hovering a column highlights it
// and shows its value in a tooltip next to the cursor.
Item {
  id: root

  property var entries: []
  property string unit: "kWh"
  property int plotHeight: Style.space(110)

  readonly property color accent: Commons.Color.accent
  readonly property color fg: Commons.Color.popups.text
  readonly property int count: Math.max(1, entries.length)
  readonly property real colWidth: width / count
  readonly property real maxValue: {
    var m = 0
    for (var i = 0; i < entries.length; i++) m = Math.max(m, Number(entries[i].value) || 0)
    return m
  }
  property int hovered: -1
  property real mx: 0
  property real my: 0

  implicitHeight: plotHeight + labels.implicitHeight + Style.space(4)

  function fmt(v) { return Commons.I18n.formatNumber(v, v < 1 ? 3 : 2) }

  // Baseline
  Rectangle {
    x: 0; width: parent.width
    y: root.plotHeight
    height: 1
    color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.25)
  }

  Repeater {
    model: root.entries
    delegate: Item {
      required property int index
      required property var modelData
      x: index * root.colWidth
      width: root.colWidth
      height: root.plotHeight

      Rectangle {
        // Faint full-height strip marks the hovered column.
        anchors.fill: parent
        visible: root.hovered === index
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.07)
      }
      Rectangle {
        readonly property real value: Number(modelData.value) || 0
        width: Math.min(root.colWidth * 0.68, Style.space(44))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        height: value <= 0 || root.maxValue <= 0 ? 0 : Math.max(2, Math.round(parent.height * value / root.maxValue))
        radius: Math.min(Style.cornerRadius, width / 2)
        color: root.accent
        opacity: root.hovered === -1 || root.hovered === index ? 1 : 0.55
        Behavior on height { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Style.duration(100) } }
      }
    }
  }

  Row {
    id: labels
    y: root.plotHeight + Style.space(4)
    Repeater {
      model: root.entries
      delegate: Text {
        required property int index
        required property var modelData
        width: root.colWidth
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        text: modelData.label
        elide: Text.ElideRight
        color: root.hovered === index ? root.accent : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.65)
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }

  MouseArea {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: root.plotHeight
    hoverEnabled: true
    onPositionChanged: function(mouse) {
      root.mx = mouse.x
      root.my = mouse.y
      root.hovered = Math.max(0, Math.min(root.entries.length - 1, Math.floor(mouse.x / root.colWidth)))
    }
    onEntered: root.hovered = -1
    onExited: root.hovered = -1
  }

  Rectangle {
    id: tip
    visible: root.hovered >= 0 && root.hovered < root.entries.length
    z: 10
    x: Math.max(0, Math.min(root.width - width, root.mx + Style.space(12)))
    y: Math.max(0, root.my - height - Style.space(8))
    width: tipText.implicitWidth + Style.space(16)
    height: tipText.implicitHeight + Style.space(10)
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border.width: Math.max(1, Style.space(1))
    border.color: root.accent

    Text {
      id: tipText
      anchors.centerIn: parent
      textFormat: Text.PlainText
      horizontalAlignment: Text.AlignHCenter
      text: root.hovered >= 0 && root.hovered < root.entries.length
        ? root.entries[root.hovered].tip + "\n" + root.fmt(Number(root.entries[root.hovered].value) || 0) + " " + root.unit
        : ""
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
}
