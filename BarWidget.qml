import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "oxidiu.omapowerdraw"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property real watts: 0
  property string source: "rapl"
  property real dayJoules: 0    // energy used today
  property real monthJoules: 0  // energy this calendar month
  property var hist: ({ months: [], years: [] })
  property bool popupOpen: false

  // What the bar shows: any of "watts", "day", "month" (shell.json: show).
  readonly property var shown: String(setting("show", "watts,day")).split(",").map(function(s) { return s === "session" ? "day" : s }).filter(function(s) { return s !== "" })
  readonly property string chartMode: setting("chart", "months") === "years" ? "years" : "months"
  readonly property var formatLocale: Qt.locale(Commons.I18n.formatLocale)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function fmt(v, d) { return Commons.I18n.formatNumber(v, d) }
  function kwh(j) { return j / 3.6e6 }
  function isShown(key) { return shown.indexOf(key) !== -1 }

  readonly property string barText: {
    // A vertical bar is narrow: a compact stack of icon, watts and unit; the
    // rest is in the popup.
    if (vertical) return "󱐋" + (isShown("watts") ? "\n" + Math.round(watts) + "\nW" : "")
    var parts = []
    if (isShown("watts")) parts.push(fmt(watts, 1) + " W")
    if (isShown("day")) parts.push(strings.t("bar.day").arg(fmt(kwh(dayJoules), 3)))
    if (isShown("month")) parts.push(strings.t("bar.month").arg(fmt(kwh(monthJoules), 2)))
    return "󱐋" + (parts.length ? " " + parts.join(" · ") : "")
  }

  readonly property var chartEntries: {
    var out = []
    var src = chartMode === "years" ? hist.years : hist.months
    for (var i = 0; i < src.length; i++) {
      var key = String(src[i][0])
      if (chartMode === "years") {
        out.push({ label: key, tip: key, value: src[i][1] })
      } else {
        var m = parseInt(key.substring(5, 7)) - 1
        out.push({
          label: formatLocale.monthName(m, Locale.ShortFormat),
          tip: formatLocale.monthName(m, Locale.LongFormat) + " " + key.substring(0, 4),
          value: src[i][1]
        })
      }
    }
    return out
  }

  function saveSetting(name, value) {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    entry[name] = value
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function toggleShown(key) {
    var next = shown.filter(function(s) { return s !== key })
    if (next.length === shown.length) next.push(key)
    var order = ["watts", "day", "month"]
    next.sort(function(a, b) { return order.indexOf(a) - order.indexOf(b) })
    saveSetting("show", next.join(","))
  }

  function close() { popupOpen = false }

  Process {
    id: sampler
    running: true
    command: ["python3", Qt.resolvedUrl("sample.py").toString().replace("file://", "")]
    stdout: SplitParser {
      onRead: function(line) {
        var text = String(line)
        if (text.indexOf("hist ") === 0) {
          try { root.hist = JSON.parse(text.substring(5)) } catch (e) {}
          return
        }
        var p = text.trim().split(" ")
        var w = parseFloat(p[0])
        if (isNaN(w)) return
        root.watts = w
        root.source = (p[1] === "battery" || p[1] === "none") ? p[1] : "rapl"
        var s = parseFloat(p[2]); if (!isNaN(s)) root.dayJoules = s
        var m = parseFloat(p[3]); if (!isNaN(m)) root.monthJoules = m
      }
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.barText
    tooltipText: root.popupOpen ? "" : strings.t("tooltip")
      .arg(fmt(root.watts, 1))
      .arg(fmt(root.kwh(root.dayJoules), 3))
      .arg(strings.t("src." + root.source))
    onPressed: function(mouseButton) { root.popupOpen = !root.popupOpen }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(380))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      Row {
        width: parent.width
        Text {
          width: parent.width / 2
          textFormat: Text.PlainText
          text: strings.t("title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
        Text {
          width: parent.width / 2
          horizontalAlignment: Text.AlignRight
          textFormat: Text.PlainText
          text: root.fmt(root.watts, 1) + " W"
          color: Commons.Color.accent
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: strings.t("src." + root.source)
        color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.65)
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      Text {
        textFormat: Text.PlainText
        text: strings.t("showInBar")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
      }
      Flow {
        width: parent.width
        spacing: Style.space(6)
        ChipButton { label: strings.t("chip.watts"); checked: root.isShown("watts"); onClicked: root.toggleShown("watts") }
        ChipButton { label: strings.t("chip.day"); checked: root.isShown("day"); onClicked: root.toggleShown("day") }
        ChipButton { label: strings.t("chip.month"); checked: root.isShown("month"); onClicked: root.toggleShown("month") }
      }

      Row {
        width: parent.width
        Text {
          width: parent.width / 2
          textFormat: Text.PlainText
          text: strings.t("row.day")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
        Text {
          width: parent.width / 2
          horizontalAlignment: Text.AlignRight
          textFormat: Text.PlainText
          text: root.fmt(root.kwh(root.dayJoules), 3) + " kWh"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
      }
      Row {
        width: parent.width
        Text {
          width: parent.width / 2
          textFormat: Text.PlainText
          text: strings.t("row.month")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
        Text {
          width: parent.width / 2
          horizontalAlignment: Text.AlignRight
          textFormat: Text.PlainText
          text: root.fmt(root.kwh(root.monthJoules), 2) + " kWh"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
      }

      Row {
        spacing: Style.space(6)
        ChipButton { label: strings.t("chart.months"); checked: root.chartMode === "months"; onClicked: root.saveSetting("chart", "months") }
        ChipButton { label: strings.t("chart.years"); checked: root.chartMode === "years"; onClicked: root.saveSetting("chart", "years") }
      }

      HistChart {
        width: parent.width
        entries: root.chartEntries
      }

    }
  }
}
