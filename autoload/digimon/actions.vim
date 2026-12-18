" autoload/digimon/actions.vim - Player care commands and interactive status/profile helpers
if exists('g:loaded_digimon_actions')
  finish
endif
let g:loaded_digimon_actions = 1

function! s:notify(msg, is_error) abort
  if !digimon#config#get('notify_events') && !a:is_error
    return
  endif
  if a:is_error
    echohl WarningMsg
    echomsg '[Digivim] ' . a:msg
    echohl None
  else
    echomsg '[Digivim] ' . a:msg
  endif
endfunction

function! digimon#actions#perform(action_type) abort
  let l:res = digimon#state#apply_action(a:action_type)
  call digimon#window#render()
  if !empty(get(l:res, 'msg', ''))
    call s:notify(l:res.msg, !get(l:res, 'ok', 1))
  endif
  return l:res
endfunction

function! digimon#actions#feed(...) abort
  let l:kind = a:0 > 0 && !empty(a:1) ? tolower(a:1) : 'meat'
  if l:kind ==# 'vitamin' || l:kind ==# 'protein' || l:kind ==# 'pill' || l:kind ==# 'v'
    return digimon#actions#perform('feed_vitamin')
  endif
  return digimon#actions#perform('feed_meat')
endfunction

function! digimon#actions#train() abort
  return digimon#actions#perform('train')
endfunction

function! digimon#actions#clean() abort
  return digimon#actions#perform('clean')
endfunction

function! digimon#actions#heal() abort
  return digimon#actions#perform('heal')
endfunction

function! digimon#actions#lights() abort
  return digimon#actions#perform('lights')
endfunction

function! digimon#actions#battle() abort
  return digimon#actions#perform('battle')
endfunction

function! digimon#actions#reset(...) abort
  let l:force = a:0 > 0 && a:1
  if !l:force
    let l:choice = confirm('Hatch a brand new Digitama on profile "' . digimon#config#get_profile() . '"? (Dex & generation are kept)', "&Yes\n&No", 2)
    if l:choice != 1
      call s:notify('Reset cancelled.', 0)
      return {'ok': 0, 'msg': 'Reset cancelled.'}
    endif
  endif
  return digimon#actions#perform('reset')
endfunction

function! digimon#actions#profile(...) abort
  if a:0 == 0 || empty(trim(a:1))
    let l:cur = digimon#config#get_profile()
    let l:all = digimon#config#list_profiles()
    echo '[Digivim] Active profile: ' . l:cur . ' (stored at ' . digimon#config#state_file() . ')'
    echo '[Digivim] Available profiles: ' . join(l:all, ', ')
    return l:cur
  endif
  let l:target = digimon#config#sanitize_profile(a:1)
  call digimon#state#switch_profile(l:target)
  call digimon#window#render()
  call s:notify('Switched to profile "' . l:target . '"', 0)
  return l:target
endfunction

function! digimon#actions#profile_prompt() abort
  let l:all = digimon#config#list_profiles()
  let l:cur = digimon#config#get_profile()
  let l:name = input('[Digivim] Profile (' . join(l:all, ', ') . ') [' . l:cur . ']: ')
  if empty(trim(l:name))
    return l:cur
  endif
  return digimon#actions#profile(l:name)
endfunction

function! digimon#actions#status() abort
  let l:st = digimon#state#refresh()
  let l:sp = digimon#species#get(l:st.species)
  let l:stage_info = digimon#species#stage_info(l:st.stage)
  let l:battles = l:st.battles_won + l:st.battles_lost
  let l:winrate = l:battles > 0 ? (100 * l:st.battles_won) / l:battles : 0
  let l:prog = digimon#engine#evolution_progress(l:st)
  let l:dex_total = len(digimon#species#all_discoverable())

  echohl Title
  echo '=== Digivim Status [' . l:st.profile . '] ==='
  echohl None
  echo 'Digimon:  ' . l:sp.name . ' (' . l:stage_info.label . ', ' . l:sp.attribute . ') | Gen ' . l:st.generation
  echo 'About:    ' . l:sp.desc
  echo 'Vitals:   Hunger ' . l:st.hunger . '/4 | Strength ' . l:st.strength . '/4 | Energy ' . l:st.energy . '/' . l:stage_info.max_energy . ' | Weight ' . l:st.weight . 'g'
  echo 'Progress: Age ' . digimon#engine#age_days(l:st) . 'd | Stage XP ' . l:st.stage_xp . ' (' . l:prog . '%) | Care Mistakes ' . l:st.care_mistakes
  echo 'Record:   Trainings ' . l:st.training_count . ' (total ' . l:st.total_training . ') | Battles ' . l:st.battles_won . 'W-' . l:st.battles_lost . 'L (' . l:winrate . '%)'
  let l:ac = get(l:st, 'activity_ctrl', {})
  let l:eff = get(l:ac, 'efficiency_pct', 100)
  let l:var = get(l:ac, 'variety_count', 0)
  let l:cd_note = get(l:ac, 'on_cooldown', 0) ? ' [COOLDOWN - vary Vim controls!]' : (l:var >= 6 ? ' [MAX XP COMBO!]' : '')
  echo 'Vim Work: Keys ' . l:st.vim_stats.keystrokes . ' | Edits ' . l:st.vim_stats.edits . ' | Ex ' . l:st.vim_stats.ex_cmds . ' | Saves ' . l:st.vim_stats.saves . ' | Yanks ' . l:st.vim_stats.yanks . ' | Motions ' . l:st.vim_stats.motions
  echo 'XP Rate:  ' . l:eff . '% (' . l:var . '/6 Vim controls active)' . l:cd_note
  echo 'Dex:      ' . len(l:st.dex) . '/' . l:dex_total . ' discovered' . (empty(l:st.dex) ? '' : ' (' . join(l:st.dex, ', ') . ')')
  echo 'State:    ' . digimon#config#state_file()
endfunction
