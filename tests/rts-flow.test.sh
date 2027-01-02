#!/bin/bash

# Prints the RTS starter flow test as one Rust file (test.sh writes it to
# tests/rts_flow.rs).
#
# One test plays the starter's whole flow, a frame at a time:
#   1. The HUD shows the starting gold. Selecting the pawn shows a "Build
#      Main Hall" button in the bottom-right.
#   2. Clicking the button shows a semi-transparent ghost hall that follows
#      the mouse; the next click places the hall, and the gold goes down. The
#      pawn walks over and builds it, with a progress bar over it.
#   3. Selecting the hall changes the HUD, which now offers "Train Pawn".
#   4. Clicking "Train Pawn" greys it out while the hall trains, then puts a
#      second unit next to the hall, and the gold goes down again.
#   5. Drag-selecting both units changes the HUD again ("Train Pawn" is gone).
#   6. Right-clicking near the right edge walks both units there, the view
#      scrolls right to keep them on screen, and the minimap changes.
#
# How it's driven: frame() inlines every snippet once, like one pass of
# main.sh's loop, with the game state in a World (src/models.sh, shared with
# the game). Local fns shadow macroquad's glob import (as in the other
# tests): the input and screen stubs return a scripted state, and the draw
# stubs record each call, tagged with the phase (world, placement, minimap,
# hud) of the snippet that made it. The test finds HUD buttons and the gold
# amount from the recorded text, so it doesn't fix a layout.
#
# The input snippets only queue orders (Command) in world.outbox, and
# apply-command.sh is the one place the sim changes. frame() applies the
# outbox straight away, as the game does offline; online, the game sends it
# through the lockstep server first (see tests/lockstep.test.sh).
#
#   hud-layout.sh        -> Minimap QuestsToggle: the minimap's rect, and the
#                        quest bubble's toggle
#   hud-buttons.sh       Units Buildings Gold Placing Me -> HudButtons: the
#                        HUD's buttons for the selection ("Build Main Hall"
#                        with a pawn, "Train Pawn" with a finished hall),
#                        greyed out when they can't be used.
#   update-hud.sh        HudButtons Placing Outbox: "Build Main Hall" sets
#                        Placing; "Train Pawn" queues TrainPawn. A click on a
#                        button doesn't change the selection.
#   house-plots.sh, snap-plot.sh  the ghost's spot: under the mouse, or
#                        snapped onto a free plot beside a house (GhostPos).
#   update-placement.sh  Placing Outbox GhostPos QuestsToggle Units Me: while
#                        placing, a left click on the map queues
#                        PlaceBuilding at GhostPos (world space), by the
#                        selected pawns, and ends placing.
#   update-select.sh     DragStart Units Buildings View Me LastClick: left-drag
#                        selection of this player's units; units win over
#                        buildings; a drag can't start on the HUD.
#   update-orders.sh     Units View Outbox Me Minimap: right-click queues Move,
#                        on the map or on the minimap (to the world point it
#                        shows).
#   update-minimap-view.sh  Minimap View DragStart: holding the left button
#                        on the minimap centers the view there, unless a box
#                        drag is under way.
#   can-place.sh         Kind Pos Player Units Buildings Grid Builders -> Ok: whether a
#                        building can go there (the ghost's PlacingOk, and
#                        each PlaceBuilding order before it's applied).
#   apply-command.sh     Command Player Units Buildings Gold NextId SitePos
#                        Placeable: one order.
#   update-units.sh      Units DeltaT Grid: walks units toward their targets,
#                        never stepping into a blocked cell.
#   update-buildings.sh  Units Buildings Grid NextId: builders build, halls
#                        train, a tick (frame) at a time.
#   update-defeat.sh     Units Buildings Out HadHall Ticks: who's out, and
#                        their village falls.
#   which-night.sh       Ticks -> Last Next (for the raids, and the night's look)
#   update-raids.sh      Units Raids Lairs Ticks Last Greed Raided Rng NextId
#                        Grid: the night's raids, a tick (frame) at a time.
#   update-scroll.sh     Units View Me DeltaT Following ViewSize ViewAim ViewShown Panning: scrolls the view (the world position
#                        of the screen's top-left) to follow selected units
#                        walking on screen.
#   find-path.sh, apply-path.sh: the paths for units given new orders, as
#                        main.sh finds them after the commands.
#   draw-world.sh        Units Buildings View HallTextures PawnTextures Tiles
#                        TreeTextures: trees drawn back to front with the
#                        rest.
#   draw-placement.sh    Placing HallTexture PlacingOk View GhostPos
#                        GhostSnapped Plots: the ghost at GhostPos, drawn with
#                        a color alpha below 1.
#   update-fog.sh        Units Buildings Me Explored Light (refilled): this player's
#                        sight, and the ground they've explored; rival
#                        buildings become seen.
#   draw-fog.sh          Light Explored View FogImage FogTexture: the fog's
#                        alpha per cell (FogTexture.update records it), drawn
#                        over the world.
#   draw-minimap.sh      Units Buildings View Minimap Tiles Me Light
#                        FogTexture Entrances Raids Lairs Raided Ticks: trees
#                        as tiles, the fog, a ring at a raid's lair;
#                        changes when buildings, units
#                        or the view change. The view's outline is on whole
#                        pixels, at least 2.0 thick.
#   draw-drag-box.sh     DragStart: the drag box, outlined like the minimap's
#                        view.
#   draw-hud.sh          Units Buildings Gold Placing Me HudButtons Upkeep:
#                        "Gold: <n>", the buttons (clicking a label's text hits
#                        its button) and the selection.
#   night-state.sh       Ticks Last Next Greed Units Me -> Darkness Night Upkeep: the
#                        night's look and the HUD's Lean or Gluttonous.
#   draw-night.sh        Darkness: the night's tint over the map area.
#   draw-raid-warning.sh Raided Ticks Me: the banner while a raid has just
#                        come, for this player or the other.
#   draw-objectives.sh   Objectives MapName FinalObjective Open QuestsToggle:
#                        the quest bubble in the top-right, one row per
#                        OBJECTIVES entry and then the map's final objective
#                        (only the next one not done while closed), checked
#                        when its bit is set, with the map's name above it
#                        and the toggle ("+" or "-") in its corner.
#   update-quests.sh     QuestsToggle ObjectivesOpen: a click on the toggle
#                        opens or closes the bubble. Select, placement and
#                        orders ignore clicks on it.
#
# Keep the stubs below in step with the macroquad calls the snippets make.

: "${NSMAP:?set NSMAP (see test.sh)}"

cd "$(dirname "${BASH_SOURCE[0]}")/../src" || exit 1

v=mn_
# maps
export ${v}layout_Minimap=minimap
export ${v}hbtn_Units=world.units
export ${v}hbtn_Buildings=world.buildings
export ${v}hbtn_Gold=world.gold[world.me]
export ${v}hbtn_Placing=world.placing
export ${v}hbtn_Moving=world.moving
export ${v}hbtn_Attacking=world.attacking
export ${v}hbtn_Me=world.me
export ${v}hbtn_Neighbors=${v}hbtnnb_Neighbors
export ${v}hbtnnb_Buildings=world.buildings
export ${v}hbtn_HudButtons=hud_buttons
export ${v}hbtndraw_Units=world.units
export ${v}hbtndraw_Buildings=world.buildings
export ${v}hbtndraw_Gold=world.gold[world.me]
export ${v}hbtndraw_Placing=world.placing
export ${v}hbtndraw_Moving=world.moving
export ${v}hbtndraw_Attacking=world.attacking
export ${v}hbtndraw_Me=world.me
export ${v}hbtndraw_Neighbors=${v}hbtndrawnb_Neighbors
export ${v}hbtndrawnb_Buildings=world.buildings
export ${v}hbtndraw_HudButtons=hud_buttons
export ${v}hud_HudButtons=hud_buttons
export ${v}hud_Placing=world.placing
export ${v}hud_Moving=world.moving
export ${v}hud_Attacking=world.attacking
export ${v}hud_Outbox=world.outbox
export ${v}plots_Placing=world.placing
export ${v}plots_Buildings=world.buildings
export ${v}plots_Me=world.me
export ${v}canplot_Kind=BuildingKind::House
export ${v}canplot_Pos=plot_pos
export ${v}canplot_Player=world.me
export ${v}canplot_Units=world.units
export ${v}canplot_Buildings=world.buildings
export ${v}canplot_Grid=world.grid
export ${v}canplot_Builders=ghost_builders
export ${v}canplot_Ok=plot_ok
export ${v}snap_Plots=world.plots
export ${v}canghost_Kind=ghost_kind
export ${v}canghost_Pos=ghost_pos
export ${v}canghost_Player=world.me
export ${v}canghost_Units=world.units
export ${v}canghost_Buildings=world.buildings
export ${v}canghost_Grid=world.grid
export ${v}canghost_Builders=ghost_builders
export ${v}canghost_Ok=world.placing_ok
export ${v}place_Placing=world.placing
export ${v}place_Outbox=world.outbox
export ${v}place_GhostPos=world.ghost_pos
export ${v}place_PlacingOk=world.placing_ok
export ${v}placescroll_Placing=world.placing
export ${v}keyscroll_View=world.view
export ${v}keyscroll_DeltaT=t
export ${v}keyscroll_Panning=world.panning
export ${v}placescroll_View=world.view
export ${v}placescroll_DeltaT=t
export ${v}place_Units=world.units
export ${v}place_Me=world.me
export ${v}select_DragStart=world.drag_start
export ${v}select_Units=world.units
export ${v}select_Buildings=world.buildings
export ${v}select_View=world.view
export ${v}select_Me=world.me
export ${v}select_LastClick=world.last_click
export ${v}orders_Units=world.units
export ${v}orders_View=world.view
export ${v}orders_Outbox=world.outbox
export ${v}orders_Me=world.me
export ${v}orders_Moving=world.moving
export ${v}orders_Attacking=world.attacking
export ${v}orders_Minimap=minimap
export ${v}mmview_Minimap=minimap
export ${v}mmview_View=world.view
export ${v}mmview_DragStart=world.drag_start
export ${v}canapply_Kind=*site_kind
export ${v}canapply_Pos=site_pos
export ${v}canapply_Player=world.me
export ${v}canapply_Units=world.units
export ${v}canapply_Buildings=world.buildings
export ${v}canapply_Grid=world.grid
export ${v}canapply_Builders=site_builders
export ${v}canapply_Ok=placeable
export ${v}apply_Command=cmd
export ${v}apply_SitePos=site_pos
export ${v}apply_Placeable=placeable
export ${v}apply_Player=world.me
export ${v}apply_Units=world.units
export ${v}apply_Buildings=world.buildings
export ${v}apply_Gold=world.gold
export ${v}apply_NextId=world.next_id
export ${v}apply_Grid=world.grid
export ${v}apply_Props=world.props
export ${v}apply_Rng=world.rng
export ${v}vill_Units=world.units
export ${v}vill_Buildings=world.buildings
export ${v}vill_Props=world.props
export ${v}vill_Gold=world.gold
export ${v}vill_Neighbors=${v}simneighbors_Neighbors
export ${v}simneighbors_Buildings=world.buildings
export ${v}enemies_Units=world.units
export ${v}enemies_Grid=world.grid
export ${v}enemies_Owner=world.units[unit_i].owner
export ${v}path_Grid=${v}enemies_Blocked
export ${v}path_Start=path_start
export ${v}path_Goal=path_goal
export ${v}path_Path=path_cells
export ${v}path_Found=path_found
export ${v}applypath_Unit=world.units[unit_i]
export ${v}applypath_Cells=path_cells
export ${v}applypath_Found=path_found
export ${v}applypath_Grid=${v}enemies_Blocked
export ${v}unblock_Grid=${v}enemies_Blocked
export ${v}unblock_Start=path_start
export ${v}defeat_Units=world.units
export ${v}defeat_Buildings=world.buildings
export ${v}defeat_Out=world.out
export ${v}defeat_HadHall=world.had_hall
export ${v}defeat_Ticks=world.ticks
export ${v}simnight_Ticks=world.ticks
export ${v}simnight_Next=_sim_next_night
export ${v}raids_Last=${v}simnight_Last
export ${v}raids_Units=world.units
export ${v}raids_Raids=DEFAULT_MAP.raids
export ${v}raids_Lairs=DEFAULT_MAP.lairs
export ${v}raids_Ticks=world.ticks
export ${v}raids_Greed=world.greed
export ${v}raids_Raided=world.raided
export ${v}raids_Rng=world.rng
export ${v}raids_NextId=world.next_id
export ${v}raids_Grid=world.grid
export ${v}bld_Units=world.units
export ${v}bld_Buildings=world.buildings
export ${v}bld_Grid=world.grid
export ${v}bld_NextId=world.next_id
export ${v}bld_Props=world.props
export ${v}bld_Gold=world.gold
export ${v}bld_Rng=world.rng
export ${v}bld_Ruins=world.ruins
export ${v}units_Units=world.units
export ${v}units_DeltaT=t
export ${v}units_Grid=world.grid
export ${v}sep_Units=world.units
export ${v}sep_Grid=world.grid
export ${v}fights_Units=world.units
export ${v}fights_Buildings=world.buildings
export ${v}strike_Units=world.units
export ${v}strike_Buildings=world.buildings
export ${v}strike_MonstersKilled=world.monsters_killed
export ${v}strike_Projectiles=world.projectiles
export ${v}shoot_Buildings=world.buildings
export ${v}shoot_Units=world.units
export ${v}shoot_Projectiles=world.projectiles
export ${v}fly_Projectiles=world.projectiles
export ${v}fly_Units=world.units
export ${v}fly_Buildings=world.buildings
export ${v}fly_MonstersKilled=world.monsters_killed
export ${v}fly_Blasts=world.blasts
export ${v}scroll_Units=world.units
export ${v}scroll_View=world.view
export ${v}scroll_Me=world.me
export ${v}scroll_DeltaT=t
export ${v}scroll_Following=world.following
export ${v}scroll_ViewSize=world.view_size
export ${v}scroll_ViewAim=world.view_aim
export ${v}scroll_ViewShown=world.view_shown
export ${v}scroll_Panning=world.panning
export ${v}world_Units=world.units
export ${v}world_Buildings=world.buildings
export ${v}world_View=world.view
export ${v}world_BuildingTextures=hall_textures
export ${v}world_Props=world.props
export ${v}world_PropTextures=prop_textures
export ${v}world_PawnTextures=pawn_textures
export ${v}world_Tiles=tiles
export ${v}world_TreeTextures=tree_textures
export ${v}world_FenceTexture=fence_texture
export ${v}world_Neighbors='Vec::<u32>::new()'
export ${v}world_Fading='Vec::<Fading>::new()'
export ${v}world_Now='get_time()'
export ${v}world_Me=world.me
export ${v}world_Light=light
export ${v}world_BarTextures=bar_textures
export ${v}world_Lairs=lairs
export ${v}world_Landmarks='landmarks()'
export ${v}world_LairTextures='lair_names()'
export ${v}fog_Units=world.units
export ${v}fog_Buildings=world.buildings
export ${v}fog_Me=world.me
export ${v}fog_Explored=world.explored
export ${v}fog_Light=light
export ${v}fogdraw_Light=light
export ${v}fogdraw_Explored=world.explored
export ${v}fogdraw_View=world.view
export ${v}fogdraw_FogImage=fog_image
export ${v}fogdraw_FogTexture=fog_texture
export ${v}ghost_Placing=world.placing
export ${v}ghost_PlacingOk=world.placing_ok
export ${v}ghost_View=world.view
export ${v}ghost_GhostPos=world.ghost_pos
export ${v}ghost_GhostSnapped=world.ghost_snapped
export ${v}ghost_Plots=world.plots
export ${v}ghost_BuildingTextures=hall_texture
export ${v}minimap_Units=world.units
export ${v}minimap_Buildings=world.buildings
export ${v}minimap_View=world.view
export ${v}minimap_Minimap=minimap
export ${v}minimap_Tiles=tiles
export ${v}minimap_Me=world.me
export ${v}minimap_Light=light
export ${v}minimap_FogTexture=fog_texture
export ${v}minimap_Entrances=entrances
export ${v}minimap_Raids=DEFAULT_MAP.raids
export ${v}minimap_Lairs=DEFAULT_MAP.lairs
export ${v}minimap_Raided=world.raided
export ${v}minimap_Ticks=world.ticks
export ${v}minimap_Attacks=world.attacks
export ${v}attacks_Units=world.units
export ${v}attacks_Buildings=world.buildings
export ${v}attacks_Me=world.me
export ${v}attacks_Ticks=world.ticks
export ${v}attacks_SeenWounds=world.seen_wounds
export ${v}attacks_Attacks=world.attacks
export ${v}attacks_AttackLast=world.attack_last
export ${v}attacks_AttackAlarm=world.attack_alarm
export ${v}attacks_Horn=attack_horn
export ${v}raidwarn_Raided=world.raided
export ${v}raidwarn_Ticks=world.ticks
export ${v}raidwarn_Me=world.me
export ${v}raidwarn_Raids=DEFAULT_MAP.raids
export ${v}raidwarn_Boss=DEFAULT_MAP.boss
export ${v}drawhud_Units=world.units
export ${v}drawhud_Buildings=world.buildings
export ${v}drawhud_Gold=world.gold[world.me]
export ${v}drawhud_Placing=world.placing
export ${v}drawhud_Moving=world.moving
export ${v}drawhud_Attacking=world.attacking
export ${v}drawhud_Me=world.me
export ${v}drawhud_Neighbors=${v}drawhudnb_Neighbors
export ${v}drawhudnb_Buildings=world.buildings
export ${v}drawhud_HudButtons=hud_buttons
export ${v}drawhud_Upkeep=${v}nightstate_Upkeep
export ${v}looknight_Ticks=world.ticks
export ${v}nightstate_Last=${v}looknight_Last
export ${v}nightstate_Next=${v}looknight_Next
export ${v}nightstate_Ticks=world.ticks
export ${v}nightstate_Greed=world.greed
export ${v}nightstate_Units=world.units
export ${v}nightstate_Me=world.me
export ${v}drawnight_Darkness=${v}nightstate_Darkness
export ${v}dragbox_DragStart=world.drag_start
export ${v}quests_Objectives=world.objectives[world.me]
export ${v}quests_MapName='DEFAULT_MAP.name.as_str()'
export ${v}quests_FinalObjective='DEFAULT_MAP.final_objective.as_str()'
export ${v}quests_Open=world.objectives_open
export ${v}quests_QuestsToggle=quests_toggle
export ${v}questsui_QuestsToggle=quests_toggle
export ${v}questsui_ObjectivesOpen=world.objectives_open
export ${v}layout_QuestsToggle=quests_toggle
export ${v}layout_StatsToggle=stats_toggle
export ${v}statsui_StatsToggle=stats_toggle
export ${v}statsui_StatsOpen=world.stats_open
export ${v}statsui_Took=stats_took
export ${v}stats_Units=world.units
export ${v}stats_Buildings=world.buildings
export ${v}stats_MonstersKilled=world.monsters_killed
export ${v}stats_Stats=stats
export ${v}statsdraw_Stats=stats
export ${v}statsdraw_Me=world.me
export ${v}statsdraw_StatsOpen=world.stats_open
export ${v}statsdraw_StatsToggle=stats_toggle
export ${v}select_QuestsToggle=quests_toggle
export ${v}place_QuestsToggle=quests_toggle
export ${v}orders_QuestsToggle=quests_toggle

cat << EOF
// Code generated by tests/rts-flow.test.sh. DO NOT EDIT.
#![allow(non_snake_case)]
// the stubs cover macroquad calls the snippets may make, so some go unused
#![allow(dead_code, unused_variables, unused_mut)]

use macroquad::prelude::*;
use std::cell::RefCell;

const SCREEN_W: f32 = 800.0;
const SCREEN_H: f32 = 600.0;

EOF

# the game's constants and types (World, Unit, Building, Command, ...), and
# orc pathfinding's PathGrid
./models.sh
# and the built-in maps, read from their files: DEFAULT_MAP, OUTER_GATES, MAPS
../tests/built-in-maps.sh ${v}
${ORC_PATHFINDING}/models.sh "${ORC_PATHFINDING_VERSION}" || exit 1

cat << EOF

impl World {
    fn new() -> World {
        let pos = vec2(150.0, 450.0);
        World {
            units: vec![Unit { id: 0, owner: 0, pos, target: pos, ..NEW_PAWN }],
            next_id: 1,
            // open ground: no trees (TILES draws a map's, for the tree tests)
            grid: PathGrid { w: GRID_W, h: GRID_H, blocked: vec![false; GRID_W * GRID_H] },
            explored: vec![false; FOG_W * FOG_H],
            ..NEW_WORLD
        }
    }
}

// ---- input and screen stubs ----

#[derive(Clone, Copy, Default)]
struct Mouse {
    pos: (f32, f32),
    left_pressed: bool,
    left_down: bool,
    left_released: bool,
    right_pressed: bool,
    right_down: bool,
    right_released: bool,
}

thread_local! {
    static MOUSE: RefCell<Mouse> = RefCell::new(Mouse::default());
    static PHASE: RefCell<&'static str> = RefCell::new("");
    static DRAWS: RefCell<Vec<Draw>> = RefCell::new(Vec::new());
    // the fog's alpha per cell, as draw-fog.sh last uploaded it
    static FOG: RefCell<Vec<u8>> = RefCell::new(Vec::new());
    // the map tiles frame() draws (none, unless a test sets some)
    static TILES: RefCell<&'static [&'static str]> = const { RefCell::new(&[]) };
    // frame() draws the default map's lairs and forest entrances (a test sets it)
    static FOREST: RefCell<bool> = const { RefCell::new(false) };
}

fn mouse() -> Mouse {
    MOUSE.with(|mouse| *mouse.borrow())
}

fn mouse_position() -> (f32, f32) {
    mouse().pos
}

fn is_mouse_button_pressed(button: MouseButton) -> bool {
    match button {
        MouseButton::Left => mouse().left_pressed,
        MouseButton::Right => mouse().right_pressed,
        _ => false,
    }
}

fn is_mouse_button_down(button: MouseButton) -> bool {
    match button {
        MouseButton::Left => mouse().left_down,
        MouseButton::Right => mouse().right_down,
        _ => false,
    }
}

fn is_mouse_button_released(button: MouseButton) -> bool {
    match button {
        MouseButton::Left => mouse().left_released,
        MouseButton::Right => mouse().right_released,
        _ => false,
    }
}

// no key presses: Q (Attack) is hud.test.sh's
fn is_key_pressed(_key: KeyCode) -> bool {
    false
}

thread_local! {
    // the keys held down (none, unless a test holds some)
    static KEYS: RefCell<Vec<KeyCode>> = const { RefCell::new(Vec::new()) };
}

fn is_key_down(key: KeyCode) -> bool {
    KEYS.with(|keys| keys.borrow().contains(&key))
}

fn hold_keys(keys: &[KeyCode]) {
    KEYS.with(|held| *held.borrow_mut() = keys.to_vec());
}

thread_local! {
    // the window's size, SCREEN_W x SCREEN_H unless a test resizes it
    static SCREEN: RefCell<(f32, f32)> = const { RefCell::new((SCREEN_W, SCREEN_H)) };
}

fn screen_width() -> f32 {
    SCREEN.with(|screen| screen.borrow().0)
}

fn screen_height() -> f32 {
    SCREEN.with(|screen| screen.borrow().1)
}

fn get_frame_time() -> f32 {
    1.0 / 60.0
}

// draw-world.sh sways trees by the clock
fn get_time() -> f64 {
    0.0
}

// ---- draw stubs: record instead of drawing ----

#[derive(Clone, Debug, PartialEq)]
struct Draw {
    phase: &'static str,
    kind: &'static str,
    text: String,    // draw_text
    texture: String, // draw_texture(_ex)
    rect: Rect,      // position (and size, where the call has one)
    color: Color,
    thickness: f32, // draw_rectangle_lines (0 for other calls)
}

fn record(kind: &'static str, text: &str, texture: &str, rect: Rect, color: Color) {
    record_lines(kind, text, texture, rect, color, 0.0);
}

fn record_lines(kind: &'static str, text: &str, texture: &str, rect: Rect, color: Color, thickness: f32) {
    let phase = PHASE.with(|phase| *phase.borrow());
    DRAWS.with(|draws| {
        draws.borrow_mut().push(Draw {
            phase,
            kind,
            text: text.to_string(),
            texture: texture.to_string(),
            rect,
            color,
            thickness,
        })
    });
}

// a texture's name, for the record: the test textures are their names, and
// the fog's is "fog"
trait Named {
    fn name(&self) -> String;
}

impl Named for String {
    fn name(&self) -> String {
        self.clone()
    }
}

// the fog's picture: FOG_W x FOG_H RGBA pixels, like macroquad's Image
struct FogImage {
    bytes: Vec<u8>,
}

// the fog's texture: update keeps the alpha it was given in FOG
struct FogTexture;

impl FogTexture {
    fn update(&self, image: &FogImage) {
        FOG.with(|fog| *fog.borrow_mut() = image.bytes.iter().skip(3).step_by(4).copied().collect());
    }
}

impl Named for FogTexture {
    fn name(&self) -> String {
        "fog".to_string()
    }
}

fn draw_texture(texture: &impl Named, x: f32, y: f32, color: Color) {
    record("texture", "", &texture.name(), Rect::new(x, y, 0.0, 0.0), color);
}

fn draw_texture_ex(texture: &impl Named, x: f32, y: f32, color: Color, params: DrawTextureParams) {
    let size = params.dest_size.unwrap_or(Vec2::ZERO);
    record("texture", "", &texture.name(), Rect::new(x, y, size.x, size.y), color);
}

fn draw_rectangle(x: f32, y: f32, w: f32, h: f32, color: Color) {
    record("rect", "", "", Rect::new(x, y, w, h), color);
}

fn draw_rectangle_lines(x: f32, y: f32, w: f32, h: f32, thickness: f32, color: Color) {
    record_lines("rect_lines", "", "", Rect::new(x, y, w, h), color, thickness);
}

fn draw_line(x1: f32, y1: f32, x2: f32, y2: f32, _thickness: f32, color: Color) {
    record("line", "", "", Rect::new(x1, y1, x2 - x1, y2 - y1), color);
}

fn draw_circle(x: f32, y: f32, r: f32, color: Color) {
    record("circle", "", "", Rect::new(x - r, y - r, 2.0 * r, 2.0 * r), color);
}

fn draw_circle_lines(x: f32, y: f32, r: f32, _thickness: f32, color: Color) {
    record("circle_lines", "", "", Rect::new(x - r, y - r, 2.0 * r, 2.0 * r), color);
}

// rough metrics for macroquad's default font: half the size per character
fn measure_text(text: &str, _font: Option<&Font>, font_size: u16, _font_scale: f32) -> TextDimensions {
    let size = font_size as f32;
    TextDimensions {
        width: text.chars().count() as f32 * size * 0.5,
        height: size,
        offset_y: size * 0.75,
    }
}

fn draw_text(text: &str, x: f32, y: f32, font_size: f32, color: Color) -> TextDimensions {
    let dims = measure_text(text, None, font_size as u16, 1.0);
    record("text", text, "", Rect::new(x, y - dims.offset_y, dims.width, dims.height), color);
    dims
}

fn set_camera(_camera: &dyn Camera) {}

fn set_default_camera() {}

// a test name for each pawn sheet (UNIT_SHEETS), such as "red_idle" or
// "interact_hammer", after a prefix
fn sheet_names(prefix: &str) -> Vec<String> {
    UNIT_SHEETS
        .iter()
        .map(|(sheet, _)| {
            let name = sheet.rsplit('/').next().unwrap().trim_start_matches("Pawn_");
            format!("{prefix}{}", name.to_lowercase().replace(' ', "_"))
        })
        .collect()
}

// the monsters' sheets (MONSTER_SHEETS), as "torch_goblin_idle", ...
fn monster_names() -> Vec<String> {
    MONSTER_SHEETS.iter().map(|(sheet, ..)| sheet.rsplit('/').next().unwrap().to_lowercase().replace(' ', "_")).collect()
}

// the lair props, by LairPropKind
fn lair_names() -> [String; 11] {
    ["hut", "cave", "dead_tree", "spike", "bones", "gnome_hut", "gnome_tower", "monastery", "rubble", "skull", "scorch"].map(String::from)
}

fn landmarks() -> &'static [(LairPropKind, Vec2)] {
    &[]
}

// building textures per owner, [Castle, House1-3, Archery, Barracks, Tower], as
// "hall", "house1", ...
fn building_names() -> [[String; 7]; 2] {
    [
        ["hall", "house1", "house2", "house3", "fieldhouse", "barracks", "tower"].map(String::from),
        ["red_hall", "red_house1", "red_house2", "red_house3", "red_fieldhouse", "red_barracks", "red_tower"].map(String::from),
    ]
}

// the gold stones, then the sheep
fn prop_names() -> Vec<String> {
    (1..=6).map(|n| format!("gold{n}")).chain(["sheep".to_string()]).collect()
}

// ---- one frame of the game ----

fn frame(world: &mut World, input: Mouse) -> Vec<Draw> {
    MOUSE.with(|mouse| *mouse.borrow_mut() = input);
    let t = get_frame_time();
    let hall_textures = building_names();
    let hall_texture = hall_textures[world.me].clone();
    let prop_textures = prop_names();
    let tree_textures = ["tree1", "tree2", "tree3", "tree4"].map(String::from);
    let fence_texture = "fence".to_string();
    let tiles: &[&str] = TILES.with(|tiles| *tiles.borrow());
    let forest = FOREST.with(|forest| *forest.borrow());
    let lairs: &[Lair] = if forest { &DEFAULT_MAP.lairs } else { &[] };
    let entrances: &[Vec2] = if forest { &DEFAULT_MAP.entrances } else { &[] };
    let mut fog_image = FogImage { bytes: vec![0; FOG_W * FOG_H * 4] };
    let fog_texture = FogTexture;
    let pawn_textures = [sheet_names("pawn_"), sheet_names("red_pawn_"), monster_names()];
    let bar_textures = ["bar".to_string(), "bar_fill".to_string()];

    // Update
    ` ./hud-layout.sh ${v}layout_ `
    ` ./neighbor-houses.sh ${v}hbtnnb_ `
    ` ./hud-buttons.sh ${v}hbtn_ `
    ` ./update-hud.sh ${v}hud_ `
    ` ./update-quests.sh ${v}questsui_ `
    let mut stats_took: bool;
    ` ./update-stats.sh ${v}statsui_ `
    // as main.sh: the map's input, unless the stats panel has it
    if !stats_took && !world.stats_open {
        // the click that places a hall, or orders a move, doesn't select
        if world.placing.is_none() && !world.moving && !world.attacking {
            ` ./update-select.sh ${v}select_ `
        }
        // the ghost under the mouse, snapped onto a free plot beside a
        // house when it's near one: can it go there (the sim's own check,
        // so a green ghost's order is applied)
        if let Some(ghost_kind) = world.placing {
            let (mouse_x, mouse_y) = mouse_position();
            // the pawns that would build it (update-placement.sh sends them)
            let ghost_builders: Vec<u32> = world.units.iter().filter(|unit| unit.selected && unit.owner == world.me).map(|unit| unit.id).collect();
            // the plots beside this player's houses a house can go on
            ` ./house-plots.sh ${v}plots_ `
            world.plots.clear();
            for plot_pos in ${v}plots_Plots {
                let plot_ok: bool;
                ` ./can-place.sh ${v}canplot_ `
                if plot_ok {
                    world.plots.push(plot_pos);
                }
            }
            let ${v}snap_Mouse = (vec2(mouse_x, mouse_y) + world.view).round();
            ` ./snap-plot.sh ${v}snap_ `
            world.ghost_pos = ${v}snap_Snapped;
            world.ghost_snapped = world.ghost_pos != ${v}snap_Mouse;
            let ghost_pos = world.ghost_pos;
            ` ./can-place.sh ${v}canghost_ `
        }
        ` ./update-placement.sh ${v}place_ `
        ` ./placing-scroll.sh ${v}placescroll_ `
        ` ./key-scroll.sh ${v}keyscroll_ `
        let was_moving = world.moving || world.attacking;
        ` ./update-orders.sh ${v}orders_ `
        if !was_moving {
            ` ./update-minimap-view.sh ${v}mmview_ `
        }
    }
    // offline, this frame's orders apply at once (the game's loopback), each
    // building order checked first, as main.sh does
    let cmds = std::mem::take(&mut world.outbox);
    for cmd in cmds.iter() {
        let mut site_pos = Vec2::ZERO;
        let mut placeable = false;
        if let Command::PlaceBuilding { kind: site_kind, x, y, pawns: site_builders } = cmd {
            site_pos = vec2((*x).clamp(0, WORLD_W as i32) as f32, (*y).clamp(0, WORLD_H as i32) as f32);
            ` ./can-place.sh ${v}canapply_ `
        }
        ` ./apply-command.sh ${v}apply_ `
    }
    // (once a frame here, not once a turn: these tests don't time villagers)
    ` ./neighbor-houses.sh ${v}simneighbors_ `
    ` ./update-villagers.sh ${v}vill_ `
    for unit_i in 0..world.units.len() {
        if world.units[unit_i].repath {
            ` ./block-enemies.sh ${v}enemies_ `
            let unit_pos = world.units[unit_i].pos;
            let unit_target = world.units[unit_i].target;
            let mut path_start = ((unit_pos.x / CELL) as usize, (unit_pos.y / CELL) as usize);
            let path_goal = ((unit_target.x / CELL) as usize, (unit_target.y / CELL) as usize);
            ` ./leave-blocked.sh ${v}unblock_ `
            ` ${ORC_PATHFINDING}/snippets/find-path.sh ${v}path_ `
            ` ./apply-path.sh ${v}applypath_ `
        }
    }
    ` ./update-fights.sh ${v}fights_ `
    ` ./update-units.sh ${v}units_ `
    ` ./separate-units.sh ${v}sep_ `
    ` ./shoot.sh ${v}shoot_ `
    ` ./fly.sh ${v}fly_ `
    ` ./strike.sh ${v}strike_ `
    ` ./update-buildings.sh ${v}bld_ `
    ` ./update-defeat.sh ${v}defeat_ `
    world.ticks += 1;
    ` ./which-night.sh ${v}simnight_ `
    ` ./update-raids.sh ${v}raids_ `
    ` ./update-scroll.sh ${v}scroll_ `

    // as main.sh: this player's fog, after the sim, before the draw
    let mut light: Vec<f32> = vec![];
    ` ./update-fog.sh ${v}fog_ `
    // as main.sh: this player being hit, for the minimap's pings
    let mut attack_horn: bool;
    ` ./watch-attacks.sh ${v}attacks_ `
    let _ = attack_horn;
    // as main.sh: the stats, while the panel is open
    let mut stats = [Stats::default(); 2];
    if world.stats_open {
        ` ./count-stats.sh ${v}stats_ `
    }
    // as main.sh: the HUD's buttons after this frame's input, for the draw
    ` ./neighbor-houses.sh ${v}hbtndrawnb_ `
    ` ./hud-buttons.sh ${v}hbtndraw_ `

    // Draw
    PHASE.with(|phase| *phase.borrow_mut() = "world");
    ` ./draw-world.sh ${v}world_ `
    PHASE.with(|phase| *phase.borrow_mut() = "fog");
    ` ./draw-fog.sh ${v}fogdraw_ `
    // as main.sh: the night's look and the HUD's word on it, from sim state
    ` ./which-night.sh ${v}looknight_ `
    ` ./night-state.sh ${v}nightstate_ `
    PHASE.with(|phase| *phase.borrow_mut() = "night");
    ` ./draw-night.sh ${v}drawnight_ `
    PHASE.with(|phase| *phase.borrow_mut() = "placement");
    ` ./draw-placement.sh ${v}ghost_ `
    PHASE.with(|phase| *phase.borrow_mut() = "dragbox");
    ` ./draw-drag-box.sh ${v}dragbox_ `
    PHASE.with(|phase| *phase.borrow_mut() = "minimap");
    ` ./draw-minimap.sh ${v}minimap_ `
    PHASE.with(|phase| *phase.borrow_mut() = "hud");
    ` ./neighbor-houses.sh ${v}drawhudnb_ `
    ` ./draw-hud.sh ${v}drawhud_ `
    PHASE.with(|phase| *phase.borrow_mut() = "raid");
    ` ./draw-raid-warning.sh ${v}raidwarn_ `
    PHASE.with(|phase| *phase.borrow_mut() = "objectives");
    ` ./draw-objectives.sh ${v}quests_ `
    PHASE.with(|phase| *phase.borrow_mut() = "stats");
    ` ./draw-stats.sh ${v}statsdraw_ `
    PHASE.with(|phase| *phase.borrow_mut() = "");

    DRAWS.with(|draws| draws.borrow_mut().drain(..).collect())
}

// ---- input scripts ----

fn hover(pos: (f32, f32)) -> Mouse {
    Mouse { pos, ..Default::default() }
}

fn left_click(pos: (f32, f32)) -> Vec<Mouse> {
    vec![
        Mouse { pos, left_pressed: true, left_down: true, ..Default::default() },
        Mouse { pos, left_released: true, ..Default::default() },
    ]
}

fn right_click(pos: (f32, f32)) -> Vec<Mouse> {
    vec![
        Mouse { pos, right_pressed: true, right_down: true, ..Default::default() },
        Mouse { pos, right_released: true, ..Default::default() },
    ]
}

fn left_drag(from: (f32, f32), to: (f32, f32)) -> Vec<Mouse> {
    vec![
        Mouse { pos: from, left_pressed: true, left_down: true, ..Default::default() },
        Mouse { pos: to, left_down: true, ..Default::default() },
        Mouse { pos: to, left_released: true, ..Default::default() },
    ]
}

fn play(world: &mut World, inputs: Vec<Mouse>) -> Vec<Draw> {
    let mut last = vec![];
    for input in inputs {
        last = frame(world, input);
    }
    last
}

// ---- reading what was drawn ----

fn in_phase(draws: &[Draw], phase: &str) -> Vec<Draw> {
    draws.iter().filter(|draw| draw.phase == phase).cloned().collect()
}

fn hud_texts(draws: &[Draw]) -> Vec<String> {
    in_phase(draws, "hud")
        .into_iter()
        .filter(|draw| draw.kind == "text")
        .map(|draw| draw.text)
        .collect()
}

// the HUD's texts other than the gold and the button labels: what it says
// about the selection (gold changes on its own, so it can't show that)
fn hud_info(draws: &[Draw]) -> Vec<String> {
    hud_texts(draws)
        .into_iter()
        .filter(|text| !text.starts_with("Gold") && text != "Build Main Hall" && text != "Train Pawn")
        .collect()
}

// a point inside the HUD text with this label, to click its button
fn button(draws: &[Draw], label: &str) -> (f32, f32) {
    let found = in_phase(draws, "hud")
        .into_iter()
        .find(|draw| draw.kind == "text" && draw.text == label);
    match found {
        Some(draw) => draw.rect.center().into(),
        None => panic!("no HUD button labeled {label:?}; HUD texts: {:?}", hud_texts(draws)),
    }
}

// whether the HUD button with this label is enabled: its rect, under the
// label, isn't the disabled grey
fn enabled(draws: &[Draw], label: &str) -> bool {
    let at = button(draws, label);
    let rect = in_phase(draws, "hud")
        .into_iter()
        .find(|draw| draw.kind == "rect" && draw.rect.contains(vec2(at.0, at.1)) && draw.rect.w < SCREEN_W)
        .unwrap_or_else(|| panic!("no button rect under {label:?}"));
    rect.color != Color::from_rgba(90, 90, 90, 255)
}

fn has_button(draws: &[Draw], label: &str) -> bool {
    hud_texts(draws).iter().any(|text| text == label)
}

// the progress bar's pieces drawn over the world
fn bars(draws: &[Draw]) -> Vec<Draw> {
    in_phase(draws, "world")
        .into_iter()
        .filter(|draw| draw.kind == "texture" && (draw.texture == "bar" || draw.texture == "bar_fill"))
        .collect()
}

// the number in the HUD's "Gold: <n>" text
fn gold(draws: &[Draw]) -> u32 {
    let texts = hud_texts(draws);
    let text = texts
        .iter()
        .find(|text| text.starts_with("Gold"))
        .unwrap_or_else(|| panic!("no Gold text in the HUD; HUD texts: {texts:?}"));
    let digits: String = text.chars().filter(|c| c.is_ascii_digit()).collect();
    digits.parse().unwrap_or_else(|_| panic!("no number in {text:?}"))
}

// the semi-transparent hall texture the placement snippet drew, if any
// the ghost's draw call, with its tint
fn ghost_draw(draws: &[Draw]) -> Option<Draw> {
    in_phase(draws, "placement").into_iter().find(|draw| draw.kind == "texture" && draw.texture == "hall")
}

fn ghost(draws: &[Draw]) -> Option<Rect> {
    in_phase(draws, "placement")
        .into_iter()
        .find(|draw| draw.kind == "texture" && draw.texture == "hall" && draw.color.a < 1.0)
        .map(|draw| draw.rect)
}

fn screen_hitbox(world: &World, pos: Vec2, hitbox: Rect) -> Rect {
    Rect::new(
        pos.x + hitbox.x - world.view.x,
        pos.y + hitbox.y - world.view.y,
        hitbox.w,
        hitbox.h,
    )
}

// screen corners of a drag that encloses these rects, with a margin
fn drag_around(rects: &[Rect]) -> ((f32, f32), (f32, f32)) {
    let margin = 10.0;
    let left = rects.iter().map(|r| r.left()).fold(f32::MAX, f32::min) - margin;
    let top = rects.iter().map(|r| r.top()).fold(f32::MAX, f32::min) - margin;
    let right = rects.iter().map(|r| r.right()).fold(f32::MIN, f32::max) + margin;
    let bottom = rects.iter().map(|r| r.bottom()).fold(f32::MIN, f32::max) + margin;
    ((left, top), (right, bottom))
}

#[test]
fn build_a_hall_train_a_pawn_and_move_both_to_a_scrolled_view() {
    let mut world = World::new();
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);

    // 1. starting HUD: gold; with the pawn selected, a Build Main Hall
    // button in the bottom-right
    let draws = frame(&mut world, hover(mid));
    let start_gold = gold(&draws);
    let minimap_at_start = in_phase(&draws, "minimap");
    assert!(!minimap_at_start.is_empty(), "the minimap drew nothing");
    // on the pawn's body (its feet are at (150, 450))
    let draws = play(&mut world, left_click((150.0, 430.0)));
    assert!(world.units[0].selected, "clicking the pawn didn't select it");
    let hud_at_start = hud_texts(&draws);
    let hud_info_at_start = hud_info(&draws);
    let build = button(&draws, "Build Main Hall");
    assert!(
        build.0 > SCREEN_W / 2.0 && build.1 > SCREEN_H / 2.0,
        "Build Main Hall at {build:?} is not in the bottom-right"
    );

    // 2. click it: a ghost hall follows the mouse
    play(&mut world, left_click(build));
    let first = ghost(&frame(&mut world, hover((400.0, 250.0))))
        .expect("no semi-transparent ghost hall while placing");
    let second = ghost(&frame(&mut world, hover((440.0, 270.0))))
        .expect("the ghost hall disappeared while placing");
    assert_eq!(
        (second.x - first.x, second.y - first.y),
        (40.0, 20.0),
        "the ghost hall didn't follow the mouse"
    );

    // 3. click to place it: one hall going up, no ghost, less gold, a
    // changed minimap; the pawn walks over and builds it, under a progress
    // bar that fills
    play(&mut world, left_click((440.0, 270.0)));
    assert_eq!(world.buildings.len(), 1, "clicking didn't place the hall");
    assert_eq!(world.buildings[0].kind, BuildingKind::MainHall);
    assert!(world.buildings[0].built < BUILDING_INFO[world.buildings[0].kind as usize].build_ticks, "the hall went up at once");
    assert_eq!(world.placing, None, "still placing after the hall was placed");
    let draws = frame(&mut world, hover(mid));
    assert_eq!(ghost(&draws), None, "the ghost hall is still drawn after placing");
    let gold_after_hall = gold(&draws);
    assert!(gold_after_hall < start_gold, "building the hall didn't cost gold");
    assert_ne!(in_phase(&draws, "minimap"), minimap_at_start, "the minimap didn't show the new hall");
    let fill = |draws: &[Draw]| bars(draws).into_iter().find(|draw| draw.texture == "bar_fill").map(|draw| draw.rect.w);
    let mut fills = vec![];
    for _ in 0..(HALL_BUILD_TICKS + 600) {
        let draws = frame(&mut world, hover(mid));
        if world.buildings[0].built >= BUILDING_INFO[world.buildings[0].kind as usize].build_ticks {
            break;
        }
        fills.push(fill(&draws).expect("no progress bar over the hall going up"));
    }
    assert!(world.buildings[0].built >= BUILDING_INFO[world.buildings[0].kind as usize].build_ticks, "the pawn didn't finish the hall");
    assert!(fills.first() < fills.last(), "the progress bar didn't fill ({:?} to {:?})", fills.first(), fills.last());
    assert!(bars(&frame(&mut world, hover(mid))).is_empty(), "a progress bar is still drawn over the finished hall");

    // 4. click the hall's roof (its builder stands in front of it, and a
    // unit under the mouse would win): the HUD changes and offers Train Pawn
    let roof = world.buildings[0].pos - vec2(0.0, 180.0) - world.view;
    play(&mut world, left_click((roof.x, roof.y)));
    assert!(world.buildings[0].selected, "clicking the hall didn't select it");
    let draws = frame(&mut world, hover(mid));
    let hud_with_hall = hud_texts(&draws);
    assert_ne!(hud_with_hall, hud_at_start, "the HUD didn't change when the hall was selected");
    assert_ne!(hud_info(&draws), hud_info_at_start, "the HUD doesn't say the hall is selected");
    let hud_info_with_hall = hud_info(&draws);
    let train = button(&draws, "Train Pawn");
    let minimap_before_pawn = in_phase(&draws, "minimap");

    // 5. train a pawn: greyed out while it trains, then a second unit next
    // to the hall, and less gold
    let draws = play(&mut world, left_click(train));
    assert!(!enabled(&draws, "Train Pawn"), "Train Pawn isn't greyed out while the hall trains");
    for _ in 0..600 {
        if world.units.len() == 2 {
            break;
        }
        frame(&mut world, hover(mid));
    }
    assert_eq!(world.units.len(), 2, "Train Pawn didn't add a unit within 10 seconds");
    let distance = world.units[1].pos.distance(world.buildings[0].pos);
    assert!(distance < 200.0, "the new pawn is {distance} px from the hall, not alongside it");
    let draws = frame(&mut world, hover(mid));
    assert!(gold(&draws) < gold_after_hall, "training the pawn didn't cost gold");
    assert_ne!(in_phase(&draws, "minimap"), minimap_before_pawn, "the minimap didn't show the new pawn");

    // 6. drag-select both units: the HUD changes again, without Train Pawn
    let boxes: Vec<Rect> = world
        .units
        .iter()
        .map(|unit| screen_hitbox(&world, unit.pos, unit.hitbox))
        .collect();
    let (from, to) = drag_around(&boxes);
    play(&mut world, left_drag(from, to));
    assert!(world.units.iter().all(|unit| unit.selected), "dragging around both units didn't select both");
    assert!(!world.buildings[0].selected, "the hall stayed selected along with the units");
    let draws = frame(&mut world, hover(mid));
    let hud_with_units = hud_texts(&draws);
    assert_ne!(hud_with_units, hud_with_hall, "the HUD didn't change when the units were selected");
    assert_ne!(hud_info(&draws), hud_info_with_hall, "the HUD doesn't say the units are selected");
    assert!(
        !hud_with_units.iter().any(|text| text == "Train Pawn"),
        "Train Pawn is still offered with only units selected"
    );
    let minimap_before_move = in_phase(&draws, "minimap");

    // 7. right-click near the right edge: both walk there and the view scrolls
    play(&mut world, right_click((SCREEN_W - 10.0, SCREEN_H / 2.0)));
    let mut draws = vec![];
    for _ in 0..900 {
        draws = frame(&mut world, hover(mid));
    }
    assert!(world.view.x > 0.0, "the view didn't scroll right (view {:?})", world.view);
    for unit in &world.units {
        let on_screen = unit.pos - world.view;
        assert!(
            on_screen.x >= 0.0 && on_screen.x <= SCREEN_W && on_screen.y >= 0.0 && on_screen.y <= SCREEN_H,
            "a unit ended off screen at {on_screen:?}"
        );
    }
    assert_ne!(in_phase(&draws, "minimap"), minimap_before_move, "the minimap didn't show the move");

    // 8. with the view scrolled (and both pawns still selected), a second
    // hall lands where it's clicked, in world space (below the first, a cell
    // clear of it: halls block every pathfinding cell their footprint
    // touches)
    let build = button(&draws, "Build Main Hall");
    let spot = (mid.0, mid.1 + 80.0);
    play(&mut world, left_click(build));
    play(&mut world, left_click(spot));
    assert_eq!(world.buildings.len(), 2, "the second hall wasn't placed");
    let expected = vec2(spot.0, spot.1) + world.view;
    assert!(
        world.buildings[1].pos.distance(expected) <= 1.0,
        "the hall is at {:?}, not under the mouse at {expected:?} (view {:?})",
        world.buildings[1].pos,
        world.view
    );
}

// the minimap shows units and the view on their own (in the flow above, the
// view scrolls while units move, so either alone could hide the other)
#[test]
fn the_minimap_shows_where_units_are_and_where_the_view_is() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    let start = in_phase(&frame(&mut world, hover(mid)), "minimap");

    world.units[0].pos += vec2(300.0, 0.0);
    world.units[0].target = world.units[0].pos;
    let moved = in_phase(&frame(&mut world, hover(mid)), "minimap");
    assert_ne!(moved, start, "the minimap didn't show the unit's new position");

    world.view = vec2(600.0, 400.0);
    let scrolled = in_phase(&frame(&mut world, hover(mid)), "minimap");
    assert_ne!(scrolled, moved, "the minimap didn't show the view's new position");
}

// a point inside the quest bubble's toggle ("+" closed, "-" open)
fn objectives_toggle(draws: &[Draw]) -> (f32, f32) {
    in_phase(draws, "objectives")
        .into_iter()
        .find(|draw| draw.kind == "text" && (draw.text == "+" || draw.text == "-"))
        .map(|draw| draw.rect.center().into())
        .expect("no toggle on the quest bubble")
}

// clicks the quest bubble's toggle until it's open
fn open_objectives(world: &mut World) {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let toggle = objectives_toggle(&frame(world, hover(mid)));
    play(world, left_click(toggle));
    assert!(world.objectives_open, "clicking the toggle didn't open the bubble");
}

fn objective_texts(draws: &[Draw]) -> Vec<String> {
    in_phase(draws, "objectives")
        .into_iter()
        .filter(|draw| draw.kind == "text")
        .map(|draw| draw.text)
        .filter(|text| text != "+" && text != "-" && text != "Objectives" && **text != DEFAULT_MAP.name)
        .collect()
}

// the quest bubble starts closed, listing only the next objective not yet
// done; its toggle opens it to list every one and closes it again. Clicking
// the toggle neither selects nor deselects, places a hall, nor moves units.
#[test]
fn the_objectives_bubble_opens_and_closes() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    let closed = frame(&mut world, hover(mid));
    assert_eq!(objective_texts(&closed), ["Build a main hall"], "closed, it should list only the next objective");
    let panel = |draws: &[Draw]| {
        in_phase(draws, "objectives")
            .into_iter()
            .find(|draw| draw.kind == "rect")
            .expect("no panel behind the objectives")
            .rect
    };
    let small = panel(&closed);

    // the closed bubble moves on to the next objective not yet done
    world.objectives[world.me] = OBJ_BUILD_HALL;
    let next = frame(&mut world, hover(mid));
    assert_eq!(objective_texts(&next), ["Find the rival's main hall"]);
    // with every objective done, it keeps showing the last
    world.objectives[world.me] = u32::MAX;
    let all_done = frame(&mut world, hover(mid));
    assert_eq!(objective_texts(&all_done), [DEFAULT_MAP.final_objective.clone()]);
    world.objectives[world.me] = 0;

    // with the pawn selected, a click on the toggle opens the bubble
    play(&mut world, left_click((150.0, 430.0)));
    assert!(world.units[0].selected);
    let toggle = objectives_toggle(&closed);
    let open = play(&mut world, left_click(toggle));
    assert!(world.objectives_open);
    assert_eq!(objective_texts(&open).len(), OBJECTIVES.len() + 1, "open, it should list every objective");
    let big = panel(&open);
    assert!(big.h > small.h, "the open bubble isn't taller than the closed one");
    assert_eq!(big.right(), small.right(), "the bubble's right edge moved");
    assert!(world.units[0].selected, "clicking the toggle deselected the pawn");

    // a right click on the toggle doesn't move the selected pawn there
    play(&mut world, right_click(toggle));
    assert_eq!(world.units[0].target, world.units[0].pos, "a right click on the toggle moved the pawn");

    // and the toggle closes it again
    let closed_again = play(&mut world, left_click(objectives_toggle(&open)));
    assert!(!world.objectives_open);
    assert_eq!(objective_texts(&closed_again), ["Build a main hall"]);

    // while placing a hall, a click on the toggle doesn't place it, even
    // with the view scrolled so a hall would fit on the ground under it
    world.view = vec2(0.0, 400.0);
    let build = button(&frame(&mut world, hover(mid)), "Build Main Hall");
    play(&mut world, left_click(build));
    assert!(world.placing.is_some());
    play(&mut world, left_click(toggle));
    assert!(world.buildings.is_empty(), "the click on the toggle placed a hall");
}

// the quest bubble: in the top-right, above the HUD, listing the first
// objective; finding the rival's hall checks it off, for this player only
#[test]
fn the_objectives_bubble_checks_off_finding_the_rival_hall() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    open_objectives(&mut world);
    let open = in_phase(&frame(&mut world, hover(mid)), "objectives");
    let label = open
        .iter()
        .find(|draw| draw.kind == "text" && draw.text == "Find the rival's main hall")
        .unwrap_or_else(|| panic!("no objective text; objectives drew {open:?}"));
    assert!(
        label.rect.x > SCREEN_W / 2.0 && label.rect.bottom() < SCREEN_H / 2.0,
        "the objective at {:?} is not in the top-right",
        label.rect
    );
    assert!(label.rect.right() <= SCREEN_W, "the objective runs off the screen");
    let open_color = label.color;
    let label_rect = label.rect;

    // the map's name sits above the bubble, in the same top-right corner
    let name = open
        .iter()
        .find(|draw| draw.kind == "text" && draw.text == "Winter's Edge")
        .unwrap_or_else(|| panic!("no map name; objectives drew {open:?}"));
    let panel = open
        .iter()
        .find(|draw| draw.kind == "rect" && draw.rect.contains(label_rect.center()))
        .expect("no panel behind the objectives");
    assert!(name.rect.bottom() <= panel.rect.y, "the map name {:?} isn't above the bubble {:?}", name.rect, panel.rect);
    assert!(name.rect.x >= panel.rect.x && name.rect.right() <= SCREEN_W, "the map name isn't over the bubble");

    // the other player's progress doesn't show here
    world.objectives[1] = OBJ_FIND_RIVAL_HALL;
    let theirs = in_phase(&frame(&mut world, hover(mid)), "objectives");
    assert_eq!(theirs, open, "the bubble shows the other player's objectives");

    world.objectives[world.me] = OBJ_FIND_RIVAL_HALL;
    let done = in_phase(&frame(&mut world, hover(mid)), "objectives");
    let lines = |draws: &[Draw]| draws.iter().filter(|draw| draw.kind == "line").count();
    assert!(lines(&done) > lines(&open), "no check mark once the objective is done");
    let label = done
        .iter()
        .find(|draw| draw.kind == "text" && draw.text == "Find the rival's main hall")
        .expect("the objective disappeared once it was done");
    assert_ne!(label.color, open_color, "a done objective looks the same as an open one");
}

// the bubble lists building a hall first and the map's own final objective
// last, below the rest
#[test]
fn the_objectives_bubble_lists_the_flow_and_the_maps_final_objective() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    open_objectives(&mut world);
    let open = in_phase(&frame(&mut world, hover(mid)), "objectives");
    let row = |text: &str| {
        open.iter()
            .find(|draw| draw.kind == "text" && draw.text == text)
            .unwrap_or_else(|| panic!("no {text:?} row; objectives drew {open:?}"))
            .rect
    };
    let order = [
        "Build a main hall",
        "Find the rival's main hall",
        "Build a village house",
        "Purchase a villager",
        "Build a training fieldhouse",
        "Build a barracks",
        "Train a warrior at the barracks",
        DEFAULT_MAP.final_objective.as_str(),
    ];
    for pair in order.windows(2) {
        assert!(row(pair[0]).y < row(pair[1]).y, "{:?} isn't listed above {:?}", pair[0], pair[1]);
    }
    let last = row(&DEFAULT_MAP.final_objective);
    assert!(last.bottom() < SCREEN_H - HUD_H, "the final objective runs into the HUD");
    assert!(last.right() <= SCREEN_W, "the final objective runs off the screen");

    // checking off the map's final objective checks its own row
    world.objectives[world.me] = OBJ_MAP_FINAL;
    let done = in_phase(&frame(&mut world, hover(mid)), "objectives");
    let label = done
        .iter()
        .find(|draw| draw.kind == "text" && draw.text == DEFAULT_MAP.final_objective)
        .expect("the final objective disappeared once it was done");
    let open_label = open.iter().find(|draw| draw.text == DEFAULT_MAP.final_objective).unwrap();
    assert_ne!(label.color, open_label.color, "the done final objective isn't greyed");
}

// the click that places a hall doesn't also click-select what's under it
#[test]
fn placing_a_hall_on_a_pawn_doesnt_select_the_pawn() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    // a second pawn, selected, builds it
    let mut builder = World::new().units.remove(0);
    builder.id = 1;
    builder.pos = vec2(600.0, 450.0);
    builder.target = builder.pos;
    builder.selected = true;
    world.units.push(builder);
    world.next_id = 2;
    let build = button(&frame(&mut world, hover(mid)), "Build Main Hall");
    play(&mut world, left_click(build));
    // on the pawn's body (its feet are at (150, 450))
    play(&mut world, left_click((150.0, 430.0)));
    assert_eq!(world.buildings.len(), 1, "the hall wasn't placed");
    assert!(!world.units[0].selected, "the click that placed the hall selected the pawn");
}

// macroquad draws each side of draw_rectangle_lines thickness / 2 inside the
// rect, and a side only shows if it covers pixel centers. On whole pixels
// and at least 2.0 thick, every side is a full pixel row or column.
fn assert_crisp_outline(draw: &Draw, what: &str) {
    let r = draw.rect;
    for value in [r.x, r.y, r.w, r.h] {
        assert_eq!(value, value.round(), "the {what} outline {r:?} isn't on whole pixels");
    }
    assert!(draw.thickness >= 2.0, "the {what} outline is {} thick, so a side can vanish", draw.thickness);
}

#[test]
fn the_minimap_view_outline_draws_every_side() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    // views whose minimap edges land on fractions of a pixel
    for view in [vec2(0.0, 0.0), vec2(123.0, 77.0), vec2(601.0, 333.0), vec2(1999.0, 1650.0)] {
        world.view = view;
        let draws = frame(&mut world, hover(mid));
        let outline = in_phase(&draws, "minimap")
            .into_iter()
            .find(|draw| draw.kind == "rect_lines")
            .expect("the minimap drew no view outline");
        assert_crisp_outline(&outline, "minimap view");
        // still the view, to within the rounding
        let scale = (HUD_H - 16.0) / WORLD_H;
        let map_top = SCREEN_H - HUD_H + 8.0;
        let bottom = map_top + (view.y + SCREEN_H - HUD_H) * scale;
        assert!((outline.rect.bottom() - bottom).abs() <= 0.5, "the outline's bottom {} isn't the view's {bottom}", outline.rect.bottom());
    }
}

#[test]
fn the_drag_box_outline_draws_every_side() {
    let mut world = World::new();
    // fractional mouse positions, as on a scaled display
    frame(&mut world, Mouse { pos: (300.4, 100.6), left_pressed: true, left_down: true, ..Default::default() });
    let draws = frame(&mut world, Mouse { pos: (420.7, 211.2), left_down: true, ..Default::default() });
    let outline = in_phase(&draws, "dragbox")
        .into_iter()
        .find(|draw| draw.kind == "rect_lines")
        .expect("no drag box while dragging");
    assert_crisp_outline(&outline, "drag box");
}

// ---- the minimap: right-click to order, left-click or drag to look ----

// the minimap's rect, from its background (the first rectangle it draws)
fn minimap_rect(world: &mut World) -> Rect {
    let draws = frame(world, hover((SCREEN_W / 2.0, SCREEN_H / 2.0)));
    in_phase(&draws, "minimap")
        .into_iter()
        .find(|draw| draw.kind == "rect")
        .expect("the minimap drew no background")
        .rect
}

// the screen point on the minimap that shows this world point
fn on_minimap(minimap: Rect, world_pos: Vec2) -> (f32, f32) {
    (minimap.point() + world_pos * (minimap.w / WORLD_W)).into()
}

// the view that centers this world point in the map area, kept in the world
fn view_centered_on(world_pos: Vec2) -> Vec2 {
    let area = vec2(SCREEN_W, SCREEN_H - HUD_H);
    (world_pos - area / 2.0).clamp(Vec2::ZERO, vec2(WORLD_W, WORLD_H) - area)
}

// one minimap pixel covers this many world pixels, give or take rounding
fn minimap_pixel(minimap: Rect) -> f32 {
    WORLD_W / minimap.w + 1.0
}

// a right-click on the minimap orders the selected units to the world
// point it shows
#[test]
fn right_click_on_the_minimap_orders_units_there() {
    let mut world = World::new();
    world.units[0].selected = true;
    let minimap = minimap_rect(&mut world);
    let goal = vec2(2600.0, 1900.0);
    play(&mut world, right_click(on_minimap(minimap, goal)));
    // a lone unit stops MOVE_SPACING left of the point (its group grid)
    let expected = goal - vec2(MOVE_SPACING, 0.0);
    let target = world.units[0].target;
    assert!(
        target.distance(expected) <= minimap_pixel(minimap),
        "the unit is headed to {target:?}, not near {expected:?}"
    );
}

// on a phone, with no right-click: Move, then a left click on the map,
// orders the selected units there; the click neither selects nor
// deselects, and Move is done
#[test]
fn move_then_a_left_click_on_the_map_orders_the_move() {
    let mut world = World::new();
    world.units[0].selected = true;
    world.view = vec2(400.0, 200.0);
    let draws = frame(&mut world, hover((0.0, 0.0)));
    play(&mut world, left_click(button(&draws, "Move")));
    assert!(world.moving, "Move didn't wait for a click");
    assert_eq!(world.units[0].target, world.units[0].pos, "Move ordered before a click on the map");
    let draws = play(&mut world, left_click((600.0, 300.0)));
    let expected = vec2(600.0, 300.0) + world.view - vec2(MOVE_SPACING, 0.0);
    assert_eq!(world.units[0].target, expected, "the left click after Move didn't order the move, in world space");
    assert!(world.units[0].selected, "the click after Move changed the selection");
    assert!(!world.moving, "Move is still on after its order");
    assert!(has_button(&draws, "Move"), "Move didn't come back");
}

// Move, then a left click on the minimap orders the units to the world
// point it shows, without looking there
#[test]
fn move_then_a_left_click_on_the_minimap_orders_the_move_there() {
    let mut world = World::new();
    world.units[0].selected = true;
    let minimap = minimap_rect(&mut world);
    let draws = frame(&mut world, hover((0.0, 0.0)));
    play(&mut world, left_click(button(&draws, "Move")));
    let goal = vec2(2600.0, 1900.0);
    play(&mut world, left_click(on_minimap(minimap, goal)));
    let expected = goal - vec2(MOVE_SPACING, 0.0);
    let target = world.units[0].target;
    assert!(target.distance(expected) <= minimap_pixel(minimap), "the unit is headed to {target:?}, not near {expected:?}");
    // (the view only follows the walking unit, from where it was)
    assert!(world.view.distance(view_centered_on(goal)) > 1000.0, "the Move click on the minimap looked there");
}

// the Stats toggle opens the stats panel, and the next click closes it;
// neither click reaches the map (selecting, or ordering)
#[test]
fn the_stats_panel_keeps_clicks_off_the_map() {
    let mut world = World::new();
    world.units[0].selected = true;
    let draws = frame(&mut world, hover((0.0, 0.0)));
    let toggle = in_phase(&draws, "stats").into_iter().find(|draw| draw.kind == "text" && draw.text == "Stats").expect("no Stats toggle");
    let draws = play(&mut world, left_click(toggle.rect.center().into()));
    assert!(in_phase(&draws, "stats").iter().any(|draw| draw.text == "City value"), "the Stats toggle didn't open the panel");
    assert!(world.units[0].selected, "opening the panel changed the selection");
    play(&mut world, right_click((600.0, 300.0)));
    assert_eq!(world.units[0].target, world.units[0].pos, "a right-click under the panel ordered a move");
    let draws = play(&mut world, left_click((600.0, 100.0)));
    assert!(!in_phase(&draws, "stats").iter().any(|draw| draw.text == "City value"), "a click didn't close the panel");
    assert!(world.units[0].selected, "the click that closed the panel changed the selection");
}

#[test]
fn right_click_on_the_minimap_doesnt_depend_on_the_view() {
    let goal = vec2(2000.0, 600.0);
    let mut targets = vec![];
    for view in [Vec2::ZERO, vec2(1000.0, 600.0)] {
        let mut world = World::new();
        world.units[0].selected = true;
        world.view = view;
        let minimap = minimap_rect(&mut world);
        play(&mut world, right_click(on_minimap(minimap, goal)));
        targets.push(world.units[0].target);
    }
    assert_eq!(targets[0], targets[1], "the minimap's order moved with the view");
}

#[test]
fn right_click_on_the_hud_off_the_minimap_orders_nothing() {
    let mut world = World::new();
    world.units[0].selected = true;
    let minimap = minimap_rect(&mut world);
    let before = world.units[0].target;
    let off = (minimap.right() + 40.0, SCREEN_H - 10.0);
    assert!(!minimap.contains(off.into()));
    play(&mut world, right_click(off));
    assert_eq!(world.units[0].target, before, "a right-click on the HUD ordered a move");
}

#[test]
fn left_click_on_the_minimap_centers_the_view_there() {
    let mut world = World::new();
    world.units[0].selected = true;
    let minimap = minimap_rect(&mut world);
    for goal in [vec2(1600.0, 1200.0), vec2(3100.0, 2300.0)] {
        play(&mut world, left_click(on_minimap(minimap, goal)));
        let expected = view_centered_on(goal);
        assert!(
            world.view.distance(expected) <= minimap_pixel(minimap),
            "clicking the minimap at {goal:?} put the view at {:?}, not {expected:?}",
            world.view
        );
    }
    assert!(world.units[0].selected, "clicking the minimap changed the selection");
    assert_eq!(world.units[0].target, world.units[0].pos, "clicking the minimap ordered a move");
}

#[test]
fn dragging_on_the_minimap_pans_the_view() {
    let mut world = World::new();
    let minimap = minimap_rect(&mut world);
    let from = on_minimap(minimap, vec2(1000.0, 800.0));
    let to = on_minimap(minimap, vec2(2200.0, 1500.0));
    frame(&mut world, Mouse { pos: from, left_pressed: true, left_down: true, ..Default::default() });
    let first = world.view;
    frame(&mut world, Mouse { pos: to, left_down: true, ..Default::default() });
    assert!(
        world.view.distance(view_centered_on(vec2(2200.0, 1500.0))) <= minimap_pixel(minimap),
        "dragging on the minimap didn't follow the mouse (view {:?}, was {first:?})",
        world.view
    );
}

#[test]
fn a_box_drag_that_crosses_the_minimap_doesnt_move_the_view() {
    let mut world = World::new();
    let minimap = minimap_rect(&mut world);
    let view = world.view;
    play(&mut world, left_drag((300.0, 200.0), minimap.center().into()));
    assert_eq!(world.view, view, "a box drag over the minimap moved the view");
}

// a unit walking toward the right edge pulls the view along, keeping it on
// screen
#[test]
fn the_view_scrolls_to_follow_a_walking_unit() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.units[0].pos = vec2(600.0, 300.0);
    world.units[0].target = world.units[0].pos;
    world.units[0].selected = true;
    play(&mut world, right_click((SCREEN_W - 10.0, 300.0)));
    for _ in 0..60 {
        frame(&mut world, hover(mid));
    }
    assert!(world.view.x > 0.0, "the view didn't scroll right (view {:?})", world.view);
    let on_screen = world.units[0].pos - world.view;
    assert!(on_screen.x >= 0.0 && on_screen.x <= SCREEN_W, "the view lost the unit ({on_screen:?} on screen)");
}

// once a walking unit nears the edge, the view glides over and keeps it
// centered while it walks
#[test]
fn the_view_centers_a_walking_unit() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let map = vec2(SCREEN_W, SCREEN_H - HUD_H);
    let mut world = World::new();
    world.view = vec2(1000.0, 1000.0);
    world.units[0].pos = world.view + vec2(400.0, 300.0);
    world.units[0].target = world.units[0].pos + vec2(1200.0, 0.0);
    world.units[0].path = vec![world.units[0].target];
    world.units[0].selected = true;
    let mut frames = 0;
    while !world.following && frames < 600 {
        frame(&mut world, hover(mid));
        frames += 1;
    }
    assert!(world.following, "the view didn't start following at the edge");
    assert!(world.units[0].pos.x - world.view.x >= SCREEN_W - SCROLL_MARGIN - 40.0, "the view started following before the band");
    for _ in 0..90 {
        frame(&mut world, hover(mid));
    }
    assert!(world.units[0].running, "the pawn should still be walking");
    let off = world.units[0].pos - world.view - map / 2.0;
    assert!(off.length() < 8.0, "the walking pawn is {off:?} from the middle");
}

// a group is centered on its middle, not on one of them
#[test]
fn the_view_centers_on_a_walking_group() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let map = vec2(SCREEN_W, SCREEN_H - HUD_H);
    let mut world = World::new();
    world.view = vec2(1000.0, 1500.0);
    let mut second = World::new().units.remove(0);
    second.id = 1;
    world.units.push(second);
    world.next_id = 2;
    for (i, x) in [(0, 300.0), (1, 500.0)] {
        let unit = &mut world.units[i];
        unit.pos = vec2(1000.0 + x, 1500.0 + 200.0);
        unit.target = unit.pos - vec2(0.0, 1300.0);
        unit.path = vec![unit.target];
        unit.selected = true;
    }
    world.units[1].pos.y += 60.0;
    let mut frames = 0;
    while !world.following && frames < 600 {
        frame(&mut world, hover(mid));
        frames += 1;
    }
    assert!(world.following, "the view didn't start following at the edge");
    assert!(world.units[0].pos.y - world.view.y <= SCROLL_MARGIN + 40.0, "the view started following before the band");
    for _ in 0..90 {
        frame(&mut world, hover(mid));
    }
    assert!(world.units.iter().all(|unit| unit.running), "the pawns should still be walking");
    let middle = (world.units[0].pos + world.units[1].pos) / 2.0;
    let off = middle - world.view - map / 2.0;
    assert!(off.length() < 8.0, "the group's middle is {off:?} from the screen's");
}

// once they've arrived, the view stops following and stays put
// going full screen and back leaves the pawn where it was on screen, though
// the bigger window pushed the view in from the world's corner
#[test]
fn the_view_comes_back_after_full_screen() {
    let mut world = World::new();
    let pos = vec2(3700.0, 2700.0);
    world.units[0].pos = pos;
    world.units[0].target = pos;
    let map = vec2(SCREEN_W, SCREEN_H - HUD_H);
    world.view = (pos - map / 2.0).clamp(Vec2::ZERO, vec2(WORLD_W, WORLD_H) - map);
    frame(&mut world, hover((10.0, 10.0)));
    let before = world.view;
    SCREEN.with(|screen| *screen.borrow_mut() = (1280.0, 800.0));
    for _ in 0..3 {
        frame(&mut world, hover((10.0, 10.0)));
    }
    let on_screen = pos - world.view;
    assert!(
        on_screen.x > 0.0 && on_screen.x < 1280.0 && on_screen.y > 0.0 && on_screen.y < 800.0 - HUD_H,
        "the pawn left the full screen at {on_screen}"
    );
    SCREEN.with(|screen| *screen.borrow_mut() = (SCREEN_W, SCREEN_H));
    for _ in 0..3 {
        frame(&mut world, hover((10.0, 10.0)));
    }
    assert_eq!(world.view, before, "the view didn't come back");
}

// resizing keeps the middle of the screen on the same spot of the world
#[test]
fn a_resized_window_keeps_its_middle() {
    let mut world = World::new();
    world.view = vec2(1000.0, 1000.0);
    frame(&mut world, hover((10.0, 10.0)));
    let middle = world.view + vec2(SCREEN_W, SCREEN_H - HUD_H) / 2.0;
    SCREEN.with(|screen| *screen.borrow_mut() = (1280.0, 800.0));
    frame(&mut world, hover((10.0, 10.0)));
    SCREEN.with(|screen| *screen.borrow_mut() = (SCREEN_W, SCREEN_H));
    assert_eq!(world.view + vec2(1280.0, 800.0 - HUD_H) / 2.0, middle, "the middle moved");
}

// a raid that has just come: a banner at the top, saying whether it's after
// this player, and a ring at its lair on the minimap, for
// RAID_WARNING_TICKS (frame() ticks the sim's clock once before it draws)
#[test]
fn a_raid_shows_a_warning_and_a_ring_on_the_minimap() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let shown = |target: usize, age: u32| {
        let mut world = World::new();
        world.ticks = 1000 + age - 1;
        world.raided = vec![RaidSent { night: 1, row: 2, tick: 1000, target }];
        let minimap = minimap_rect(&mut World::new());
        let draws = frame(&mut world, hover(mid));
        let texts: Vec<String> = in_phase(&draws, "raid").iter().filter(|draw| draw.kind == "text").map(|draw| draw.text.clone()).collect();
        let rings: Vec<Vec2> = in_phase(&draws, "minimap")
            .iter()
            .filter(|draw| draw.kind == "circle_lines")
            .map(|draw| vec2(draw.rect.x + draw.rect.w / 2.0, draw.rect.y + draw.rect.h / 2.0))
            .collect();
        (texts, rings, minimap)
    };
    let (texts, rings, minimap) = shown(0, 0);
    assert_eq!(texts, vec!["Monsters are coming for your village!".to_string()]);
    let lair = DEFAULT_MAP.lairs[DEFAULT_MAP.raids[2].lair].pos;
    let at = vec2(minimap.x, minimap.y) + lair * (minimap.w / WORLD_W);
    assert_eq!(rings.len(), 1, "no ring at the raid's lair on the minimap");
    assert!((rings[0] - at).length() < 0.5, "the ring is at {:?}, not the lair's {:?}", rings[0], at);
    let (texts, _, _) = shown(1, 0);
    assert_eq!(texts, vec!["Monsters are raiding the other village.".to_string()]);
    // still there at the end, gone after
    let (texts, rings, _) = shown(0, RAID_WARNING_TICKS - 1);
    assert_eq!((texts.len(), rings.len()), (1, 1), "the warning ended early");
    let (texts, rings, _) = shown(0, RAID_WARNING_TICKS);
    assert!(texts.is_empty() && rings.is_empty(), "the warning didn't end");
}

#[test]
fn the_view_stops_following_when_they_arrive() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.view = vec2(1000.0, 1000.0);
    world.units[0].pos = world.view + vec2(SCREEN_W - SCROLL_MARGIN - 20.0, 300.0);
    world.units[0].target = world.units[0].pos + vec2(100.0, 0.0);
    world.units[0].path = vec![world.units[0].target];
    world.units[0].selected = true;
    for _ in 0..120 {
        frame(&mut world, hover(mid));
    }
    assert!(!world.units[0].running, "the pawn should have arrived");
    assert!(!world.following, "the view still follows a pawn that arrived");
    let view = world.view;
    for _ in 0..30 {
        frame(&mut world, hover(mid));
    }
    assert_eq!(world.view, view, "the view moved after the pawn arrived");
}

// the ghost is green over the selected pawn that would build it, and red
// over a pawn that wouldn't
#[test]
fn the_ghost_is_green_over_its_builder() {
    let mut world = World::new();
    world.units[0].pos = vec2(250.0, 250.0);
    world.units[0].target = world.units[0].pos;
    world.units[0].selected = true;
    let mut other = World::new().units.remove(0);
    other.id = 1;
    other.pos = vec2(600.0, 250.0);
    other.target = other.pos;
    other.selected = false;
    world.units.push(other);
    world.next_id = 2;
    world.placing = Some(BuildingKind::MainHall);
    frame(&mut world, hover((250.0, 270.0)));
    assert!(world.placing_ok, "the ghost is red over its own builder");
    frame(&mut world, hover((600.0, 270.0)));
    assert!(!world.placing_ok, "the ghost is green over a pawn that won't build it");
}

// while placing, a see-through hall follows the mouse; the click places it
// under the mouse, in world space (the view is scrolled)
#[test]
fn the_ghost_hall_follows_the_mouse_and_lands_in_world_space() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.units[0].selected = true;
    world.view = vec2(300.0, 200.0);
    let build = button(&frame(&mut world, hover(mid)), "Build Main Hall");
    play(&mut world, left_click(build));
    let first = ghost(&frame(&mut world, hover((400.0, 250.0)))).expect("no see-through ghost hall while placing");
    let second = ghost(&frame(&mut world, hover((440.0, 270.0)))).expect("the ghost hall disappeared while placing");
    assert_eq!((second.x - first.x, second.y - first.y), (40.0, 20.0), "the ghost hall didn't follow the mouse");
    play(&mut world, left_click((440.0, 270.0)));
    assert_eq!(world.buildings.len(), 1, "the hall wasn't placed");
    assert_eq!(world.buildings[0].pos, vec2(440.0, 270.0) + world.view, "the hall isn't under the mouse in world space");
}

// the ghost turns red where the building can't go (here, over a hall), and
// a click there places nothing and keeps placing; off the hall it's clear
// again, and a click places it
#[test]
fn the_ghost_is_red_where_the_building_cant_go() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.units[0].selected = true;
    world.buildings.push(rival_hall(9, vec2(500.0, 300.0)));
    // its cells, blocked, as apply-command.sh does for a placed building
    for cy in (188.0 / CELL) as usize..(300.0 / CELL).ceil() as usize {
        for cx in (372.0 / CELL) as usize..(628.0 / CELL).ceil() as usize {
            world.grid.blocked[cy * world.grid.w + cx] = true;
        }
    }
    let build = button(&frame(&mut world, hover(mid)), "Build Main Hall");
    play(&mut world, left_click(build));
    let blocked = ghost_draw(&frame(&mut world, hover((520.0, 320.0)))).expect("no ghost over the hall");
    assert!(blocked.color.g < 0.5 && blocked.color.r > 0.9, "the ghost over a hall isn't red: {:?}", blocked.color);
    play(&mut world, left_click((520.0, 320.0)));
    assert_eq!(world.buildings.len(), 1, "a click where the hall can't go placed it");
    assert!(world.placing.is_some(), "a click where the hall can't go stopped placing");
    let clear = ghost_draw(&frame(&mut world, hover((500.0, 450.0)))).expect("no ghost off the hall");
    assert_eq!((clear.color.r, clear.color.g, clear.color.b), (1.0, 1.0, 1.0), "the ghost where it can go is tinted");
    play(&mut world, left_click((500.0, 450.0)));
    assert_eq!(world.buildings.len(), 2, "a click where the hall can go didn't place it");
}

#[test]
fn looking_away_doesnt_snap_back_to_walking_units() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.units[0].selected = true;
    let minimap = minimap_rect(&mut world);
    // the pawn walks right, then the player looks at the far corner
    play(&mut world, right_click((SCREEN_W - 10.0, 300.0)));
    play(&mut world, left_click(on_minimap(minimap, vec2(3000.0, 2200.0))));
    let looking = world.view;
    for _ in 0..60 {
        frame(&mut world, hover(mid));
    }
    assert!(world.units[0].running, "the pawn should still be walking");
    assert_eq!(world.view, looking, "the view snapped back to the walking pawn");
}

// ---- trees ----

// a 3 x 3 tile map with one tree in the middle tile, (64, 64)-(128, 128)
const ONE_TREE: &[&str] = &["...", ".T.", "..."];

#[test]
fn trees_are_drawn_back_to_front_with_units() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    // one pawn behind the tree (feet above its tile's bottom), one in front
    world.units[0].pos = vec2(96.0, 100.0);
    world.units[0].target = world.units[0].pos;
    let mut front = World::new().units.remove(0);
    front.id = 1;
    front.pos = vec2(96.0, 160.0);
    front.target = front.pos;
    world.units.push(front);
    // units only draw once their sprite has a frame
    for unit in world.units.iter_mut() {
        unit.frame = Rect::new(0.0, 0.0, 192.0, 192.0);
    }
    world.view = Vec2::ZERO;
    TILES.with(|tiles| *tiles.borrow_mut() = ONE_TREE);
    let draws = frame(&mut world, hover(mid));
    TILES.with(|tiles| *tiles.borrow_mut() = &[]);

    let textures: Vec<Draw> = in_phase(&draws, "world").into_iter().filter(|draw| draw.kind == "texture").collect();
    let trees: Vec<&Draw> = textures.iter().filter(|draw| draw.texture.starts_with("tree")).collect();
    assert_eq!(trees.len(), 1, "expected one tree, drew {textures:?}");
    // centered on its tile
    let tree = trees[0];
    assert_eq!(tree.rect.x + 96.0, 96.0, "the tree isn't centered on its tile");
    let order: Vec<f32> = textures
        .iter()
        .map(|draw| if draw.texture.starts_with("tree") { 128.0 } else { draw.rect.y + 128.0 })
        .collect();
    assert_eq!(order, vec![100.0, 128.0, 160.0], "not drawn back to front: {textures:?}");
}

#[test]
fn trees_move_with_the_view() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.view = vec2(40.0, 20.0);
    TILES.with(|tiles| *tiles.borrow_mut() = ONE_TREE);
    let draws = frame(&mut world, hover(mid));
    TILES.with(|tiles| *tiles.borrow_mut() = &[]);
    let tree = in_phase(&draws, "world")
        .into_iter()
        .find(|draw| draw.texture.starts_with("tree"))
        .expect("the tree wasn't drawn");
    // its tile's center is at world x 96, so its 192-wide picture starts at
    // 0, less the view
    assert_eq!(tree.rect.x, -40.0, "the tree didn't move with the view");
}

#[test]
fn trees_off_screen_arent_drawn() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.view = vec2(1500.0, 1200.0);
    TILES.with(|tiles| *tiles.borrow_mut() = ONE_TREE);
    let draws = frame(&mut world, hover(mid));
    TILES.with(|tiles| *tiles.borrow_mut() = &[]);
    assert!(
        !in_phase(&draws, "world").iter().any(|draw| draw.texture.starts_with("tree")),
        "a tree far off screen was drawn"
    );
}

#[test]
fn the_minimap_shows_trees() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    let bare = in_phase(&frame(&mut world, hover(mid)), "minimap");
    TILES.with(|tiles| *tiles.borrow_mut() = ONE_TREE);
    let draws = frame(&mut world, hover(mid));
    TILES.with(|tiles| *tiles.borrow_mut() = &[]);
    let minimap = minimap_rect(&mut world);
    let scale = minimap.w / WORLD_W;
    let with_tree = in_phase(&draws, "minimap");
    assert_eq!(with_tree.len(), bare.len() + 1, "the minimap didn't draw the tree");
    assert!(
        with_tree.iter().any(|draw| draw.kind == "rect"
            && draw.rect.x == minimap.x + TILE * scale
            && draw.rect.y == minimap.y + TILE * scale),
        "the tree isn't at its tile on the minimap"
    );
}

// a fence tile is on the minimap too, at its tile, brown, not a tree's
// green
#[test]
fn the_minimap_shows_fences() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    let minimap = minimap_rect(&mut world);
    let scale = minimap.w / WORLD_W;
    let at_tile = |tiles: &'static [&'static str], world: &mut World| {
        TILES.with(|now| *now.borrow_mut() = tiles);
        let draws = frame(world, hover(mid));
        TILES.with(|now| *now.borrow_mut() = &[]);
        in_phase(&draws, "minimap")
            .into_iter()
            .find(|draw| draw.kind == "rect" && draw.rect.x == minimap.x + TILE * scale && draw.rect.y == minimap.y + TILE * scale)
            .map(|draw| draw.color)
    };
    let tree = at_tile(ONE_TREE, &mut world).expect("the tree isn't on the minimap");
    let fence = at_tile(&["...", ".F.", "..."], &mut world).expect("the fence isn't on the minimap");
    assert_ne!(fence, tree, "the fence is drawn as a tree");
    assert!(fence.r > fence.g && fence.g > fence.b, "the fence isn't brown: {fence:?}");
}

// ---- the king's forest ----

// frame(), with the default map's lairs and forest entrances
fn forest_frame(world: &mut World) -> Vec<Draw> {
    FOREST.with(|forest| *forest.borrow_mut() = true);
    let draws = frame(world, hover((SCREEN_W / 2.0, SCREEN_H / 2.0)));
    FOREST.with(|forest| *forest.borrow_mut() = false);
    draws
}

#[test]
fn a_lairs_props_are_drawn_at_the_lair_back_to_front() {
    let lair = &DEFAULT_MAP.lairs[0];
    let (_, hut) = lair.props.iter().find(|(kind, _)| *kind == LairPropKind::GoblinHut).expect("no hut in the goblins' camp");
    let hut = lair.pos + *hut;
    let mut world = World::new();
    world.view = lair.pos - vec2(400.0, 300.0);
    // a pawn just in front of the hut
    world.units[0].pos = hut + vec2(0.0, 10.0);
    world.units[0].target = world.units[0].pos;
    world.units[0].frame = Rect::new(0.0, 0.0, 192.0, 192.0);
    let draws: Vec<Draw> = in_phase(&forest_frame(&mut world), "world").into_iter().filter(|draw| draw.kind == "texture").collect();
    let count: usize = DEFAULT_MAP.lairs.iter().map(|lair| lair.props.len()).sum();
    assert_eq!(draws.len(), count + 1, "not every lair prop was drawn");
    let at = draws.iter().position(|draw| draw.texture == "hut").expect("the hut wasn't drawn");
    let offset = LAIR_PROP_INFO[LairPropKind::GoblinHut as usize].offset;
    assert_eq!(draws[at].rect.point(), hut + offset - world.view, "the hut isn't at its lair");
    let pawn = draws.iter().position(|draw| draw.texture.starts_with("pawn")).expect("the pawn wasn't drawn");
    assert!(pawn > at, "the pawn in front of the hut was drawn behind it");
}

#[test]
fn a_monster_shows_only_in_sight() {
    let mut world = World::new();
    let pawn = world.units[0].pos;
    world.units.push(Unit { id: 1, owner: MONSTERS, kind: UnitKind::Bear, ..NEW_PAWN });
    let mut look = |away: f32| {
        let at = pawn + vec2(away, 0.0);
        world.units[1].pos = at;
        world.units[1].target = at;
        world.units[1].post = at;
        world.units[1].sheet = (UnitKind::Bear as usize - UnitKind::TorchGoblin as usize) * 3;
        world.units[1].frame = Rect::new(0.0, 0.0, 256.0, 256.0);
        let draws = forest_frame(&mut world);
        let dots: Vec<Color> = in_phase(&draws, "minimap").iter().filter(|draw| draw.kind == "circle").map(|draw| draw.color).collect();
        (textures_in(&draws, "world").contains(&"bear_idle".to_string()), dots)
    };
    let (drawn, dots) = look(150.0);
    assert!(drawn, "the bear in sight wasn't drawn");
    assert_eq!(dots.len(), 2, "the bear in sight isn't on the minimap");
    // neither player's blue nor red (which have more green than purple does)
    assert!(dots[1].b > dots[1].g * 2.0 && dots[1].r > dots[1].g * 2.0, "the bear's dot is a player's color: {:?}", dots[1]);
    let (drawn, dots) = look(SIGHT_RANGE + 200.0);
    assert!(!drawn, "the bear in the fog was drawn");
    assert_eq!(dots.len(), 1, "the bear in the fog is on the minimap");
}

#[test]
fn the_minimap_marks_the_forests_entrances_under_the_fog() {
    let mut world = World::new();
    let minimap = minimap_rect(&mut world);
    let scale = minimap.w / WORLD_W;
    let draws = in_phase(&forest_frame(&mut world), "minimap");
    let fog = draws.iter().position(|draw| draw.texture == "fog").expect("no fog on the minimap");
    for entrance in &DEFAULT_MAP.entrances {
        let at = minimap.point() + *entrance * scale;
        let mark = draws.iter().position(|draw| draw.kind == "rect" && draw.rect.w < 10.0 && draw.rect.center().distance(at) < 0.01);
        assert!(mark.is_some_and(|mark| mark < fog), "the entrance at {entrance:?} isn't marked under the fog");
    }
}

// ---- building and training (the HUD's buttons on their own: tests/hud.test.sh) ----

// a finished hall of this player's, selected
fn my_hall(id: u32, pos: Vec2) -> Building {
    { let mut b = Building { id, owner: 0, kind: BuildingKind::MainHall, pos, hitbox: BUILDING_INFO[BuildingKind::MainHall as usize].hitbox, ..NEW_BUILDING }; b.built = HALL_BUILD_TICKS; b.selected = true; b }
}

// Train Pawn is greyed out (and does nothing) while the hall trains, then
// comes back
#[test]
fn train_pawn_is_greyed_out_while_training() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    world.buildings.push(my_hall(1, vec2(600.0, 300.0)));
    world.next_id = 2;
    let train = button(&frame(&mut world, hover(mid)), "Train Pawn");
    let draws = play(&mut world, left_click(train));
    assert!(!enabled(&draws, "Train Pawn"), "Train Pawn isn't greyed out while training");
    play(&mut world, left_click(train));
    assert_eq!(world.gold[0], START_GOLD - PAWN_COST, "a second click while training cost gold");
    let mut draws = vec![];
    for _ in 0..PAWN_TRAIN_TICKS {
        draws = frame(&mut world, hover(mid));
    }
    assert_eq!(world.units.len(), 2, "the pawn wasn't trained");
    assert!(enabled(&draws, "Train Pawn"), "Train Pawn stayed greyed out after training");
}

// a progress bar over this player's building while it's going up or
// training, none once it's idle, and none over the rival's
#[test]
fn a_progress_bar_shows_while_building_or_training() {
    let mut world = World::new();
    world.buildings.push(my_hall(1, vec2(600.0, 400.0)));
    world.buildings[0].selected = false;
    assert!(bars(&frame(&mut world, hover((0.0, 0.0)))).is_empty(), "a bar over an idle hall");

    world.buildings[0].built = HALL_BUILD_TICKS / 4;
    let draws = frame(&mut world, hover((0.0, 0.0)));
    let pieces = bars(&draws);
    assert_eq!(pieces.iter().filter(|draw| draw.texture == "bar").count(), 3, "the bar's base isn't 3 pieces");
    let fill = pieces.iter().find(|draw| draw.texture == "bar_fill").expect("no fill");
    let base_w: f32 = pieces.iter().filter(|draw| draw.texture == "bar").map(|draw| draw.rect.w).sum();
    let quarter = (base_w - 32.0) / 4.0;
    assert!((fill.rect.w - quarter).abs() < 1.0, "the fill is {} wide, not a quarter ({quarter})", fill.rect.w);
    let hall = in_phase(&draws, "world").into_iter().find(|draw| draw.texture == "hall").expect("no hall");
    assert!(hall.color.a < 1.0, "a hall going up isn't drawn see-through");
    assert!(fill.rect.y < hall.rect.y + HALL_TEXTURE_SIZE.y, "the bar isn't over the hall");

    world.buildings[0].built = HALL_BUILD_TICKS;
    world.buildings[0].training = PAWN_TRAIN_TICKS / 2;
    assert!(!bars(&frame(&mut world, hover((0.0, 0.0)))).is_empty(), "no bar while training");

    world.buildings[0].training = 0;
    // a quarter of the way through its first upgrade
    world.buildings[0].upgrading = HALL_2_TICKS * 3 / 4;
    let fill = bars(&frame(&mut world, hover((0.0, 0.0)))).into_iter().find(|draw| draw.texture == "bar_fill").expect("no bar while upgrading");
    assert!((fill.rect.w - quarter).abs() < 1.0, "the upgrade's fill is {} wide, not a quarter ({quarter})", fill.rect.w);
    world.buildings[0].upgrading = 0;
    // a quarter of the way down a take-down longer than its sell_ticks (as a
    // house with villagers has): the bar is over the whole take-down
    world.buildings[0].selling = HALL_BUILD_TICKS * 3 / 4;
    world.buildings[0].sell_total = HALL_BUILD_TICKS;
    let draws = frame(&mut world, hover((0.0, 0.0)));
    let fill = bars(&draws).into_iter().find(|draw| draw.texture == "bar_fill").expect("no bar while coming down");
    assert!((fill.rect.w - quarter).abs() < 1.0, "the take-down fill is {} wide, not a quarter ({quarter})", fill.rect.w);
    let hall = in_phase(&draws, "world").into_iter().find(|draw| draw.texture == "hall").expect("no hall");
    assert!(hall.color.a < 1.0, "a hall coming down isn't drawn see-through");
    world.buildings[0].selling = 0;

    world.buildings[0].owner = 1;
    world.buildings[0].seen = true;
    world.buildings[0].training = PAWN_TRAIN_TICKS / 2;
    assert!(bars(&frame(&mut world, hover((0.0, 0.0)))).is_empty(), "a bar over the rival's hall");
}

// a house is drawn with its picture (House1-3, by variant) and its yard's
// props, back to front; a rival's yard only once its house has been seen
#[test]
fn a_house_is_drawn_with_its_yard() {
    let yard = |world: &mut World, owner: usize, at: Vec2| {
        let mut house = Building { id: 5, owner, kind: BuildingKind::House, pos: at, hitbox: BUILDING_INFO[BuildingKind::House as usize].hitbox, ..NEW_BUILDING };
        house.built = HOUSE_BUILD_TICKS;
        house.variant = 1;
        world.buildings.push(house);
        world.props = vec![
            Prop { kind: PropKind::Tree, pos: at + YARD_SLOTS[0], house: 5, variant: 3, away: 0 },
            Prop { kind: PropKind::Gold, pos: at + YARD_SLOTS[1], house: 5, variant: 4, away: 0 },
            Prop { kind: PropKind::Sheep, pos: at + YARD_SLOTS[2], house: 5, variant: 0, away: 0 },
        ];
    };
    let mut world = World::new();
    yard(&mut world, 0, vec2(600.0, 300.0));
    let drawn = textures_in(&frame(&mut world, hover((0.0, 0.0))), "world");
    for texture in ["house2", "tree4", "gold5", "sheep"] {
        assert!(drawn.contains(&texture.to_string()), "no {texture} drawn: {drawn:?}");
    }
    let at = |name: &str| drawn.iter().position(|texture| texture == name).unwrap();
    assert!(at("house2") < at("sheep"), "the sheep in front of the house was drawn behind it");

    // a slaughtered sheep isn't there until it's back
    world.props[2].away = 50;
    let drawn = textures_in(&frame(&mut world, hover((0.0, 0.0))), "world");
    assert!(!drawn.contains(&"sheep".to_string()), "a slaughtered sheep was drawn");

    let mut world = World::new();
    yard(&mut world, 1, vec2(2000.0, 1500.0));
    world.view = vec2(1700.0, 1300.0);
    let hidden = textures_in(&frame(&mut world, hover((0.0, 0.0))), "world");
    assert!(!hidden.iter().any(|texture| texture.starts_with("gold") || texture == "sheep"), "an unseen rival yard was drawn: {hidden:?}");
    world.buildings[0].seen = true;
    let seen = textures_in(&frame(&mut world, hover((0.0, 0.0))), "world");
    assert!(seen.contains(&"red_house2".to_string()) && seen.contains(&"sheep".to_string()), "a seen rival yard wasn't drawn: {seen:?}");
}

// ---- fog of war ----

// the fog's alpha (0 clear to 255 black) over a world point, as last drawn
fn fog_at(pos: Vec2) -> u8 {
    let i = (pos.y / FOG_CELL) as usize * FOG_W + (pos.x / FOG_CELL) as usize;
    FOG.with(|fog| fog.borrow()[i])
}

// a unit of player 1's, with a frame so it draws
fn rival_pawn(id: u32, pos: Vec2) -> Unit {
    let mut unit = World::new().units.remove(0);
    unit.id = id;
    unit.owner = 1;
    unit.pos = pos;
    unit.target = pos;
    unit.frame = Rect::new(0.0, 0.0, 192.0, 192.0);
    unit
}

fn rival_hall(id: u32, pos: Vec2) -> Building {
    { let mut b = Building { id, owner: 1, kind: BuildingKind::MainHall, pos, hitbox: BUILDING_INFO[BuildingKind::MainHall as usize].hitbox, ..NEW_BUILDING }; b.built = HALL_BUILD_TICKS; b }
}

fn textures_in(draws: &[Draw], phase: &str) -> Vec<String> {
    in_phase(draws, phase).into_iter().filter(|draw| draw.kind == "texture").map(|draw| draw.texture).collect()
}

#[test]
fn a_pawn_clears_the_fog_around_it_with_a_soft_edge() {
    let mut world = World::new();
    let pawn = world.units[0].pos;
    frame(&mut world, hover((0.0, 0.0)));
    assert_eq!(fog_at(pawn), 0, "no fog where the pawn stands");
    assert_eq!(fog_at(pawn + vec2(SIGHT_RANGE - FOG_FADE, 0.0)), 0, "fog inside the pawn's sight");
    let edge = fog_at(pawn + vec2(SIGHT_RANGE, 0.0));
    assert!(edge > 0 && edge < 255, "no soft edge at the sight range (alpha {edge})");
    assert_eq!(fog_at(pawn + vec2(SIGHT_RANGE + FOG_FADE, 0.0)), 255, "past the pawn's sight isn't black");
    assert_eq!(fog_at(vec2(2500.0, 2000.0)), 255, "unexplored ground isn't black");
}

#[test]
fn explored_ground_stays_dimmed() {
    let mut world = World::new();
    let start = world.units[0].pos;
    frame(&mut world, hover((0.0, 0.0)));
    world.units[0].pos = vec2(1500.0, 1200.0);
    world.units[0].target = world.units[0].pos;
    frame(&mut world, hover((0.0, 0.0)));
    assert_eq!(fog_at(start), (FOG_DIM * 255.0).round() as u8, "where the pawn was isn't dimmed");
    assert_eq!(fog_at(vec2(1500.0, 1200.0)), 0, "where the pawn is now isn't clear");
    assert_eq!(fog_at(vec2(2500.0, 2000.0)), 255, "unexplored ground isn't black");
}

#[test]
fn a_rival_pawn_shows_only_in_sight() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    let pawn = world.units[0].pos;
    world.units.push(rival_pawn(1, pawn + vec2(150.0, 0.0)));
    let red = |draws: &[Draw], phase: &str| {
        in_phase(draws, phase)
            .iter()
            .filter(|draw| draw.texture.starts_with("red_pawn") || (draw.kind == "circle" && draw.color.r > draw.color.b))
            .count()
    };
    let near = frame(&mut world, hover(mid));
    assert_eq!(red(&near, "world"), 1, "the rival pawn in sight wasn't drawn");
    assert_eq!(red(&near, "minimap"), 1, "the rival pawn in sight isn't on the minimap");

    world.units[1].pos = pawn + vec2(SIGHT_RANGE + 200.0, 0.0);
    world.units[1].target = world.units[1].pos;
    let far = frame(&mut world, hover(mid));
    assert_eq!(red(&far, "world"), 0, "the rival pawn in the fog was drawn");
    assert_eq!(red(&far, "minimap"), 0, "the rival pawn in the fog is on the minimap");
}

#[test]
fn a_rival_hall_is_remembered_once_seen() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    let mut world = World::new();
    // footprint 872..1128: 722 px from the pawn
    world.buildings.push(rival_hall(5, vec2(1000.0, 450.0)));
    let hidden = frame(&mut world, hover(mid));
    assert!(!textures_in(&hidden, "world").contains(&"red_hall".to_string()), "the unseen rival hall was drawn");
    let minimap_hidden = in_phase(&hidden, "minimap");

    // walk up to it (a 172 px gap), then back
    world.units[0].pos = vec2(700.0, 450.0);
    world.units[0].target = world.units[0].pos;
    let seen = frame(&mut world, hover(mid));
    assert!(textures_in(&seen, "world").contains(&"red_hall".to_string()), "the rival hall in sight wasn't drawn");
    world.units[0].pos = vec2(150.0, 450.0);
    world.units[0].target = world.units[0].pos;
    let remembered = frame(&mut world, hover(mid));
    assert!(world.buildings[0].seen);
    assert!(textures_in(&remembered, "world").contains(&"red_hall".to_string()), "the rival hall was forgotten");
    assert_eq!(
        in_phase(&remembered, "minimap").len(),
        minimap_hidden.len() + 1,
        "the remembered rival hall isn't on the minimap"
    );
}

#[test]
fn a_hall_clears_the_fog_around_it() {
    let mut world = World::new();
    let hall = { let mut b = Building { id: 9, owner: 0, kind: BuildingKind::MainHall, pos: vec2(1600.0, 1200.0), hitbox: BUILDING_INFO[BuildingKind::MainHall as usize].hitbox, ..NEW_BUILDING }; b.built = HALL_BUILD_TICKS; b };
    world.buildings.push(hall);
    frame(&mut world, hover((0.0, 0.0)));
    // below its footprint, and beside it
    assert_eq!(fog_at(vec2(1600.0, 1200.0 + SIGHT_RANGE - FOG_FADE)), 0, "fog below the hall");
    assert_eq!(fog_at(vec2(1600.0 + 128.0 + SIGHT_RANGE - FOG_FADE, 1150.0)), 0, "fog beside the hall");
    assert_eq!(fog_at(vec2(1600.0, 1200.0 + SIGHT_RANGE + FOG_FADE)), 255, "the hall sees too far");
}

#[test]
fn the_fog_covers_the_world_and_moves_with_the_view() {
    let mut world = World::new();
    world.view = vec2(300.0, 200.0);
    let draws = frame(&mut world, hover((0.0, 0.0)));
    let fog = in_phase(&draws, "fog").into_iter().find(|draw| draw.texture == "fog").expect("the fog wasn't drawn");
    assert_eq!(fog.rect, Rect::new(-300.0, -200.0, WORLD_W, WORLD_H));
}

#[test]
fn the_minimap_draws_the_fog_over_itself() {
    let mut world = World::new();
    let minimap = minimap_rect(&mut world);
    let draws = frame(&mut world, hover((0.0, 0.0)));
    let fog = in_phase(&draws, "minimap").into_iter().find(|draw| draw.texture == "fog").expect("the minimap has no fog");
    assert_eq!(fog.rect, minimap);
}

// a warrior selected, and a bear (standing at its post) 300 px to its right
fn warrior_and_bear() -> World {
    let mut world = World::new();
    world.units[0].kind = UnitKind::Warrior;
    world.units[0].selected = true;
    let bear = world.units[0].pos + vec2(300.0, 0.0);
    world.units.push(Unit { id: 1, owner: MONSTERS, kind: UnitKind::Bear, pos: bear, target: bear, post: bear, ..NEW_PAWN });
    world.next_id = 2;
    world
}

// a right-click on a monster sets the selected warriors on it; on the
// ground beside it, it's a Move
#[test]
fn right_click_on_a_monster_attacks_it() {
    let mut world = warrior_and_bear();
    let bear = world.units[1].pos - world.view;
    play(&mut world, right_click((bear.x, bear.y - 30.0)));
    assert_eq!(world.units[0].foe, Some(1), "the warrior wasn't set on the bear");
    let mut world = warrior_and_bear();
    play(&mut world, right_click((bear.x, bear.y - 150.0)));
    assert_eq!(world.units[0].foe, None);
    assert!(world.units[0].marching, "a right-click beside the bear didn't move the warrior");
}

// on a phone: Attack, then a tap on a monster, sets the warriors on it.
// The tap doesn't select it, and Attack is done; a tap on the ground
// attack-moves there (the warrior heads there, fighting on the way) and
// ends it too
#[test]
fn attack_then_a_left_click_on_a_monster_attacks_it() {
    let mut world = warrior_and_bear();
    let bear = world.units[1].pos - world.view;
    let draws = frame(&mut world, hover((0.0, 0.0)));
    play(&mut world, left_click(button(&draws, "Attack")));
    assert!(world.attacking, "Attack didn't wait for a click");
    let draws = play(&mut world, left_click((bear.x, bear.y - 30.0)));
    assert_eq!(world.units[0].foe, Some(1), "the tap after Attack didn't set the warrior on the bear");
    assert!(world.units[0].selected, "the tap after Attack changed the selection");
    assert!(!world.attacking, "Attack is still on after its order");
    assert!(has_button(&draws, "Attack"), "Attack didn't come back");

    let mut world = warrior_and_bear();
    let draws = frame(&mut world, hover((0.0, 0.0)));
    play(&mut world, left_click(button(&draws, "Attack")));
    let ground = world.view + vec2(bear.x, bear.y - 200.0);
    play(&mut world, left_click((bear.x, bear.y - 200.0)));
    assert!(!world.attacking, "a tap on the ground didn't end Attack");
    let warrior = &world.units[0];
    assert_eq!(warrior.foe, None, "a tap on the ground after Attack set the warrior on something");
    assert!(warrior.heading.is_some_and(|to| to.distance(ground) <= MOVE_SPACING + 1.0) && !warrior.marching, "a tap on the ground after Attack didn't attack-move there: {:?}", warrior.heading);
    assert!(world.units[0].selected, "the tap after Attack changed the selection");
}

// the view follows only selected units: a unit walking near the edge on
// its own (a villager on its round, or a unit no longer selected) leaves it
// where it is, so a player watching a house stays put
#[test]
fn the_view_doesnt_follow_units_that_arent_selected() {
    let mid = (SCREEN_W / 2.0, SCREEN_H / 2.0);
    for kind in [UnitKind::Villager, UnitKind::Pawn] {
        let mut world = World::new();
        world.view = vec2(400.0, 300.0);
        world.units[0].kind = kind;
        world.units[0].pos = world.view + vec2(SCREEN_W - 200.0, 300.0);
        world.units[0].target = world.units[0].pos + vec2(150.0, 0.0);
        world.units[0].path = vec![world.units[0].target];
        for _ in 0..60 {
            frame(&mut world, hover(mid));
        }
        assert!(world.units[0].pos.x - world.view.x > SCREEN_W - SCROLL_MARGIN, "the {kind:?} didn't walk into the margin");
        assert_eq!(world.view, vec2(400.0, 300.0), "the view followed a {kind:?} that wasn't selected");
    }
}

// while placing, the mouse at the map's bottom edge (just above the HUD, or
// in the HUD's empty top strip) scrolls the view down, so ground under the
// HUD can be built on, then a click there places it. Higher up, or lower in
// the HUD (over its buttons), or not placing, it doesn't scroll
#[test]
fn placing_at_the_bottom_edge_scrolls_the_view_down() {
    let hud_top = SCREEN_H - HUD_H;
    let x = SCREEN_W / 2.0;
    let hover_for = |world: &mut World, y: f32, frames: u32| {
        for _ in 0..frames {
            frame(world, hover((x, y)));
        }
    };
    let placing = || {
        let mut world = World::new();
        world.units[0].selected = true;
        world.placing = Some(BuildingKind::MainHall);
        world
    };
    for y in [hud_top - 10.0, hud_top + 4.0] {
        let mut world = placing();
        hover_for(&mut world, y, 30);
        assert!((world.view.y - PLACING_SCROLL * 0.5).abs() < 1.0, "half a second at y {y} scrolled to {}", world.view.y);
        assert_eq!(world.view.x, 0.0);
        assert!(world.placing.is_some(), "scrolling ended placing");
    }
    for y in [hud_top - PLACING_EDGE - 10.0, hud_top + 20.0] {
        let mut world = placing();
        hover_for(&mut world, y, 30);
        assert_eq!(world.view.y, 0.0, "the view scrolled with the mouse at y {y}");
    }
    let mut world = World::new();
    hover_for(&mut world, hud_top - 10.0, 30);
    assert_eq!(world.view.y, 0.0, "the view scrolled when not placing");
    // it stops at the world's bottom: from a quarter second's scroll above
    // it, half a second's hover ends there
    let mut world = placing();
    world.view.y = WORLD_H - hud_top - PLACING_SCROLL * 0.25;
    hover_for(&mut world, hud_top - 10.0, 30);
    assert_eq!(world.view.y, WORLD_H - hud_top, "the view didn't stop at the world's bottom");
    // ground that was under the HUD, scrolled up, is placed on
    let mut world = placing();
    let goal = vec2(x, SCREEN_H - 20.0);
    hover_for(&mut world, hud_top - 10.0, 30);
    let on_screen = goal - world.view;
    assert!(on_screen.y < hud_top - PLACING_EDGE, "the spot under the HUD didn't come up ({on_screen:?})");
    play(&mut world, left_click((on_screen.x, on_screen.y)));
    assert!(world.placing.is_none(), "the click on the scrolled-up spot didn't place");
    assert!(world.buildings.iter().any(|building| (building.pos - goal).length() < 1.0), "the hall isn't where the HUD was: {:?}", world.buildings.iter().map(|b| b.pos).collect::<Vec<_>>());
}
// a spot under the HUD comes up with the keys too: placing, with the mouse
// kept on the map, Down (or S) pans the view down until the spot is above
// the HUD, then a click places it there
#[test]
fn placing_under_the_hud_with_the_keys() {
    let hud_top = SCREEN_H - HUD_H;
    let mouse = (SCREEN_W / 2.0, hud_top - 100.0);
    for key in [KeyCode::Down, KeyCode::S] {
        let mut world = World::new();
        world.units[0].selected = true;
        world.placing = Some(BuildingKind::MainHall);
        let goal = vec2(mouse.0, SCREEN_H - 20.0);
        let mut frames = 0;
        hold_keys(&[key]);
        while goal.y - world.view.y > mouse.1 && frames < 120 {
            frame(&mut world, hover(mouse));
            frames += 1;
        }
        hold_keys(&[]);
        let on_screen = goal - world.view;
        assert!(on_screen.y <= mouse.1, "{key:?} didn't bring the spot under the HUD up ({on_screen:?})");
        assert!(world.placing.is_some(), "panning ended placing");
        // the spot is under the mouse, give or take a frame's pan
        play(&mut world, left_click((on_screen.x, on_screen.y)));
        assert!(world.placing.is_none(), "the click on the panned-up spot didn't place");
        assert!(
            world.buildings.iter().any(|building| (building.pos - goal).length() < 1.0),
            "{key:?}: the hall isn't where the HUD was: {:?}",
            world.buildings.iter().map(|building| building.pos).collect::<Vec<_>>()
        );
    }
}
// a hit on one of this player's buildings pings the minimap where it
// stands: a red dot there (watch-attacks.sh, drawn by draw-minimap.sh),
// until ATTACK_PING_TICKS after the hit
#[test]
fn a_hit_building_pings_the_minimap() {
    let mut world = World::new();
    let at = vec2(1500.0, 1200.0);
    let hitbox = BUILDING_INFO[BuildingKind::House as usize].hitbox;
    world.buildings.push(Building { id: 50, owner: 0, kind: BuildingKind::House, pos: at, hitbox, built: HOUSE_BUILD_TICKS, ..NEW_BUILDING });
    let minimap = minimap_rect(&mut world);
    let red_dot = |draws: &[Draw]| {
        let spot = on_minimap(minimap, at);
        in_phase(draws, "minimap").into_iter().any(|draw| {
            draw.kind == "circle" && draw.color.r > 0.9 && draw.color.g < 0.2 && draw.rect.center().distance(vec2(spot.0, spot.1)) < 2.0
        })
    };
    let draws = frame(&mut world, hover((SCREEN_W / 2.0, SCREEN_H / 2.0)));
    assert!(!red_dot(&draws), "the minimap pinged before any hit");
    world.buildings.iter_mut().find(|building| building.id == 50).unwrap().wounds += 20;
    let draws = frame(&mut world, hover((SCREEN_W / 2.0, SCREEN_H / 2.0)));
    assert!(red_dot(&draws), "the hit house didn't ping the minimap");
    world.ticks += ATTACK_PING_TICKS;
    let draws = frame(&mut world, hover((SCREEN_W / 2.0, SCREEN_H / 2.0)));
    assert!(!red_dot(&draws), "the ping outlasted ATTACK_PING_TICKS");
}
EOF
