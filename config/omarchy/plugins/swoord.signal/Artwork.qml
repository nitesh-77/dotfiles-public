import QtQuick
import qs.Commons

Item {
  id: root

  property string artwork: ""
  property string appIcon: ""
  property color foreground
  property int placeholderSize: Style.font.heading
  property bool crop: false

  clip: true

  Image {
    id: cover
    anchors.fill: parent
    source: root.artwork
    asynchronous: true
    fillMode: root.crop ? Image.PreserveAspectCrop : Image.PreserveAspectFit
    sourceSize: Qt.size(
      Math.ceil(width * Screen.devicePixelRatio * (root.crop ? 2 : 1)),
      Math.ceil(height * Screen.devicePixelRatio * (root.crop ? 2 : 1))
    )
    visible: status === Image.Ready
  }

  Image {
    id: app
    anchors.centerIn: parent
    width: Math.min(parent.width, parent.height, Style.space(36))
    height: width
    source: cover.visible ? "" : root.appIcon
    fillMode: Image.PreserveAspectFit
    visible: !cover.visible && status === Image.Ready
  }

  Text {
    anchors.centerIn: parent
    visible: !cover.visible && !app.visible
    text: "♪"
    color: root.foreground
    font.pixelSize: root.placeholderSize
  }
}
