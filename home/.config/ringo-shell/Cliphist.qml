import Quickshell
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    clip: true

    property bool shown: false
    property int selectedIndex: 0
    property string searchQuery: ""
    property string deletingId: ""
    property string collapsingId: ""
    property bool imgFullPreview: false
    property int previewSlideDir: 1  // 1 = down/next, -1 = up/prev

    signal closeRequested()
    signal previewToggled(bool active)

    visible: opacity > 0
    opacity: shown ? 1 : 0

    // Hosted in a Loader: it is created already shown, so open from onCompleted too.
    Component.onCompleted: if (shown) Qt.callLater(root.opened)
    onShownChanged: if (shown) root.opened()

    function opened(): void {
        CliphistModel.refresh()
        searchQuery = ""
        searchInput.text = ""
        selectedIndex = 0
        searchInput.forceActiveFocus()
    }

    onSearchQueryChanged: {
        CliphistModel.searchQuery = searchQuery
        selectedIndex = 0
    }

    function refresh() {
        CliphistModel.refresh()
    }

    function copySelected() {
        if (CliphistModel.count === 0) return
        CliphistModel.copyItem(selectedIndex)
        root.closeRequested()
    }

    function deleteSelected() {
        if (CliphistModel.count === 0) return
        let entry = CliphistModel.get(selectedIndex)
        root.deletingId = entry.id
        holdRedTimer.entryId = entry.id
        holdRedTimer.restart()
    }

    function imgFullPreviewSelected() {
        let entry = CliphistModel.count > 0 ? CliphistModel.get(root.selectedIndex) : null
        if (!entry || !entry.isImage) return

        imgFullPreview = !imgFullPreview
        root.previewToggled(imgFullPreview)
    }

    function findAdjacentImageIndex(direction) {
        if (CliphistModel.count === 0) return -1
        let idx = root.selectedIndex
        for (let i = 0; i < CliphistModel.count; i++) {
            idx = (idx + direction + CliphistModel.count) % CliphistModel.count
            let e = CliphistModel.get(idx)
            if (e && e.isImage) return idx
        }
        return -1
    }

    Timer {
        id: holdRedTimer
        property string entryId: ""
        interval: 160
        repeat: false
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
        repeat: false
        onTriggered: {
            let currentIdx = root.selectedIndex
            let savedContentY = listView.contentY

            CliphistModel.deleteById(entryId)

            root.deletingId = ""
            root.collapsingId = ""

            let newLength = CliphistModel.count
            if (newLength === 0) root.selectedIndex = -1
            else if (currentIdx >= newLength) root.selectedIndex = newLength - 1
            else root.selectedIndex = currentIdx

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
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
                clip: true
                readOnly: imgFullPreview

                onTextChanged: root.searchQuery = text

                Text {
                    text: "search clips..."
                    color: Theme.fg3
                    font: searchInput.font
                    visible: searchInput.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                }

                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Down) {
                        if (imgFullPreview) {
                            let next = root.findAdjacentImageIndex(1)
                            if (next !== -1) {
                                root.previewSlideDir = 1
                                root.selectedIndex = next
                            }
                        } else if (CliphistModel.count > 0) {
                            root.selectedIndex = (root.selectedIndex + 1) % CliphistModel.count
                        }
                        listView.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Up) {
                        if (imgFullPreview) {
                            let prev = root.findAdjacentImageIndex(-1)
                            if (prev !== -1) {
                                root.previewSlideDir = -1
                                root.selectedIndex = prev
                            }
                        } else if (CliphistModel.count > 0) {
                            root.selectedIndex = root.selectedIndex <= 0 ? CliphistModel.count - 1 : root.selectedIndex - 1
                        }
                        listView.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.copySelected()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Escape) {
                        event.accepted = true
                        if (imgFullPreview) {
                            imgFullPreview = false
                            previewToggled(false)
                        } else {
                            root.closeRequested()
                        }
                    } else if (event.key === Qt.Key_Delete) {
                        root.deleteSelected()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Tab) {
                        root.imgFullPreviewSelected()
                        event.accepted = true
                    }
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

                sourceComponent: Component {
                    Item {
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
            highlightMoveDuration: Theme.motionFast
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

                RowLayout {
                    required property var modelData
                    spacing: 4
                    Rectangle {
                        radius: Theme.radiusXs
                        color: Theme.chipBg
                        border.width: 1
                        border.color: Theme.cardBorder
                        implicitWidth: 20; implicitHeight: 14
                        Text { anchors.centerIn: parent; text: modelData[0]; color: Theme.fg4; font { pixelSize: Theme.fontXs; weight: 600 } }
                    }
                    Text { text: modelData[1]; color: Theme.fg5; font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 } }
                }
            }
        }
    }
}
