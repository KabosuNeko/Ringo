import Quickshell
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    clip: true

    property int selectedIndex: 0
    property string deletingId: ""
    property string collapsingId: ""
    property bool imgFullPreview: false
    property int previewSlideDir: 1  // 1 = down/next, -1 = up/prev

    signal closeRequested()

    Component.onCompleted: {
        CliphistModel.searchQuery = ""
        CliphistModel.refresh()
    }

    function copySelected() {
        if (CliphistModel.count === 0) return
        CliphistModel.copyItem(selectedIndex)
        root.closeRequested()
    }

    function deleteSelected() {
        if (CliphistModel.count === 0) return
        root.deletingId = CliphistModel.get(selectedIndex).id
        holdRedTimer.entryId = root.deletingId
        holdRedTimer.restart()
    }

    function togglePreview(): void {
        if (CliphistModel.get(root.selectedIndex)?.isImage) imgFullPreview = !imgFullPreview
    }

    // the next row, or in the preview the next picture
    function move(step: int): void {
        const count = CliphistModel.count
        for (let i = 1; i <= count; i++) {
            const at = (Math.max(0, selectedIndex) + step * i + count * i) % count
            if (imgFullPreview && !CliphistModel.get(at).isImage) continue
            previewSlideDir = step
            selectedIndex = at
            break
        }
        listView.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    Timer {
        id: holdRedTimer
        property string entryId: ""
        interval: 160
        onTriggered: {
            root.collapsingId = entryId
            removeTimer.entryId = entryId
            removeTimer.restart()
        }
    }

    Timer {
        id: removeTimer
        property string entryId: ""
        interval: Theme.motionSlow  // the collapse animation below
        onTriggered: {
            let currentIdx = root.selectedIndex
            let savedContentY = listView.contentY

            CliphistModel.deleteById(entryId)

            root.deletingId = ""
            root.collapsingId = ""

            root.selectedIndex = Math.min(currentIdx, CliphistModel.count - 1)

            Qt.callLater(() => {
                let maxY = Math.max(0, listView.contentHeight - listView.height)
                listView.contentY = Math.min(savedContentY, maxY)
                listView.positionViewAtIndex(root.selectedIndex, ListView.Contain)
            })
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: imgFullPreview ? Theme.radiusPanel : Theme.radiusXl
        color: Theme.bg
        border.color: Theme.borderBg2
        border.width: 1
        clip: true
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8
        clip: true

        RowLayout {
          width: parent.width
          visible: !imgFullPreview

          Text {
              text: "Clipboard History"
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 700 }
                font.letterSpacing: 0.5
              Layout.alignment: Qt.AlignLeft
              Layout.leftMargin: 4
          }

          Text {
            text: CliphistModel.paused ? "Paused: resume" : "Pause"
            color: CliphistModel.paused || pauseHover.containsMouse ? Theme.accent : Theme.fg4
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
            Layout.fillWidth: true
            Layout.leftMargin: 8

            MouseArea {
              id: pauseHover
              width: parent.implicitWidth
              height: parent.height
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              Accessible.role: Accessible.Button
              Accessible.name: CliphistModel.paused ? "Resume the clipboard history" : "Pause the clipboard history"
              onClicked: CliphistModel.setPaused(!CliphistModel.paused)
            }
          }

          Text {
            text: (CliphistModel.count === 0 ? 0 : root.selectedIndex + 1)
                   + " / " + CliphistModel.count + " (" + CliphistModel.totalCount + ")"
            color: Theme.fg4
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 300 }
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: 6
          }
        }

        Rectangle {
            width: parent.width
            height: 26
            radius: Theme.radiusSm
            color: Theme.bg4
            border.color: searchInput.activeFocus ? Theme.borderBgFocus : Theme.borderBg
            border.width: 1
            visible: !imgFullPreview

            TextInput {
                id: searchInput
                focus: true
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
                clip: true
                readOnly: imgFullPreview

                onTextChanged: {
                    CliphistModel.searchQuery = text
                    root.selectedIndex = 0
                }

                Text {
                    text: "search clips..."
                    color: Theme.fg3
                    font: searchInput.font
                    visible: searchInput.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                }

                Keys.onPressed: event => {
                    event.accepted = true
                    if (event.key === Qt.Key_Down) root.move(1)
                    else if (event.key === Qt.Key_Up) root.move(-1)
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.copySelected()
                    else if (event.key === Qt.Key_Escape) { if (imgFullPreview) imgFullPreview = false; else root.closeRequested() }
                    else if (event.key === Qt.Key_Delete) root.deleteSelected()
                    else if (event.key === Qt.Key_Tab) root.togglePreview()
                    else event.accepted = false
                }
            }
        }

        Item {
            width: parent.width
            height: parent.height
            visible: imgFullPreview

            Loader {
                anchors.fill: parent
                active: imgFullPreview
                asynchronous: true

                sourceComponent: Item {
                    anchors.fill: parent

                    readonly property string currentEntryId: CliphistModel.get(root.selectedIndex)?.id ?? ""
                    onCurrentEntryIdChanged: if (CliphistModel.get(root.selectedIndex)?.isImage) CliphistModel.decode(currentEntryId)

                    Image {
                        id: previewImage
                        width: parent.width - 15
                        height: parent.height - 25
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 25
                        anchors.horizontalCenter: parent.horizontalCenter
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        sourceSize: Qt.size(500, 500)

                        opacity: currentEntryId === root.collapsingId ? 0 : (status === Image.Ready ? 1 : 0)
                        Behavior on opacity { NumberAnimation { duration: Theme.motionSlow; easing.type: Theme.easeOut } }

                        source: {
                            const file = CliphistModel.images[currentEntryId]
                            return file ? "file://" + file : ""
                        }

                        property real slideY: 0
                        transform: Translate { y: previewImage.slideY }

                        onSourceChanged: {
                            slideY = root.previewSlideDir * 26
                            slideAnim.restart()
                        }

                        NumberAnimation {
                            id: slideAnim
                            target: previewImage
                            property: "slideY"
                            to: 0
                            duration: Theme.motionSlow
                            easing.type: Theme.easeOut
                        }
                    }

                    Rectangle {
                        anchors.topMargin: 5
                        anchors.fill: previewImage
                        radius: Theme.radiusXl
                        color: Theme.deleting
                        opacity: currentEntryId === root.deletingId ? 0.70 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.easeOut } }
                    }

                    Text {
                        anchors.centerIn: previewImage
                        text: "Deleted"
                        color: "white"
                        font { family: Theme.fontFamily; pixelSize: Theme.fontLg; weight: 600 }
                        opacity: currentEntryId === root.deletingId ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.easeOut } }
                    }

                    Text {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.margins: 2
                        text: (root.selectedIndex + 1) + " / " + CliphistModel.count
                        color: Theme.fg4
                        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 300 }
                    }
                }
            }
        }

        ListView {
            id: listView
            width: parent.width
            height: parent.height - 89
            clip: true
            // keeps the rows across a refresh instead of rebuilding them
            model: ScriptModel { values: CliphistModel.filtered; objectProp: "id" }

            Text {
                anchors.centerIn: parent
                width: parent.width - 24
                visible: CliphistModel.count === 0 && !CliphistModel.loading
                text: CliphistModel.totalCount > 0 ? "No clip has this text"
                    : CliphistModel.paused ? "The history is paused: what you copy is not kept"
                    : "Nothing copied yet. What you copy shows up here."
                color: Theme.fg4
                font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }
            currentIndex: root.selectedIndex
            highlightFollowsCurrentItem: false
            visible: !imgFullPreview

            removeDisplaced: Transition { NumberAnimation { properties: "y"; duration: Theme.motionBase; easing.type: Theme.easeOut } }

            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property string imagePath: CliphistModel.images[modelData.id] ?? ""
                Component.onCompleted: if (modelData.isImage) CliphistModel.decode(modelData.id)

                width: listView.width
                height: modelData.id === root.collapsingId ? 5 : (imagePath ? 55 : 30)
                radius: Theme.radiusSm
                color: modelData.id === root.deletingId ? Theme.deleting : (index === root.selectedIndex ? Theme.focusBg1 : "transparent")
                clip: true
                opacity: modelData.id === root.collapsingId ? 0 : 1

                Behavior on height { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.easeOut } }
                Behavior on opacity { NumberAnimation { duration: Theme.motionSlow; easing.type: Theme.easeOut } }

                Image {
                    anchors.fill: parent
                    anchors.margins: 4
                    source: imagePath ? "file://" + imagePath : ""
                    visible: imagePath !== ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    sourceSize: Qt.size(80, 50)
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    text: modelData.label
                    textFormat: Text.PlainText
                    visible: !imagePath && !imgFullPreview
                    color: Theme.fg
                    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
                    elide: Text.ElideRight
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.selectedIndex = index
                        root.copySelected()
                    }
                }
            }
        }

        // the keys that do something now
        RowLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 14
            spacing: 12
            visible: !imgFullPreview

            Repeater {
                model: {
                    const entry = CliphistModel.get(root.selectedIndex)
                    return [...(entry ? [["↵", "Copy"]] : []), ...(entry?.isImage ? [["Tab", "Preview"]] : []),
                            ...(entry ? [["Del", "Delete"]] : []), ["Esc", "Close"]]
                }

                KeyHint { required property var modelData; key: modelData[0]; action: modelData[1] }
            }
        }
    }
}
