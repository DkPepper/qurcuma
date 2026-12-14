// Copyright (C) 2025 - 2026 Conrad Hübler <Conrad.Huebler@gmx.net>
// Places one 2D panel in the headset scene (Claude Generated 2026). Its place is a pose in the layout
// frame (the parent node: at the head where the layout was made, turned to its heading): the centre's
// position (cm) and a rotation; the panel's face looks along its local +z. VrScene computes the
// layout's pose per preset (sphericalPose: on a sphere around the head, facing it; or one plane).
//
// The surface is an XrItem, which renders in the XrView and in a plain View3D alike, so the offline
// preview shows exactly what the headset shows. XrItem puts the content's top-left corner at its
// origin (+x right, +y up); the offset below centres it. Panel pixels are millimetres
// (Style.pixelsPerCm).
//
// Headset input does not use XrVirtualMouse: Qt 6.11 ray-picks an XrItem against its infinite plane
// and stops at the first plane that has no item under the hit, so a nearer panel (the menu bar, or
// a hidden one) swallowed clicks meant for the panel behind it. rayHit() below tests the real
// rectangle and hands the button under the ray to the controller (viewerxr.qml Hand); touchHit()
// does the same for a tracked hand's pinch point (VrHandInput.qml).
//
// Text size (Claude Generated 2026): uiScale enlarges the whole panel (pixels per cm divided by it),
// so text, buttons and gaps grow together and the panel's layout stays as designed.
//
// Moving (Claude Generated 2026): a handle below the panel (beside it for the menu bar, which sits
// between the molecule and the console panels), like a window's title bar. Holding it (trigger or
// pinch) calls beginMove() once and moveWith() on every pose update. Three ways (moveMode; tester
// feedback 2026-11, "the pivot is on your back": panels used to turn about the head of the last Recenter):
//   "face" (close, wide)  the centre follows the hand, the panel faces the head where it is now,
//                         keeping the tilt the user gave it with the sticks (userTilt)
//   "free"                the panel is held like an object: it moves and tilts with the hand about
//                         the grab point
//   "plane" (flat)        the panel slides in its plane, never tilted out of it (feedback 2026-12)
// While a controller holds the handle, the thumbsticks work on the panel through adjust(): turn, tilt,
// roll and push ("face", "free"), or slide in the plane ("plane"); letting go gives them back to
// walking, turning and zooming (tester feedback 2026-12: a click used to choose the panel for good,
// and the sticks seemed broken). A press that hardly moved and was not adjusted is undone (cancelMove).
// resetPlacement() returns to the layout's pose; freeze() makes the current place the moved one.
//
// Child panels (Claude Generated 2026): with anchorHost set, the layout pose and a move are relative
// to that panel's place (its local frame), so the child travels and tilts along with the anchor.
import QtQuick
import QtQuick3D
import QtQuick3D.Xr
import "VrStyle.js" as Style

Node {
    id: host

    /// Layout pose (VrScene): centre position (cm) and rotation in the layout frame, or in the
    /// anchor's frame when anchorHost is set. sphericalPose() builds the usual head-facing one.
    property vector3d layoutPosition: Qt.vector3d(0, 0, -60)
    property quaternion layoutRotation: Qt.quaternion(1, 0, 0, 0)
    property Item panel: null
    /// Panel this one belongs to (null = placed on its own); its place is then relative to the anchor's.
    property Node anchorHost: null
    /// Text size factor (Style.textScales); panel pixels per scene cm are Style.pixelsPerCm / uiScale.
    property real uiScale: 1
    readonly property real pxPerCm: Style.pixelsPerCm / uiScale
    /// Size of the panel in the scene (cm), for the layout
    readonly property real sceneWidth: surface.width
    readonly property real sceneHeight: surface.height

    /// Pose the user moved the panel to (moved = true), else the layout's; same frame as the layout pose
    property bool moved: false
    property vector3d movedPosition
    property quaternion movedRotation: Qt.quaternion(1, 0, 0, 0)
    readonly property vector3d localPosition: moved ? movedPosition : layoutPosition
    readonly property quaternion localRotation: moved ? movedRotation : layoutRotation
    /// Place in the layout frame, the anchor's place applied
    readonly property vector3d placePosition: anchorHost ? anchorHost.placePosition.plus(anchorHost.placeRotation.times(localPosition))
                                                         : localPosition
    readonly property quaternion placeRotation: anchorHost ? anchorHost.placeRotation.times(localRotation) : localRotation

    /// Handle state, driven by the hands and controllers: rays/pinch points on it, and held
    property int handleHoverCount: 0
    property bool handleHeld: false
    /// How a move and the thumbsticks act on it: "face", "free" or "plane" (VrScene.moveMode)
    property string moveMode: "face"
    /// Held by a controller: the thumbsticks work on it (VrScene.heldPanel); outline and stick hint shown
    property bool sticksOn: false
    /// Handle to the right of the panel instead of below it (the menu bar: above it is the molecule,
    /// below it the console panels; Claude Generated 2026). It then stands upright.
    property bool handleRight: false
    /// Handle rectangle in surface space (cm; the panel spans x 0 .. width, y 0 .. -height)
    readonly property real handleWidth: handleRight ? Style.handleHeight : Style.handleWidth
    readonly property real handleHeight: handleRight ? Math.min(Style.handleWidth, surface.height) : Style.handleHeight
    readonly property real handleLeft: handleRight ? surface.width + Style.handleGap : (surface.width - handleWidth) / 2
    readonly property real handleTop: handleRight ? -(surface.height - handleHeight) / 2
                                                  : -surface.height - Style.handleGap

    position: placePosition
    rotation: placeRotation

    XrItem {
        id: surface
        visible: host.visible
        width: host.panel ? host.panel.width / host.pxPerCm : 1
        height: host.panel ? host.panel.height / host.pxPerCm : 1
        position: Qt.vector3d(-width / 2, height / 2, 0)
        pixelsPerUnit: host.pxPerCm
        manualPixelsPerUnit: true
        color: "transparent"   // default is white, which would show around the rounded corners
        contentItem: host.panel
    }

    // Handle: centred below (or right of) the panel in the panel's plane. The item is the target area;
    // the pill inside it is what the user sees, lit while hovered, blue while held.
    XrItem {
        id: handleSurface
        visible: host.visible
        width: host.handleWidth
        height: host.handleHeight
        position: Qt.vector3d(-surface.width / 2 + host.handleLeft, surface.height / 2 + host.handleTop, 0)
        pixelsPerUnit: Style.pixelsPerCm
        manualPixelsPerUnit: true
        color: "transparent"
        contentItem: Item {
            width: host.handleWidth * Style.pixelsPerCm
            height: host.handleHeight * Style.pixelsPerCm
            Rectangle {
                readonly property bool lit: host.handleHoverCount > 0 || host.handleHeld
                readonly property real across: lit ? 16 : 11
                readonly property real along: (host.handleRight ? parent.height : parent.width) * (lit ? 0.8 : 0.65)
                anchors.centerIn: parent
                width: host.handleRight ? across : along
                height: host.handleRight ? along : across
                radius: Math.min(width, height) / 2
                color: host.sticksOn ? Style.handleSelected : host.handleHeld ? Style.handleHeld
                     : lit ? Style.handleHover : Style.handle
                border.width: lit ? 2 : 0
                border.color: Style.hoverRing
            }
        }
    }

    // Held by a controller (Claude Generated 2026): an outline around the panel and, below its handle,
    // what the thumbsticks do now.
    XrItem {
        visible: host.visible && host.sticksOn
        width: surface.width + 1.2
        height: surface.height + 1.2
        position: Qt.vector3d(-width / 2, height / 2, 0.05)
        pixelsPerUnit: Style.pixelsPerCm
        manualPixelsPerUnit: true
        color: "transparent"
        contentItem: Rectangle {
            width: (surface.width + 1.2) * Style.pixelsPerCm
            height: (surface.height + 1.2) * Style.pixelsPerCm
            color: "transparent"
            radius: Style.radius + 6
            border.width: 4
            border.color: Style.handleSelected
        }
    }
    XrItem {
        id: hintSurface
        visible: host.visible && host.sticksOn
        width: hintText.width / host.pxPerCm
        height: hintText.height / host.pxPerCm
        // below the handle (the menu bar's handle is beside it: below the bar)
        position: Qt.vector3d(-width / 2, host.handleRight ? -surface.height / 2 - Style.handleGap
                                                           : surface.height / 2 + host.handleTop - host.handleHeight - Style.handleGap, 0)
        pixelsPerUnit: host.pxPerCm
        manualPixelsPerUnit: true
        color: "transparent"
        contentItem: Rectangle {
            id: hintText
            width: Math.min(hintLabel.implicitWidth, 420) + 2 * Style.spacing
            height: hintLabel.implicitHeight + Style.spacing
            radius: Style.buttonRadius
            color: Style.panelColor
            border.color: Style.handleSelected
            border.width: 2
            Text {
                id: hintLabel
                anchors.centerIn: parent
                width: Math.min(implicitWidth, 420)
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                color: Style.text
                font.pixelSize: Style.fontSmall
                text: host.moveMode === "plane"
                      //% "Right stick: move it in the plane. Let go of the trigger when done."
                      ? qsTrId("vr.panel.adjustPlane")
                      //% "Right stick: turn and tilt. Left stick: roll ◂ ▸, push away / pull closer ▴ ▾. Let go of the trigger when done."
                      : qsTrId("vr.panel.adjustTilt")
            }
        }
    }

    // ---- hit tests ------------------------------------------------------------------------------
    // Both work in XrItem space of the surface: content in x [0, width], y [-height, 0] on the plane
    // z = 0, head on the +z side; no scale on the way up, so local units are scene centimetres. The
    // handle lies in the same plane, below. A hit is { host, handle (bool), button (the VrButton or
    // drag target there, null if none), x, y (panel pixels) } plus distance (ray) or depth (touch).

    /// Where a scene-space ray (unit direction) meets this panel or its handle; null if it misses
    /// them or the panel is hidden. The hands use it to tell "pointing at a panel" (trigger = click)
    /// from "pointing at the molecule" (trigger = rotate/grab), and to drive the button. Claude Generated.
    function rayHit(origin, direction) {
        if (!host.visible || !host.panel)
            return null
        var p = planePointOnRay(origin, direction)
        if (!p)
            return null
        var hit = hitAt(p.x, p.y)
        if (hit)
            hit.distance = p.t
        return hit
    }

    /// Direct touch (hand input): a scene point within Style.touchFront in front of the panel (or its
    /// handle) to Style.touchBehind behind it; depth > 0 = in front. Claude Generated 2026.
    function touchHit(point) {
        if (!host.visible || !host.panel)
            return null
        var p = surface.mapPositionFromScene(point)
        if (p.z > Style.touchFront || p.z < -Style.touchBehind)
            return null
        var hit = hitAt(p.x, p.y)
        if (hit)
            hit.depth = p.z
        return hit
    }

    function hitAt(x, y) {
        if (x >= 0 && x <= surface.width && y <= 0 && y >= -surface.height) {
            var px = x * host.pxPerCm
            var py = -y * host.pxPerCm
            return { host: host, handle: false, button: buttonAt(px, py), x: px, y: py }
        }
        if (x >= host.handleLeft && x <= host.handleLeft + host.handleWidth
                && y <= host.handleTop && y >= host.handleTop - host.handleHeight)
            return { host: host, handle: true, button: null, x: 0, y: 0 }
        return null
    }

    /// Ray and panel plane, without the rectangle test: { x, y (cm, surface space), t (distance) }.
    function planePointOnRay(origin, direction) {
        var o = surface.mapPositionFromScene(origin)
        var d = surface.mapDirectionFromScene(direction)
        if (Math.abs(d.z) < 1e-6)
            return null
        var t = -o.z / d.z
        if (t <= 0)
            return null
        return { x: o.x + t * d.x, y: o.y + t * d.y, t: t }
    }

    /// Panel pixels where a ray meets the panel's plane, also outside the panel (a slider drag
    /// that left the track keeps going, like a mouse drag); null if the ray points away from it.
    function panelPointOnRay(origin, direction) {
        var p = planePointOnRay(origin, direction)
        return p ? Qt.point(p.x * host.pxPerCm, -p.y * host.pxPerCm) : null
    }

    /// Panel pixels of a scene point projected onto the panel's plane (hand drags).
    function panelPointAt(point) {
        var p = surface.mapPositionFromScene(point)
        return Qt.point(p.x * host.pxPerCm, -p.y * host.pxPerCm)
    }

    /// Topmost visible VrButton or drag target at a point of the panel (panel pixels), null if none.
    function buttonAt(px, py) {
        var item = host.panel
        while (item) {
            var child = item.childAt(px, py)
            if (!child)
                return null
            var p = child.mapFromItem(item, px, py)
            px = p.x
            py = p.y
            if (child.vrRayTarget === true)
                return child
            item = child
        }
        return null
    }

    // ---- placing and moving (Claude Generated 2026) ---------------------------------------------
    /// Pose on a sphere around the frame's origin, facing it: yaw and pitch in degrees (yaw > 0 =
    /// left, pitch > 0 = up), distance in cm. rotation = R_y(yaw) R_x(pitch) (Qt applies Euler angles
    /// z, x, y), position = rotation (0, 0, -distance). For the layout presets in VrScene.
    function sphericalPose(yaw, pitch, distance) {
        var r = Quaternion.fromEulerAngles(pitch, yaw, 0)
        return { position: r.times(Qt.vector3d(0, 0, -distance)), rotation: r }
    }

    /// Scene position of the panel's centre.
    function centreScenePosition() {
        return host.scenePosition
    }

    /// Frame a moved pose is stored in: the anchor's (its place), else the layout frame (the parent).
    function frameNode() {
        return anchorHost ? anchorHost : host.parent
    }

    /// Rotation of the frame in the scene; poses in the frame relate to the scene by it.
    function frameSceneRotation() {
        return frameNode().sceneRotation
    }

    /// Upright rotation (no roll) whose +z points from @p centre towards @p eye, both scene points;
    /// as a scene rotation. A panel with it is seen head-on from the eye.
    function facingSceneRotation(centre, eye) {
        var d = eye.minus(centre)
        var flat = Math.hypot(d.x, d.z)
        var yaw = Math.atan2(d.x, d.z) * 180 / Math.PI
        var pitch = -Math.atan2(d.y, Math.max(flat, 1e-6)) * 180 / Math.PI
        return Quaternion.fromEulerAngles(pitch, yaw, 0)
    }

    /// Set the moved pose from a scene position and a scene rotation of the panel's centre.
    function setScenePose(scenePosition, sceneRotation) {
        var frame = frameNode()
        movedPosition = frame.mapPositionFromScene(scenePosition)
        movedRotation = frame.sceneRotation.inverted().times(sceneRotation)
        moved = true
    }

    /// Move in progress: the hand's scene pose at the start, the centre's offset from it, the panel's
    /// rotation and its tilt against facing the eye, and the place before (cancelMove)
    property vector3d grabPoint
    property quaternion grabRotation
    property vector3d grabOffset
    property quaternion grabPanelRotation
    property var poseBeforeMove: null
    /// A move is in progress (beginMove .. endMove), its last moveWith() arguments (adjust() replays
    /// them), and whether the sticks changed it (then a short press is not undone)
    property bool moving: false
    property var lastMove: null
    property bool adjustedDuringMove: false
    /// Tilt the user gave the panel with the thumbsticks in "face" mode, on top of facing the eye; a
    /// drag keeps it. Only the sticks set it: facing an older head position is not a tilt.
    property quaternion userTilt: Qt.quaternion(1, 0, 0, 0)

    /// Start a move by the handle: @p point is where the ray or pinch holds the handle, @p handRotation
    /// the controller's (or palm's) scene rotation then, @p eye the head's scene position.
    function beginMove(point, handRotation, eye) {
        // copies: a value read from a property stays a live reference to it in Qt 6
        poseBeforeMove = { moved: moved,
                           position: Qt.vector3d(movedPosition.x, movedPosition.y, movedPosition.z),
                           rotation: Qt.quaternion(movedRotation.scalar, movedRotation.x, movedRotation.y, movedRotation.z),
                           tilt: Qt.quaternion(userTilt.scalar, userTilt.x, userTilt.y, userTilt.z) }
        grabPoint = point
        grabRotation = handRotation
        grabOffset = host.scenePosition.minus(point)
        grabPanelRotation = host.sceneRotation
        lastMove = null
        adjustedDuringMove = false
        moving = true
    }

    /// The hand let go. @p wasClick: it hardly moved; unless the sticks adjusted it, the press is undone.
    function endMove(wasClick) {
        if (wasClick && !adjustedDuringMove)
            cancelMove()
        moving = false
        lastMove = null
    }

    /// The press was a click, not a move: back to where the panel was at beginMove().
    function cancelMove() {
        if (!poseBeforeMove)
            return
        movedPosition = poseBeforeMove.position
        movedRotation = poseBeforeMove.rotation
        userTilt = poseBeforeMove.tilt
        moved = poseBeforeMove.moved
    }

    /// Follow the hand (moveMode): "free" moves and tilts with the hand about the grab point; "face"
    /// puts the centre at the hand and turns the panel to @p eye (the head now, scene position) with the
    /// tilt it had; "plane" slides it in its plane, to where the ray @p rayOrigin / @p rayDirection
    /// meets it (controllers) or below @p point (hands). The centre stays Style.panelMinDistance ..
    /// panelMaxDistance from the eye (except in "plane", which keeps the plane).
    function moveWith(point, handRotation, eye, rayOrigin, rayDirection) {
        lastMove = { point: point, handRotation: handRotation, eye: eye, rayOrigin: rayOrigin, rayDirection: rayDirection }
        if (moveMode === "plane") {
            var n = grabPanelRotation.times(Qt.vector3d(0, 0, 1))
            var hit
            if (rayOrigin !== undefined && rayDirection !== undefined) {
                var across = n.dotProduct(rayDirection)
                if (Math.abs(across) < 1e-4)
                    return
                var t = n.dotProduct(grabPoint.minus(rayOrigin)) / across
                if (t <= 0)
                    return
                hit = rayOrigin.plus(rayDirection.times(t))
            } else {
                hit = point.minus(n.times(n.dotProduct(point.minus(grabPoint))))
            }
            setScenePose(hit.plus(grabOffset), grabPanelRotation)
            return
        }
        var free = moveMode === "free"
        var turn = free ? handRotation.times(grabRotation.inverted()) : Qt.quaternion(1, 0, 0, 0)
        var centre = clampedCentre(point.plus(turn.times(grabOffset)), eye)
        if (!centre)
            return
        setScenePose(centre, free ? turn.times(grabPanelRotation) : facingSceneRotation(centre, eye).times(userTilt))
    }

    /// @p centre moved along its line from @p eye into Style.panelMinDistance .. panelMaxDistance
    function clampedCentre(centre, eye) {
        var fromEye = centre.minus(eye)
        var d = fromEye.length()
        if (d < 1e-3)
            return null
        var clamped = Math.max(Style.panelMinDistance, Math.min(Style.panelMaxDistance, d))
        return eye.plus(fromEye.times(clamped / d))
    }

    /// Thumbsticks on the held panel for @p dt seconds; each stick value -1..1 (shaped by the caller).
    /// "face" / "free": right stick ◂ ▸ turns it about the vertical, ▴ ▾ tilts its top away / towards
    /// the eye; left stick ◂ ▸ rolls it, ▴ ▾ pushes it away / pulls it closer. "plane": the right stick
    /// slides it in its plane, the left one does nothing (the plane stays a plane).
    /// During a move the change goes into the grab (tilt, offset) and the move is replayed, so the hand
    /// keeps dragging the panel as adjusted; without one it goes into the place directly.
    function adjust(dt, rightX, rightY, leftX, leftY, eye) {
        var rotation = host.sceneRotation
        var centre = host.scenePosition
        if (moving)
            adjustedDuringMove = true
        if (moveMode === "plane") {
            var slide = Style.panelSlideRate * dt
            var shift = grabPanelRotation.times(Qt.vector3d(rightX * slide, rightY * slide, 0))
            if (moving && lastMove) {
                grabOffset = grabOffset.plus(shift)
                replayMove()
            } else {
                setScenePose(centre.plus(rotation.times(Qt.vector3d(rightX * slide, rightY * slide, 0))), rotation)
            }
            return
        }
        var angle = Style.panelTiltRate * dt
        var turn = Quaternion.fromAxisAndAngle(Qt.vector3d(0, 1, 0), -rightX * angle)
        var tilt = Quaternion.fromAxisAndAngle(Qt.vector3d(1, 0, 0), -rightY * angle)
        var roll = Quaternion.fromAxisAndAngle(Qt.vector3d(0, 0, 1), -leftX * angle)
        var fromEye = centre.minus(eye)
        var push = fromEye.length() > 1e-3 ? fromEye.normalized().times(leftY * Style.panelPushRate * dt)
                                          : Qt.vector3d(0, 0, 0)
        var turned = turn.times(rotation).times(tilt).times(roll)
        if (moving && lastMove) {
            if (moveMode === "free") {
                // final = handTurn grabPanelRotation, so the grab takes handTurn^-1 of the new rotation
                var handTurn = lastMove.handRotation.times(grabRotation.inverted())
                grabPanelRotation = handTurn.inverted().times(turned)
                grabOffset = grabOffset.plus(handTurn.inverted().times(push))
            } else {
                userTilt = facingSceneRotation(centre, eye).inverted().times(turned)
                grabOffset = grabOffset.plus(push)
            }
            replayMove()
            return
        }
        centre = clampedCentre(centre.plus(push), eye) || centre
        if (moveMode === "face")
            userTilt = facingSceneRotation(centre, eye).inverted().times(turned)
        setScenePose(centre, turned)
    }

    function replayMove() {
        var m = lastMove
        moveWith(m.point, m.handRotation, m.eye, m.rayOrigin, m.rayDirection)
    }

    /// Back to the layout's pose.
    function resetPlacement() {
        userTilt = Qt.quaternion(1, 0, 0, 0)
        moved = false
    }

    /// Keep the panel where it is now: its current place becomes the moved pose (switch to "free").
    function freeze() {
        movedPosition = localPosition
        movedRotation = localRotation
        moved = true
    }

    /// Moved pose for a saved layout: { p: [x, y, z], q: [w, x, y, z] }, or null if not moved.
    function savedPose() {
        if (!moved)
            return null
        return { p: [movedPosition.x, movedPosition.y, movedPosition.z],
                 q: [movedRotation.scalar, movedRotation.x, movedRotation.y, movedRotation.z] }
    }

    /// Restore a pose from savedPose(); null or a malformed entry returns to the layout's pose.
    function restorePose(pose) {
        if (!pose || !pose.p || !pose.q || pose.p.length !== 3 || pose.q.length !== 4) {
            moved = false
            return
        }
        movedPosition = Qt.vector3d(pose.p[0], pose.p[1], pose.p[2])
        movedRotation = Qt.quaternion(pose.q[0], pose.q[1], pose.q[2], pose.q[3]).normalized()
        moved = true
    }
}
