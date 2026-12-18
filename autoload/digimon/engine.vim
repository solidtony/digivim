" autoload/digimon/engine.vim - Core Digimon V-Pet lifecycle simulation engine
if exists('g:loaded_digimon_engine')
  finish
endif
let g:loaded_digimon_engine = 1

let s:SCHEMA_VERSION = 1

function! digimon#engine#new_state(profile, now, ...) abort
  let l:opts = a:0 > 0 && type(a:1) == v:t_dict ? a:1 : {}
  let l:generation = get(l:opts, 'generation', 1)
  let l:dex = copy(get(l:opts, 'dex', []))
  let l:now = a:now > 0 ? a:now : localtime()

  return {
        \ 'schema_version': s:SCHEMA_VERSION,
        \ 'profile': a:profile,
        \ 'revision': 1,
        \ 'generation': l:generation,
        \ 'species': 'digitama',
        \ 'stage': 'egg',
        \ 'nickname': '',
        \ 'created_at': l:now,
        \ 'stage_started_at': l:now,
        \ 'last_tick_at': l:now,
        \ 'updated_at': l:now,
        \ 'anim_seed': (l:now % 997) + 1,
        \ 'age_seconds': 0,
        \ 'stage_elapsed': 0,
        \ 'stage_xp': 0,
        \ 'total_xp': 0,
        \ 'hunger': 4,
        \ 'strength': 4,
        \ 'energy': 10,
        \ 'weight': 0,
        \ 'poop_count': 0,
        \ 'sick': 0,
        \ 'sick_since': 0,
        \ 'injuries': 0,
        \ 'lights_on': 1,
        \ 'sleepy': 0,
        \ 'care_call': 0,
        \ 'care_call_since': 0,
        \ 'care_mistakes': 0,
        \ 'total_care_mistakes': 0,
        \ 'overfeed_count': 0,
        \ 'training_count': 0,
        \ 'total_training': 0,
        \ 'battles_won': 0,
        \ 'battles_lost': 0,
        \ 'hunger_acc': 0,
        \ 'strength_acc': 0,
        \ 'poop_acc': 0,
        \ 'energy_acc': 0,
        \ 'sleep_acc': 0,
        \ 'vim_stats': {
        \   'keystrokes': 0,
        \   'commands': 0,
        \   'edits': 0,
        \   'ex_cmds': 0,
        \   'saves': 0,
        \   'yanks': 0,
        \   'motions': 0,
        \   'training_xp_acc': 0,
        \ },
        \ 'activity_ctrl': {
        \   'heat': {
        \     'typing': 0,
        \     'motions': 0,
        \     'edits': 0,
        \     'yanks': 0,
        \     'ex_cmds': 0,
        \     'saves': 0,
        \   },
        \   'recent': {},
        \   'variety_count': 0,
        \   'efficiency_pct': 100,
        \   'on_cooldown': 0,
        \   'last_update_at': l:now,
        \ },
        \ 'current_action': 'idle',
        \ 'action_until': 0,
        \ 'last_event': 'A Digitama appeared! Type in Vim to warm and hatch it.',
        \ 'last_event_at': l:now,
        \ 'dex': l:dex,
        \ }
endfunction

" Ensure loaded state from older/partial JSON has every required field.
function! digimon#engine#normalize(state, profile, now) abort
  let l:base = digimon#engine#new_state(a:profile, a:now)
  if type(a:state) != v:t_dict
    return l:base
  endif
  let l:merged = extend(l:base, a:state, 'force')
  if type(get(l:merged, 'vim_stats', 0)) != v:t_dict
    let l:merged.vim_stats = digimon#engine#new_state(a:profile, a:now).vim_stats
  else
    let l:vs_base = digimon#engine#new_state(a:profile, a:now).vim_stats
    let l:merged.vim_stats = extend(l:vs_base, l:merged.vim_stats, 'force')
  endif
  let l:ac_base = digimon#engine#new_state(a:profile, a:now).activity_ctrl
  if type(get(l:merged, 'activity_ctrl', 0)) != v:t_dict
    let l:merged.activity_ctrl = l:ac_base
  else
    let l:merged.activity_ctrl = extend(l:ac_base, l:merged.activity_ctrl, 'force')
    if type(get(l:merged.activity_ctrl, 'heat', 0)) != v:t_dict
      let l:merged.activity_ctrl.heat = copy(l:ac_base.heat)
    else
      let l:merged.activity_ctrl.heat = extend(copy(l:ac_base.heat), l:merged.activity_ctrl.heat, 'force')
    endif
    if type(get(l:merged.activity_ctrl, 'recent', 0)) != v:t_dict
      let l:merged.activity_ctrl.recent = {}
    endif
  endif
  if type(get(l:merged, 'dex', 0)) != v:t_list
    let l:merged.dex = []
  endif
  let l:merged.profile = a:profile
  return l:merged
endfunction

function! s:add_dex(state, species_id) abort
  if a:species_id ==# 'digitama' || a:species_id ==# 'gravestone'
    return
  endif
  if index(a:state.dex, a:species_id) < 0
    call add(a:state.dex, a:species_id)
  endif
endfunction

function! s:set_action(state, action, duration, now, ...) abort
  let a:state.current_action = a:action
  let a:state.action_until = a:now + a:duration
  if a:0 > 0 && !empty(a:1)
    let a:state.last_event = a:1
    let a:state.last_event_at = a:now
  endif
endfunction

function! digimon#engine#stage_requirements(stage) abort
  let l:t = digimon#config#timing()
  if a:stage ==# 'egg'
    return {'duration': l:t.egg_duration, 'xp': l:t.egg_xp}
  elseif a:stage ==# 'baby1'
    return {'duration': l:t.baby1_duration, 'xp': l:t.baby1_xp}
  elseif a:stage ==# 'baby2'
    return {'duration': l:t.baby2_duration, 'xp': l:t.baby2_xp}
  elseif a:stage ==# 'rookie'
    return {'duration': l:t.rookie_duration, 'xp': l:t.rookie_xp}
  elseif a:stage ==# 'champion'
    return {'duration': l:t.champion_duration, 'xp': l:t.champion_xp}
  endif
  return {'duration': 0, 'xp': 0}
endfunction

function! digimon#engine#evolution_progress(state) abort
  let l:req = digimon#engine#stage_requirements(a:state.stage)
  if l:req.duration <= 0 || l:req.xp <= 0
    return 100
  endif
  if a:state.stage ==# 'egg'
    let l:p_time = (100 * a:state.stage_elapsed) / l:req.duration
    let l:p_xp = (100 * a:state.stage_xp) / l:req.xp
    return min([100, max([l:p_time, l:p_xp])])
  endif
  let l:p_time = min([100, (100 * a:state.stage_elapsed) / l:req.duration])
  let l:p_xp = min([100, (100 * a:state.stage_xp) / l:req.xp])
  " Blend time and Vim activity XP (60% activity + 40% maturity)
  let l:blended = (l:p_xp * 60 + l:p_time * 40) / 100
  return min([100, max([0, l:blended])])
endfunction

function! digimon#engine#age_days(state) abort
  let l:t = digimon#config#timing()
  let l:day = max([1, l:t.age_day_seconds])
  return a:state.age_seconds / l:day
endfunction

function! s:check_care_call(state, now, timing) abort
  if a:state.stage ==# 'egg' || a:state.stage ==# 'deceased'
    let a:state.care_call = 0
    let a:state.care_call_since = 0
    return
  endif

  let l:needs = (a:state.hunger <= 0)
        \ || (a:state.strength <= 0)
        \ || (a:state.poop_count >= 4)
        \ || (a:state.sick == 1)
        \ || (a:state.sleepy == 1 && a:state.lights_on == 1)

  if l:needs
    if a:state.care_call == 0
      let a:state.care_call = 1
      let a:state.care_call_since = a:now
    elseif a:state.care_call_since > 0 && (a:now - a:state.care_call_since) >= a:timing.care_mistake_grace
      let a:state.care_mistakes += 1
      let a:state.total_care_mistakes += 1
      let a:state.care_call_since = a:now
      if a:state.sick == 1
        let a:state.injuries += 1
        let a:state.last_event = 'Sickness worsened! Heal your Digimon (h).'
      elseif a:state.hunger <= 0
        let a:state.last_event = 'Care mistake! Your Digimon is starving (f).'
      elseif a:state.sleepy == 1 && a:state.lights_on == 1
        let a:state.last_event = 'Care mistake! Turn off the lights (l).'
      else
        let a:state.last_event = 'Care mistake! Check your Digimon.'
      endif
      let a:state.last_event_at = a:now
    endif
  else
    let a:state.care_call = 0
    let a:state.care_call_since = 0
  endif
endfunction

function! s:evolve_to(state, target_species, now) abort
  let l:old_sp = digimon#species#get(a:state.species)
  let l:new_sp = digimon#species#get(a:target_species)
  let l:stage_info = digimon#species#stage_info(l:new_sp.stage)
  let l:was_egg = (a:state.stage ==# 'egg')

  let a:state.species = a:target_species
  let a:state.stage = l:new_sp.stage
  let a:state.stage_started_at = a:now
  let a:state.stage_elapsed = 0
  let a:state.stage_xp = 0
  let a:state.weight = max([a:state.weight, l:new_sp.min_weight])
  let a:state.energy = l:stage_info.max_energy
  let a:state.sick = 0
  let a:state.sick_since = 0
  let a:state.sleepy = 0
  let a:state.sleep_acc = 0

  if l:was_egg
    let a:state.hunger = 3
    let a:state.strength = 3
    let a:state.poop_count = 0
    let a:state.care_mistakes = 0
    let a:state.overfeed_count = 0
    let a:state.training_count = 0
    let l:msg = 'Digitama hatched into ' . l:new_sp.name . '!'
  else
    let a:state.care_mistakes = 0
    let a:state.overfeed_count = 0
    let a:state.training_count = 0
    let l:msg = l:old_sp.name . ' digivolved into ' . l:new_sp.name . '!'
  endif

  call s:add_dex(a:state, a:target_species)
  call s:set_action(a:state, 'evolving', 5, a:now, l:msg)
endfunction

function! s:maybe_evolve(state, now) abort
  if a:state.stage ==# 'deceased' || a:state.stage ==# 'ultimate'
    return 0
  endif
  let l:req = digimon#engine#stage_requirements(a:state.stage)
  if l:req.duration <= 0
    return 0
  endif

  let l:ready = 0
  if a:state.stage ==# 'egg'
    let l:ready = (a:state.stage_elapsed >= l:req.duration) || (a:state.stage_xp >= l:req.xp)
  else
    let l:time_and_xp = (a:state.stage_elapsed >= l:req.duration) && (a:state.stage_xp >= (l:req.xp / 2))
    let l:high_xp_boost = (a:state.stage_xp >= (l:req.xp * 2)) && (a:state.stage_elapsed >= (l:req.duration / 3))
    let l:ready = l:time_and_xp || l:high_xp_boost
  endif

  if !l:ready
    return 0
  endif

  let l:next = digimon#species#next_evolution(a:state)
  if empty(l:next)
    return 0
  endif

  call s:evolve_to(a:state, l:next, a:now)
  return 1
endfunction

function! s:maybe_pass_away(state, now) abort
  if a:state.stage ==# 'egg' || a:state.stage ==# 'deceased'
    return 0
  endif
  let l:sp = digimon#species#get(a:state.species)
  let l:age = digimon#engine#age_days(a:state)
  let l:fatal_neglect = (a:state.injuries >= 5)
        \ || (a:state.care_mistakes >= 8 && a:state.hunger <= 0 && a:state.sick == 1)
  let l:old_age = (l:sp.lifespan_days > 0 && l:age >= l:sp.lifespan_days && (a:state.stage ==# 'ultimate' || a:state.stage ==# 'champion'))

  if l:fatal_neglect || l:old_age
    let l:old_name = l:sp.name
    let a:state.species = 'gravestone'
    let a:state.stage = 'deceased'
    let a:state.care_call = 0
    let a:state.sick = 0
    let a:state.lights_on = 1
    let a:state.current_action = 'dead'
    let a:state.action_until = 0
    if l:old_age && !l:fatal_neglect
      let a:state.last_event = l:old_name . ' lived a full life and returned to data. Press R for a new egg.'
    else
      let a:state.last_event = l:old_name . ' faded from neglect. Press R to hatch a new egg.'
    endif
    let a:state.last_event_at = a:now
    return 1
  endif
  return 0
endfunction

" Advance simulation state from state.last_tick_at up to a:now.
function! digimon#engine#tick(state, now) abort
  let l:now = a:now > 0 ? a:now : localtime()
  let l:timing = digimon#config#timing()

  " Expire temporary animations
  if a:state.current_action !=# 'idle' && a:state.current_action !=# 'dead'
        \ && a:state.action_until > 0 && l:now >= a:state.action_until
    if a:state.stage ==# 'deceased'
      let a:state.current_action = 'dead'
    elseif a:state.lights_on == 0
      let a:state.current_action = 'sleeping'
    elseif a:state.sick == 1
      let a:state.current_action = 'sick'
    else
      let a:state.current_action = 'idle'
    endif
    let a:state.action_until = 0
  endif

  let l:dt = l:now - a:state.last_tick_at
  if l:dt <= 0
    return 0
  endif
  let a:state.last_tick_at = l:now
  let a:state.updated_at = l:now
  call s:cool_activity_ctrl(a:state, l:now)

  if a:state.stage ==# 'deceased'
    let a:state.current_action = 'dead'
    return 1
  endif

  if a:state.stage ==# 'egg'
    let a:state.stage_elapsed += l:dt
    call s:maybe_evolve(a:state, l:now)
    return 1
  endif

  let l:stage_info = digimon#species#stage_info(a:state.stage)
  let l:offline_mode = digimon#config#get('offline_decay')
  let l:is_offline_gap = (l:dt > 180)

  if l:is_offline_gap && l:offline_mode !=# 'strict'
    " Gentle offline catch-up: time progresses without killing the pet while Vim is closed.
    let l:cap_dt = min([l:dt, l:timing.age_day_seconds])
    let a:state.age_seconds += l:cap_dt
    let a:state.stage_elapsed += l:cap_dt

    let l:hunger_drops = l:cap_dt / max([1, l:timing.hunger_interval * 2])
    let l:str_drops = l:cap_dt / max([1, l:timing.strength_interval * 2])
    let l:poops = min([2, l:cap_dt / max([1, l:timing.poop_interval * 2])])

    let a:state.hunger = max([1, a:state.hunger - l:hunger_drops])
    let a:state.strength = max([1, a:state.strength - l:str_drops])
    let a:state.poop_count = min([3, a:state.poop_count + l:poops])
    let a:state.energy = l:stage_info.max_energy
    let a:state.sleepy = 0
    let a:state.sleep_acc = 0
    if a:state.lights_on == 0
      let a:state.lights_on = 1
      let a:state.current_action = 'idle'
    endif
    call s:check_care_call(a:state, l:now, l:timing)
    call s:maybe_evolve(a:state, l:now)
    return 1
  endif

  " Active simulation tick (or strict offline mode)
  let a:state.age_seconds += l:dt
  let a:state.stage_elapsed += l:dt

  let l:sleep_factor = (a:state.lights_on == 0) ? 3 : 1

  " Hunger decay
  let a:state.hunger_acc += l:dt
  let l:h_step = max([1, l:timing.hunger_interval * l:sleep_factor])
  if a:state.hunger_acc >= l:h_step
    let l:drops = a:state.hunger_acc / l:h_step
    let a:state.hunger_acc = a:state.hunger_acc % l:h_step
    let a:state.hunger = max([0, a:state.hunger - l:drops])
  endif

  " Strength decay
  let a:state.strength_acc += l:dt
  let l:s_step = max([1, l:timing.strength_interval * l:sleep_factor])
  if a:state.strength_acc >= l:s_step
    let l:drops = a:state.strength_acc / l:s_step
    let a:state.strength_acc = a:state.strength_acc % l:s_step
    let a:state.strength = max([0, a:state.strength - l:drops])
  endif

  " Poop generation (only while awake)
  if a:state.lights_on == 1
    let a:state.poop_acc += l:dt
    let l:p_step = max([1, l:timing.poop_interval])
    if a:state.poop_acc >= l:p_step
      let l:add_poop = a:state.poop_acc / l:p_step
      let a:state.poop_acc = a:state.poop_acc % l:p_step
      let l:prev_poop = a:state.poop_count
      let a:state.poop_count = min([4, a:state.poop_count + l:add_poop])
      if a:state.poop_count >= 4 && l:prev_poop < 4
        let a:state.sick = 1
        let a:state.sick_since = l:now
        let a:state.last_event = 'Too much mess! Your Digimon got sick (c then h).'
        let a:state.last_event_at = l:now
      elseif a:state.poop_count > l:prev_poop
        let a:state.last_event = 'Your Digimon left a mess! Press c to clean.'
        let a:state.last_event_at = l:now
      endif
    endif
  endif

  " Energy regeneration
  let a:state.energy_acc += l:dt
  let l:e_step = max([1, (a:state.lights_on == 0) ? (l:timing.energy_regen_interval / 2) : l:timing.energy_regen_interval])
  if a:state.energy_acc >= l:e_step
    let l:gain = a:state.energy_acc / l:e_step
    let a:state.energy_acc = a:state.energy_acc % l:e_step
    let a:state.energy = min([l:stage_info.max_energy, a:state.energy + l:gain])
  endif

  " Sleep cycle
  if a:state.lights_on == 1
    let a:state.sleep_acc += l:dt
    if a:state.sleep_acc >= l:timing.sleep_cycle && a:state.sleepy == 0
      let a:state.sleepy = 1
      let a:state.last_event = 'Your Digimon is sleepy! Turn off lights (l).'
      let a:state.last_event_at = l:now
    endif
  else
    let a:state.sleep_acc = max([0, a:state.sleep_acc - (l:dt * 2)])
    if a:state.sleep_acc == 0
      let a:state.sleepy = 0
    endif
    if a:state.current_action ==# 'idle'
      let a:state.current_action = 'sleeping'
    endif
  endif

  call s:check_care_call(a:state, l:now, l:timing)
  if !s:maybe_pass_away(a:state, l:now)
    call s:maybe_evolve(a:state, l:now)
  endif
  return 1
endfunction

function! s:heat_factor_pct(heat) abort
  if a:heat <= 25
    return 100
  elseif a:heat <= 50
    return 70
  elseif a:heat <= 75
    return 40
  elseif a:heat <= 90
    return 15
  elseif a:heat < 98
    return 5
  endif
  return 0
endfunction

function! s:variety_mult_pct(variety_count) abort
  if a:variety_count >= 6
    return 150
  elseif a:variety_count == 5
    return 135
  elseif a:variety_count == 4
    return 120
  elseif a:variety_count == 3
    return 100
  elseif a:variety_count == 2
    return 90
  elseif a:variety_count == 1
    return 70
  endif
  return 100
endfunction

function! s:cool_activity_ctrl(state, now) abort
  if !has_key(a:state, 'activity_ctrl') || type(a:state.activity_ctrl) != v:t_dict
    return
  endif
  let l:ac = a:state.activity_ctrl
  let l:cooldown_sec = max([3, digimon#config#get('spam_cooldown')])
  let l:variety_win = max([10, digimon#config#get('variety_window')])
  let l:dt = max([0, a:now - get(l:ac, 'last_update_at', a:now)])
  if l:dt > 0
    let l:cool = (l:dt * 100) / l:cooldown_sec
    for l:k in keys(l:ac.heat)
      let l:ac.heat[l:k] = max([0, l:ac.heat[l:k] - l:cool])
    endfor
    let l:ac.last_update_at = a:now
  endif

  " Prune expired categories from the variety window
  for l:k in keys(l:ac.recent)
    if (a:now - l:ac.recent[l:k]) > l:variety_win
      call remove(l:ac.recent, l:k)
    endif
  endfor
  let l:ac.variety_count = len(l:ac.recent)

  " Clear cooldown badge once all categories have cooled below threshold
  let l:max_heat = 0
  for l:v in values(l:ac.heat)
    if l:v > l:max_heat
      let l:max_heat = l:v
    endif
  endfor
  if l:max_heat < 60
    let l:ac.on_cooldown = 0
    if l:ac.variety_count == 0
      let l:ac.efficiency_pct = 100
    else
      let l:ac.efficiency_pct = s:variety_mult_pct(l:ac.variety_count)
    endif
  endif
endfunction

" Apply batched Vim typing & control deltas with spam cooldown & variety XP bonus.
function! digimon#engine#apply_vim_activity(state, deltas, now) abort
  let l:now = a:now > 0 ? a:now : localtime()
  let l:ks = max([0, get(a:deltas, 'keystrokes', 0)])
  let l:edits = max([0, get(a:deltas, 'edits', 0)])
  let l:ex_cmds = max([0, get(a:deltas, 'ex_cmds', 0)])
  let l:legacy_cmds = max([0, get(a:deltas, 'commands', 0)])
  let l:saves = max([0, get(a:deltas, 'saves', 0)])
  let l:yanks = max([0, get(a:deltas, 'yanks', 0)])
  let l:motions = max([0, get(a:deltas, 'motions', 0)])
  let l:spam_hits = max([0, get(a:deltas, 'spam_hits', 0)])

  " Support callers passing legacy 'commands' directly
  if l:edits == 0 && l:ex_cmds == 0 && l:legacy_cmds > 0
    let l:edits = l:legacy_cmds
  endif
  let l:total_cmds = l:edits + l:ex_cmds

  if l:ks == 0 && l:total_cmds == 0 && l:saves == 0 && l:yanks == 0 && l:motions == 0
    return 0
  endif

  let a:state.vim_stats.keystrokes += l:ks
  let a:state.vim_stats.edits += l:edits
  let a:state.vim_stats.ex_cmds += l:ex_cmds
  let a:state.vim_stats.commands += l:total_cmds
  let a:state.vim_stats.saves += l:saves
  let a:state.vim_stats.yanks += l:yanks
  let a:state.vim_stats.motions += l:motions

  if a:state.stage ==# 'deceased'
    return 1
  endif

  " Effective counts pre-dampened by per-key repeat detector (stored as x100 fixed-point)
  let l:eff_ks = has_key(a:deltas, 'typing_eff') ? (get(a:deltas, 'typing_eff', 0) / 100.0) : (l:ks * 1.0)
  let l:eff_edits = has_key(a:deltas, 'edits_eff') ? (get(a:deltas, 'edits_eff', 0) / 100.0) : (l:edits * 1.0)
  let l:eff_ex = has_key(a:deltas, 'ex_cmds_eff') ? (get(a:deltas, 'ex_cmds_eff', 0) / 100.0) : (l:ex_cmds * 1.0)
  let l:eff_saves = has_key(a:deltas, 'saves_eff') ? (get(a:deltas, 'saves_eff', 0) / 100.0) : (l:saves * 1.0)
  let l:eff_yanks = has_key(a:deltas, 'yanks_eff') ? (get(a:deltas, 'yanks_eff', 0) / 100.0) : (l:yanks * 1.0)
  let l:eff_motions = has_key(a:deltas, 'motions_eff') ? (get(a:deltas, 'motions_eff', 0) / 100.0) : (l:motions * 1.0)

  call s:cool_activity_ctrl(a:state, l:now)
  let l:ac = a:state.activity_ctrl

  " Raw uncapped-by-heat XP per Vim control category (with burst caps)
  let l:cat_raw = {}
  let l:cat_heat_add = {}
  if l:ks > 0
    let l:cat_raw['typing'] = min([25.0, l:eff_ks])
    let l:cat_heat_add['typing'] = min([45, l:ks * 2 + l:spam_hits * 4])
  endif
  if l:edits > 0
    let l:cat_raw['edits'] = min([40.0, l:eff_edits * 4.0])
    let l:cat_heat_add['edits'] = min([45, l:edits * 14 + l:spam_hits * 4])
  endif
  if l:ex_cmds > 0
    let l:cat_raw['ex_cmds'] = min([40.0, l:eff_ex * 4.0])
    let l:cat_heat_add['ex_cmds'] = min([45, l:ex_cmds * 18 + l:spam_hits * 5])
  endif
  if l:saves > 0
    let l:cat_raw['saves'] = min([48.0, l:eff_saves * 12.0])
    let l:cat_heat_add['saves'] = min([60, l:saves * 35 + l:spam_hits * 10])
  endif
  if l:yanks > 0
    let l:cat_raw['yanks'] = min([24.0, l:eff_yanks * 3.0])
    let l:cat_heat_add['yanks'] = min([45, l:yanks * 16 + l:spam_hits * 5])
  endif
  if l:motions > 0
    let l:cat_raw['motions'] = min([10.0, l:eff_motions / 4.0])
    let l:cat_heat_add['motions'] = min([45, l:motions * 3 + l:spam_hits * 4])
  endif

  let l:active_cats = keys(l:cat_raw)
  let l:prev_variety = l:ac.variety_count

  " Update active categories in the variety window and cool non-active categories slightly
  for l:cat in l:active_cats
    let l:ac.recent[l:cat] = l:now
  endfor
  for l:other in keys(l:ac.heat)
    if index(l:active_cats, l:other) < 0
      let l:ac.heat[l:other] = max([0, l:ac.heat[l:other] - 8])
    endif
  endfor

  " Apply per-category cooldown heat dampening, then increase heat for used categories
  let l:baseline_raw = 0.0
  let l:cooled_raw = 0.0
  let l:max_active_heat = 0
  for l:cat in l:active_cats
    let l:h = get(l:ac.heat, l:cat, 0)
    let l:hf = s:heat_factor_pct(l:h)
    let l:baseline_raw += l:cat_raw[l:cat]
    let l:cooled_raw += l:cat_raw[l:cat] * (l:hf / 100.0)
    let l:new_h = min([100, l:h + l:cat_heat_add[l:cat]])
    let l:ac.heat[l:cat] = l:new_h
    if l:new_h > l:max_active_heat
      let l:max_active_heat = l:new_h
    endif
  endfor
  let l:ac.last_update_at = l:now

  " Award variety multiplier (up to 150% MAX XP when using all 6 Vim control types!)
  let l:ac.variety_count = len(l:ac.recent)
  let l:var_mult = s:variety_mult_pct(l:ac.variety_count)
  let l:final_xp_f = l:cooled_raw * (l:var_mult / 100.0)
  let l:xp = float2nr(round(l:final_xp_f))
  if l:cooled_raw > 0.0 && l:xp <= 0 && l:max_active_heat < 98
    let l:xp = 1
  endif

  " Track effective efficiency percentage & cooldown status for UI feedback
  let l:unmodified_cap = min([25.0, l:ks * 1.0]) + min([40.0, l:edits * 4.0]) + min([40.0, l:ex_cmds * 4.0])
        \ + min([48.0, l:saves * 12.0]) + min([24.0, l:yanks * 3.0]) + min([10.0, l:motions / 4.0])
  if l:unmodified_cap > 0.0
    let l:ac.efficiency_pct = max([0, min([150, float2nr(round((l:final_xp_f * 100.0) / l:unmodified_cap))])])
  else
    let l:ac.efficiency_pct = l:var_mult
  endif
  let l:ac.on_cooldown = (l:max_active_heat >= 76 || (l:spam_hits > 0 && l:ac.efficiency_pct <= 30)) ? 1 : 0

  let a:state.stage_xp += l:xp
  let a:state.total_xp += l:xp
  let a:state.updated_at = l:now

  if l:ac.variety_count >= 6 && l:prev_variety < 6 && !l:ac.on_cooldown
    let a:state.last_event = 'Vim Master Combo! 6/6 controls active - MAX XP (150%)!'
    let a:state.last_event_at = l:now
  elseif l:ac.on_cooldown && l:xp == 0
    let a:state.last_event = 'Cooldown active! Vary your Vim controls for full XP.'
    let a:state.last_event_at = l:now
  endif

  if l:xp <= 0
    return 1
  endif

  if a:state.stage ==# 'egg'
    " Typing warms the Digitama and accelerates hatching
    let a:state.stage_elapsed += (l:xp * 3) / 2
    let l:req = digimon#engine#stage_requirements('egg')
    if a:state.stage_xp >= (l:req.xp * 7) / 10 || a:state.stage_elapsed >= (l:req.duration * 7) / 10
      call s:set_action(a:state, 'hatching', 3, l:now, 'The Digitama is shaking vigorously!')
    endif
    call s:maybe_evolve(a:state, l:now)
    return 1
  endif

  " Active Vim work trains an awake, healthy Digimon
  if a:state.lights_on == 1 && a:state.sick == 0
    let a:state.vim_stats.training_xp_acc += l:xp
    if a:state.vim_stats.training_xp_acc >= 45
      let l:bonus_tr = a:state.vim_stats.training_xp_acc / 45
      let a:state.vim_stats.training_xp_acc = a:state.vim_stats.training_xp_acc % 45
      let a:state.training_count += l:bonus_tr
      let a:state.total_training += l:bonus_tr
      let a:state.strength = min([4, a:state.strength + 1])
      if l:saves > 0 && !l:ac.on_cooldown
        let a:state.last_event = 'Buffer saved! Your Digimon gained Vim training XP.'
        let a:state.last_event_at = l:now
      endif
    endif

    " Show live coding reaction unless a higher-priority animation is playing
    if a:state.current_action ==# 'idle' || a:state.current_action ==# 'coding'
      call s:set_action(a:state, 'coding', 3, l:now)
    endif
  endif

  call s:maybe_evolve(a:state, l:now)
  return 1
endfunction

" Apply a queued player care action directly onto state inside the lock.
function! digimon#engine#apply_action(state, action_type, now) abort
  let l:now = a:now > 0 ? a:now : localtime()
  let l:sp = digimon#species#get(a:state.species)
  let l:stage_info = digimon#species#stage_info(a:state.stage)

  if a:action_type ==# 'reset'
    let l:new_gen = a:state.generation + 1
    let l:dex = copy(a:state.dex)
    let l:fresh = digimon#engine#new_state(a:state.profile, l:now, {'generation': l:new_gen, 'dex': l:dex})
    let l:fresh.revision = a:state.revision + 1
    let l:fresh.last_event = 'Generation ' . l:new_gen . ' Digitama arrived! Type in Vim to hatch it.'
    call filter(a:state, 0)
    call extend(a:state, l:fresh, 'force')
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  if a:state.stage ==# 'deceased'
    return {'ok': 0, 'msg': 'Your Digimon has passed on. Run :DigimonReset (or press R) for a new egg.'}
  endif

  if a:state.stage ==# 'egg'
    if a:action_type ==# 'warm' || a:action_type ==# 'train'
      let a:state.stage_xp += 5
      let a:state.total_xp += 5
      let a:state.stage_elapsed += 8
      call s:set_action(a:state, 'hatching', 3, l:now, 'You gently warmed the Digitama!')
      call s:maybe_evolve(a:state, l:now)
      return {'ok': 1, 'msg': a:state.last_event}
    endif
    return {'ok': 0, 'msg': 'The Digitama has not hatched yet! Keep typing in Vim.'}
  endif

  if a:action_type ==# 'lights'
    let a:state.lights_on = a:state.lights_on ? 0 : 1
    if a:state.lights_on == 0
      let a:state.sleepy = 0
      let a:state.current_action = 'sleeping'
      let a:state.action_until = 0
      let a:state.last_event = 'Lights off. ' . l:sp.name . ' curled up to sleep.'
    else
      let a:state.current_action = 'idle'
      let a:state.action_until = 0
      let a:state.last_event = 'Lights on! ' . l:sp.name . ' woke up refreshed.'
    endif
    let a:state.last_event_at = l:now
    call s:check_care_call(a:state, l:now, digimon#config#timing())
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  if a:state.lights_on == 0
    return {'ok': 0, 'msg': l:sp.name . ' is sleeping! Turn lights on (l) first.'}
  endif

  if a:action_type ==# 'feed_meat'
    if a:state.hunger >= 4
      let a:state.overfeed_count += 1
      let a:state.weight += 2
      call s:set_action(a:state, 'eating', 3, l:now, l:sp.name . ' is full! Overfed (+2g).')
    else
      let a:state.hunger = min([4, a:state.hunger + 1])
      let a:state.hunger_acc = 0
      let a:state.weight += 1
      call s:set_action(a:state, 'eating', 4, l:now, 'Fed meat to ' . l:sp.name . '!')
    endif
    call s:check_care_call(a:state, l:now, digimon#config#timing())
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  if a:action_type ==# 'feed_vitamin'
    let a:state.strength = min([4, a:state.strength + 1])
    let a:state.strength_acc = 0
    let a:state.energy = min([l:stage_info.max_energy, a:state.energy + 3])
    let a:state.weight += 2
    let a:state.overfeed_count += (a:state.strength >= 4 ? 1 : 0)
    " Classic V-Pet quirk: excessive vitamins can make your Digimon sick
    if a:state.overfeed_count >= 5 && a:state.sick == 0
      let a:state.sick = 1
      let a:state.sick_since = l:now
      call s:set_action(a:state, 'sick', 4, l:now, 'Too many vitamins! ' . l:sp.name . ' feels sick (h).')
    else
      call s:set_action(a:state, 'eating', 4, l:now, 'Gave vitamin to ' . l:sp.name . '! (+Strength & Energy)')
    endif
    call s:check_care_call(a:state, l:now, digimon#config#timing())
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  if a:action_type ==# 'clean'
    if a:state.poop_count <= 0
      call s:set_action(a:state, 'happy', 2, l:now, 'The room is already spotless!')
      return {'ok': 1, 'msg': a:state.last_event}
    endif
    let a:state.poop_count = 0
    let a:state.poop_acc = 0
    call s:set_action(a:state, 'cleaning', 3, l:now, 'Flushed the mess! ' . l:sp.name . ' is happy.')
    call s:check_care_call(a:state, l:now, digimon#config#timing())
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  if a:action_type ==# 'heal'
    if a:state.sick == 0
      return {'ok': 1, 'msg': l:sp.name . ' is already healthy!'}
    endif
    let a:state.sick = 0
    let a:state.sick_since = 0
    call s:set_action(a:state, 'healing', 4, l:now, 'Administered medicine! ' . l:sp.name . ' recovered.')
    call s:check_care_call(a:state, l:now, digimon#config#timing())
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  if a:action_type ==# 'train'
    if !l:stage_info.can_train
      return {'ok': 0, 'msg': l:sp.name . ' is too young to train yet!'}
    endif
    if a:state.sick == 1
      return {'ok': 0, 'msg': l:sp.name . ' is sick! Heal (h) before training.'}
    endif
    if a:state.energy < 2
      return {'ok': 0, 'msg': l:sp.name . ' is low on energy! Rest or give a vitamin (v).'}
    endif
    let a:state.energy = max([0, a:state.energy - 2])
    let a:state.weight = max([l:sp.min_weight, a:state.weight - 2])
    let a:state.strength = min([4, a:state.strength + 1])
    let a:state.training_count += 1
    let a:state.total_training += 1
    let a:state.stage_xp += 18
    let a:state.total_xp += 18
    call s:set_action(a:state, 'training', 4, l:now, l:sp.name . ' completed training! (Total: ' . a:state.training_count . ')')
    call s:check_care_call(a:state, l:now, digimon#config#timing())
    call s:maybe_evolve(a:state, l:now)
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  if a:action_type ==# 'battle'
    if !l:stage_info.can_battle
      return {'ok': 0, 'msg': l:sp.name . ' must reach Rookie stage to battle!'}
    endif
    if a:state.sick == 1
      return {'ok': 0, 'msg': l:sp.name . ' is sick! Heal (h) before battling.'}
    endif
    if a:state.energy < 4
      return {'ok': 0, 'msg': 'Not enough energy to battle (need 4 EN).'}
    endif

    let a:state.energy = max([0, a:state.energy - 4])
    let a:state.weight = max([l:sp.min_weight, a:state.weight - 3])

    let l:seed = l:now + a:state.revision * 31 + a:state.total_xp
    let l:opp_id = digimon#species#opponent_for_stage(a:state.stage, l:seed)
    let l:opp = digimon#species#get(l:opp_id)

    " Deterministic battle roll stored in state so all Vim sessions see the exact same outcome
    let l:my_power = l:sp.power + a:state.strength * 4 + min([25, a:state.training_count])
    let l:opp_power = l:opp.power + 10
    let l:roll = (abs(l:seed * 17 + 13) % 30) - 12
    let l:won = (l:my_power + l:roll) >= l:opp_power

    if l:won
      let a:state.battles_won += 1
      let a:state.stage_xp += 30
      let a:state.total_xp += 30
      let a:state.strength = min([4, a:state.strength + 1])
      call s:set_action(a:state, 'battling', 5, l:now, 'Victory vs ' . l:opp.name . '! (+30 XP)')
    else
      let a:state.battles_lost += 1
      let a:state.stage_xp += 10
      let a:state.total_xp += 10
      if (abs(l:seed) % 3) == 0
        let a:state.sick = 1
        let a:state.sick_since = l:now
        let a:state.injuries += 1
        call s:set_action(a:state, 'sick', 5, l:now, 'Defeated by ' . l:opp.name . ' and injured! Press h to heal.')
      else
        call s:set_action(a:state, 'battling', 5, l:now, 'Defeated by ' . l:opp.name . '... Train harder!')
      endif
    endif
    call s:check_care_call(a:state, l:now, digimon#config#timing())
    call s:maybe_evolve(a:state, l:now)
    return {'ok': 1, 'msg': a:state.last_event}
  endif

  return {'ok': 0, 'msg': 'Unknown action: ' . a:action_type}
endfunction
