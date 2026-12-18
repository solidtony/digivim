" autoload/digimon/tracker.vim - Vim typing & control hooks with anti-spam cooldown detection
if exists('g:loaded_digimon_tracker')
  finish
endif
let g:loaded_digimon_tracker = 1

let s:last_cursor = [0, 0, 0]
let s:last_insert_tick = -1
let s:last_token = ''
let s:token_streaks = {}

function! s:is_digimon_buf() abort
  return getbufvar('%', 'digimon_buffer', 0) == 1
endfunction

function! digimon#tracker#reset_spam_state() abort
  let s:last_token = ''
  let s:token_streaks = {}
endfunction

" Compute diminishing efficiency (100 -> 60 -> 30 -> 10 -> 0) when spamming the same key/control
" within g:digimon_spam_cooldown seconds.
function! digimon#tracker#eval_token(token, ...) abort
  let l:now = a:0 > 0 && a:1 > 0 ? a:1 : localtime()
  let l:cooldown = max([3, digimon#config#get('spam_cooldown')])
  let l:entry = get(s:token_streaks, a:token, {'streak': 0, 'last_at': 0})

  let l:dt = l:now - l:entry.last_at
  if l:entry.last_at == 0 || l:dt >= l:cooldown
    let l:streak = 1
  elseif a:token ==# s:last_token
    " Consecutive repeat of the exact same key/control
    let l:streak = l:entry.streak + 1
  else
    " Returned to a recently used token after doing something else: decay streak by elapsed time
    let l:decayed = l:entry.streak - max([1, (l:dt * 3) / l:cooldown])
    let l:streak = max([1, l:decayed + 1])
  endif

  let s:token_streaks[a:token] = {'streak': l:streak, 'last_at': l:now}
  let s:last_token = a:token

  " Keep map tiny
  if len(s:token_streaks) > 64
    for l:k in keys(s:token_streaks)
      if (l:now - s:token_streaks[l:k].last_at) >= l:cooldown
        call remove(s:token_streaks, l:k)
      endif
    endfor
  endif

  if l:streak <= 2
    let l:eff = 100
  elseif l:streak <= 4
    let l:eff = 60
  elseif l:streak <= 7
    let l:eff = 30
  elseif l:streak <= 11
    let l:eff = 10
  else
    let l:eff = 0
  endif

  return {'eff': l:eff, 'streak': l:streak, 'is_spam': l:eff < 100 ? 1 : 0}
endfunction

function! digimon#tracker#record_token(kind, token, count, ...) abort
  let l:now = a:0 > 0 && a:1 > 0 ? a:1 : localtime()
  let l:res = digimon#tracker#eval_token(a:token, l:now)
  call digimon#state#record_vim_activity(a:kind, a:count, l:res.eff, l:res.is_spam)
  return l:res
endfunction

function! digimon#tracker#on_insert_char() abort
  if s:is_digimon_buf()
    return
  endif
  let s:last_insert_tick = b:changedtick
  let l:ch = exists('v:char') ? v:char : ''
  call digimon#tracker#record_token('keystrokes', 'char:' . l:ch, 1)
endfunction

function! digimon#tracker#on_text_changed_i() abort
  if s:is_digimon_buf()
    return
  endif
  if b:changedtick != s:last_insert_tick
    call digimon#tracker#record_token('keystrokes', 'ins:edit', 1)
  endif
endfunction

function! digimon#tracker#on_text_changed() abort
  if s:is_digimon_buf()
    return
  endif
  call digimon#tracker#record_token('edits', 'edit:normal', 1)
endfunction

function! digimon#tracker#on_yank() abort
  if s:is_digimon_buf()
    return
  endif
  let l:op = exists('v:event') ? get(v:event, 'operator', 'y') : 'y'
  call digimon#tracker#record_token('yanks', 'op:' . l:op, 1)
endfunction

function! digimon#tracker#on_save() abort
  if s:is_digimon_buf()
    return
  endif
  call digimon#tracker#record_token('saves', 'save', 1)
  try
    call digimon#state#flush()
    if digimon#window#is_open()
      call digimon#window#render()
    endif
  catch
  endtry
endfunction

function! digimon#tracker#on_cmdline_leave() abort
  if s:is_digimon_buf()
    return
  endif
  let l:cmd = getcmdline()
  if !empty(l:cmd) && l:cmd !~? '^\s*digimon'
    let l:verb = matchstr(l:cmd, '^\s*\zs\a\+')
    if empty(l:verb)
      let l:verb = 'ex'
    endif
    call digimon#tracker#record_token('ex_cmds', 'ex:' . tolower(l:verb), 1)
  endif
endfunction

function! digimon#tracker#on_cursor_moved() abort
  if s:is_digimon_buf()
    return
  endif
  let l:bnr = bufnr('%')
  let l:ln = line('.')
  let l:col = col('.')
  let l:pos = [l:bnr, l:ln, l:col]
  if l:pos == s:last_cursor
    return
  endif

  let l:tok = 'motion:jump'
  if l:bnr == s:last_cursor[0] && s:last_cursor[1] > 0
    let l:dl = l:ln - s:last_cursor[1]
    let l:dc = l:col - s:last_cursor[2]
    if l:dl == 1 && l:dc == 0
      let l:tok = 'motion:down'
    elseif l:dl == -1 && l:dc == 0
      let l:tok = 'motion:up'
    elseif l:dl == 0 && l:dc == 1
      let l:tok = 'motion:right'
    elseif l:dl == 0 && l:dc == -1
      let l:tok = 'motion:left'
    elseif l:dl == 0 && abs(l:dc) > 1
      let l:tok = 'motion:word'
    else
      let l:tok = 'motion:jump'
    endif
  endif

  let s:last_cursor = l:pos
  call digimon#tracker#record_token('motions', l:tok, 1)
endfunction

function! digimon#tracker#on_win_enter() abort
  if s:is_digimon_buf()
    call digimon#window#on_enter()
    return
  endif
  call digimon#tracker#record_token('motions', 'motion:win', 2)
endfunction

function! digimon#tracker#on_focus_gained() abort
  try
    call digimon#state#sync(0)
    if digimon#window#is_open()
      call digimon#window#render()
    endif
  catch
  endtry
endfunction

function! digimon#tracker#on_focus_lost() abort
  try
    call digimon#state#flush()
  catch
  endtry
endfunction

function! digimon#tracker#on_vim_leave() abort
  try
    call digimon#state#stop_timer()
    call digimon#state#flush()
  catch
  endtry
endfunction
