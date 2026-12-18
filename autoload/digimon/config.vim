" autoload/digimon/config.vim - Configuration and profile path management
if exists('g:loaded_digimon_config')
  finish
endif
let g:loaded_digimon_config = 1

let s:active_profile = ''

function! digimon#config#defaults() abort
  return {
        \ 'profile': 'default',
        \ 'data_dir': '',
        \ 'auto_open': 0,
        \ 'window_position': 'botright vsplit',
        \ 'window_width': 38,
        \ 'window_height': 23,
        \ 'winfixsize': 0,
        \ 'auto_close_last_win': 1,
        \ 'sync_interval_ms': 750,
        \ 'time_scale': 'session',
        \ 'offline_decay': 'gentle',
        \ 'spam_cooldown': 15,
        \ 'variety_window': 90,
        \ 'renderer': 'bitmap',
        \ 'image_scale': 5,
        \ 'use_unicode': 1,
        \ 'notify_events': 1,
        \ }
endfunction

function! digimon#config#get(key) abort
  let l:defaults = digimon#config#defaults()
  let l:gname = 'digimon_' . a:key
  if exists('g:' . l:gname)
    return g:[l:gname]
  endif
  return get(l:defaults, a:key, 0)
endfunction

function! digimon#config#sanitize_profile(name) abort
  let l:raw = type(a:name) == v:t_string ? trim(a:name) : trim(string(a:name))
  let l:clean = substitute(l:raw, '[^A-Za-z0-9._-]', '_', 'g')
  let l:clean = substitute(l:clean, '^\.\+', '', '')
  if empty(l:clean)
    return 'default'
  endif
  return l:clean
endfunction

function! digimon#config#get_profile() abort
  if !empty(s:active_profile)
    return s:active_profile
  endif
  if !empty($DIGIMON_PROFILE)
    let s:active_profile = digimon#config#sanitize_profile($DIGIMON_PROFILE)
    return s:active_profile
  endif
  let l:configured = digimon#config#get('profile')
  if type(l:configured) == v:t_string && !empty(trim(l:configured))
    let s:active_profile = digimon#config#sanitize_profile(l:configured)
  else
    let s:active_profile = 'default'
  endif
  return s:active_profile
endfunction

function! digimon#config#set_profile(name) abort
  let s:active_profile = digimon#config#sanitize_profile(a:name)
  return s:active_profile
endfunction

function! digimon#config#data_dir() abort
  let l:custom = digimon#config#get('data_dir')
  if type(l:custom) == v:t_string && !empty(trim(l:custom))
    return expand(l:custom)
  endif
  if !empty($XDG_DATA_HOME)
    return expand($XDG_DATA_HOME) . '/digivim'
  endif
  if has('win32') || has('win64')
    if !empty($APPDATA)
      return substitute($APPDATA, '\\', '/', 'g') . '/digivim'
    endif
    return expand('~/vimfiles/digivim')
  endif
  return expand('~/.local/share/digivim')
endfunction

function! digimon#config#profiles_dir() abort
  return digimon#config#data_dir() . '/profiles'
endfunction

function! digimon#config#profile_dir(...) abort
  let l:profile = a:0 > 0 && !empty(a:1) ? digimon#config#sanitize_profile(a:1) : digimon#config#get_profile()
  return digimon#config#profiles_dir() . '/' . l:profile
endfunction

function! digimon#config#state_file(...) abort
  let l:profile = a:0 > 0 ? a:1 : ''
  return digimon#config#profile_dir(l:profile) . '/state.json'
endfunction

function! digimon#config#lock_dir(...) abort
  let l:profile = a:0 > 0 ? a:1 : ''
  return digimon#config#profile_dir(l:profile) . '/state.lock'
endfunction

function! digimon#config#ensure_profile_dir(...) abort
  let l:profile = a:0 > 0 ? a:1 : ''
  let l:dir = digimon#config#profile_dir(l:profile)
  if !isdirectory(l:dir)
    let l:tries = 0
    while !isdirectory(l:dir) && l:tries < 5
      try
        call mkdir(l:dir, 'p', 0700)
      catch /^Vim\%((\a\+)\)\=:E739/
        " Another Vim session created a parent directory concurrently; retry if needed
        if !isdirectory(l:dir)
          sleep 5m
        endif
      endtry
      let l:tries += 1
    endwhile
  endif
  return l:dir
endfunction

function! digimon#config#list_profiles() abort
  let l:dir = digimon#config#profiles_dir()
  let l:profiles = []
  if isdirectory(l:dir)
    for l:entry in readdir(l:dir)
      if isdirectory(l:dir . '/' . l:entry)
        call add(l:profiles, l:entry)
      endif
    endfor
  endif
  let l:current = digimon#config#get_profile()
  if index(l:profiles, l:current) < 0
    call add(l:profiles, l:current)
  endif
  call sort(l:profiles)
  return l:profiles
endfunction

" Returns timing parameters in seconds based on g:digimon_time_scale.
" Presets:
"   'fast'     - Great for quick demos/testing (full lifecycle in ~10 minutes)
"   'session'  - Default: tailored for daily Vim coding sessions
"   'realtime' - Classic 1997 V-Pet multi-day pacing
"   or a numeric multiplier applied to 'session' (>1 = faster, <1 = slower)
function! digimon#config#timing() abort
  let l:scale = digimon#config#get('time_scale')
  let l:base = {
        \ 'egg_duration': 90,
        \ 'egg_xp': 40,
        \ 'baby1_duration': 420,
        \ 'baby1_xp': 120,
        \ 'baby2_duration': 1500,
        \ 'baby2_xp': 320,
        \ 'rookie_duration': 5400,
        \ 'rookie_xp': 900,
        \ 'champion_duration': 10800,
        \ 'champion_xp': 1800,
        \ 'hunger_interval': 900,
        \ 'strength_interval': 1200,
        \ 'poop_interval': 1500,
        \ 'energy_regen_interval': 300,
        \ 'care_mistake_grace': 480,
        \ 'age_day_seconds': 7200,
        \ 'sleep_cycle': 3600,
        \ }

  if type(l:scale) == v:t_string
    if l:scale ==# 'fast'
      return {
            \ 'egg_duration': 20,
            \ 'egg_xp': 15,
            \ 'baby1_duration': 45,
            \ 'baby1_xp': 30,
            \ 'baby2_duration': 90,
            \ 'baby2_xp': 60,
            \ 'rookie_duration': 180,
            \ 'rookie_xp': 120,
            \ 'champion_duration': 300,
            \ 'champion_xp': 220,
            \ 'hunger_interval': 45,
            \ 'strength_interval': 60,
            \ 'poop_interval': 75,
            \ 'energy_regen_interval': 20,
            \ 'care_mistake_grace': 40,
            \ 'age_day_seconds': 120,
            \ 'sleep_cycle': 240,
            \ }
    elseif l:scale ==# 'realtime'
      return {
            \ 'egg_duration': 300,
            \ 'egg_xp': 50,
            \ 'baby1_duration': 3600,
            \ 'baby1_xp': 150,
            \ 'baby2_duration': 21600,
            \ 'baby2_xp': 500,
            \ 'rookie_duration': 86400,
            \ 'rookie_xp': 1500,
            \ 'champion_duration': 172800,
            \ 'champion_xp': 3000,
            \ 'hunger_interval': 3600,
            \ 'strength_interval': 4800,
            \ 'poop_interval': 5400,
            \ 'energy_regen_interval': 900,
            \ 'care_mistake_grace': 1200,
            \ 'age_day_seconds': 86400,
            \ 'sleep_cycle': 28800,
            \ }
    endif
    return l:base
  endif

  " Numeric speed multiplier
  let l:mult = str2float(string(l:scale))
  if l:mult <= 0.0
    let l:mult = 1.0
  endif
  let l:out = {}
  for [l:k, l:v] in items(l:base)
    if l:k =~# '_xp$'
      let l:out[l:k] = max([5, float2nr(round(l:v / l:mult))])
    else
      let l:out[l:k] = max([5, float2nr(round(l:v / l:mult))])
    endif
  endfor
  return l:out
endfunction
