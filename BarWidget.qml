import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "oxidiu.powerdraw"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property real watts: 0
  property string source: "rapl"
  property real joules: 0
  property double lastMs: 0

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Process {
    id: sampler
    running: true
    command: [Qt.resolvedUrl("sample.sh").toString().replace("file://", "")]
    stdout: SplitParser {
      onRead: function(line) {
        var p = String(line).trim().split(" ")
        var w = parseFloat(p[0])
        if (isNaN(w)) return
        var now = Date.now()
        if (root.lastMs > 0) root.joules += w * Math.min(now - root.lastMs, 10000) / 1000
        root.lastMs = now
        root.watts = w
        root.source = p[1] === "battery" ? "battery" : "rapl"
      }
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󱐋 " + Commons.I18n.formatNumber(root.watts, 1) + " W · " + Commons.I18n.formatNumber(root.joules / 3.6e6, 3) + " kWh"
    tooltipText: strings.t("tooltip")
      .arg(Commons.I18n.formatNumber(root.watts, 1))
      .arg(Commons.I18n.formatNumber(root.joules / 3.6e6, 3))
      .arg(strings.t("src." + root.source))
    onPressed: function(mouseButton) { if (mouseButton === Qt.RightButton) root.joules = 0 }
  }
}
