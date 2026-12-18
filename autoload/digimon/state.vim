" autoload/digimon/state.vim - Atomic persistence, profile storage, and multi-session sync
if exists('g:loaded_digimon_state')
  finish
endif
let g:loaded_digimon_state = 1

let s:cached_state = {}
let s:pending = {
      \ 'keystrokes': 0,
      \ 'typing_eff': 0,
      \ 'commands': 0,
      \ 'edits': 0,
      \ 'edits_eff': 0,
      \ 'ex_cmds': 0,
      \ 'ex_cmds_eff': 0,
      \ 'saves': 0,
      \ 'saves_eff': 0,
      \ 'yanks': 0,
      \ 'yanks_eff': 0,
      \ 'motions': 0,
      \ 'motions_eff': 0,
      \ 'spam_hits': 0,
      \ }
let s:sync_timer = -1
let s:write_seq = 0
let s:last_loaded_mtime = -1

function! s:reset_pending() abort
  let s:pending = {
        \ 'keystrokes': 0,
        \ 'typing_eff': 0,
        \ 'commands': 0,
        \ 'edits': 0,
        \ 'edits_eff': 0,
        \ 'ex_cmds': 0,
        \ 'ex_cmds_eff': 0,
        \ 'saves': 0,
        \ 'saves_eff': 0,
        \ 'yanks': 0,
        \ 'yanks_eff': 0,
        \ 'motions': 0,
        \ 'motions_eff': 0,
        \ 'spam_hits': 0,
        \ }
endfunction

function! s:has_pending() abort
  return s:pending.keystrokes > 0
        \ || s:pending.commands > 0
        \ || s:pending.edits > 0
        \ || s:pending.ex_cmds > 0
        \ || s:pending.saves > 0
        \ || s:pending.yanks > 0
        \ || s:pending.motions > 0
endfunction

function! digimon#state#record_vim_activity(kind, count, ...) abort
  let l:eff_pct = a:0 > 0 ? max([0, min([100, a:1])]) : 100
  let l:is_spam = a:0 > 1 ? a:2 : 0
  if a:count <= 0
    return
  endif

  let l:eff_map = {
        \ 'keystrokes': 'typing_eff',
        \ 'edits': 'edits_eff',
        \ 'ex_cmds': 'ex_cmds_eff',
        \ 'saves': 'saves_eff',
        \ 'yanks': 'yanks_eff',
        \ 'motions': 'motions_eff',
        \ }

  if a:kind ==# 'commands'
    let s:pending.edits += a:count
    let s:pending.edits_eff += a:count * l:eff_pct
  elseif has_key(s:pending, a:kind)
    let s:pending[a:kind] += a:count
    if has_key(l:eff_map, a:kind)
      let s:pending[l:eff_map[a:kind]] += a:count * l:eff_pct
    endif
  endif

  if l:is_spam
    let s:pending.spam_hits += a:count
  endif
endfunction

function! digimon#state#pending() abort
  return copy(s:pending)
endfunction

function! s:acquire_lock(lock_dir) abort
  let l:attempts = 0
  while l:attempts < 20
    try
      call mkdir(a:lock_dir, '', 0700)
      return 1
    catch /^Vim\%((\a\+)\)\=:E739/
      " Lock already held by another Vim session; check if stale (> 3s old)
      let l:mtime = getftime(a:lock_dir)
      if l:mtime > 0 && (localtime() - l:mtime) > 3
        silent! call delete(a:lock_dir, 'rf')
      else
        sleep 15m
      endif
    catch
      return 0
    endtry
    let l:attempts += 1
  endwhile
  return 0
endfunction

function! s:release_lock(lock_dir) abort
  silent! call delete(a:lock_dir, 'rf')
endfunction

function! s:read_state_file(path, profile, now) abort
  if !filereadable(a:path)
    return {'exists': 0, 'state': digimon#engine#new_state(a:profile, a:now)}
  endif
  try
    let l:lines = readfile(a:path)
    if empty(l:lines)
      return {'exists': 0, 'state': digimon#engine#new_state(a:profile, a:now)}
    endif
    let l:decoded = json_decode(join(l:lines, "\n"))
    if type(l:decoded) != v:t_dict
      return {'exists': 0, 'state': digimon#engine#new_state(a:profile, a:now)}
    endif
    return {'exists': 1, 'state': digimon#engine#normalize(l:decoded, a:profile, a:now)}
  catch
    return {'exists': 0, 'state': digimon#engine#new_state(a:profile, a:now)}
  endtry
endfunction

function! s:write_state_atomic(path, state) abort
  let s:write_seq += 1
  let l:tmp = a:path . '.tmp.' . getpid() . '.' . s:write_seq
  let l:json = json_encode(a:state)
  call writefile([l:json], l:tmp)
  if rename(l:tmp, a:path) != 0
    " Fallback if rename fails on unusual filesystems
    call writefile([l:json], a:path)
    silent! call delete(l:tmp)
  endif
endfunction

" Run a transactional read-modify-write under the profile lock.
function! s:transact(opts) abort
  let l:profile = digimon#config#get_profile()
  call digimon#config#ensure_profile_dir(l:profile)
  let l:path = digimon#config#state_file(l:profile)
  let l:lock_dir = digimon#config#lock_dir(l:profile)
  let l:now = get(a:opts, 'now', localtime())
  let l:action_type = get(a:opts, 'action', '')
  let l:force_write = get(a:opts, 'force_write', 0)

  if !s:acquire_lock(l:lock_dir)
    " Could not lock quickly; return latest readable state without losing pending deltas
    let l:read = s:read_state_file(l:path, l:profile, l:now)
    let s:cached_state = l:read.state
    return {'state': s:cached_state, 'result': {'ok': 0, 'msg': 'Busy syncing with another Vim session; try again.'}}
  endif

  let l:action_res = {'ok': 1, 'msg': ''}
  try
    let l:read = s:read_state_file(l:path, l:profile, l:now)
    let l:st = l:read.state
    let l:dirty = !l:read.exists || l:force_write

    if digimon#engine#tick(l:st, l:now)
      let l:dirty = 1
    endif

    if s:has_pending()
      let l:deltas = copy(s:pending)
      call s:reset_pending()
      if digimon#engine#apply_vim_activity(l:st, l:deltas, l:now)
        let l:dirty = 1
      endif
    endif

    if !empty(l:action_type)
      let l:action_res = digimon#engine#apply_action(l:st, l:action_type, l:now)
      if get(l:action_res, 'ok', 0)
        let l:dirty = 1
      endif
    endif

    if l:dirty
      let l:st.revision = get(l:st, 'revision', 0) + 1
      let l:st.updated_at = l:now
      call s:write_state_atomic(l:path, l:st)
    endif

    let s:cached_state = l:st
    let s:last_loaded_mtime = getftime(l:path)
  finally
    call s:release_lock(l:lock_dir)
  endtry

  return {'state': s:cached_state, 'result': l:action_res}
endfunction

" Fast read + conditional locked write when pending deltas exist or clock needs ticking.
function! digimon#state#sync(...) abort
  let l:force = a:0 > 0 ? a:1 : 0
  let l:now = a:0 > 1 && a:2 > 0 ? a:2 : localtime()
  let l:profile = digimon#config#get_profile()
  let l:path = digimon#config#state_file(l:profile)

  if l:force || s:has_pending() || !filereadable(l:path)
    return s:transact({'now': l:now, 'force_write': !filereadable(l:path)}).state
  endif

  " Read latest state atomically without locking first
  let l:read = s:read_state_file(l:path, l:profile, l:now)
  let l:st = l:read.state
  let s:cached_state = l:st
  let s:last_loaded_mtime = getftime(l:path)

  let l:action_expired = (l:st.current_action !=# 'idle' && l:st.current_action !=# 'dead'
        \ && l:st.action_until > 0 && l:now >= l:st.action_until)
  let l:needs_tick = (l:now - l:st.last_tick_at) >= 1

  if l:needs_tick || l:action_expired
    return s:transact({'now': l:now}).state
  endif

  return s:cached_state
endfunction

function! digimon#state#refresh() abort
  return digimon#state#sync(0)
endfunction

function! digimon#state#get() abort
  if empty(s:cached_state) || get(s:cached_state, 'profile', '') !=# digimon#config#get_profile()
    return digimon#state#sync(0)
  endif
  return s:cached_state
endfunction

function! digimon#state#apply_action(action_type, ...) abort
  let l:now = a:0 > 0 && a:1 > 0 ? a:1 : localtime()
  let l:tx = s:transact({'action': a:action_type, 'now': l:now})
  return l:tx.result
endfunction

function! digimon#state#flush(...) abort
  let l:now = a:0 > 0 && a:1 > 0 ? a:1 : localtime()
  if s:has_pending() || empty(s:cached_state)
    return s:transact({'now': l:now}).state
  endif
  return s:cached_state
endfunction

function! digimon#state#switch_profile(new_profile) abort
  " Flush pending work to current profile before switching
  if !empty(s:cached_state) && s:has_pending()
    call digimon#state#flush()
  endif
  call digimon#config#set_profile(a:new_profile)
  let s:cached_state = {}
  let s:last_loaded_mtime = -1
  return digimon#state#sync(1)
endfunction

function! s:on_sync_timer(timer_id) abort
  try
    call digimon#state#sync(0)
    if digimon#window#is_open()
      call digimon#window#render()
    endif
  catch
    " Never interrupt the user's editing session from a background timer
  endtry
endfunction

function! digimon#state#start_timer() abort
  if !has('timers')
    return
  endif
  if s:sync_timer != -1
    return
  endif
  let l:interval = max([250, digimon#config#get('sync_interval_ms')])
  let s:sync_timer = timer_start(l:interval, function('s:on_sync_timer'), {'repeat': -1})
endfunction

function! digimon#state#stop_timer() abort
  if s:sync_timer != -1
    silent! call timer_stop(s:sync_timer)
    let s:sync_timer = -1
  endif
endfunction
