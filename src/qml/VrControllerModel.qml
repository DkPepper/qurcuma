// Copyright (C) 2025 - 2026 Conrad Hübler <Conrad.Huebler@gmx.net>
// One hand-held controller as the user sees it in the headset (Claude Generated 2026): the PICO 4 Ultra
// model and, while the user is learning (help or tutorial open), a label at each button saying what
// it does. Tester feedback 2026-11: without a visible controller, users new to PICO headsets could not
// tell A, B, X and Y apart.
//
// A plain Node in the controller's grip space (cm, Qt axes: +x right, +y up, -z forward along the
// handle), so the offline preview can show it too; viewerxr.qml puts it on an XrController with
// poseSpace GripPose, the frame the WebXR Input Profiles models are made for (glTF metres, scaled
// by 100). The model is loaded at run time (RuntimeLoader), from the resources in qurcuma and from the
// source tree in the preview. Models: src/qml/controllers/pico-4u (MIT, see LICENSE.md there).
//
// Labels form a column beside the controller, on the side away from the other hand, upright and
// facing the eye (eyePosition) however the controller is held; a thin line leads from each label to
// a dot on its button. The parts the current tutorial step asks for (activeParts) are lit and pulse.
import QtQuick
import QtQuick3D
import QtQuick3D.AssetUtils
import QtQuick3D.Xr
import "VrStyle.js" as Style

Node {
    id: controllerModel

    /// Right or left controller: picks the model, the button letters and the side the labels stand on
    property bool isRight: true
    /// Labels shown (help or tutorial open)
    property bool labelsVisible: false
    /// Parts to light: "primary" (A/X), "secondary" (B/Y), "stick", "trigger", "grip"
    property var activeParts: []
    /// Scene position the labels turn to (the head)
    property vector3d eyePosition

    /// +1 for the right controller, -1 for the left: x of the button table is mirrored, and the
    /// labels stand outside, away from the other hand.
    readonly property real side: isRight ? 1 : -1

    function buttonPosition(part) {
        var b = Style.controllerButtons[part]
        return Qt.vector3d(side * b.x, b.y, b.z)
    }

    RuntimeLoader {
        id: loader
        source: Qt.resolvedUrl("controllers/pico-4u/" + (controllerModel.isRight ? "right" : "left") + ".glb")
        scale: Qt.vector3d(100, 100, 100)   // glTF metres -> scene centimetres
        onStatusChanged: if (status === RuntimeLoader.Error)
            console.warn("VR controller model could not be loaded:", errorString)
    }

    /// The labels, top to bottom as the parts sit on the controller: part, button letter, text. Texts
    /// follow viewerxr.qml (Hand) and the help panel; keep them in sync.
    readonly property var labels: [
        { part: "secondary", key: isRight ? "B" : "Y",
          //% "Panels on / off"
          text: qsTrId("vr.controller.panels") },
        { part: "primary", key: isRight ? "A" : "X",
          //% "Select atom"
          text: qsTrId("vr.controller.select") },
        { part: "stick", key: "",
          text: isRight
                //% "Turn ◂ ▸  ·  zoom ▴ ▾"
                ? qsTrId("vr.controller.turnZoom")
                //% "Walk"
                : qsTrId("vr.controller.walk") },
        { part: "trigger", key: "",
          //% "Trigger: click, grab, carry"
          text: qsTrId("vr.controller.trigger") },
        { part: "grip", key: "",
          //% "Grip: rotate"
          text: qsTrId("vr.controller.grip") }
    ]

    /// Pulse of the lit parts' dots
    property real pulse: 0
    SequentialAnimation on pulse {
        running: controllerModel.labelsVisible && controllerModel.activeParts.length > 0
        loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: 600; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0; duration: 600; easing.type: Easing.InOutSine }
    }

    Repeater3D {
        model: controllerModel.labels
        delegate: Node {
            id: label
            required property var modelData
            required property int index
            readonly property bool active: controllerModel.activeParts.indexOf(modelData.part) >= 0
            readonly property vector3d button: controllerModel.buttonPosition(modelData.part)
            /// Where the label's near end stands (grip space), set each frame from the eye-facing column
            property vector3d anchor: button
            visible: controllerModel.labelsVisible

            // dot on the button
            Model {
                source: "#Sphere"
                position: label.button
                readonly property real size: (label.active ? 0.9 + 0.4 * controllerModel.pulse : 0.7) / 100   // cm -> #Sphere (radius 50)
                scale: Qt.vector3d(size, size, size)
                pickable: false
                materials: PrincipledMaterial {
                    baseColor: label.active ? Style.controllerMarkerActive : Style.controllerMarker
                    lighting: PrincipledMaterial.NoLighting
                    alphaMode: PrincipledMaterial.Blend
                    opacity: label.active ? 0.95 : 0.8
                }
            }
            // line from the button to the label (#Cylinder: 100 tall along y, radius 50)
            Model {
                readonly property vector3d span: label.anchor.minus(label.button)
                source: "#Cylinder"
                position: label.button.plus(span.times(0.5))
                // the cylinder's y axis turned onto the span
                rotation: {
                    var d = span.normalized()
                    var axis = Qt.vector3d(0, 1, 0).crossProduct(d)
                    var angle = Math.acos(Math.max(-1, Math.min(1, d.y))) * 180 / Math.PI
                    return axis.length() < 1e-6 ? Qt.quaternion(1, 0, 0, 0)
                                                : Quaternion.fromAxisAndAngle(axis.normalized(), angle)
                }
                pickable: false
                scale: Qt.vector3d(0.0015, span.length() / 100, 0.0015)
                materials: PrincipledMaterial {
                    baseColor: label.active ? Style.controllerMarkerActive : Style.controllerMarker
                    lighting: PrincipledMaterial.NoLighting
                }
            }
            // the label, turned to the eye; its left (right controller) or right end at the anchor
            Node {
                id: card
                position: label.anchor
                XrItem {
                    id: cardSurface
                    width: content.width / Style.pixelsPerCm
                    height: content.height / Style.pixelsPerCm
                    // the end nearest the controller at the anchor, centred vertically
                    position: Qt.vector3d(controllerModel.isRight ? 0 : -width, height / 2, 0)
                    pixelsPerUnit: Style.pixelsPerCm
                    manualPixelsPerUnit: true
                    color: "transparent"
                    contentItem: Rectangle {
                        id: content
                        width: row.implicitWidth + 12
                        height: 26
                        radius: 13
                        color: label.active ? Style.controllerLabelActive : Style.controllerLabel
                        border.width: label.active ? 2 : 1
                        border.color: label.active ? Style.controllerMarkerActive : Style.panelBorder
                        Row {
                            id: row
                            anchors.centerIn: parent
                            spacing: 6
                            Rectangle {
                                visible: label.modelData.key !== ""
                                width: 20
                                height: 20
                                radius: 10
                                anchors.verticalCenter: parent.verticalCenter
                                color: Style.text
                                Text {
                                    anchors.centerIn: parent
                                    text: label.modelData.key
                                    color: Style.panelColor
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: label.modelData.text
                                color: Style.title
                                font.pixelSize: 13
                            }
                        }
                    }
                }
            }
            // Column beside the controller in an eye-facing frame (no roll): Style.controllerLabelSide cm
            // to the side, rows Style.controllerLabelRow cm apart around the grip's height; the card
            // turns its +z to the eye.
            FrameAnimation {
                running: label.visible
                onTriggered: {
                    var origin = controllerModel.scenePosition
                    var toEye = controllerModel.eyePosition.minus(origin)
                    var columnYaw = Math.atan2(toEye.x, toEye.z) * 180 / Math.PI
                    var columnPitch = -Math.atan2(toEye.y, Math.max(Math.hypot(toEye.x, toEye.z), 1e-6)) * 180 / Math.PI
                    var column = Quaternion.fromEulerAngles(columnPitch, columnYaw, 0)
                    var rows = controllerModel.labels.length
                    var offset = Qt.vector3d(controllerModel.side * Style.controllerLabelSide,
                                             ((rows - 1) / 2 - label.index) * Style.controllerLabelRow, 0)
                    label.anchor = controllerModel.mapPositionFromScene(origin.plus(column.times(offset)))
                    var at = card.scenePosition
                    var d = controllerModel.eyePosition.minus(at)
                    var yaw = Math.atan2(d.x, d.z) * 180 / Math.PI
                    var pitch = -Math.atan2(d.y, Math.max(Math.hypot(d.x, d.z), 1e-6)) * 180 / Math.PI
                    var facing = Quaternion.fromEulerAngles(pitch, yaw, 0)
                    card.rotation = controllerModel.sceneRotation.inverted().times(facing)
                }
            }
        }
    }
}
