import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
  readonly property real dpi: Config.s.dpiScale
  readonly property real textDpi: dpi * Theme.textScale
  property real anchorY: 0
  property bool shown: false

  visible: shown && !LockController.locked
  WlrLayershell.layer: WlrLayershell.Overlay
  WlrLayershell.namespace: "ringo-popup"
  exclusionMode: ExclusionMode.Ignore

  anchors.top: true
  margins.top: anchorY

  implicitWidth: 280 * dpi
  implicitHeight: card.implicitHeight
  color: "transparent"

  Rectangle {
    id: card
    anchors.fill: parent
    implicitHeight: contentCol.implicitHeight + 26 * dpi
    color: Theme.bg
    radius: 20 * dpi

    ColumnLayout {
      id: contentCol
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 14 * dpi
      spacing: 10 * dpi

      RowLayout {
        Layout.fillWidth: true

        Text {
          text: Config.s.weatherLocation
          color: Theme.fg
          font.family: Theme.fontFamily
          font.pixelSize: 12 * textDpi
          font.weight: 500
          font.letterSpacing: 0.5
          Layout.leftMargin: 3 * dpi
          Layout.fillWidth: true
          elide: Text.ElideRight
        }

        Text {
          text: "\uead2"
          color: refreshHover.containsMouse ? Theme.accent : Theme.fg5
          font.family: Theme.nerdFontFamily
          font.pixelSize: 13 * textDpi
          Behavior on color { ColorAnimation { duration: Theme.motionFast } }
          MouseArea {
            id: refreshHover
            Accessible.role: Accessible.Button
            Accessible.name: "Refresh weather"
            anchors.fill: parent
            anchors.margins: -6 * dpi
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: WeatherController.refresh()
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 16 * dpi

        Text {
          text: WeatherController.iconGlyph
          color: WeatherController.iconColor
          font.family: Theme.nerdFontFamily
          font.pixelSize: 32 * textDpi
          Layout.preferredWidth: 45 * dpi
          horizontalAlignment: Text.AlignHCenter
        }

        ColumnLayout {
          spacing: 1 * dpi
          Layout.fillWidth: true
          Text {
            text: WeatherController.loading ? "..."
                : WeatherController.errorMessage.length > 0 ? "—"
                : Math.round(WeatherController.temp) + "°" + (Config.s.weatherUnits === "metric" ? "C" : "F")
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 25 * textDpi
            font.weight: 500
          }
          Text {
            text: WeatherController.condition
            textFormat: Text.PlainText
            color: Theme.fg4
            font.family: Theme.fontFamily
            font.pixelSize: 9 * textDpi
            font.weight: 400
            visible: !WeatherController.loading && WeatherController.errorMessage.length === 0
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 8 * dpi
        visible: !WeatherController.loading && WeatherController.errorMessage.length === 0

        Repeater {
          model: [
            { icon: "\ue34e", color: Theme.warning, value: Math.round(WeatherController.feelsLike) + "°", label: "Feels" },
            { icon: "\ue373", color: Theme.accent, value: WeatherController.humidity + "%", label: "Humidity" },
            { icon: "\ue34b", color: Theme.success, value: Math.round(WeatherController.windSpeed) + " " + WeatherController.windUnit, label: "Wind" }
          ]
          delegate: Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62 * dpi
            radius: 11 * dpi
            color: statHover.containsMouse ? Qt.lighter(Theme.bg2, 1.25) : Theme.bg2
            Behavior on color { ColorAnimation { duration: Theme.motionBase } }

            MouseArea {
              id: statHover
              anchors.fill: parent
              hoverEnabled: true
            }

            ColumnLayout {
              anchors.centerIn: parent
              spacing: 3 * dpi

              Text {
                text: modelData.icon
                color: modelData.color
                font.family: Theme.nerdFontFamily
                font.pixelSize: 13 * textDpi
                Layout.alignment: Qt.AlignHCenter
              }

              Text {
                text: modelData.value
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 9 * textDpi
                font.weight: 600
                Layout.alignment: Qt.AlignHCenter
              }

              Text {
                text: modelData.label
                color: Theme.fg5
                font.family: Theme.fontFamily
                font.pixelSize: 8 * textDpi
                font.letterSpacing: 0.5
                Layout.alignment: Qt.AlignHCenter
              }
            }
          }
        }
      }

      Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1 * dpi; color: Theme.borderBg2 }

      RowLayout {
        Layout.fillWidth: true
        spacing: 0
        visible: !WeatherController.loading && WeatherController.errorMessage.length === 0

        RowLayout {
          spacing: 5 * dpi

          Text {
            text: "\ue34c"
            color: Theme.warning
            font.family: Theme.nerdFontFamily
            font.pixelSize: 13 * textDpi
            Layout.leftMargin: 10 * dpi
          }

          Text {
            text: WeatherController.sunrise
            textFormat: Text.PlainText
            color: Theme.fg3
            font.family: Theme.fontFamily
            font.pixelSize: 9 * textDpi
          }
        }

        Item { Layout.fillWidth: true }

        RowLayout {
          Text {
            text: "\ue34d"
            color: Theme.warning
            font.family: Theme.nerdFontFamily
            font.pixelSize: 13 * textDpi
          }

          Text {
            text: WeatherController.sunset
            textFormat: Text.PlainText
            color: Theme.fg3
            font.family: Theme.fontFamily
            font.pixelSize: 9 * textDpi
            Layout.rightMargin: 10 * dpi
          }
        }
      }

      Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1 * dpi; color: Theme.borderBg2 }

      RowLayout {
        Layout.fillWidth: true
        spacing: 8 * dpi

        Repeater {
          model: WeatherController.forecast
          delegate: ColumnLayout {
            Layout.fillWidth: true
            spacing: 5 * dpi

            Text {
              text: Qt.formatDate(new Date(modelData.date), "ddd")
              color: Theme.fg5
              font.family: Theme.fontFamily
              font.pixelSize: 8 * textDpi
              font.letterSpacing: 0.5
              Layout.alignment: Qt.AlignHCenter
            }

            Text {
              text: modelData.iconGlyph
              color: modelData.iconColor
              font.family: Theme.nerdFontFamily
              font.pixelSize: 16 * textDpi
              Layout.alignment: Qt.AlignHCenter
            }

            Text {
              text: Math.round(modelData.maxTemp) + "°/" + Math.round(modelData.minTemp) + "°"
              color: Theme.fg3
              font.family: Theme.fontFamily
              font.pixelSize: 8 * textDpi
              Layout.alignment: Qt.AlignHCenter
            }
          }
        }
      }

      Text {
        text: "Updated at " + Qt.formatTime(WeatherController.lastUpdated, "hh:mm")
        color: Theme.fg5
        font.family: Theme.fontFamily
        font.pixelSize: 8 * textDpi
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 2 * dpi
      }
    }
  }
}
