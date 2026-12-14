# WP: VR usability after the UX test of 2026-10-20

Source: survey after the VR demo (6 complete answers, LimeSurvey). Tendencies only, no statistics.
Status of every change below: 🤖 AI-generated, compiles, panels checked in the offline preview
(`spikes/vr_preview`); **not tried on the headset**.

## Findings and what was changed

| Finding (survey) | Change |
|---|---|
| 5/6 want better controls first: speed, sensitivity, zoom | speed levels Slow / Normal / Fast (15 / 35 / 90 cm/s, was 150), stick response tilt², speed eases in and out (0.35 s); right stick ↕ zooms the molecule, both grips resize it |
| Speed ratings split 2 / 2 / 2; "extremely fast through the molecule" (with motion sickness) | default Normal (35 cm/s); comfort vignette darkens the view edge while walking (`VrVignette.qml`) |
| "Zoom more intuitively right at the molecule" | zoom about the molecule's centre instead of flying through it |
| Molecule drawn twice the size shown ("40 cm" was its radius) | `moleculeSize` is now the bounding-sphere diameter (`sceneExtent` is a radius) |
| "No overlap of molecule and control panels in the default layout" | help, tutorial and file browser beside the molecule; menu bar and console pitches derived from the molecule's sphere and the panel heights (`VrScene.consolePitch`, `infoPitch`) |
| 3/6 eye strain, "short-sighted, hard to see" | fonts about +25 % (body ≈ 1.5° at 58 cm); text size Normal / Large / XL (panel scale 1 / 1.2 / 1.4) |
| "Too complicated without an introduction" | Tutorial (menu bar, Help, desktop View ▸ Start VR Tutorial): one step per control, ticks off when done |

Desktop View menu: VR Movement Speed, VR Text Size (remembered in `Settings`), Start VR Tutorial.

## Trade-offs

- Console panels stand lower than before (Structure −34°, Simulation at the −40° limit; hands −48°):
  the price of keeping the molecule free. At text size XL the panels reach the menu bar.
- The layout keeps the molecule's *bounding sphere* at its default size free; a user who enlarges the
  molecule may make it reach the panels.

## Tester feedback 2026-11 (Claude Generated, not tried on the headset)

| Finding | Change |
|---|---|
| Users new to PICO cannot find A / B / X / Y | controller models at the grip pose; with Help or Tutorial open a label column per controller (letter + function), the tutorial step's buttons lit and pulsing |
| Panels hard to align for tall or short users | View ▸ Layout: Close (arm's reach), Wide (the layout above), Flat (one upright plane 62 cm ahead, around the molecule), each laid out around the head when chosen |
| "The pivot is on your back" | a moved panel faces the head where it is now; it used to turn about the head of the last Recenter, behind a user who had walked on |
| Want tilt and own arrangements | Free: the handle holds the panel like an object (position and tilt); Save + slot 1-3 stores it, a slot loads it around the head |

Trade-offs: in Flat the console panels stand low in a vertical plane and are seen at a slant; Free with a
controller ray swings the panel on a lever (wrist turn moves the ray point), so fine tilt is easier close
up or with hands. Switching to hand input selects Close, back to controllers Wide (Flat and Free stay).

## Tester feedback 2026-12 (Claude Generated, not tried on the headset)

| Finding | Cause | Change |
|---|---|---|
| Wide too close, panels clip into each other | Simulation (47 x 43 cm) and View (33 x 48 cm) hung below the menu bar, a lowest-pitch limit pushed them back into it; side spacing used the panel centre, tall tilted panels splay at the bottom (measured: Structure/Simulation overlapped by 8.5°) | side panels beside molecule and menu bar, each placed by its neighbours' corners; wide 72-110 cm, panels scaled with distance (text angle kept, factor 0.9) |
| Close: panels clip (measured: 25-29°) | the same, at arm's reach | the same arrangement at 40-65 cm |
| Tilt a panel with the sticks, no molecule movement meanwhile | - | while the trigger holds a handle: right stick turn/tilt, left stick roll/push; walking, snap turn and zoom off until let go (first version chose the panel by a click and kept the sticks: "only the panel can be rotated") |
| Preset switch stalls the headset | layout recomputed ~40 times per switch, with Qt vector math | once per event loop turn, plain numbers: 1.1-1.5 s -> 10-30 ms (preview) |
| Flat: panels must stay in the plane | - | flat drags and sticks slide in the plane only |

Checked by script over all presets, three text sizes, idle and running: no two panels overlap (rays along each
outline), none reaches the molecule's sphere. Lowest point at normal text: wide -53°, close -56°, flat -46°
(XL: -66° / -71° / -53°). Trade-off: the arrangement spans about ±75° in wide, so the side panels need a head turn.

## Open

- Operator test on the headset: speeds, vignette strength, zoom rate, readability, tutorial flow.
- Not code: briefing before demos (IPD, glasses spacer, breaks); next test round with SUS and SSQ.
- Larger topics from the survey (ROADMAP material): re-joining atoms/bonds, chirality and reaction
  mechanism scenarios.
