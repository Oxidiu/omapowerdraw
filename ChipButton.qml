import QtQuick
import qs.Commons
import qs.Commons as Commons

// A toggle button: outlined in the theme's accent colour while checked.
Rectangle {
  id: root

  property string label: ""
  property bool checked: false
  signal clicked()

  readonly property color accent: Commons.Color.accent
  readonly property color fg: Commons.Color.popups.text

  implicitWidth: text.implicitWidth + Style.space(20)
  implicitHeight: text.implicitHeight + Style.space(10)
  radius: Style.cornerRadius
  color: checked ? Qt.rgba(accent.r, accent.g, accent.b, 0.16)
                 : (mouse.containsMouse ? Qt.rgba(fg.r, fg.g, fg.b, 0.08) : "transparent")
  border.width: Math.max(1, Style.space(1))
  border.color: checked ? accent : Qt.rgba(fg.r, fg.g, fg.b, 0.28)

  Behavior on color { ColorAnimation { duration: Style.duration(100) } }
  Behavior on border.color { ColorAnimation { duration: Style.duration(100) } }

  Text {
    id: text
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: root.label
    color: root.checked ? root.accent : root.fg
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
