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
        var j = parseFloat(p[2])
        if (!isNaN(j)) root.joules = j
        root.watts = w
        root.source = (p[1] === "battery" || p[1] === "none") ? p[1] : "rapl"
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
    onPressed: function(mouseButton) { if (mouseButton === Qt.RightButton) { root.joules = 0; root.bar.run("sh -c 'echo 0 > \"${XDG_RUNTIME_DIR:-/tmp}/oxidiu-powerdraw.joules\"'") } }
  }
}
