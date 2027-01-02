#!/bin/bash

v=${1:-mn_}
# maps
export ${v}res_Resources=resources

export ${v}reset_World=world
export ${v}reset_Map=map
export ${v}reset_Seed=miniquad::date::now\(\).to_bits\(\)
export ${v}mpreset_World=world
export ${v}mpreset_Map=map
export ${v}mpreset_Seed=seed
export ${v}agreereset_World=world
export ${v}agreereset_Map=map
export ${v}agreereset_Seed=match_seed
export ${v}agree_Me=world.me
export ${v}agree_Maps=maps

export ${v}layout_Minimap=minimap
export ${v}layout_StatsToggle=stats_toggle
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
export ${v}placescroll_View=world.view
export ${v}placescroll_DeltaT=t
export ${v}keyscroll_View=world.view
export ${v}keyscroll_DeltaT=t
export ${v}keyscroll_Panning=world.panning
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
export ${v}canapply_Player=player
export ${v}canapply_Units=world.units
export ${v}canapply_Buildings=world.buildings
export ${v}canapply_Grid=world.grid
export ${v}canapply_Builders=site_builders
export ${v}canapply_Ok=placeable
export ${v}apply_Command=cmd
export ${v}apply_SitePos=site_pos
export ${v}apply_Placeable=placeable
export ${v}apply_Player=player
export ${v}apply_Units=world.units
export ${v}apply_Buildings=world.buildings
export ${v}apply_Gold=world.gold
export ${v}apply_NextId=world.next_id
export ${v}apply_Grid=world.grid
export ${v}apply_Props=world.props
export ${v}apply_Rng=world.rng
export ${v}rival_Script=map.rival_script
export ${v}rival_Turn=turn_now
export ${v}rival_Player=rival
export ${v}rival_Start=world.start[rival]
export ${v}rival_Units=world.units
export ${v}rival_Buildings=world.buildings
export ${v}rival_Out=world.out
export ${v}rival_Orders=rival_cmds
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
export ${v}units_Units=world.units
export ${v}units_DeltaT=TICK_SECS
export ${v}units_Grid=world.grid
export ${v}sep_Units=world.units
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
export ${v}sep_Grid=world.grid
export ${v}defeat_Units=world.units
export ${v}defeat_Buildings=world.buildings
export ${v}defeat_Out=world.out
export ${v}defeat_HadHall=world.had_hall
export ${v}defeat_Ticks=world.ticks
export ${v}simnight_Ticks=world.ticks
export ${v}simnight_Next=_sim_next_night
export ${v}raids_Units=world.units
export ${v}raids_Last=${v}simnight_Last
export ${v}obj_Last=${v}simnight_Last
export ${v}raids_Raids=map.raids
export ${v}raids_Lairs=map.lairs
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
export ${v}obj_Units=world.units
export ${v}obj_Buildings=world.buildings
export ${v}obj_Objectives=world.objectives
export ${v}obj_MonstersKilled=world.monsters_killed
export ${v}obj_Objective=map.objective
export ${v}obj_Ticks=world.ticks
export ${v}obj_Out=world.out
export ${v}obj_HadHall=world.had_hall
export ${v}outcome_Objectives=world.objectives
export ${v}outcome_Out=world.out
export ${v}outcome_Me=world.me
export ${v}outcome_OutcomeSeen=world.outcome_seen
export ${v}endbtn_Outcome=reached
export ${v}endbtn_MenuButtons=menu_buttons
export ${v}enddraw_Outcome=reached
export ${v}enddraw_Stats=stats
export ${v}enddraw_Me=world.me
export ${v}enddraw_Bottom=menu_buttons[0].rect.y
export ${v}scroll_Units=world.units
export ${v}scroll_View=world.view
export ${v}scroll_Me=world.me
export ${v}scroll_DeltaT=t
export ${v}scroll_Following=world.following
export ${v}scroll_ViewSize=world.view_size
export ${v}scroll_ViewAim=world.view_aim
export ${v}scroll_ViewShown=world.view_shown
export ${v}scroll_Panning=world.panning
export ${v}sheet_Unit=unit
export ${v}anim_AnimatedSprite=pawn_sprite
export ${v}frame_Unit=unit
export ${v}frame_Sprite=pawn_sprite
export ${v}swingframe_Unit=unit
export ${v}swingframe_Swing=${v}sheet_Swing

export ${v}srv_Server=server
export ${v}press_MenuButtons=menu_buttons
export ${v}press_Held=menu_held
export ${v}press_Pressed=menu_pressed
export ${v}code_Pressed=menu_pressed
export ${v}code_Code=join_code
export ${v}code_CodeError=code_error
export ${v}url_Server=server
export ${v}url_JoinBy=join_by
export ${v}url_Code=join_code
export ${v}url_Url=join_url
export ${v}join_Url=join_url
export ${v}reply_Body=join_post.body
export ${v}reply_JoinBy=join_by
export ${v}cancel_Ws=ws
export ${v}leave_Ws=ws
export ${v}agreeleave_Ws=ws
export ${v}endleave_Ws=ws
export ${v}solo_Online=online
export ${v}solo_Out=world.out
export ${v}solo_Me=world.me
export ${v}solo_Turn=turn_now
export ${v}solo_NextSend=next_send
export ${v}solo_Closed=false
export ${v}sololeave_Ws=ws
export ${v}soloend_Online=online
export ${v}soloend_Out=world.out
export ${v}soloend_Me=world.me
export ${v}soloend_Turn=turn
export ${v}soloend_NextSend=next_send
export ${v}soloend_Closed=net_closed
export ${v}soloendleave_Ws=ws
# what each call doesn't read
export ${v}solo_KeepOn=_
export ${v}soloend_Sending=_
export ${v}soloend_GoSolo=_
export ${v}mpbtn_MenuButtons=menu_buttons
export ${v}mapbtn_MenuButtons=menu_buttons
export ${v}codebtn_Code=join_code
export ${v}codebtn_MenuButtons=menu_buttons
export ${v}notebtn_MenuButtons=menu_buttons
export ${v}pausebtns_MenuButtons=menu_buttons
export ${v}pausebtns_Online=online
export ${v}pausebtn_MenuButtons=menu_buttons
export ${v}pause_Pressed=menu_pressed
export ${v}save_World=world
export ${v}save_MapName=map.name
export ${v}save_MapHash='map_hashes.iter().find(|(name, _)| *name == map.name).map_or(0, |(_, hash)| *hash)'
export ${v}readsave_Known=map_hashes
export ${v}readmap_Maps=maps
export ${v}maphash_Map=loaded
export ${v}mapbtn_Maps=maps
export ${v}save_Tick=tick
export ${v}save_Turn=turn
export ${v}save_Confirmed=confirmed
export ${v}applysave_World=world
export ${v}applysave_Tick=tick
export ${v}applysave_Turn=turn
export ${v}applysave_Confirmed=confirmed
export ${v}btndraw_MenuButtons=menu_buttons
export ${v}codedraw_Code=join_code
export ${v}codedraw_CodeError=code_error
export ${v}codedraw_MenuButtons=menu_buttons
export ${v}poll_Post=join_post
export ${v}conn_Url=ws_url
export ${v}rd_Ws=ws
export ${v}rd_Text=net_text
export ${v}recv_Text=net_text
export ${v}recv_Confirmed=confirmed
export ${v}recv_Started=started
export ${v}recv_EndReason=end_reason
export ${v}prime_Commands=prime_cmds
export ${v}prime_NextSend=next_send
export ${v}prime_TurnMsg=turn_msg
export ${v}psend_Ws=ws
export ${v}psend_Text=turn_msg
export ${v}msg_Commands=world.outbox
export ${v}msg_NextSend=next_send
export ${v}msg_TurnMsg=turn_msg
export ${v}send_Ws=ws
export ${v}send_Text=turn_msg
export ${v}sum_World=world
export ${v}sum_Checksum=checksum
export ${v}status_Me=world.me
export ${v}status_Turn=turn
export ${v}status_Checksum=checksum
export ${v}status_StalledSince=stalled_since

export ${v}ground_GrassTexture=resources.grass_texture
export ${v}ground_View=world.view
export ${v}world_Units=world.units
export ${v}world_Buildings=world.buildings
export ${v}world_View=world.view
export ${v}world_BuildingTextures=resources.building_textures
export ${v}world_Props=world.props
export ${v}world_PropTextures=resources.prop_textures
export ${v}world_PawnTextures=resources.pawn_textures
export ${v}world_Tiles=map.tiles
export ${v}world_TreeTextures=resources.tree_textures
export ${v}world_FenceTexture=resources.fence_texture
export ${v}world_Neighbors=${v}drawhudnb_Neighbors
export ${v}world_Me=world.me
export ${v}world_Light=light
export ${v}world_BarTextures=resources.bar_textures
export ${v}world_Lairs=map.lairs
export ${v}world_Landmarks=map.landmarks
export ${v}world_LairTextures=resources.lair_textures
export ${v}world_Fading=world.fading
export ${v}world_Now='get_time()'
export ${v}deaths_Units=world.units
export ${v}deaths_Me=world.me
export ${v}deaths_Light=light
export ${v}deaths_Now=frame_now
export ${v}deaths_SeenUnits=world.seen_units
export ${v}deaths_Fading=world.fading
export ${v}shots_Projectiles=world.projectiles
export ${v}shots_View=world.view
export ${v}shots_ProjectileTextures=resources.projectile_textures
export ${v}shots_Blasts=world.blasts
export ${v}shots_BlastTextures=resources.blast_textures
export ${v}shots_Light=light
export ${v}damage_Buildings=world.buildings
export ${v}damage_Ruins=world.ruins
export ${v}damage_View=world.view
export ${v}damage_Me=world.me
export ${v}damage_Light=light
export ${v}damage_BarTextures=resources.bar_textures
export ${v}damage_FxTextures=resources.fx_textures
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
export ${v}ghost_BuildingTextures=resources.building_textures[world.me]
export ${v}dragbox_DragStart=world.drag_start
export ${v}minimap_Units=world.units
export ${v}minimap_Buildings=world.buildings
export ${v}minimap_View=world.view
export ${v}minimap_Minimap=minimap
export ${v}minimap_Tiles=map.tiles
export ${v}minimap_Me=world.me
export ${v}minimap_Light=light
export ${v}minimap_FogTexture=fog_texture
export ${v}minimap_Entrances=map.entrances
export ${v}minimap_Raids=map.raids
export ${v}minimap_Lairs=map.lairs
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
export ${v}tribwatch_Units=world.units
export ${v}tribwatch_Buildings=world.buildings
export ${v}tribwatch_Me=world.me
export ${v}tribwatch_Now=frame_now
export ${v}tribwatch_SeenTribute=world.seen_tribute
export ${v}tribwatch_TributePops=world.tribute_pops
export ${v}tribdraw_TributePops=world.tribute_pops
export ${v}tribdraw_View=world.view
export ${v}tribdraw_Now='get_time()'
export ${v}pace_Unit=unit
export ${v}pace_FrameTime=t
export ${v}attackwarn_AttackAlarm=world.attack_alarm
export ${v}attackwarn_Ticks=world.ticks
export ${v}raidwarn_Raided=world.raided
export ${v}raidwarn_Ticks=world.ticks
export ${v}raidwarn_Me=world.me
export ${v}raidwarn_Raids=map.raids
export ${v}raidwarn_Boss=map.boss
export ${v}fallen_Out=world.out
export ${v}fallen_Ticks=world.ticks
export ${v}fallen_Me=world.me
export ${v}bosswatch_Units=world.units
export ${v}bosswatch_Light=light
export ${v}bosswatch_Ticks=world.ticks
export ${v}bosswatch_BossWoke=world.boss_woke
export ${v}bosswatch_BossShown=world.boss_shown
export ${v}bosswatch_BossLast=world.boss_last
export ${v}bosswatch_BossFell=world.boss_fell
export ${v}boss_Units=world.units
export ${v}boss_Boss=map.boss
export ${v}boss_BossWoke=world.boss_woke
export ${v}boss_BossShown=world.boss_shown
export ${v}boss_Ticks=world.ticks
export ${v}bossdeath_BossFell=world.boss_fell
export ${v}bossdeath_Ticks=world.ticks
export ${v}bossdeath_View=world.view
export ${v}bossdeath_DeathTextures=resources.death_textures
export ${v}drawhud_Units=world.units
export ${v}drawhud_Buildings=world.buildings
export ${v}drawhud_Gold=world.gold[world.me]
export ${v}drawhud_Placing=world.placing
export ${v}drawhud_Moving=world.moving
export ${v}drawhud_Attacking=world.attacking
export ${v}drawhud_Me=world.me
export ${v}drawhud_Neighbors=${v}drawhudnb_Neighbors
export ${v}drawhudnb_Buildings=world.buildings
export ${v}drawhud_Upkeep=${v}nightstate_Upkeep
export ${v}looknight_Ticks=world.ticks
export ${v}nightstate_Last=${v}looknight_Last
export ${v}nightstate_Next=${v}looknight_Next
export ${v}nightstate_Ticks=world.ticks
export ${v}nightstate_Greed=world.greed
export ${v}nightstate_Units=world.units
export ${v}nightstate_Me=world.me
export ${v}drawnight_Darkness=${v}nightstate_Darkness
export ${v}mix_Mix=music_mix
export ${v}mix_Night=${v}nightstate_Night
export ${v}mix_DeltaT=t
export ${v}drawhud_HudButtons=hud_buttons
export ${v}quests_Objectives=world.objectives[world.me]
export ${v}quests_MapName='map.name.as_str()'
export ${v}quests_FinalObjective='map.final_objective.as_str()'
export ${v}quests_Open=world.objectives_open
export ${v}quests_QuestsToggle=quests_toggle
export ${v}questsui_QuestsToggle=quests_toggle
export ${v}questsui_ObjectivesOpen=world.objectives_open
export ${v}layout_QuestsToggle=quests_toggle
export ${v}select_QuestsToggle=quests_toggle
export ${v}place_QuestsToggle=quests_toggle
export ${v}orders_QuestsToggle=quests_toggle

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
export ${v}uipress_Ui=ui
export ${v}uipress_GameState=game_state
export ${v}uipress_Server=server
export ${v}brief_Intro='map.intro.as_str()'
export ${v}brief_Preamble=map.preamble
export ${v}brief_PaperTexture=resources.paper_texture

cat << EOF

    #![allow(non_snake_case)]

    use macroquad::experimental::coroutines::{start_coroutine, Coroutine};
    use macroquad::Error;
    use macroquad::audio::{load_sound, load_sound_from_bytes, play_sound, set_sound_volume, stop_sound, PlaySoundParams, Sound};
    use macroquad::ui::{hash, root_ui, widgets::Window, Skin};
    use macroquad::prelude::*;
    use std::collections::BTreeMap;

    // true keeps the loading screen up for at least 2 seconds, to see the spinner
    const FORCE_VISIBLE_LOAD_SCREEN: bool = true;

EOF

# the game's constants and types (World, Unit, Building, Command, ...); the
# maps are data files (maps/*.ron), read while the game runs
./models.sh

# between heredocs, not in backticks, so a version mismatch stops the build
${ORC_ANIMATE}/models.sh "${ORC_ANIMATE_VERSION}" || exit 1
${ORC_WS}/models.sh "${ORC_WS_VERSION}" || exit 1
${ORC_PATHFINDING}/models.sh "${ORC_PATHFINDING_VERSION}" || exit 1

cat << EOF

    // index.html's plugin: closes orc ws's websocket
    #[cfg(target_arch = "wasm32")]
    unsafe extern "C" {
        fn everkeep_ws_close();
        // the save game's files (index.html's plugin)
        fn everkeep_save_download(name: sapp_jsutils::JsObject, text: sapp_jsutils::JsObject);
        fn everkeep_load_pick();
        fn everkeep_load_state() -> i32;
        fn everkeep_load_text() -> sapp_jsutils::JsObject;
    }

    enum GameState {
        MainMenu,
        PickMap,     // which map an offline game is played on (maps)
        Multiplayer, // the multiplayer menu: a quick match, or one with a friend
        Briefing,   // the map's preamble; briefing_online says what comes next
        EnterCode,  // typing a friend's join code
        Starting,   // a new offline game
        Joining,    // waiting for the server's reply to POST /match
        Connecting, // websocket open, waiting for the match to start
        Playing,
        // the game stopped (offline; online the match plays on) with its
        // buttons, and confirming: asking before leaving it
        Paused { confirming: bool },
        // loading a saved game: asked, once the file picker has opened (the
        // browser's answers later)
        Loading { asked: bool },
        Over(Outcome), // the end screen, over the game: Continue plays on
        Ended,         // the match ended; ended_reason says why
    }

    struct Resources {
        pawn_textures: Vec<Vec<Texture2D>>,     // per owner, then UNIT_SHEETS (MONSTER_SHEETS for the monsters)
        building_textures: Vec<Vec<Texture2D>>, // per owner, then [Castle, House1-3, Archery, Barracks, Tower]
        prop_textures: Vec<Texture2D>,          // gold stones 1-6, then the sheep
        lair_textures: Vec<Texture2D>,          // by LairPropKind
        death_textures: Vec<Vec<Texture2D>>,    // by monster kind, from TorchGoblin (MONSTER_DEATHS)
        projectile_textures: Vec<Texture2D>,    // by ProjectileKind (PROJECTILE_INFO)
        blast_textures: Vec<Option<Texture2D>>, // by ProjectileKind, for one that explodes
        bar_textures: [Texture2D; 2],
        fx_textures: [Texture2D; 2], // Particle FX: [Fire_01, Explosion_01]
        paper_texture: Texture2D,
        tree_textures: [Texture2D; 4],
        grass_texture: Texture2D,
        fence_texture: Texture2D, // the Wooden Fence's pieces (FENCE_PIECES)
        music: [Option<Sound>; 3], // [the story's, the battle's, the night's], each if its file is in assets/
        ui_skin: Skin,
    }

    struct ResourceCoroutines {
        pawn_cos: Vec<Vec<Coroutine<Result<Texture2D, Error>>>>,
        building_cos: Vec<Vec<Coroutine<Result<Texture2D, Error>>>>,
        prop_cos: Vec<Coroutine<Result<Texture2D, Error>>>,
        lair_cos: Vec<Coroutine<Result<Texture2D, Error>>>,
        death_cos: Vec<Vec<Coroutine<Result<Texture2D, Error>>>>,
        projectile_cos: Vec<Coroutine<Result<Texture2D, Error>>>,
        blast_cos: Vec<Option<Coroutine<Result<Texture2D, Error>>>>,
        bar_cos: [Coroutine<Result<Texture2D, Error>>; 2],
        fx_cos: [Coroutine<Result<Texture2D, Error>>; 2],
        paper_co: Coroutine<Result<Texture2D, Error>>,
        grass_co: Coroutine<Result<Texture2D, Error>>,
        fence_co: Coroutine<Result<Texture2D, Error>>,
        tree_cos: [Coroutine<Result<Texture2D, Error>>; 4],
        music_cos: [Coroutine<Result<Sound, Error>>; 3],
    }

    #[macroquad::main("EverKeep")]
    async fn main() -> Result<(), macroquad::Error> {
        let mut game_state = GameState::MainMenu;
        // after the briefing: join a match (true) or start an offline game
        let mut briefing_online = false;

        // the multiplayer screens
        let mut join_by = JoinBy::Quick;
        let mut join_code = String::new(); // the code typed on the Enter code screen
        let mut code_error = String::new(); // what was wrong with it
        let mut waiting_code = String::new(); // the code a friend needs, while waiting for them
        let mut menu_buttons: Vec<MenuButton> = vec![]; // as drawn last frame
        // the maps: the built-in ones (BUILT_IN_MAPS, in the game itself),
        // then any in maps/ beside it (in the browser, those maps/index.json
        // lists), each read and checked (read-map.sh): the good ones, each
        // map's name and hash (map-hash.sh), and why any were refused, for
        // the map pick to say
        let mut maps: Vec<&'static Map> = vec![];
        let mut map_hashes: Vec<(String, u32)> = vec![];
        let mut map_errors: Vec<String> = vec![];
        let mut map_files: Vec<(String, String)> = vec![
            (BUILT_IN_MAPS[0].to_string(), include_str!("../maps/winters-edge.ron").to_string()),
            (BUILT_IN_MAPS[1].to_string(), include_str!("../maps/outer-gates.ron").to_string()),
        ];
        #[cfg(not(target_arch = "wasm32"))]
        if let Ok(entries) = std::fs::read_dir("maps") {
            let mut paths: Vec<std::path::PathBuf> = entries
                .filter_map(|entry| entry.ok().map(|entry| entry.path()))
                .filter(|path| path.extension().is_some_and(|ext| ext == MAP_EXT))
                .filter(|path| !path.file_name().is_some_and(|name| BUILT_IN_MAPS.iter().any(|built_in| name == *built_in)))
                .collect();
            paths.sort();
            for path in paths {
                let file = path.file_name().map_or(String::new(), |name| name.to_string_lossy().to_string());
                match std::fs::read_to_string(&path) {
                    Ok(text) => map_files.push((file, text)),
                    Err(error) => map_errors.push(format!("{}: {}", file, error)),
                }
            }
        }
        #[cfg(target_arch = "wasm32")]
        if let Ok(index) = load_string("maps/index.json").await {
            let files: Vec<String> = serde_json::from_str::<Vec<String>>(&index)
                .unwrap_or_default()
                .into_iter()
                .filter(|file| file.ends_with(&format!(".{MAP_EXT}")) && !BUILT_IN_MAPS.contains(&file.as_str()))
                .collect();
            for file in files {
                match load_string(&format!("maps/{}", file)).await {
                    Ok(text) => map_files.push((file, text)),
                    Err(_) => map_errors.push(format!("{}: it couldn't be fetched", file)),
                }
            }
        }
        for (${v}readmap_File, ${v}readmap_Text) in map_files.iter() {
            let ${v}readmap_Text = ${v}readmap_Text.as_str();
            ` ./read-map.sh ${v}readmap_ `
            match ${v}readmap_Read {
                Ok(loaded) => {
                    ` ./map-hash.sh ${v}maphash_ `
                    map_hashes.push((loaded.name.clone(), ${v}maphash_Hash));
                    maps.push(Box::leak(Box::new(loaded)));
                }
                Err(reason) => map_errors.push(reason),
            }
        }
        // the map this game is played on: picked offline (PickMap), and
        // Winter's Edge (the first built-in map) online until both players
        // can agree on one
        let mut map: &'static Map = maps[0];
        let mut menu_held: Option<MenuAction> = None;
        // the map pick is for a friend's match (its host picks), not Play
        let mut picking_online = false;
        // online: the match's seed, and whether its turn 0 has settled the
        // map both players play (agree-map.sh)
        let mut match_seed: i64 = 0;
        let mut map_agreed = false;

        let mut world = NEW_WORLD;

        // lockstep: offline games run the same turns, confirmed locally
        let mut online = false;
        let mut tick: u32 = 0;
        let mut turn: u32 = 0;
        let mut acc: f32 = 0.0; // real time not yet simulated
        let mut next_send: u32 = 0; // the next turn to send commands for
        let mut confirmed: BTreeMap<u32, [Vec<Command>; 2]> = BTreeMap::new();
        let mut stalled_since: Option<f64> = None;
        let mut ended_reason = String::new();
        // when the game was last saved (get_time), for the pause screen's
        // "Game saved"
        let mut saved_at: Option<f64> = None;
        let mut save_error: Option<String> = None; // why the last save failed, shown there too
        // a save file's text, once picked, to load
        let mut load_text: Option<String> = None;

        // the lockstep server, if there is one (--server URL on desktop)
        ` ${ORC_WS}/snippets/default-server.sh ${v}srv_ `
        let mut join_sent = false;
        let mut join_post = WsPost { id: -1, done: false, body: Err(String::new()) };
        let mut ws = WsClient {
            #[cfg(not(target_arch = "wasm32"))]
            socket: None,
            state: 2,
            close_reason: String::new(),
        };

        set_pc_assets_folder("assets");

        ` ./resources-load-async-loop.sh ${v}res_ `

        // one animation per unit sheet (UNIT_SHEETS); unit-sheet.sh picks a unit's
        let pawn_animations: Vec<Animation> = UNIT_SHEETS
            .iter()
            .map(|(sheet, frames)| Animation { id: sheet.to_string(), row: 0, frames: *frames, fps: UNIT_SHEET_FPS })
            .collect();

        // and one per monster sheet
        let monster_animations: Vec<Animation> = MONSTER_SHEETS
            .iter()
            .map(|(sheet, frames, _, fps)| Animation { id: sheet.to_string(), row: 0, frames: *frames, fps: *fps })
            .collect();

        // one sprite per unit, by the unit's id (units come and go)
        let mut pawn_sprites: BTreeMap<u32, AnimatedSprite> = BTreeMap::new();

        // the fog of war's picture: one black pixel per fog cell, whose alpha
        // draw-fog.sh sets each frame; linear filtering softens its edges
        let mut fog_image = Image::gen_image_color(FOG_W as u16, FOG_H as u16, BLACK);
        let fog_texture = Texture2D::from_image(&fog_image);
        fog_texture.set_filter(FilterMode::Linear);

        root_ui().push_skin(&resources.ui_skin);
        let window_size = vec2(370.0, 445.0);
        let mut music_playing: Option<usize> = None; // which of resources.music is looping
        let music_volumes = [0.5, 0.3, 0.5]; // [the story's, the battle's, the night's]: the battle's is louder, so it's turned down
        let mut music_mix: f32 = 0.0; // the battle's music (0) crossfaded with the night's (1)
        // the attack horn (watch-attacks.sh), made in code rather than loaded
        let ${v}horn_Wav: Vec<u8>;
        ` ./horn-wav.sh ${v}horn_ `
        let horn_sound: Option<Sound> = load_sound_from_bytes(&${v}horn_Wav).await.ok();
        let mut attack_horn: bool;

        loop {
            let t = get_frame_time();
            ` ./hud-layout.sh ${v}layout_ `

            // Update
            ` ./press-button.sh ${v}press_ `
            match game_state {
                GameState::MainMenu => {
                    picking_online = false;
                    #[cfg(not(target_arch = "wasm32"))]
                    if is_key_pressed(KeyCode::Escape) {
                        std::process::exit(0);
                    }
                    if is_key_pressed(KeyCode::Space) {
                        game_state = GameState::PickMap;
                    }
                    // the menu's buttons: root_ui() holds their drawing until
                    // next_frame(), so it shows over the ground drawn below.
                    // A ui window keeps the position it was made with, so it's
                    // moved to the middle every frame: it stays centered when
                    // the window is resized (in and out of full screen).
                    let mut ui = root_ui();
                    let menu_id = hash!();
                    let menu_pos = vec2(
                        screen_width() / 2.0 - window_size.x / 2.0,
                        screen_height() / 2.0 - window_size.y / 2.0,
                    );
                    ui.move_window(menu_id, menu_pos);
                    let window = Window::new(menu_id, menu_pos, window_size)
                        .titlebar(false)
                        .movable(false)
                        .begin(&mut *ui);
                    ` ./update-menu.sh ${v}uipress_ `
                    window.end(&mut *ui);
                }
                GameState::PickMap => {
                    if let Some(MenuAction::PickMap(picked)) = menu_pressed {
                        map = maps[picked.min(maps.len() - 1)];
                        briefing_online = picking_online;
                        game_state = GameState::Briefing;
                    }
                    if menu_pressed == Some(MenuAction::Back) || is_key_pressed(KeyCode::Escape) {
                        game_state = if picking_online { GameState::Multiplayer } else { GameState::MainMenu };
                    }
                }
                GameState::Multiplayer => {
                    // a friend's match: its host picks the map first; a quick
                    // match plays Winter's Edge; joining a friend's match, the
                    // map is theirs, so its briefing comes once it's settled
                    if let Some(MenuAction::Join(picked)) = menu_pressed {
                        join_by = picked;
                        map = maps[0];
                        briefing_online = true;
                        picking_online = picked == JoinBy::Private;
                        join_code.clear();
                        code_error.clear();
                        game_state = match picked {
                            JoinBy::Private => GameState::PickMap,
                            JoinBy::Code => GameState::EnterCode,
                            JoinBy::Quick => GameState::Briefing,
                        };
                    }
                    if menu_pressed == Some(MenuAction::Back) || is_key_pressed(KeyCode::Escape) {
                        game_state = GameState::MainMenu;
                    }
                }
                GameState::Briefing => {
                    let dismissed = is_mouse_button_pressed(MouseButton::Left)
                        || is_key_pressed(KeyCode::Space)
                        || is_key_pressed(KeyCode::Enter);
                    if dismissed {
                        join_sent = false;
                        join_code.clear();
                        code_error.clear();
                        // keys pressed before now aren't the code's
                        clear_input_queue();
                        game_state = if online {
                            // the match's own map, once it's settled
                            GameState::Playing
                        } else if !briefing_online {
                            GameState::Starting
                        } else if join_by == JoinBy::Code {
                            GameState::EnterCode
                        } else {
                            GameState::Joining
                        };
                    }
                }
                GameState::EnterCode => {
                    ` ./update-code.sh ${v}code_ `
                    if ${v}code_Submit {
                        join_sent = false;
                        game_state = GameState::Joining;
                    }
                    if menu_pressed == Some(MenuAction::Back) || is_key_pressed(KeyCode::Escape) {
                        game_state = GameState::Multiplayer;
                    }
                }
                GameState::Starting => {
                    world.me = 0;
                    ` ./world-reset.sh ${v}reset_ `
                    pawn_sprites.clear();
                    online = false;
                    tick = 0;
                    turn = 0;
                    acc = 0.0;
                    next_send = 0;
                    confirmed.clear();
                    stalled_since = None;
                    game_state = GameState::Playing;
                }
                GameState::Joining => {
                    if !join_sent {
                        ` ./match-url.sh ${v}url_ `
                        ` ${ORC_WS}/snippets/post.sh ${v}join_ `
                        join_post = ${v}join_Post;
                        join_sent = true;
                    }
                    ` ${ORC_WS}/snippets/post-poll.sh ${v}poll_ `
                    if join_post.done {
                        ` ./join-reply.sh ${v}reply_ `
                        if let Some(joined) = ${v}reply_Joined {
                            info!("joined match {} as player {}", joined.match_id, joined.player);
                            let ws_url = format!(
                                "{}/ws?match={}&player={}",
                                server.clone().unwrap_or_default(),
                                joined.match_id,
                                joined.player
                            );
                            ` ${ORC_WS}/snippets/connect.sh ${v}conn_ `
                            ws = ${v}conn_Ws;
                            // turns can arrive along with "start", so clear them now
                            confirmed.clear();
                            // only who started the match has a friend to give the code to
                            waiting_code = if join_by == JoinBy::Private { joined.code } else { String::new() };
                            game_state = GameState::Connecting;
                        } else if ${v}reply_WrongCode {
                            code_error = ${v}reply_Message;
                            game_state = GameState::EnterCode;
                        } else {
                            ended_reason = ${v}reply_Message;
                            game_state = GameState::Ended;
                        }
                    }
                }
                GameState::Ended => {
                    if menu_pressed == Some(MenuAction::Back)
                        || is_key_pressed(KeyCode::Space)
                        || is_key_pressed(KeyCode::Escape)
                    {
                        game_state = GameState::MainMenu;
                    }
                }
                GameState::Connecting => {
                    // waiting for a friend can be cancelled. (Not a quick
                    // match: the server would pair the next player, or this
                    // one trying again, with the place left behind.)
                    let cancelled = menu_pressed == Some(MenuAction::Back) || is_key_pressed(KeyCode::Escape);
                    if cancelled && !waiting_code.is_empty() {
                        ` ./ws-close.sh ${v}cancel_ `
                        game_state = GameState::Multiplayer;
                    }
                }
                GameState::Playing => {
                    if is_key_pressed(KeyCode::Escape) || menu_pressed == Some(MenuAction::Pause) {
                        // pause skips this player's input til it resumes
                        game_state = GameState::Paused { confirming: false };
                        saved_at = None;
                        save_error = None;
                    } else {
                        // input only queues orders in world.outbox; the sim applies them on a turn
                        ` ./neighbor-houses.sh ${v}hbtnnb_ `
                        ` ./hud-buttons.sh ${v}hbtn_ `
                        ` ./update-hud.sh ${v}hud_ `
                        ` ./update-quests.sh ${v}questsui_ `
                        let mut stats_took: bool;
                        ` ./update-stats.sh ${v}statsui_ `
                        // the map's input, unless the stats panel has it, or
                        // a press on the pause button
                        let button_took = menu_held.is_some() || menu_pressed.is_some();
                        if !stats_took && !world.stats_open && !button_took {
                            // the click that places a hall, or orders a move after
                            // Move, doesn't select (selection runs first, while not
                            // placing, moving or attacking; those end on the press)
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
                            // a Move (or Attack) click on the minimap orders, it doesn't look
                            let was_moving = world.moving || world.attacking;
                            ` ./update-orders.sh ${v}orders_ `
                            if !was_moving {
                                ` ./update-minimap-view.sh ${v}mmview_ `
                            }
                        }
                    }
                }
                GameState::Over(reached) => {
                    // the end screen: Continue (or Space) plays on, after a
                    // win; Main menu (or Escape) leaves, closing an online
                    // match's connection
                    let continued = reached == Outcome::Won
                        && (menu_pressed == Some(MenuAction::Continue) || is_key_pressed(KeyCode::Space));
                    if continued {
                        game_state = GameState::Playing;
                    }
                    if menu_pressed == Some(MenuAction::Back) || is_key_pressed(KeyCode::Escape) {
                        if online {
                            ` ./ws-close.sh ${v}endleave_ `
                        }
                        online = false;
                        game_state = GameState::MainMenu;
                    }
                }
                GameState::Paused { confirming } => {
                    let mut ${v}pause_Confirming = confirming;
                    ` ./update-pause.sh ${v}pause_ `
                    game_state = GameState::Paused { confirming: ${v}pause_Confirming };
                    if ${v}pause_Resume {
                        game_state = GameState::Playing;
                    }
                    if ${v}pause_Leave {
                        if online {
                            ` ./ws-close.sh ${v}leave_ `
                        }
                        online = false;
                        game_state = GameState::MainMenu;
                    }
                }
                GameState::Loading { asked } => {
                    // the file picker: on desktop the system's dialog (it
                    // holds the game til it's answered), in the browser the
                    // page's chooser, polled til it's answered; Cancel (or
                    // Escape) gives up on it
                    if !asked {
                        #[cfg(not(target_arch = "wasm32"))]
                        {
                            let picked = rfd::FileDialog::new().add_filter("everkeep save", &[SAVE_EXT]).pick_file();
                            match picked.map(std::fs::read_to_string) {
                                Some(Ok(text)) => load_text = Some(text),
                                Some(Err(_)) => load_text = Some(String::new()),
                                None => game_state = GameState::MainMenu,
                            }
                        }
                        #[cfg(target_arch = "wasm32")]
                        unsafe {
                            everkeep_load_pick();
                        }
                        if matches!(game_state, GameState::Loading { .. }) {
                            game_state = GameState::Loading { asked: true };
                        }
                    }
                    #[cfg(target_arch = "wasm32")]
                    {
                        let picking = unsafe { everkeep_load_state() };
                        if asked && picking == 2 {
                            let mut text = String::new();
                            unsafe { everkeep_load_text() }.to_string(&mut text);
                            load_text = Some(text);
                        }
                        if asked && picking == 3 {
                            game_state = GameState::MainMenu;
                        }
                    }
                    if menu_pressed == Some(MenuAction::Back) || is_key_pressed(KeyCode::Escape) {
                        game_state = GameState::MainMenu;
                    }
                }
            }

            // Save: the pause screen's Save game, or Save and leave (offline
            // only). On desktop the system's save dialog (a cancelled one
            // saves nothing, and doesn't leave), in the browser a download.
            let save_wanted = !online
                && matches!(game_state, GameState::Paused { .. })
                && matches!(menu_pressed, Some(MenuAction::Save) | Some(MenuAction::SaveAndLeave));
            if save_wanted {
                ` ./save-game.sh ${v}save_ `
                let slug = map.name.to_lowercase().split(|c: char| !c.is_ascii_alphanumeric()).filter(|word| !word.is_empty()).collect::<Vec<_>>().join("-");
                let file_name = format!("everkeep-{}-{}m.{}", slug, world.ticks / 3600, SAVE_EXT);
                #[cfg(not(target_arch = "wasm32"))]
                let saved = match rfd::FileDialog::new().add_filter("everkeep save", &[SAVE_EXT]).set_file_name(&file_name).save_file() {
                    Some(path) => match std::fs::write(&path, &${v}save_Text) {
                        Ok(()) => true,
                        Err(error) => {
                            save_error = Some(format!("The game couldn't be saved: {}", error));
                            false
                        }
                    },
                    None => false,
                };
                #[cfg(target_arch = "wasm32")]
                let saved = {
                    unsafe {
                        everkeep_save_download(sapp_jsutils::JsObject::string(&file_name), sapp_jsutils::JsObject::string(&${v}save_Text));
                    }
                    true
                };
                if saved {
                    saved_at = Some(get_time());
                    save_error = None;
                }
                if saved && menu_pressed == Some(MenuAction::SaveAndLeave) {
                    game_state = GameState::MainMenu;
                }
            }

            // Load: a picked save file read back (read-save.sh) and, if it's
            // good, a fresh world on its map with the save put in it, paused;
            // if not, why, on the notice
            if let Some(${v}readsave_Text) = load_text.take() {
                let ${v}readsave_Text = ${v}readsave_Text.as_str();
                ` ./read-save.sh ${v}readsave_ `
                match ${v}readsave_Read {
                    Ok(${v}applysave_Save) => {
                        map = maps.iter().copied().find(|each| each.name == ${v}applysave_Save.map).unwrap_or(maps[0]);
                        world.me = ${v}applysave_Save.me;
                        ` ./world-reset.sh ${v}reset_ `
                        ` ./apply-save.sh ${v}applysave_ `
                        pawn_sprites.clear();
                        online = false;
                        acc = 0.0;
                        next_send = 0;
                        stalled_since = None;
                        saved_at = None;
                        game_state = GameState::Paused { confirming: false };
                    }
                    Err(reason) => {
                        ended_reason = reason;
                        game_state = GameState::Ended;
                    }
                }
            }

            // Network: read everything the server sent since the last frame
            let net_active = matches!(game_state, GameState::Connecting)
                || (online && matches!(game_state, GameState::Playing | GameState::Briefing | GameState::Paused { .. } | GameState::Over(_)));
            if net_active {
                let mut started: Option<(usize, i64)> = None;
                let mut end_reason: Option<String> = None;
                let mut reading = true;
                while reading {
                    ` ${ORC_WS}/snippets/read.sh ${v}rd_ `
                    ` ./net-recv.sh ${v}recv_ `
                    reading = net_text.is_some();
                }
                if let Some((player, seed)) = started {
                    // the match starts: both players build the same world from the seed
                    info!("match started, player {} seed {}", player, seed);
                    match_seed = seed;
                    map_agreed = false;
                    // Winter's Edge until turn 0 settles the map (below); a
                    // host's pick goes in its turn 0
                    let picked_map = map;
                    map = maps[0];
                    world.me = player.min(1);
                    ` ./world-reset.sh ${v}mpreset_ `
                    pawn_sprites.clear();
                    online = true;
                    tick = 0;
                    turn = 0;
                    acc = 0.0;
                    next_send = 0;
                    stalled_since = None;
                    // turns 0..INPUT_DELAY can't hold orders, but the server still
                    // needs them from both players before it releases them. Turn
                    // 0 carries this player's MapAgree: its host's pick (a
                    // friend's match) and every map it has.
                    let hosts_pick = (join_by == JoinBy::Private)
                        .then(|| map_hashes.iter().find(|(name, _)| *name == picked_map.name).cloned())
                        .flatten();
                    let mut prime_cmds: Vec<Command> = vec![Command::MapAgree { pick: hosts_pick, have: map_hashes.clone() }];
                    let mut priming = next_send < INPUT_DELAY;
                    while priming {
                        ` ./net-turn-msg.sh ${v}prime_ `
                        ` ${ORC_WS}/snippets/send.sh ${v}psend_ `
                        prime_cmds.clear();
                        priming = next_send < INPUT_DELAY;
                    }
                    game_state = GameState::Playing;
                }
                // online, the match's turn 0 settles the map both players
                // play, before the sim applies it: a friend's match plays its
                // host's pick on the same seed, and the one who joined reads
                // its briefing now; copies that differ end the match, saying why
                if online && !map_agreed {
                    if let Some(${v}agree_Turn0) = confirmed.get(&0) {
                        ` ./agree-map.sh ${v}agree_ `
                        map_agreed = true;
                        match ${v}agree_Agreed {
                            Ok(agreed) => {
                                if !std::ptr::eq(map, maps[agreed]) {
                                    map = maps[agreed];
                                    ` ./world-reset.sh ${v}agreereset_ `
                                    pawn_sprites.clear();
                                }
                                if join_by == JoinBy::Code {
                                    game_state = GameState::Briefing;
                                }
                            }
                            Err(reason) => {
                                ` ./ws-close.sh ${v}agreeleave_ `
                                online = false;
                                ended_reason = reason;
                                game_state = GameState::Ended;
                            }
                        }
                    }
                }
                // the match closing once a player is out isn't its end: the
                // survivor plays on alone, and the out player stays on Defeat
                let net_closed = end_reason.is_some() || ws.state == 2;
                ` ./solo-switch.sh ${v}soloend_ `
                if ${v}soloend_KeepOn {
                    info!("the match closed with a player out: playing on offline");
                    if ws.state != 2 {
                        ` ./ws-close.sh ${v}soloendleave_ `
                    }
                    online = false;
                } else if let Some(reason) = end_reason {
                    ended_reason = format!("The match ended: {reason}");
                    online = false;
                    game_state = GameState::Ended;
                } else if ws.state == 2 {
                    ended_reason = ws.close_reason.clone();
                    online = false;
                    game_state = GameState::Ended;
                }
            }

            // Sim: fixed TICK_SECS steps. At each turn (every TICKS_PER_TURN
            // ticks) apply both players' confirmed orders; online, wait (stall)
            // until the server has sent them.
            let sim_running = matches!(game_state, GameState::Playing)
                || (online && matches!(game_state, GameState::Briefing | GameState::Paused { .. } | GameState::Over(_)));
            if sim_running {
                acc += t.min(0.25);
                let mut stalled = false;
                let mut ticking = acc >= TICK_SECS;
                while ticking {
                    let at_turn = tick % TICKS_PER_TURN == 0;
                    let turn_now = tick / TICKS_PER_TURN;
                    if at_turn && online {
                        // once the other player is out, this one plays on
                        // alone: no more turns sent, and once those sent are
                        // back, it leaves the match and goes on offline
                        ` ./solo-switch.sh ${v}solo_ `
                        if ${v}solo_GoSolo {
                            info!("the other player is out: playing on alone from turn {}", turn_now);
                            ` ./ws-close.sh ${v}sololeave_ `
                            online = false;
                        }
                        if ${v}solo_Sending && next_send == turn_now + INPUT_DELAY {
                            // this player's orders, to run INPUT_DELAY turns from now
                            ` ./net-turn-msg.sh ${v}msg_ `
                            world.outbox.clear();
                            ` ${ORC_WS}/snippets/send.sh ${v}send_ `
                        }
                    }
                    if at_turn && !online && !confirmed.contains_key(&turn_now) {
                        // offline loopback: this player's orders are confirmed at
                        // once, along with the rival's, from the map's script
                        // (nothing for an out player). A turn already back from
                        // a match left to play on alone stands as it came.
                        let rival = 1 - world.me;
                        let mut rival_cmds: Vec<Command> = vec![];
                        ` ./rival-orders.sh ${v}rival_ `
                        let mut turn_cmds = [std::mem::take(&mut world.outbox), rival_cmds];
                        turn_cmds.swap(0, world.me);
                        confirmed.insert(turn_now, turn_cmds);
                    }
                    if at_turn {
                        match confirmed.remove(&turn_now) {
                            Some(turn_cmds) => {
                                for player in 0..2usize {
                                    for cmd in turn_cmds[player].iter() {
                                        // a building order's site, clamped into
                                        // the world, and whether it can go there
                                        let mut site_pos = Vec2::ZERO;
                                        let mut placeable = false;
                                        if let Command::PlaceBuilding { kind: site_kind, x, y, pawns: site_builders } = cmd {
                                            site_pos = vec2((*x).clamp(0, WORLD_W as i32) as f32, (*y).clamp(0, WORLD_H as i32) as f32);
                                            ` ./can-place.sh ${v}canapply_ `
                                        }
                                        ` ./apply-command.sh ${v}apply_ `
                                    }
                                }
                                // villagers go about their rounds (and pay),
                                // faster in a house with a neighbor
                                ` ./neighbor-houses.sh ${v}simneighbors_ `
                                ` ./update-villagers.sh ${v}vill_ `
                                // new orders (or a new hall in the way): find
                                // those units' paths, in unit order, around
                                // the other side's units standing still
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
                                turn = turn_now;
                                if online && turn % 50 == 0 {
                                    let mut checksum: u32;
                                    ` ./world-checksum.sh ${v}sum_ `
                                    info!("turn {} checksum {:08x}", turn, checksum);
                                }
                            }
                            None => stalled = true,
                        }
                    }
                    if !stalled {
                        ` ./update-fights.sh ${v}fights_ `
                        ` ./update-units.sh ${v}units_ `
                        ` ./separate-units.sh ${v}sep_ `
                        ` ./shoot.sh ${v}shoot_ `
                        ` ./fly.sh ${v}fly_ `
                        ` ./strike.sh ${v}strike_ `
                        ` ./update-buildings.sh ${v}bld_ `
                        ` ./update-defeat.sh ${v}defeat_ `
                        // the sim's clock, and where it is in the nights
                        world.ticks += 1;
                        ` ./which-night.sh ${v}simnight_ `
                        ` ./update-raids.sh ${v}raids_ `
                        ` ./update-objectives.sh ${v}obj_ `
                        tick += 1;
                        acc -= TICK_SECS;
                    }
                    if stalled {
                        acc = acc.min(TICK_SECS);
                    }
                    ticking = !stalled && acc >= TICK_SECS;
                }
                stalled_since = match (stalled, stalled_since) {
                    (true, None) => Some(get_time()),
                    (true, since) => since,
                    (false, _) => None,
                };

                ` ./update-scroll.sh ${v}scroll_ `

                // animate each unit's sprite, on the sheet unit-sheet.sh picks
                // (working, carrying, running or idle, with its tool)
                pawn_sprites.retain(|id, _| world.units.iter().any(|unit| unit.id == *id));
                for unit in world.units.iter_mut() {
                    ` ./unit-sheet.sh ${v}sheet_ `
                    let (animation, frame_size) = if unit.owner == MONSTERS {
                        (&monster_animations[unit.sheet], MONSTER_SHEETS[unit.sheet].2)
                    } else {
                        (&pawn_animations[unit.sheet], 192.0)
                    };
                    let pawn_sprite = pawn_sprites.entry(unit.id).or_insert_with(|| AnimatedSprite {
                        w: frame_size,
                        h: frame_size,
                        frame: 0,
                        frame_time: 0.0,
                        animation,
                        last_animation_id: String::new(),
                        paint_frame: None,
                    });
                    pawn_sprite.animation = animation;
                    // a villager's at the pace it walks (anim-pace.sh)
                    ` ./anim-pace.sh ${v}pace_ `
                    pawn_sprite.frame_time += ${v}pace_Pace;
                    ` ${ORC_ANIMATE}/snippets/macroquad/animate-sprite.sh ${v}anim_ `
                    ` ./update-unit-frame.sh ${v}frame_ `
                    ` ./swing-frame.sh ${v}swingframe_ `
                }
            }

            // Local: this player's game ends, once: the end screen (offline,
            // the sim waits behind it; online it goes on)
            if matches!(game_state, GameState::Playing) {
                ` ./outcome.sh ${v}outcome_ `
                if let Some(reached) = ${v}outcome_Outcome {
                    game_state = GameState::Over(reached);
                }
            }

            // Local: this player's fog of war, from where everything is after
            // the sim (and while paused online, as the sim goes on). The draw
            // below reads light: draw-world, draw-fog and draw-minimap.
            let mut light: Vec<f32> = vec![];
            if matches!(game_state, GameState::Playing | GameState::Paused { .. } | GameState::Over(_)) {
                ` ./update-fog.sh ${v}fog_ `
                ` ./boss-watch.sh ${v}bosswatch_ `
                // Local: this player's buildings and units being hit, for the
                // minimap's pings, the banner and the horn
                ` ./watch-attacks.sh ${v}attacks_ `
                // this player's villagers paying: a "+10" over the house
                let frame_now = get_time();
                ` ./watch-tribute.sh ${v}tribwatch_ `
                // units gone since last frame fade out where they were
                ` ./watch-deaths.sh ${v}deaths_ `
                if let (true, Some(horn)) = (attack_horn, &horn_sound) {
                    play_sound(horn, PlaySoundParams { looped: false, volume: 0.6 });
                }
            }

            // Local: both players' end-game statistics, for the stats panel
            // and the end screen
            let mut stats = [Stats::default(); 2];
            let stats_shown = world.stats_open && matches!(game_state, GameState::Playing | GameState::Paused { .. });
            if stats_shown || matches!(game_state, GameState::Over(_)) {
                ` ./count-stats.sh ${v}stats_ `
            }

            // Local: the sim's checksum, for draw-net-status.sh to show online
            let mut checksum: u32 = 0;
            if online && matches!(game_state, GameState::Playing | GameState::Paused { .. } | GameState::Over(_)) {
                ` ./world-checksum.sh ${v}sum_ `
            }

            // Local: the HUD's buttons for the selection after this frame's
            // input, for draw-hud.sh to draw (update-hud.sh clicked the ones
            // drawn last frame)
            ` ./neighbor-houses.sh ${v}hbtndrawnb_ `
            ` ./hud-buttons.sh ${v}hbtndraw_ `

            // Local: the multiplayer screens' buttons, for the draw below and
            // the next frame's click (none on the other screens)
            menu_buttons.clear();
            match game_state {
                GameState::PickMap => {
                    ` ./map-buttons.sh ${v}mapbtn_ `
                }
                GameState::Multiplayer => {
                    ` ./mp-menu-buttons.sh ${v}mpbtn_ `
                }
                GameState::EnterCode => {
                    ` ./code-buttons.sh ${v}codebtn_ `
                }
                GameState::Ended => {
                    let ${v}notebtn_Label = "Menu";
                    ` ./notice-buttons.sh ${v}notebtn_ `
                }
                GameState::Connecting if !waiting_code.is_empty() => {
                    let ${v}notebtn_Label = "Cancel";
                    ` ./notice-buttons.sh ${v}notebtn_ `
                }
                GameState::Over(reached) => {
                    ` ./end-buttons.sh ${v}endbtn_ `
                }
                GameState::Loading { .. } => {
                    let ${v}notebtn_Label = "Cancel";
                    ` ./notice-buttons.sh ${v}notebtn_ `
                }
                GameState::Paused { confirming } => {
                    let ${v}pausebtns_Confirming = confirming;
                    ` ./pause-buttons.sh ${v}pausebtns_ `
                }
                GameState::Playing => {
                    ` ./pause-button.sh ${v}pausebtn_ `
                }
                _ => {}
            }

            // Local: how the night looks and what the HUD says about it,
            // from sim state (the darkness, whether it's night, and this
            // player's Lean or Gluttonous with its countdown)
            ` ./which-night.sh ${v}looknight_ `
            ` ./night-state.sh ${v}nightstate_ `

            // Local: the story's music on the menus and under the king's
            // message, then the battle's once it's closed (or, with a code to
            // enter, once it's accepted), each looping. In a game the night's
            // loops with the battle's, crossfaded in at dusk and out at dawn.
            let on_menus = matches!(
                game_state,
                GameState::MainMenu | GameState::Multiplayer | GameState::Briefing | GameState::EnterCode
            );
            let checking_code = join_by == JoinBy::Code && matches!(game_state, GameState::Joining);
            let music_wanted = if on_menus || checking_code { 0 } else { 1 };
            if music_playing != Some(music_wanted) {
                if let Some(music) = music_playing.and_then(|i| resources.music[i].as_ref()) {
                    stop_sound(music);
                }
                if let (Some(1), Some(night_music)) = (music_playing, &resources.music[2]) {
                    stop_sound(night_music);
                }
                if let Some(music) = &resources.music[music_wanted] {
                    play_sound(music, PlaySoundParams { looped: true, volume: music_volumes[music_wanted] });
                }
                if let (1, Some(night_music)) = (music_wanted, &resources.music[2]) {
                    play_sound(night_music, PlaySoundParams { looped: true, volume: 0.0 });
                }
                music_mix = 0.0;
                music_playing = Some(music_wanted);
            }
            if music_playing == Some(1) {
                ` ./music-mix.sh ${v}mix_ `
                if let Some(music) = &resources.music[1] {
                    set_sound_volume(music, music_volumes[1] * (1.0 - music_mix));
                }
                if let Some(night_music) = &resources.music[2] {
                    set_sound_volume(night_music, music_volumes[2] * music_mix);
                }
            }

            // Draw
            clear_background(BLACK);
            match game_state {
                GameState::MainMenu => {
                    // (the menu's buttons come from the update, through root_ui())
                    ` ./draw-ground.sh ${v}ground_ `
                }
                GameState::PickMap => {
                    ` ./draw-ground.sh ${v}ground_ `
                    // and why any map file in maps/ was left out, so whoever
                    // made it can see
                    let ${v}title_Text = if map_errors.is_empty() {
                        "Choose a map".to_string()
                    } else {
                        format!("Choose a map (left out: {})", map_errors.join("; "))
                    };
                    let ${v}title_Text = ${v}title_Text.as_str();
                    let ${v}title_Code = "";
                    let ${v}title_Bottom = menu_buttons[0].rect.y - 20.0;
                    ` ./draw-notice.sh ${v}title_ `
                    ` ./draw-menu-buttons.sh ${v}btndraw_ `
                }
                GameState::Multiplayer => {
                    ` ./draw-ground.sh ${v}ground_ `
                    let ${v}title_Text = "Multiplayer";
                    let ${v}title_Code = "";
                    let ${v}title_Bottom = menu_buttons[0].rect.y - 20.0;
                    ` ./draw-notice.sh ${v}title_ `
                    ` ./draw-menu-buttons.sh ${v}btndraw_ `
                }
                GameState::EnterCode => {
                    ` ./draw-ground.sh ${v}ground_ `
                    ` ./draw-code.sh ${v}codedraw_ `
                    ` ./draw-menu-buttons.sh ${v}btndraw_ `
                }
                GameState::Briefing => {
                    ` ./draw-ground.sh ${v}ground_ `
                    ` ./draw-preamble.sh ${v}brief_ `
                }
                GameState::Playing | GameState::Paused { .. } | GameState::Over(_) => {
                    ` ./draw-ground.sh ${v}ground_ `
                    ` ./draw-boss-death.sh ${v}bossdeath_ `
                    // the houses with a neighbor, for the fences linking
                    // them and the HUD
                    ` ./neighbor-houses.sh ${v}drawhudnb_ `
                    ` ./draw-world.sh ${v}world_ `
                    ` ./draw-damage.sh ${v}damage_ `
                    ` ./draw-tribute.sh ${v}tribdraw_ `
                    ` ./draw-projectiles.sh ${v}shots_ `
                    ` ./draw-fog.sh ${v}fogdraw_ `
                    ` ./draw-night.sh ${v}drawnight_ `
                    ` ./draw-placement.sh ${v}ghost_ `
                    ` ./draw-drag-box.sh ${v}dragbox_ `
                    ` ./draw-hud.sh ${v}drawhud_ `
                    ` ./draw-minimap.sh ${v}minimap_ `
                    ` ./draw-raid-warning.sh ${v}raidwarn_ `
                    ` ./draw-attack-warning.sh ${v}attackwarn_ `
                    ` ./draw-fallen.sh ${v}fallen_ `
                    ` ./draw-boss.sh ${v}boss_ `
                    ` ./draw-objectives.sh ${v}quests_ `
                    ` ./draw-stats.sh ${v}statsdraw_ `
                    if online {
                        ` ./draw-net-status.sh ${v}status_ `
                    }
                    if let GameState::Over(reached) = game_state {
                        ` ./draw-outcome.sh ${v}enddraw_ `
                        ` ./draw-menu-buttons.sh ${v}btndraw_ `
                    }
                    if let GameState::Paused { confirming } = game_state {
                        // the pause screen: its title above its buttons
                        let ${v}title_Text = match (confirming, online, &save_error) {
                            (_, false, Some(error)) => error.as_str(),
                            (true, true, _) => "Leave the match?",
                            (true, false, _) => "Leave the game? Anything not saved is lost.",
                            (false, true, _) => "Paused (the match plays on)",
                            (false, false, _) if saved_at.is_some() => "Paused. Game saved.",
                            (false, false, _) => "Paused",
                        };
                        let ${v}title_Code = "";
                        let ${v}title_Bottom = menu_buttons[0].rect.y - 20.0;
                        ` ./draw-notice.sh ${v}title_ `
                    }
                    if matches!(game_state, GameState::Playing | GameState::Paused { .. }) {
                        ` ./draw-menu-buttons.sh ${v}btndraw_ `
                    }
                }
                GameState::Starting | GameState::Joining | GameState::Connecting | GameState::Ended | GameState::Loading { .. } => {
                    let ${v}note_Text = match game_state {
                        GameState::Joining => "Joining a match...".to_string(),
                        GameState::Connecting if !waiting_code.is_empty() => {
                            "Waiting for your friend. Give them this code:".to_string()
                        }
                        GameState::Connecting => "Waiting for another player...".to_string(),
                        GameState::Ended => ended_reason.clone(),
                        GameState::Loading { .. } => "Choose a save file...".to_string(),
                        _ => String::new(),
                    };
                    let ${v}note_Code = match game_state {
                        GameState::Connecting => waiting_code.as_str(),
                        _ => "",
                    };
                    let ${v}note_Bottom = screen_height() / 2.0 - 30.0;
                    ` ./draw-notice.sh ${v}note_ `
                    ` ./draw-menu-buttons.sh ${v}btndraw_ `
                }
            }
            next_frame().await
        }
    }

EOF
