// Copyright (C) 2025 - 2026 Conrad Hübler <Conrad.Huebler@gmx.net>
// Headset scene content without anything XR-specific (Claude Generated 2026): the molecule and the
// panels, laid out around the head. viewerxr.qml hosts it in the XrView (controllers, input, head
// tracking); spikes/vr_preview hosts it in a plain View3D with mock objects.
//
// The molecule is the desktop viewer's: MoleculeModels.qml with the desktop SceneController for
// flags and bounds and the mirrored instance tables (XrSceneBridge) for the geometry. Its rotation
// is this scene's own (moleculeAnchor, turned by the right hand), never the desktop rootRotation.
//
<<<<<<< HEAD
// Units are centimetres. Layout around the head (yaw > 0 = left, pitch > 0 = up). Nothing covers the
// molecule at its default size (UX test 2026-10, Claude Generated 2026): the pitches below are derived
// from its bounding sphere and the panels' sizes (layoutPitch functions), so they follow text size.
//   molecule        straight ahead, 90 cm, Style.moleculePitch above eye height; moleculeSize is
//                   the diameter of its bounding sphere (default 40 cm)
//   Menu bar        yaw 0, 50 cm, just below the molecule's sphere; its handle is at its right end
//   Structure       yaw 0, 58 cm, below the menu bar     frames, selection, "Open structure…"
//   Simulation      left of Structure, same pitch         MD/Opt/Pause/Stop, temperature, grab strength
//   View            right of Structure, same pitch        size, speed, text size, reset, recenter
//                   (side yaws from the panel widths: edges Style.panelGapDegrees apart, besideYaw;
//                   the console pitch never goes below Style.consoleLowestPitch)
//   How to use      beside the molecule on the left, 60 cm, above the menu bar; open at start
//   Tutorial        same spot, on demand (menu bar resumes; Help and desktop View ▸ Start VR Tutorial restart)
//   Open structure  same spot; a child of Structure, so it moves along with it
//                   (help, tutorial and file browser share the spot: one closes the others)
//   Surroundings    world-fixed at the floor, does not follow "Recenter" (a room stays a room)
// The three console panels sit below the molecule, where a controller ray reaches them from a relaxed
// arm; help, tutorial and file browser stand next to the molecule, in view while the user works on
// it. The menu bar never hides, so hidden panels are always one click away. Every panel can be moved
// by its handle; "Recenter" puts them back.
// Hand input (session.handInput, Claude Generated 2026) touches instead of pointing, so everything
// moves within arm's reach: molecule 65 cm, console panels 45 cm, side panels 45 cm, menu bar 40 cm.
=======
// Units are centimetres. Layout around the head (yaw > 0 = left, pitch > 0 = up), one of three presets
// (session.panelLayout, Claude Generated 2026; distances, gaps and panel scale per preset in
// Style.layoutDistances):
//   close / wide    molecule ahead; menu bar below it, Structure below the menu bar; help, tutorial
//                   and file browser left of the molecule above the menu bar; Simulation left and View
//                   right of all that, slightly below eye height (sphere, below). Close is
//                   within arm's reach (chosen with hand input), wide farther and with wider gaps.
//   flat            the same order, every panel upright in one plane in front of the head
//   free            each panel where the user put it, tilt included; saved to and loaded from
//                   Style.layoutSlots slots (VrSession.saveLayout)
// Nothing covers the molecule at its default size (UX test 2026-10) and no two panels overlap at any text
// size (tester feedback 2026-12); panels grow with their distance, so text keeps its angle. Choosing a
// preset lays it out around the head where it is now (Recenter); in "free", Recenter only carries the
// arrangement along. Every panel can be moved by its handle; while a controller holds it there, the
// thumbsticks turn, tilt and push it (VrPanelHost.adjust) instead of moving the user or the molecule. Help, tutorial and file browser share their spot (one closes the others); the file browser
// is a child of Structure and moves with it. The menu bar never hides, so hidden panels are always one
// click away. Surroundings are world-fixed at the floor and do not follow "Recenter".
>>>>>>> xr-usability
// The hands can also carry the molecule (moleculeOffset).
import QtQuick
import QtQuick3D
import QtQuick3D.AssetUtils
import "VrStyle.js" as Style

Node {
    id: scene

    /// VrSession (headset) or MockVr (preview): status properties, command(), file browser calls.
    required property var session
    /// SceneController (headset) or MockMolecule (preview): flags, scene bounds, atom positions.
    required property var sceneController
    /// XrSceneBridge (headset) or MockMolecule.tables (preview): the instance tables, under the same
    /// property names as SceneController's. Never the controller itself: its tables belong to the
    /// desktop window.
    required property var instancing

    /// Head position and heading (yaw, degrees) the layout is built around; the XR host sets them
    /// from the tracked head at session start and on "Recenter".
    property vector3d headPosition: Qt.vector3d(0, 120, 0)
    property real headYaw: 0
    /// Where the head is now (scene), bound by the XR host; a panel moved by its handle faces it
    /// (Claude Generated 2026: it used to face headPosition, behind a user who had walked on).
    property vector3d eyePosition: headPosition
    property real moleculeSize: 40   // cm
    readonly property real minMoleculeSize: 10
    readonly property real maxMoleculeSize: 150
    /// Tracked hands instead of controllers: panels and molecule within reach (Claude Generated 2026).
    readonly property bool handInput: session.handInput === true

    // ---- panel layouts (Claude Generated 2026) ---------------------------------------------------------
    /// "close", "wide", "flat" or "free" (VrSession.panelLayout, remembered by the desktop)
    readonly property string panelLayout: ["close", "wide", "flat", "free"].indexOf(session.panelLayout) >= 0
                                          ? session.panelLayout : "wide"
    readonly property bool freeLayout: panelLayout === "free"
    /// Preset a free layout was made from: the place of panels it never moved (and of the molecule).
    property string freeBase: "wide"
    readonly property string preset: freeLayout ? freeBase : panelLayout
    readonly property var distances: Style.layoutDistances[preset]
    readonly property bool flat: preset === "flat"
    readonly property real moleculeDistance: distances.molecule

    // ---- comfort and layout (Claude Generated 2026) ------------------------------------------------
    /// Text size factor of every panel (Style.textScales[session.textSizeLevel])
    readonly property real textScale: Style.textScales[Math.max(0, Math.min(Style.textScales.length - 1,
                                                                              session.textSizeLevel || 0))]
    readonly property real menuDistance: distances.menu
    readonly property real consoleDistance: distances.console
    readonly property real infoDistance: distances.info
    readonly property real moleculePitch: distances.moleculePitch
    readonly property real layoutGap: distances.gap
    /// Panel scale (VrPanelHost.uiScale) for a panel @p distance cm away: the text size choice times
    /// the preset's angular factor, grown with the distance so the text keeps its angle.
    function panelScale(distance) {
        return textScale * distances.angular * distance / Style.panelReferenceDistance
    }
    /// Angle (degrees) under which half of a length @p cm appears at @p distance cm.
    function halfAngle(cm, distance) {
        return Math.atan(cm / 2 / distance) * 180 / Math.PI
    }
    /// Half the angle the molecule's bounding sphere at its default size spans: the layout keeps it
    /// clear. A molecule the user enlarges may then reach the panels, which is their choice.
    readonly property real moleculeHalfAngle: Math.asin(Math.min(1, defaultMoleculeSize / 2 / moleculeDistance)) * 180 / Math.PI
    readonly property real moleculeBottomPitch: moleculePitch - moleculeHalfAngle

    // ---- spherical layouts: "close" and "wide" (Claude Generated 2026) ---------------------------------
    // Tester feedback 2026-12: panels clipped into each other. Two reasons: the tall Simulation and
    // View panels hung below the menu bar and a lowest-pitch limit pushed them back up into it; and
    // the side-by-side spacing used the panel centre, while a tall panel tilted towards the head splays
    // out at its lower corners. Now every panel is placed against its neighbours' angularBox (corners
    // and handle as seen from the head), stepping outwards until layoutGap is free:
    //   molecule      ahead, moleculePitch above eye height
    //   menu bar      below the molecule's sphere
    //   Structure     below the menu bar
    //   help, tutorial, file browser   left of the molecule, bottom edge just above the menu bar
    //   Simulation    left, centred at distances.sidePitch, outside the menu bar, below the side panels
    //   View          right, centred at distances.sidePitch, outside the molecule and the menu bar
    // so nothing hangs low except Structure, and the layout stays free of overlaps at every text size.

    /// Menu bar just below the molecule's sphere
    readonly property real menuPitch: moleculeBottomPitch - layoutGap - halfAngle(menuHost.sceneHeight, menuDistance)
    readonly property real menuTopPitch: menuPitch + halfAngle(menuHost.sceneHeight, menuDistance)
    readonly property real menuBottomPitch: menuPitch - halfAngle(menuHost.sceneHeight, menuDistance)
    /// Bottom edge (handle included) of help, tutorial and file browser; they grow upwards from it.
    readonly property real infoBottomPitch: menuTopPitch + layoutGap

    // The search below runs on plain numbers (performance, feedback 2026-12: a preset switch froze the
    // headset for over a second): a panel is its geometry { w, h, hl, hr, ht, hb } (cm: size, handle
    // rectangle in host coordinates), a spherical place is (yaw, pitch, distance), and a corner (x, y)
    // of it sits at R_y(yaw) R_x(pitch) (x, y, -distance) seen from the head at the origin.

    /// Geometry of a host for the search, read once per layout
    function panelGeometry(host) {
        var w = host.sceneWidth, h = host.sceneHeight
        var hl = -w / 2 + host.handleLeft, ht = h / 2 + host.handleTop
        return { w: w, h: h, hl: hl, hr: hl + host.handleWidth, ht: ht, hb: ht - host.handleHeight }
    }
    /// Scene direction of the point (x, y) of a panel at (yaw, pitch, distance): [X, Y, Z]
    function placePoint(x, y, yaw, pitch, distance) {
        var a = yaw * Math.PI / 180, p = pitch * Math.PI / 180
        var y1 = y * Math.cos(p) + distance * Math.sin(p)    // R_x(pitch) of (x, y, -distance)
        var z1 = y * Math.sin(p) - distance * Math.cos(p)
        return [x * Math.cos(a) + z1 * Math.sin(a), y1, -x * Math.sin(a) + z1 * Math.cos(a)]
    }
    /// What a panel covers seen from the head: { yaw0, yaw1, pitch0, pitch1 } (degrees, yaw > 0 =
    /// left) over its corners, its edges' middles and its handle's corners.
    function angularBox(g, yaw, pitch, distance) {
        var points = [[-g.w / 2, -g.h / 2], [g.w / 2, -g.h / 2], [-g.w / 2, g.h / 2], [g.w / 2, g.h / 2],
                      [0, -g.h / 2], [0, g.h / 2], [g.hl, g.ht], [g.hr, g.ht], [g.hl, g.hb], [g.hr, g.hb]]
        var box = { yaw0: 1e9, yaw1: -1e9, pitch0: 1e9, pitch1: -1e9 }
        for (var i = 0; i < points.length; ++i) {
            var q = placePoint(points[i][0], points[i][1], yaw, pitch, distance)
            var y = Math.atan2(-q[0], -q[2]) * 180 / Math.PI
            var t = Math.atan2(q[1], Math.hypot(q[0], q[2])) * 180 / Math.PI
            box.yaw0 = Math.min(box.yaw0, y); box.yaw1 = Math.max(box.yaw1, y)
            box.pitch0 = Math.min(box.pitch0, t); box.pitch1 = Math.max(box.pitch1, t)
        }
        return box
    }
    /// Angle between two boxes along the axis they are apart on (< 0: they overlap)
    function boxGap(a, b) {
        return Math.max(b.yaw0 - a.yaw1, a.yaw0 - b.yaw1, b.pitch0 - a.pitch1, a.pitch0 - b.pitch1)
    }
    /// Angle (degrees) between a panel and the molecule's sphere, < 0: it reaches into it. Measured to
    /// points along the panel's outline (a box in yaw and pitch would overstate a wide panel: its far
    /// corners curve up or down as seen from the head).
    function moleculeGap(g, yaw, pitch, distance) {
        var m = moleculePitch * Math.PI / 180
        var cy = Math.sin(m), cz = -Math.cos(m)
        var least = 180
        for (var i = 0; i <= 8; ++i) {
            var t = i / 8 - 0.5
            var outline = [[t * g.w, g.h / 2], [t * g.w, -g.h / 2], [-g.w / 2, t * g.h], [g.w / 2, t * g.h]]
            for (var j = 0; j < 4; ++j) {
                var q = placePoint(outline[j][0], outline[j][1], yaw, pitch, distance)
                var cosine = (q[1] * cy + q[2] * cz) / Math.hypot(q[0], q[1], q[2])
                least = Math.min(least, Math.acos(Math.max(-1, Math.min(1, cosine))) * 180 / Math.PI)
            }
        }
        return least - moleculeHalfAngle
    }
    /// Place of a panel beside the others: the smallest yaw (in direction @p side, +1 left, -1 right)
    /// that keeps layoutGap to every box in @p others and to the molecule, at @p pitch, lowered where
    /// needed so its top corners stay layoutGap below @p ceiling (pitch, degrees). { yaw, pitch }
    function besidePlace(g, pitch, distance, side, others, ceiling) {
        function pitchAt(yaw) {
            var p = pitch
            for (var k = 0; k < 3; ++k) {   // lowering it moves the corners: settle in a few rounds
                var over = angularBox(g, side * yaw, p, distance).pitch1 - (ceiling - layoutGap)
                if (over <= 0)
                    break
                p -= over
            }
            return p
        }
        function clearAt(yaw) {
            var p = pitchAt(yaw)
            if (moleculeGap(g, side * yaw, p, distance) < layoutGap)
                return false
            var box = angularBox(g, side * yaw, p, distance)
            for (var i = 0; i < others.length; ++i)
                if (boxGap(box, others[i]) < layoutGap)
                    return false
            return true
        }
        // 2 degree steps outwards, then halve the last step five times (to 1/16 degree)
        var yaw = 0
        while (yaw < 150 && !clearAt(yaw))
            yaw += 2
        var step = 1
        for (var k = 0; k < 5 && yaw > 0; ++k, step /= 2) {
            if (clearAt(yaw - step))
                yaw -= step
        }
        yaw = Math.min(yaw, 150)
        return { yaw: side * yaw, pitch: pitchAt(yaw) }
    }

    /// The spherical layout: { menu, structure, help, tutorial, files, simulation, view } poses. Set by
    /// relayout(), once per event loop turn after its inputs change (a preset switch rescales every
    /// panel, one after the other: as a binding it was recomputed about 40 times per switch).
    property var sphere: null
    readonly property var layoutInputs: [flat, menuDistance, consoleDistance, infoDistance, layoutGap, moleculePitch,
        moleculeHalfAngle, distances.sidePitch,
        menuHost.sceneWidth, menuHost.sceneHeight, structureHost.sceneWidth, structureHost.sceneHeight,
        simulationHost.sceneWidth, simulationHost.sceneHeight, viewHost.sceneWidth, viewHost.sceneHeight,
        helpHost.sceneWidth, helpHost.sceneHeight, tutorialHost.sceneWidth, tutorialHost.sceneHeight,
        filesHost.sceneWidth, filesHost.sceneHeight]
    onLayoutInputsChanged: Qt.callLater(relayout)   // and once at start (Component.onCompleted below)

    function relayout() {
        if (flat)
            return   // the flat layout is a few bindings (below); the last sphere stays for a switch back
        var place = function(host, yaw, pitch, distance) {
            return { geometry: panelGeometry(host), yaw: yaw, pitch: pitch, distance: distance }
        }
        var places = {}
        places.menu = place(menuHost, 0, menuPitch, menuDistance)
        var menuBox = angularBox(places.menu.geometry, 0, menuPitch, menuDistance)
        var structurePitch = menuBottomPitch - layoutGap - halfAngle(structureHost.sceneHeight, consoleDistance)
        places.structure = place(structureHost, 0, structurePitch, consoleDistance)
        var structureBox = angularBox(places.structure.geometry, 0, structurePitch, consoleDistance)
        var infos = { help: helpHost, tutorial: tutorialHost, files: filesHost }
        var handle = Math.atan((Style.handleGap + Style.handleHeight) / infoDistance) * 180 / Math.PI
        var infoFloor = 90   // lowest point of help / tutorial / file browser: Simulation stays below it
        for (var key in infos) {
            var g = panelGeometry(infos[key])
            var at = besidePlace(g, infoBottomPitch + handle + halfAngle(g.h, infoDistance), infoDistance, 1, [menuBox], 90)
            places[key] = { geometry: g, yaw: at.yaw, pitch: at.pitch, distance: infoDistance }
            infoFloor = Math.min(infoFloor, angularBox(g, at.yaw, at.pitch, infoDistance).pitch0)
        }
        // the side panels, centred at distances.sidePitch; Simulation lowered below help / tutorial /
        // file browser above it, View (nothing above it) only outside the molecule and the menu bar
        var sim = panelGeometry(simulationHost)
        var simAt = besidePlace(sim, distances.sidePitch, consoleDistance, 1, [menuBox, structureBox], infoFloor)
        places.simulation = { yaw: simAt.yaw, pitch: simAt.pitch, distance: consoleDistance }
        var view = panelGeometry(viewHost)
        var viewAt = besidePlace(view, distances.sidePitch, consoleDistance, -1, [menuBox, structureBox], 90)
        places.view = { yaw: viewAt.yaw, pitch: viewAt.pitch, distance: consoleDistance }
        var layout = {}
        for (var name in places)
            layout[name] = menuHost.sphericalPose(places[name].yaw, places[name].pitch, places[name].distance)
        sphere = layout
    }

    // ---- the "flat" layout (Claude Generated 2026) --------------------------------------------------------
    /// Every panel upright in the plane z = -flatDistance of the layout frame, facing the head. The
    /// molecule's bounding sphere, seen from the head, leaves a circle (flatCentreY, flatRadius) free in
    /// that plane; the menu bar sits below it, Structure below the menu bar, Simulation and View beside
    /// Structure, help / tutorial / file browser left of the circle above the menu bar.
    readonly property real flatDistance: distances.console
    readonly property real flatGap: layoutGap / 180 * Math.PI * flatDistance   // the gap angle as cm in the plane
    readonly property real flatCentreY: flatDistance * Math.tan(moleculePitch * Math.PI / 180)
    readonly property real flatRadius: flatDistance * Math.tan(moleculeHalfAngle * Math.PI / 180)
    readonly property real flatMenuY: flatCentreY - flatRadius - flatGap - menuHost.sceneHeight / 2
    readonly property real flatConsoleTop: flatMenuY - menuHost.sceneHeight / 2 - flatGap
    function flatPose(x, y) {
        return { position: Qt.vector3d(x, y, -flatDistance), rotation: Qt.quaternion(1, 0, 0, 0) }
    }
    function flatConsolePose(host, x) {
        return flatPose(x, flatConsoleTop - host.sceneHeight / 2)
    }
    /// x of a console panel beside Structure: half widths plus the gap (> 0 = right)
    function flatBesideX(host) {
        return structureHost.sceneWidth / 2 + flatGap + host.sceneWidth / 2
    }
    function flatInfoPose(host) {
        var handle = Style.handleGap + Style.handleHeight
        var bottomLimit = flatMenuY + menuHost.sceneHeight / 2 + flatGap + handle
        return flatPose(-(flatRadius + flatGap + host.sceneWidth / 2),
                        Math.max(flatCentreY, bottomLimit + host.sceneHeight / 2))
    }

    /// Layout pose of each panel in the current preset
    function layoutPose(name) {
        if (!flat) {
            if (!sphere)   // before the first relayout()
                return { position: Qt.vector3d(0, 0, -consoleDistance), rotation: Qt.quaternion(1, 0, 0, 0) }
            return sphere[name]
        }
        switch (name) {
        case "menu":       return flatPose(0, flatMenuY)
        case "structure":  return flatConsolePose(structureHost, 0)
        case "simulation": return flatConsolePose(simulationHost, -flatBesideX(simulationHost))
        case "view":       return flatConsolePose(viewHost, flatBesideX(viewHost))
        default:           return flatInfoPose(namedHosts[name])
        }
    }
    /// @p pose (layout frame) expressed in the frame of @p anchor's layout pose (child panels).
    function relativePose(anchor, pose) {
        var inverse = anchor.layoutRotation.inverted()
        return { position: inverse.times(pose.position.minus(anchor.layoutPosition)),
                 rotation: inverse.times(pose.rotation) }
    }

    /// How a handle move and the thumbsticks act on a panel (VrPanelHost.moveMode): held like an object
    /// in "free", kept in its plane in "flat", else facing the head
    readonly property string moveMode: freeLayout ? "free" : flat ? "plane" : "face"

    // ---- the held panel (Claude Generated 2026, tester feedback 2026-12) --------------------------------
    /// Panel a controller holds by its handle; while held, the thumbsticks work on it (adjust) and
    /// neither walk, turn nor zoom (viewerxr.qml). Letting go gives them back. null = none.
    property var heldPanel: null
    readonly property var activePanel: heldPanel && heldPanel.visible && !handInput ? heldPanel : null
    onActivePanelChanged: {
        for (var i = 0; i < panelHosts.length; ++i)
            panelHosts[i].sticksOn = panelHosts[i] === activePanel
    }

    /// Panels by name, for saving and loading a free layout (keys are stored in Settings).
    readonly property var namedHosts: ({ structure: structureHost, simulation: simulationHost, view: viewHost,
                                         files: filesHost, help: helpHost, tutorial: tutorialHost,
                                         menu: menuHost, keypad: keypadHost })

    /// A preset ("close", "wide", "flat") laid out around the head where it is now, or "free": every
    /// panel stays where it is and can now also be tilted by its handle.
    function chooseLayout(name) {
        if (name === "free") {
            if (!freeLayout) {
                freeBase = panelLayout
                for (var i = 0; i < panelHosts.length; ++i)
                    panelHosts[i].freeze()
            }
            session.panelLayout = "free"
        } else {
            session.panelLayout = name
            recenterRequested()   // resets the panels (not free any more) and re-anchors at the head
        }
        reportAction("layout")
    }

    /// Store the free layout (every panel's moved pose, relative to the head) in @p slot.
    function saveLayout(slot) {
        if (!freeLayout)
            chooseLayout("free")
        var panels = {}
        for (var key in namedHosts)
            panels[key] = namedHosts[key].savedPose()
        session.saveLayout(slot, JSON.stringify({ version: 1, base: freeBase, panels: panels }))
    }

    /// Load a free layout from @p slot, placed around the head where it is now; false if the slot is empty.
    function loadLayout(slot) {
        var text = session.loadLayout(slot)
        if (!text)
            return false
        var data
        try {
            data = JSON.parse(text)
        } catch (error) {
            console.warn("VR layout", slot + 1, "could not be read:", error)
            return false
        }
        freeBase = ["close", "wide", "flat"].indexOf(data.base) >= 0 ? data.base : "wide"
        session.panelLayout = "free"
        var panels = data.panels || {}
        for (var key in namedHosts)
            namedHosts[key].restorePose(panels[key])
        recenterRequested()   // free: only re-anchors the arrangement at the head
        return true
    }

    // Hand input touches, so it needs the panels within reach; back on controllers the wide layout
    // returns. A flat or free layout is the user's choice and stays.
    onHandInputChanged: {
        if (panelLayout === "close" || panelLayout === "wide")
            chooseLayout(handInput ? "close" : "wide")
    }
    Component.onCompleted: {
        if (handInput && panelLayout === "wide")
            session.panelLayout = "close"
        relayout()
    }

    /// Where the hands carried the molecule (cm, scene axes) from its place in the layout; cleared by
    /// "Reset" and "Recenter".
    property vector3d moleculeOffset: Qt.vector3d(0, 0, 0)
    property bool filesVisible: false
    // Claude Generated 2026 - each panel can be hidden from the menu bar, all at once with B / Y
    property bool structureVisible: true
    property bool simulationVisible: true
    property bool viewVisible: true
    /// Help is open when a session starts: most users put on a headset for the first time.
    property bool helpVisible: true
    /// Guided tour (VrPanelTutorial.qml; Claude Generated 2026); startTutorial() opens it at step 1,
    /// resumeTutorial() at the step it was left at.
    property bool tutorialVisible: false
    /// Surroundings (Claude Generated 2026): a 3D scene file (glTF/GLB/OBJ...) placed around the
    /// user, empty = none; its units in cm (100 = metres, the glTF convention; 1 = centimetres); and
    /// the floor height (cm) it stands on, set by the XR host.
    property url surroundingsSource
    property real surroundingsScale: 100
    property real floorHeight: 0

    readonly property real defaultMoleculeSize: 40
    /// Node the hands rotate (its parent only translates, so world and local rotation agree).
    property alias moleculeAnchor: anchorNode
    /// Atom coordinates (Angstrom) live in this node; used to map grab targets.
    property alias atomsNode: atomNode
    /// Scene centimetres per Angstrom of the molecule as drawn (hand touch margins).
    readonly property real cmPerAngstrom: moleculeRoot.fit
    /// The atom sphere Model; a ray pick on it gives an instance row (map it with atomIndexForInstance).
    readonly property Model atomModel: moleculeModels.atomModel

    signal recenterRequested()

    /// Open the tutorial at its first step (Help panel's Start, desktop menu via the session).
    function startTutorial() {
        tutorialPanel.restart()
        tutorialVisible = true
    }
<<<<<<< HEAD
    /// Reopen the tutorial where it was left (menu bar; Claude Generated 2026): its Help button closes it,
    /// so restarting here would lose the step. A finished tour starts over.
    function resumeTutorial() {
        if (tutorialPanel.finished)
            tutorialPanel.restart()
        tutorialVisible = true
    }
    /// A gesture was done (rotate, carry, zoom, select, walk, turn, panelsShown, panelMove): the
=======
    /// A gesture was done (rotate, carry, zoom, select, walk, turn, panelsShown, panelMove, panelAdjust): the
>>>>>>> xr-usability
    /// tutorial finishes its step if it waits for it. Called by viewerxr.qml and VrHandInput.qml.
    function reportAction(name) {
        if (tutorialVisible)
            tutorialPanel.actionDone(name)
    }
    /// Controller parts the current tutorial step asks for, lit on the controller models
    /// (VrControllerModel.activeParts; Claude Generated 2026). @p right: right or left controller.
    function tutorialParts(right) {
        if (!tutorialVisible || handInput || tutorialPanel.stepDone)
            return []
        switch (tutorialPanel.current.action) {
        case "rotate":      return ["grip"]
        case "carry":       return ["trigger"]
        case "panelMove":   return ["trigger"]
        case "panelAdjust": return ["trigger", "stick"]
        case "zoom":        return right ? ["stick", "grip"] : ["grip"]
        case "select":      return ["primary"]
        case "walk":        return right ? [] : ["stick"]
        case "turn":        return right ? ["stick"] : []
        case "panelsShown": return ["secondary"]
        default:            return []
        }
    }
    /// Scale the molecule about its centre by @p factor, within its size limits (right stick).
    function zoomMolecule(factor) {
        moleculeSize = Math.max(minMoleculeSize, Math.min(maxMoleculeSize, moleculeSize * factor))
    }
    onMoleculeSizeChanged: reportAction("zoom")
    Connections {
        target: scene.session
        ignoreUnknownSignals: true
        function onTutorialRequested() { scene.startTutorial() }
    }

    /// Every panel and the menu bar, for the hit tests; each can be moved by its handle.
    readonly property var panelHosts: [keypadHost, structureHost, simulationHost, viewHost, filesHost, helpHost,
                                       tutorialHost, menuHost]
    /// "Recenter" also brings moved panels back to their place in the layout (Claude Generated 2026),
    /// except in a free layout, which moves along with the head as a whole.
    onRecenterRequested: {
        if (freeLayout)
            return
        for (var i = 0; i < panelHosts.length; ++i)
            panelHosts[i].resetPlacement()
    }

    // ---- atom highlights (Claude Generated 2026) ----------------------------------------------------
    /// Atoms a controller ray or a fingertip is on, per source ("rightController", "leftHand", ...):
    /// { atom, grabbed }; setHighlight() keeps it, highlights is the list drawn (one per atom,
    /// grabbed wins). Plain Models under the atom node (not instancing), so they always carry the
    /// molecule's transform; a frame tick moves them along with MD and trajectory frames.
    property var highlightSources: ({})
    property var highlights: []
    property int highlightTick: 0

    function setHighlight(source, atom, grabbed) {
        var old = highlightSources[source]
        if (old ? (old.atom === atom && old.grabbed === grabbed) : atom < 0)
            return
        if (atom < 0)
            delete highlightSources[source]
        else
            highlightSources[source] = { atom: atom, grabbed: grabbed === true }
        var byAtom = {}
        for (var key in highlightSources) {
            var h = highlightSources[key]
            byAtom[h.atom] = byAtom[h.atom] === true || h.grabbed
        }
        var list = []
        for (var a in byAtom)
            list.push({ atom: Number(a), grabbed: byAtom[a] })
        highlights = list
    }

    FrameAnimation {
        running: scene.highlights.length > 0
        onTriggered: scene.highlightTick++
    }

    // ---- number pad for the thermostat range (Claude Generated 2026) ------------------------------
    /// "min" or "max" while the pad edits that end of the temperature slider, "" = closed.
    property string keypadTarget: ""
    onSimulationVisibleChanged: if (!simulationVisible) keypadTarget = ""

    /// Opacity of the selection and touch shells, pulsing so a selected atom catches the eye.
    property real haloOpacity   // driven by the animation below
    SequentialAnimation on haloOpacity {
        loops: Animation.Infinite
        NumberAnimation { from: 0.25; to: 0.6; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.6; to: 0.25; duration: 700; easing.type: Easing.InOutSine }
    }

    /// B / Y: hide the three console panels if any is shown, otherwise show all three.
    function togglePanels() {
        var show = !(structureVisible || simulationVisible || viewVisible)
        structureVisible = show
        simulationVisible = show
        viewVisible = show
        if (show)
            reportAction("panelsShown")
    }

    // Help, tutorial and the file browser share the spot beside the molecule: one closes the others.
    onHelpVisibleChanged: if (helpVisible) { filesVisible = false; tutorialVisible = false }
    onFilesVisibleChanged: if (filesVisible) { helpVisible = false; tutorialVisible = false }
    onTutorialVisibleChanged: if (tutorialVisible) { helpVisible = false; filesVisible = false }

    /// Panel (or menu bar, or a handle) a tracked hand's pinch point touches: the VrPanelHost.touchHit
    /// result of the surface closest to the point, null if it touches none. Claude Generated 2026.
    function panelTouch(point) {
        var best = null
        for (var i = 0; i < panelHosts.length; ++i) {
            var hit = panelHosts[i].touchHit(point)
            if (hit && (!best || Math.abs(hit.depth) < Math.abs(best.depth)))
                best = hit
        }
        return best
    }

    /// Nearest visible panel (or the menu bar, or a handle) on a scene-space ray: the VrPanelHost.rayHit
    /// result, null if the ray hits none. Used by both controllers to decide whether the trigger
    /// clicks, drags or moves a panel, or turns the molecule.
    function panelHit(origin, direction) {
        var best = null
        for (var i = 0; i < panelHosts.length; ++i) {
            var hit = panelHosts[i].rayHit(origin, direction)
            if (hit && (!best || hit.distance < best.distance))
                best = hit
        }
        return best
    }

    /// Move the molecule anchor to a scene position, through moleculeOffset (which the layout adds
    /// to the anchor's place). Used by controllers and hands that carry the molecule. Claude Generated 2026.
    function moveMoleculeTo(target) {
        moleculeOffset = moleculeOffset.plus(target.minus(anchorNode.scenePosition))
    }

    function resetView() {
        anchorNode.rotation = Qt.quaternion(1, 0, 0, 0)
        moleculeSize = defaultMoleculeSize
        moleculeOffset = Qt.vector3d(0, 0, 0)
    }

    // ---- surroundings: loaded at run time, so any scene the user picks works without a rebuild ----
    RuntimeLoader {
        id: surroundings
        source: scene.surroundingsSource
        visible: scene.surroundingsSource.toString() !== ""
        y: scene.floorHeight
        scale: Qt.vector3d(scene.surroundingsScale, scene.surroundingsScale, scene.surroundingsScale)
        onStatusChanged: if (status === RuntimeLoader.Error)
            console.warn("VR surroundings could not be loaded:", errorString)
    }

    DirectionalLight { eulerRotation.x: -40; eulerRotation.y: -50; brightness: 1.0 }
    DirectionalLight { eulerRotation.x: 25; eulerRotation.y: 130; brightness: 0.35 }

    Node {
        id: stage
        position: scene.headPosition

        // ---- molecule ----------------------------------------------------------------------------
        Node {
            id: anchorNode
            readonly property real yawRad: scene.headYaw * Math.PI / 180
            readonly property real pitchRad: scene.moleculePitch * Math.PI / 180
            readonly property real flat: scene.moleculeDistance * Math.cos(pitchRad)
            position: Qt.vector3d(-flat * Math.sin(yawRad), scene.moleculeDistance * Math.sin(pitchRad),
                                  -flat * Math.cos(yawRad)).plus(scene.moleculeOffset)

            Node {
                id: moleculeRoot
                // sceneExtent is the bounding sphere's radius (half the box diagonal, Angstrom);
                // moleculeSize is its diameter in cm (Claude Generated 2026: was fitted to the radius,
                // which drew the molecule twice the size the View panel showed)
                property real fit: scene.moleculeSize / (2 * Math.max(scene.sceneController.sceneExtent, 0.5))
                scale: Qt.vector3d(fit, fit, fit)

                // centres the structure on the anchor; local coordinates here = atom coordinates (Angstrom)
                Node {
                    id: atomNode
                    position: Qt.vector3d(-scene.sceneController.sceneCenter.x,
                                          -scene.sceneController.sceneCenter.y,
                                          -scene.sceneController.sceneCenter.z)
                    MoleculeModels {
                        id: moleculeModels
                        ctl: scene.sceneController
                        inst: scene.instancing
                        atomsPickable: true   // required for rayPick
                    }

                    // Selected atoms (Claude Generated 2026): a pulsing see-through shell around
                    // each, unlit so it reads the same in any light or sky box. Shown only with a
                    // selection, and moved on showing: Qt 6.11 draws a Model that had nothing to
                    // draw at the first sync without its parents' transform (ToggledModel in
                    // MoleculeModels.qml), which put the first shells tiny at the scene origin.
                    Model {
                        visible: scene.sceneController.selectionCount > 0
                        position: visible ? Qt.vector3d(0, 0, 0) : Qt.vector3d(0, 0, 1e-3)
                        source: "#Sphere"
                        instancing: scene.instancing.selectionHaloInstancing
                        pickable: false
                        materials: PrincipledMaterial {
                            baseColor: Style.selectionHalo
                            lighting: PrincipledMaterial.NoLighting
                            alphaMode: PrincipledMaterial.Blend
                            depthDrawMode: Material.NeverDepthDraw
                            opacity: scene.haloOpacity
                        }
                    }

                    // Atom under a controller ray or a fingertip: a bright shell sized from the
                    // radius the atom is drawn with (space-filling, ball-and-stick, atom scale), so
                    // it hugs the atom in every representation; red while that atom is pulled.
                    Repeater3D {
                        model: scene.highlights
                        delegate: Model {
                            required property var modelData
                            readonly property real drawnRadius: scene.highlightTick >= 0
                                ? scene.sceneController.atomDrawnRadius(modelData.atom) : 0
                            readonly property real radius: Math.max(drawnRadius * Style.highlightScale,
                                                                    drawnRadius + Style.highlightMargin)
                            visible: drawnRadius > 0
                            position: scene.highlightTick >= 0 ? scene.sceneController.atomPosition(modelData.atom)
                                                               : Qt.vector3d(0, 0, 0)
                            source: "#Sphere"
                            scale: Qt.vector3d(radius / 50, radius / 50, radius / 50)   // #Sphere: radius 50
                            pickable: false
                            materials: PrincipledMaterial {
                                baseColor: modelData.grabbed ? Style.markerGrab : Style.highlight
                                lighting: PrincipledMaterial.NoLighting
                                alphaMode: PrincipledMaterial.Blend
                                depthDrawMode: Material.NeverDepthDraw
                                opacity: 0.35 + 0.5 * scene.haloOpacity
                            }
                        }
                    }
                }
            }
        }

        // ---- panels ------------------------------------------------------------------------------
        // The layout frame: at the head of the last Recenter, turned to its heading. Panel poses are
        // relative to it, so a saved free layout comes back around the head wherever it is.
        Node {
            id: layoutFrame
            eulerRotation.y: scene.headYaw

            VrPanelHost {
                id: structureHost
                moveMode: scene.moveMode
                visible: scene.structureVisible
                uiScale: scene.panelScale(scene.consoleDistance)
                readonly property var pose: scene.layoutPose("structure")
                layoutPosition: pose.position
                layoutRotation: pose.rotation
                panel: VrPanelStructure {
                    session: scene.session
                    filesOpen: scene.filesVisible
                    onFilesToggled: scene.filesVisible = !scene.filesVisible
                }
            }

            VrPanelHost {
                id: simulationHost
                moveMode: scene.moveMode
                visible: scene.simulationVisible
                uiScale: scene.panelScale(scene.consoleDistance)
                readonly property var pose: scene.layoutPose("simulation")
                layoutPosition: pose.position
                layoutRotation: pose.rotation
                panel: VrPanelSimulation {
                    session: scene.session
                    onTemperatureEditRequested: (which) => scene.keypadTarget = which
                }
            }

            VrPanelHost {
                id: viewHost
                moveMode: scene.moveMode
                visible: scene.viewVisible
                uiScale: scene.panelScale(scene.consoleDistance)
                readonly property var pose: scene.layoutPose("view")
                layoutPosition: pose.position
                layoutRotation: pose.rotation
                panel: VrPanelView {
                    moleculeSize: scene.moleculeSize
                    handInput: scene.handInput
                    walkSpeedLevel: scene.session.walkSpeedLevel || 0
                    textSizeLevel: scene.session.textSizeLevel || 0
                    onWalkSpeedChosen: (level) => scene.session.walkSpeedLevel = level
                    onTextSizeChosen: (level) => scene.session.textSizeLevel = level
                    languages: scene.session.languages || []
                    language: scene.session.language || "en"
                    onLanguageChosen: (code) => scene.session.language = code
                    onSizeDown: scene.zoomMolecule(0.8)
                    onSizeUp: scene.zoomMolecule(1.25)
                    onInputChosen: (hands) => scene.session.handInput = hands
                    onResetRotation: scene.resetView()
                    onRecenter: scene.recenterRequested()
                    panelLayout: scene.panelLayout
                    savedLayouts: scene.session.savedLayouts || []
                    onLayoutChosen: (name) => scene.chooseLayout(name)
                    onLayoutSaveRequested: (slot) => scene.saveLayout(slot)
                    onLayoutLoadRequested: (slot) => scene.loadLayout(slot)
                }
            }

            // Claude Generated 2026 - child of the Structure panel (its "Open structure…" button):
            // placed relative to it, follows it when it is moved, hidden with it.
            VrPanelHost {
                id: filesHost
                moveMode: scene.moveMode
                anchorHost: structureHost
                visible: scene.filesVisible && scene.structureVisible
                uiScale: scene.panelScale(scene.infoDistance)
                // beside the molecule, relative to the Structure panel's place in the layout
                readonly property var pose: scene.relativePose(structureHost, scene.layoutPose("files"))
                layoutPosition: pose.position
                layoutRotation: pose.rotation
                panel: VrPanelFiles {
                    session: scene.session
                    onCloseRequested: scene.filesVisible = false
                }
            }

            VrPanelHost {
                id: helpHost
                moveMode: scene.moveMode
                visible: scene.helpVisible
                uiScale: scene.panelScale(scene.infoDistance)
                readonly property var pose: scene.layoutPose("help")
                layoutPosition: pose.position
                layoutRotation: pose.rotation
                panel: VrPanelHelp {
                    handInput: scene.handInput
                    onCloseRequested: scene.helpVisible = false
                    onTutorialRequested: scene.startTutorial()
                }
            }

            // Claude Generated 2026 - guided tour of the controls, same spot as the help
            VrPanelHost {
                id: tutorialHost
                moveMode: scene.moveMode
                visible: scene.tutorialVisible
                uiScale: scene.panelScale(scene.infoDistance)
                readonly property var pose: scene.layoutPose("tutorial")
                layoutPosition: pose.position
                layoutRotation: pose.rotation
                panel: VrPanelTutorial {
                    id: tutorialPanel
                    handInput: scene.handInput
                    simulationActive: scene.session.simulationActive === true
                    onCloseRequested: scene.tutorialVisible = false
                    onHelpRequested: scene.helpVisible = true
                }
            }

            // Number pad: in front of the Simulation panel (wherever it was moved or tilted), a little
            // closer and higher, so it covers the panel while it is open.
            VrPanelHost {
                id: keypadHost
                moveMode: scene.moveMode
                visible: scene.keypadTarget !== ""
                uiScale: scene.panelScale(scene.consoleDistance)
                anchorHost: simulationHost
                layoutPosition: Qt.vector3d(0, 4, 6)
                panel: VrNumberPad {
                    readonly property bool editsMax: scene.keypadTarget === "max"
                    title: editsMax
                           //% "Max temperature"
                           ? qsTrId("vr.keypad.maxTemperature")
                           //% "Min temperature"
                           : qsTrId("vr.keypad.minTemperature")
                    unit: "K"
                    initialValue: editsMax ? scene.session.temperatureMax : scene.session.temperatureMin
                    maximumValue: 100000
                    minimumValue: editsMax ? scene.session.temperatureMin + 1 : 0
                    rangeHint: editsMax
                               //: %1 is the minimum temperature in kelvin
                               //% "above the minimum (%1 K)"
                               ? qsTrId("vr.keypad.aboveMinimum").arg(scene.session.temperatureMin.toFixed(0))
                               //% "0 K or more"
                               : qsTrId("vr.keypad.zeroOrMore")
                    open: scene.keypadTarget !== ""
                    onAccepted: (value) => {
                        if (editsMax)
                            scene.session.command("simTempRange:" + scene.session.temperatureMin.toFixed(0) + ":" + value.toFixed(0))
                        else   // a minimum at or above the maximum pushes the maximum up (as the dock does)
                            scene.session.command("simTempRange:" + value.toFixed(0) + ":"
                                                  + Math.max(scene.session.temperatureMax, value + 1).toFixed(0))
                        scene.keypadTarget = ""
                    }
                    onCancelled: scene.keypadTarget = ""
                }
            }

            // closer than the panels, so its buttons win where it overlaps one
            VrPanelHost {
                id: menuHost
                moveMode: scene.moveMode
                handleRight: true   // above it is the molecule, below it the console panels
                uiScale: scene.panelScale(scene.menuDistance)
                readonly property var pose: scene.layoutPose("menu")
                layoutPosition: pose.position
                layoutRotation: pose.rotation
                panel: VrMenuBar {
                    vrScene: scene
                }
            }
        }
    }
}
