// Copyright (C) 2025 - 2026 Conrad Hübler <Conrad.Huebler@gmx.net>
// Headset panel "View" (Claude Generated 2026): molecule size, reset of its orientation, and
// "Recenter", which lays the panels and the molecule out again around the current head pose, and the
// input mode, controllers or tracked hands (Claude Generated 2026; the desktop View ▸ VR Input menu
// follows it). Comfort (Claude Generated 2026, UX test 2026-10): walking speed and text size, both
// remembered by the desktop (Settings::vrWalkSpeedLevel / vrTextSizeLevel), and the language of
// all panels (Settings::vrLanguage, Claude Generated 2026). Panel layout (Claude Generated 2026):
// three presets and "Free", plus Style.layoutSlots saved free layouts; "Save" arms saving, the next
// slot pressed takes the layout, a slot pressed otherwise loads it. Otherwise pure view state.
import QtQuick
import "VrStyle.js" as Style

VrPanel {
    id: panel

    required property real moleculeSize
    required property bool handInput
    /// Index into Style.walkSpeeds / Style.textScales
    required property int walkSpeedLevel
    required property int textSizeLevel
    /// Languages with a translation ({code, name}, VrSession.languages) and the one in use; a choice
    /// sends languageChosen(code). Claude Generated 2026.
    required property var languages
    required property string language
    signal languageChosen(string code)
    signal walkSpeedChosen(int level)
    signal textSizeChosen(int level)
    signal sizeDown()
    signal sizeUp()
    signal resetRotation()
    signal recenter()
    /// "Controllers" (false) or "Hands" (true) was pressed.
    signal inputChosen(bool hands)
    /// Panel layout in use ("close", "wide", "flat", "free") and which slots hold a saved layout
    required property string panelLayout
    required property var savedLayouts
    signal layoutChosen(string name)
    signal layoutSaveRequested(int slot)
    signal layoutLoadRequested(int slot)
    /// "Save" pressed: the next slot pressed stores the layout
    property bool savingLayout: false
    /// Short confirmation below the slots ("Layout 2 saved"), cleared after a few seconds
    property string layoutMessage: ""
    onLayoutMessageChanged: if (layoutMessage !== "") layoutMessageTimer.restart()
    Timer {
        id: layoutMessageTimer
        interval: 4000
        onTriggered: panel.layoutMessage = ""
    }

    //% "View"
    title: qsTrId("vr.menu.view")
    width: 330

    VrStepper {
        //% "Size"
        label: qsTrId("vr.view.size")
        value: panel.moleculeSize.toFixed(0) + " cm"
        onDecrease: panel.sizeDown()
        onIncrease: panel.sizeUp()
    }

    Row {
        id: viewRow
        spacing: Style.spacing
        readonly property real buttonWidth: (parent.width - spacing) / 2
        VrButton {
            width: viewRow.buttonWidth
            //% "Reset"
            text: qsTrId("vr.view.reset")
            onClicked: panel.resetRotation()
        }
        VrButton {
            width: viewRow.buttonWidth
            //% "Recenter"
            text: qsTrId("vr.view.recenter")
            onClicked: panel.recenter()
        }
    }

    // Choices of three: walking speed (controllers' left stick) and text size of all panels.
    // Label on the left, the choices on the right, one row each (keeps the panel low).
    component Choice: Row {
        id: choice
        property string label
        property var names: []
        property int current: 0
        signal chosen(int index)
        width: parent ? parent.width : 268
        spacing: Style.spacing
        Text {
            id: choiceLabel
            width: 62
            height: 40
            verticalAlignment: Text.AlignVCenter
            text: choice.label
            color: Style.textDim
            font.pixelSize: Style.fontSmall
            wrapMode: Text.Wrap
        }
        Row {
            id: choiceRow
            spacing: 4
            readonly property real buttonWidth: (choice.width - choiceLabel.width - choice.spacing
                                                 - (choice.names.length - 1) * spacing) / Math.max(1, choice.names.length)
            Repeater {
                model: choice.names
                delegate: VrButton {
                    required property int index
                    required property string modelData
                    width: choiceRow.buttonWidth
                    height: 40
                    leftPadding: 2
                    rightPadding: 2
                    font.pixelSize: Style.fontSmall + 1
                    text: modelData
                    tone: "ghost"
                    highlighted: index === choice.current
                    onClicked: choice.chosen(index)
                }
            }
        }
    }

    Choice {
        visible: !panel.handInput   // hands walk in the room
        //% "Speed"
        label: qsTrId("vr.view.speed")
        names: [
            //% "Slow"
            qsTrId("vr.view.speedSlow"),
            //% "Normal"
            qsTrId("vr.view.speedNormal"),
            //% "Fast"
            qsTrId("vr.view.speedFast") ]
        current: panel.walkSpeedLevel
        onChosen: (index) => panel.walkSpeedChosen(index)
    }
    Choice {
        //% "Text size"
        label: qsTrId("vr.view.textSize")
        names: [
            //% "Normal"
            qsTrId("vr.view.textNormal"),
            //% "Large"
            qsTrId("vr.view.textLarge"),
            //: extra large text
            //% "XL"
            qsTrId("vr.view.textExtraLarge") ]
        current: panel.textSizeLevel
        onChosen: (index) => panel.textSizeChosen(index)
    }
    Choice {
        visible: panel.languages.length > 1
        //% "Language"
        label: qsTrId("vr.view.language")
        names: panel.languages.map(entry => entry.name)
        current: Math.max(0, panel.languages.findIndex(entry => entry.code === panel.language))
        onChosen: (index) => panel.languageChosen(panel.languages[index].code)
    }

    // ---- panel layout (Claude Generated 2026) ----
    Choice {
        //% "Layout"
        label: qsTrId("vr.view.layout")
        names: [
            //: panel layout: within arm's reach
            //% "Close"
            qsTrId("vr.view.layoutClose"),
            //: panel layout: spread around the user
            //% "Wide"
            qsTrId("vr.view.layoutWide"),
            //: panel layout: all panels in one plane in front of the user
            //% "Flat"
            qsTrId("vr.view.layoutFlat"),
            //: panel layout: each panel where the user put it
            //% "Free"
            qsTrId("vr.view.layoutFree") ]
        current: ["close", "wide", "flat", "free"].indexOf(panel.panelLayout)
        onChosen: (index) => {
            panel.savingLayout = false
            panel.layoutChosen(["close", "wide", "flat", "free"][index])
        }
    }
    Row {
        id: slotRow
        width: parent.width
        spacing: Style.spacing
        Text {
            width: 62
            height: 40
            verticalAlignment: Text.AlignVCenter
            //: saved panel layouts
            //% "Saved"
            text: qsTrId("vr.view.layoutSaved")
            color: Style.textDim
            font.pixelSize: Style.fontSmall
            wrapMode: Text.Wrap
        }
        Row {
            spacing: 4
            Repeater {
                model: Style.layoutSlots
                delegate: VrButton {
                    required property int index
                    readonly property bool filled: panel.savedLayouts[index] === true
                    width: 44
                    height: 40
                    leftPadding: 2
                    rightPadding: 2
                    font.pixelSize: Style.fontSmall + 1
                    text: (index + 1) + (filled ? " •" : "")
                    tone: "ghost"
                    highlighted: panel.savingLayout
                    enabled: panel.savingLayout || filled
                    onClicked: {
                        if (panel.savingLayout) {
                            panel.layoutSaveRequested(index)
                            //: %1 is the number of the slot
                            //% "Layout %1 saved"
                            panel.layoutMessage = qsTrId("vr.view.layoutSavedTo").arg(index + 1)
                        } else {
                            panel.layoutLoadRequested(index)
                            //: %1 is the number of the slot
                            //% "Layout %1 loaded"
                            panel.layoutMessage = qsTrId("vr.view.layoutLoadedFrom").arg(index + 1)
                        }
                        panel.savingLayout = false
                    }
                }
            }
        }
        VrButton {
            width: slotRow.width - 62 - slotRow.spacing - Style.layoutSlots * 44 - (Style.layoutSlots - 1) * 4 - slotRow.spacing
            height: 40
            leftPadding: 2
            rightPadding: 2
            font.pixelSize: Style.fontSmall + 1
            //% "Save"
            text: qsTrId("vr.view.layoutSave")
            tone: "ghost"
            selected: panel.savingLayout
            onClicked: panel.savingLayout = !panel.savingLayout
        }
    }
    Text {
        width: parent.width
        visible: text !== ""
        text: panel.savingLayout
              //% "Press a number to save the layout there."
              ? qsTrId("vr.view.layoutChooseSlot")
              : panel.layoutMessage !== "" ? panel.layoutMessage
              : panel.panelLayout === "free"
                //% "Hold a panel's handle to move and tilt it."
                ? qsTrId("vr.view.layoutFreeHint")
                : ""
        color: Style.textDim
        font.pixelSize: Style.fontSmall
        wrapMode: Text.Wrap
    }

    // Each mode clicks with its own gesture, so either button is reachable from the other mode.
    Row {
        id: inputRow
        spacing: Style.spacing
        readonly property real buttonWidth: (parent.width - spacing) / 2
        VrButton {
            width: inputRow.buttonWidth
            //% "Controllers"
            text: qsTrId("vr.view.controllers")
            tone: "ghost"
            highlighted: !panel.handInput
            onClicked: panel.inputChosen(false)
        }
        VrButton {
            width: inputRow.buttonWidth
            //% "Hands"
            text: qsTrId("vr.view.hands")
            tone: "ghost"
            highlighted: panel.handInput
            onClicked: panel.inputChosen(true)
        }
    }
}
