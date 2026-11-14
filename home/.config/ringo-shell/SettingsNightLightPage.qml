import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
ColumnLayout {
  id: nightLightPage
  anchors.fill: parent
  spacing: 8
  visible: panel.page === "nightlight"

  Rectangle {
    id: nlEnable
    Layout.fillWidth: true
    Layout.preferredHeight: 36
    radius: Theme.radiusLg
    color: panel.selectedIndex === 1 || nlEnableHover.hovered ? Theme.bg5 : "transparent"
    border.width: panel.selectedIndex === 1 ? 1 : 0
    border.color: Theme.accent
    Behavior on color { ColorAnimation { duration: Theme.motionFast } }

    HoverHandler { id: nlEnableHover }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        panel.selectRow(1)
        NightLightController.enabled = !NightLightController.enabled
      }
    }

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 10
      anchors.rightMargin: 10
      spacing: 8

      Text {
        text: "\uf186"
        color: panel.selectedIndex === 1 ? Theme.accent : Theme.fg4
        font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
      }

      Text {
        Layout.fillWidth: true
        text: "Night light"
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
      }

      Rectangle {
        Layout.preferredWidth: 28
        Layout.preferredHeight: 16
        radius: Theme.radiusMd
        color: NightLightController.enabled ? Theme.accent : Theme.chipBg
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }

        Rectangle {
          width: 12
          height: 12
          y: 2
          x: NightLightController.enabled ? 14 : 2
          radius: Theme.radiusSm
          color: NightLightController.enabled ? Theme.bg : Theme.fg4
          Behavior on x { NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut } }
          Behavior on color { ColorAnimation { duration: Theme.motionFast } }
        }
      }
    }
  }

  Repeater {
    model: panel.lightSliders

    delegate: Item {
      id: sliderRow
      readonly property var spec: modelData
      property real liveValue: panel.lightSliderValue(spec.key)
      property real dragValue: 0

      Component.onCompleted: dragValue = liveValue
      onLiveValueChanged: if (!sliderMouse.pressed) dragValue = liveValue

      Layout.fillWidth: true
      Layout.preferredHeight: 54

      Rectangle {
        anchors.fill: parent
        radius: Theme.radiusLg
        color: panel.selectedIndex === 2 + index ? Theme.bg5 : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
      }

      ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        spacing: 4

        RowLayout {
          Layout.fillWidth: true

          Text {
            text: spec.label
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
          }

          Text {
            Layout.fillWidth: true
            text: spec.unit === "K"
                  ? Math.round(sliderRow.dragValue) + "K"
                  : sliderRow.dragValue.toFixed(2)
            color: Theme.fg4
            horizontalAlignment: Text.AlignRight
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
          }
        }

        Rectangle {
          id: sliderTrack
          Layout.fillWidth: true
          Layout.preferredHeight: 6
          radius: Theme.radiusXs
          color: Theme.bgD
          border.width: 1
          border.color: Theme.cardBorder

          Rectangle {
            width: sliderTrack.width * (sliderRow.dragValue - spec.from) / (spec.to - spec.from)
            height: parent.height
            radius: Theme.radiusXs
            color: Theme.accent
          }

          Rectangle {
            width: 12
            height: 12
            radius: Theme.radiusSm
            x: Math.max(0, Math.min(sliderTrack.width - width,
                 sliderTrack.width * (sliderRow.dragValue - spec.from) / (spec.to - spec.from) - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.accent
            border.width: 2
            border.color: Theme.bg
          }

          MouseArea {
            id: sliderMouse
            anchors.fill: parent
            anchors.topMargin: -12
            anchors.bottomMargin: -12
            cursorShape: Qt.PointingHandCursor

            onPressed: (mouse) => {
              panel.selectRow(2 + index)
              updateFromX(mouse.x)
            }
            onPositionChanged: (mouse) => {
              if (pressed) updateFromX(mouse.x)
            }
            onReleased: panel.setLightSliderValue(spec.key, sliderRow.dragValue)

            function updateFromX(x) {
              const ratio = Math.max(0, Math.min(1, x / width))
              let value = spec.from + ratio * (spec.to - spec.from)
              value = spec.key === "gamma"
                  ? Math.round(value * 20) / 20
                  : Math.round(value / spec.step) * spec.step
              sliderRow.dragValue = value
            }
          }
        }
      }
    }
  }

  Item { Layout.fillHeight: true }
}
