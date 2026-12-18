" autoload/digimon/window.vim - Real Vim window management & 32x16 V-Pet LCD renderer
if exists('g:loaded_digimon_window')
  finish
endif
let g:loaded_digimon_window = 1

let s:bufnr = -1
let s:show_help = 0
let s:image_popup = -1
let s:BUF_NAME = '__Digimon__'

function! digimon#window#bufnr() abort
  if s:bufnr != -1 && bufexists(s:bufnr)
    return s:bufnr
  endif
  let l:existing = bufnr('^' . s:BUF_NAME . '$')
  if l:existing != -1
    let s:bufnr = l:existing
    return s:bufnr
  endif
  return -1
endfunction

function! digimon#window#winid() abort
  let l:bnr = digimon#window#bufnr()
  if l:bnr == -1
    return -1
  endif
  let l:cur = bufwinid(l:bnr)
  if l:cur != -1
    return l:cur
  endif
  let l:wins = win_findbuf(l:bnr)
  return empty(l:wins) ? -1 : l:wins[0]
endfunction

function! digimon#window#is_open() abort
  return digimon#window#winid() != -1
endfunction

function! digimon#window#uses_image_backend() abort
  let l:mode = digimon#config#get('renderer')
  if l:mode !=# 'image'
    return 0
  endif
  if !has('image_popup') || !exists('*popup_create')
    return 0
  endif
  return exists('v:imagebackend') && !empty(v:imagebackend)
endfunction

function! s:hide_image_popup() abort
  if s:image_popup != -1 && exists('*popup_close')
    silent! call popup_close(s:image_popup)
    let s:image_popup = -1
  endif
endfunction

function! s:update_image_popup(wid, lcd, width, height, arena_top_row, arena_left_col) abort
  if !digimon#window#uses_image_backend() || s:show_help || a:wid == -1
    call s:hide_image_popup()
    return
  endif
  " Only show image popup when the Digimon window is visible in the current tabpage
  if win_id2win(a:wid) <= 0 || a:width < 34 || a:height < 14
    call s:hide_image_popup()
    return
  endif

  try
    let l:pos = win_screenpos(a:wid)
    if empty(l:pos) || l:pos[0] <= 0
      call s:hide_image_popup()
      return
    endif
    let l:screen_line = l:pos[0] + a:arena_top_row
    let l:screen_col = l:pos[1] + a:arena_left_col
    let l:scale = digimon#config#get('image_scale')
    let l:img = digimon#sprites#to_rgb_blob(a:lcd, l:scale)
    let l:opts = {
          \ 'line': l:screen_line,
          \ 'col': l:screen_col,
          \ 'border': [0, 0, 0, 0],
          \ 'padding': [0, 0, 0, 0],
          \ 'scrollbar': 0,
          \ 'highlight': 'Normal',
          \ 'maxwidth': 32,
          \ 'maxheight': 8,
          \ 'zindex': 20,
          \ 'image': l:img,
          \ }

    if s:image_popup == -1 || empty(popup_getpos(s:image_popup))
      let s:image_popup = popup_create('', l:opts)
    else
      call popup_setoptions(s:image_popup, l:opts)
    endif
  catch
    call s:hide_image_popup()
  endtry
endfunction

function! s:setup_buffer(bnr) abort
  call setbufvar(a:bnr, 'digimon_buffer', 1)
  call setbufvar(a:bnr, '&buftype', 'nofile')
  call setbufvar(a:bnr, '&bufhidden', 'hide')
  call setbufvar(a:bnr, '&swapfile', 0)
  call setbufvar(a:bnr, '&buflisted', 0)
  call setbufvar(a:bnr, '&modifiable', 0)
  call setbufvar(a:bnr, '&filetype', 'digimon')
endfunction

function! s:setup_window_options() abort
  setlocal nonumber norelativenumber nowrap nolist
  setlocal signcolumn=no foldcolumn=0 colorcolumn=
  setlocal nocursorline nocursorcolumn nospell
  if digimon#config#get('winfixsize')
    setlocal winfixwidth winfixheight
  else
    setlocal nowinfixwidth nowinfixheight
  endif
  setlocal statusline=%!digimon#window#statusline()
endfunction

function! s:setup_keymaps() abort
  nnoremap <silent> <buffer> f :call digimon#actions#feed('meat')<CR>
  nnoremap <silent> <buffer> v :call digimon#actions#feed('vitamin')<CR>
  nnoremap <silent> <buffer> t :call digimon#actions#train()<CR>
  nnoremap <silent> <buffer> c :call digimon#actions#clean()<CR>
  nnoremap <silent> <buffer> h :call digimon#actions#heal()<CR>
  nnoremap <silent> <buffer> l :call digimon#actions#lights()<CR>
  nnoremap <silent> <buffer> b :call digimon#actions#battle()<CR>
  nnoremap <silent> <buffer> p :call digimon#actions#profile_prompt()<CR>
  nnoremap <silent> <buffer> i :call digimon#actions#status()<CR>
  nnoremap <silent> <buffer> R :call digimon#actions#reset(0)<CR>
  nnoremap <silent> <buffer> r :call digimon#window#force_refresh()<CR>
  nnoremap <silent> <buffer> ? :call digimon#window#toggle_help()<CR>
  nnoremap <silent> <buffer> q :call digimon#window#close()<CR>
endfunction

function! s:setup_syntax() abort
  if !has('syntax')
    return
  endif
  syntax clear
  syntax match DigimonBorder /[┌┐└┘─│├┤]/
  syntax match DigimonBorder /^[+-]\{4,\}+$/
  syntax match DigimonPixel /[▀▄█⠀-⣿]\+/
  syntax match DigimonTitle /\[DIGIVIM:[^\]]\+\]/
  syntax match DigimonAlert /\[!\]\s*CALL/
  syntax match DigimonAlert /\<SICK\>/
  syntax match DigimonAlert /\<CD!\>/
  syntax match DigimonBarFull /\<MAX\s*150%\>/
  syntax match DigimonHeartFull /[♥]/
  syntax match DigimonHeartEmpty /[♡]/
  syntax match DigimonBarFull /\%(Energy:\s\+\|Evo XP:\s\+\[\?\)\@<=█\+/
  syntax match DigimonBarEmpty /[░]/
  syntax match DigimonAction /\<\(CODING\|EATING\|TRAINING\|SLEEPING\|BATTLING\|DIGIVOLVE!\|HATCHING\|HEALING\|CLEANING\|HAPPY\|R\.I\.P\.\)\>/
  syntax match DigimonKey /\[[a-zA-Z?]\]/

  highlight default link DigimonBorder Comment
  highlight default link DigimonPixel Normal
  highlight default link DigimonTitle Title
  highlight default link DigimonAlert ErrorMsg
  highlight default link DigimonHeartFull WarningMsg
  highlight default link DigimonHeartEmpty Comment
  highlight default link DigimonBarFull String
  highlight default link DigimonBarEmpty Comment
  highlight default link DigimonAction Special
  highlight default link DigimonKey Identifier
endfunction

function! digimon#window#statusline() abort
  let l:st = digimon#state#get()
  let l:sp = digimon#species#get(l:st.species)
  let l:call = get(l:st, 'care_call', 0) ? ' [!]' : ''
  return ' DIGIVIM [' . get(l:st, 'profile', 'default') . '] ' . l:sp.name . l:call . ' %= ' . digimon#species#stage_info(l:st.stage).label . ' '
endfunction

function! digimon#window#open(...) abort
  let l:keep_focus = a:0 > 0 ? a:1 : 1
  let l:prev_win = win_getid()
  let l:existing_win = digimon#window#winid()

  if l:existing_win != -1
    if !l:keep_focus
      call win_gotoid(l:existing_win)
    endif
    call digimon#state#start_timer()
    call digimon#window#render()
    return l:existing_win
  endif

  let l:pos_cmd = digimon#config#get('window_position')
  if empty(l:pos_cmd)
    let l:pos_cmd = 'botright vsplit'
  endif

  let l:bnr = digimon#window#bufnr()
  if l:bnr != -1
    execute l:pos_cmd
    execute 'silent buffer ' . l:bnr
  else
    execute l:pos_cmd . ' ' . fnameescape(s:BUF_NAME)
    let s:bufnr = bufnr('%')
    call s:setup_buffer(s:bufnr)
  endif

  " Apply initial size (user can freely resize afterward with Ctrl-W commands)
  if l:pos_cmd =~? 'vsplit\|vnew'
    let l:w = max([20, digimon#config#get('window_width')])
    execute 'vertical resize ' . l:w
  else
    let l:h = max([8, digimon#config#get('window_height')])
    execute 'resize ' . l:h
  endif

  call s:setup_window_options()
  call s:setup_keymaps()
  call s:setup_syntax()

  let l:digimon_win = win_getid()
  if winnr('$') > 1
    let s:had_other_windows = 1
  endif
  call digimon#state#sync(0)
  call digimon#state#start_timer()
  call digimon#window#render()

  if l:keep_focus && l:prev_win != l:digimon_win && win_id2win(l:prev_win) > 0
    call win_gotoid(l:prev_win)
  endif
  return l:digimon_win
endfunction

function! digimon#window#close() abort
  call s:hide_image_popup()
  let l:bnr = digimon#window#bufnr()
  if l:bnr == -1
    return 0
  endif
  let l:wins = win_findbuf(l:bnr)
  if empty(l:wins)
    return 0
  endif
  for l:wid in l:wins
    let l:wnr = win_id2win(l:wid)
    if l:wnr > 0
      if winnr('$') == 1
        silent! quit
      else
        execute l:wnr . 'wincmd c'
      endif
    endif
  endfor
  return 1
endfunction

function! digimon#window#toggle() abort
  if digimon#window#is_open()
    return digimon#window#close()
  endif
  return digimon#window#open(1)
endfunction

function! digimon#window#toggle_help() abort
  let s:show_help = !s:show_help
  if s:show_help
    call s:hide_image_popup()
  endif
  call digimon#window#render()
endfunction

function! digimon#window#force_refresh() abort
  call digimon#state#sync(1)
  call digimon#window#render()
endfunction

function! digimon#window#on_enter() abort
  if digimon#config#get('auto_close_last_win') && winnr('$') == 1 && tabpagenr('$') == 1
    if getbufvar('%', 'digimon_buffer', 0) == 1 && get(s:, 'had_other_windows', 0)
      let s:had_other_windows = 0
      call s:hide_image_popup()
      quit
      return
    endif
  elseif winnr('$') > 1
    let s:had_other_windows = 1
  endif
  call digimon#window#render()
endfunction

function! digimon#window#on_resized() abort
  if digimon#window#is_open()
    call digimon#window#render()
  else
    call s:hide_image_popup()
  endif
endfunction

function! digimon#window#on_tab_change() abort
  let l:bnr = digimon#window#bufnr()
  if l:bnr == -1 || bufwinid(l:bnr) == -1
    call s:hide_image_popup()
  else
    call digimon#window#render()
  endif
endfunction

" ---------- Rendering helpers ----------

function! s:clip(str, maxw) abort
  if a:maxw <= 0
    return ''
  endif
  if strdisplaywidth(a:str) <= a:maxw
    return a:str
  endif
  let l:chars = split(a:str, '\zs')
  let l:out = ''
  let l:w = 0
  for l:c in l:chars
    let l:cw = strdisplaywidth(l:c)
    if l:w + l:cw > a:maxw
      break
    endif
    let l:out .= l:c
    let l:w += l:cw
  endfor
  return l:out
endfunction

function! s:pad(str, width) abort
  let l:s = s:clip(a:str, a:width)
  let l:rem = a:width - strdisplaywidth(l:s)
  return l:rem > 0 ? l:s . repeat(' ', l:rem) : l:s
endfunction

function! s:center(str, width) abort
  let l:s = s:clip(a:str, a:width)
  let l:sw = strdisplaywidth(l:s)
  if l:sw >= a:width
    return l:s
  endif
  let l:left = (a:width - l:sw) / 2
  let l:right = a:width - l:sw - l:left
  return repeat(' ', l:left) . l:s . repeat(' ', l:right)
endfunction

function! s:hearts(val, maxv) abort
  let l:u = digimon#config#get('use_unicode')
  let l:full = l:u ? '♥' : '*'
  let l:empty = l:u ? '♡' : '.'
  let l:v = max([0, min([a:maxv, a:val])])
  return repeat(l:full, l:v) . repeat(l:empty, a:maxv - l:v)
endfunction

function! s:bar(val, maxv, width) abort
  let l:u = digimon#config#get('use_unicode')
  let l:full = l:u ? '█' : '#'
  let l:empty = l:u ? '░' : '-'
  let l:w = max([4, a:width])
  let l:filled = a:maxv > 0 ? (a:val * l:w) / a:maxv : 0
  let l:filled = max([0, min([l:w, l:filled])])
  return repeat(l:full, l:filled) . repeat(l:empty, l:w - l:filled)
endfunction

function! s:action_badge(st, now) abort
  let l:act = get(a:st, 'current_action', 'idle')
  if a:st.stage ==# 'deceased'
    return 'R.I.P.'
  elseif l:act ==# 'evolving'
    return 'DIGIVOLVE!'
  elseif l:act ==# 'hatching'
    return 'HATCHING'
  elseif l:act ==# 'eating'
    return 'EATING'
  elseif l:act ==# 'training'
    return 'TRAINING'
  elseif l:act ==# 'battling'
    return 'BATTLING'
  elseif l:act ==# 'cleaning'
    return 'CLEANING'
  elseif l:act ==# 'healing'
    return 'HEALING'
  elseif l:act ==# 'happy'
    return 'HAPPY'
  elseif l:act ==# 'coding'
    return 'CODING'
  elseif a:st.lights_on == 0 || l:act ==# 'sleeping'
    return 'SLEEPING'
  elseif a:st.sick == 1
    return 'SICK'
  elseif a:st.sleepy == 1
    return 'SLEEPY'
  endif
  return 'IDLE'
endfunction

" Render the authentic 32x16 V-Pet LCD pixel screen fitted to `inner_w`
function! s:render_lcd_arena(st, lcd, inner_w, now) abort
  let l:mode = digimon#config#get('renderer')
  if l:mode ==# 'braille'
    let l:pix_lines = digimon#sprites#to_braille(a:lcd)
  else
    let l:canvas = a:inner_w < 32 ? digimon#sprites#crop_x(a:lcd, a:inner_w) : a:lcd
    let l:pix_lines = digimon#sprites#to_halfblocks(l:canvas)
  endif

  let l:out = []
  for l:row in l:pix_lines
    call add(l:out, s:center(l:row, a:inner_w))
  endfor

  " Compact status bar directly under the 32x16 LCD screen
  let l:badge = s:action_badge(a:st, a:now)
  let l:lights = a:st.lights_on ? 'SUN' : 'MOON'
  let l:poop_tag = a:st.poop_count > 0 ? (' POOP:' . a:st.poop_count) : ''
  let l:left = ' ' . l:lights . l:poop_tag
  let l:right = l:badge . ' '
  let l:gap = max([1, a:inner_w - strdisplaywidth(l:left) - strdisplaywidth(l:right)])
  call add(l:out, s:pad(l:left . repeat(' ', l:gap) . l:right, a:inner_w))

  return l:out
endfunction

function! s:render_help(width) abort
  let l:w = max([20, a:width])
  let l:lines = [
        \ s:center('[DIGIVIM HELP]', l:w),
        \ repeat('-', l:w),
        \ '[f] Feed Meat     [v] Vitamin',
        \ '[t] Train         [b] Battle',
        \ '[c] Clean Poop    [h] Heal',
        \ '[l] Lights On/Off [i] Full Info',
        \ '[p] Switch Prof   [R] New Egg',
        \ '[r] Sync Now      [q] Hide Win',
        \ '[?] Close Help',
        \ repeat('-', l:w),
        \ 'Move/Resize Window:',
        \ ' Ctrl-W H/J/K/L  Move pane',
        \ ' Ctrl-W >/< +/-  Resize pane',
        \ ' Ctrl-W =        Equalize',
        \ repeat('-', l:w),
        \ 'Commands: :DigimonOpen/Toggle',
        \ ' :DigimonProfile <name>',
        \ ' :DigimonStatus / :help digimon',
        \ ]
  return map(l:lines, 's:pad(v:val, l:w)')
endfunction

function! s:render_mini(st, lcd, width, height, now) abort
  let l:sp = digimon#species#get(a:st.species)
  let l:stage = digimon#species#stage_info(a:st.stage)
  let l:prog = digimon#engine#evolution_progress(a:st)
  let l:call = a:st.care_call ? ' [!]' : ''
  let l:badge = s:action_badge(a:st, a:now)
  let l:braille = digimon#sprites#to_braille(a:lcd)

  let l:lines = [
        \ s:pad('[DIGIVIM:' . a:st.profile . ']' . l:call, a:width),
        \ s:pad(l:sp.name . ' (' . l:stage.label . ') ' . l:badge, a:width),
        \ ]
  for l:brow in l:braille
    call add(l:lines, s:center(l:brow, a:width))
  endfor
  call add(l:lines, s:pad('H:' . s:hearts(a:st.hunger, 4) . ' S:' . s:hearts(a:st.strength, 4) . ' ' . l:prog . '%', a:width))
  call add(l:lines, s:pad('[f][v][t][c][h][l][b][?]', a:width))
  return l:lines[0 : max([0, a:height - 1])]
endfunction

function! s:xp_rate_tag(st) abort
  let l:ac = get(a:st, 'activity_ctrl', {})
  let l:eff = get(l:ac, 'efficiency_pct', 100)
  let l:var = get(l:ac, 'variety_count', 0)
  if get(l:ac, 'on_cooldown', 0)
    return 'CD! ' . l:eff . '%'
  elseif l:var >= 6 && l:eff >= 145
    return 'MAX 150%'
  elseif l:var > 0
    return l:eff . '% (' . l:var . '/6)'
  endif
  return l:eff . '%'
endfunction

function! s:render_horizontal(st, lcd, width, height, now) abort
  let l:sp = digimon#species#get(a:st.species)
  let l:stage = digimon#species#stage_info(a:st.stage)
  let l:prog = digimon#engine#evolution_progress(a:st)
  let l:u = digimon#config#get('use_unicode')
  let l:vbar = l:u ? '│' : '|'

  " Use full 32x8 half-block LCD when tall/wide enough, or crisp 16x4 Braille LCD in compact strips
  if a:height >= 8 && a:width >= 72
    let l:pix = digimon#sprites#to_halfblocks(a:lcd)
    let l:left_w = 32
  else
    let l:pix = digimon#sprites#to_braille(a:lcd)
    let l:left_w = 18
  endif

  let l:right_w = max([20, a:width - l:left_w - 3])
  let l:call = a:st.care_call ? ' [!] CALL' : ''
  let l:badge = s:action_badge(a:st, a:now)
  let l:poops = a:st.poop_count > 0 ? (' POOP:' . a:st.poop_count) : ''

  let l:info = [
        \ '[DIGIVIM:' . a:st.profile . '] ' . l:sp.name . ' (' . l:stage.label . ')' . l:call,
        \ 'Status: ' . l:badge . l:poops . ' | Age ' . digimon#engine#age_days(a:st) . 'd | ' . a:st.weight . 'g | Gen ' . a:st.generation,
        \ 'Hunger: ' . s:hearts(a:st.hunger, 4) . '  Strength: ' . s:hearts(a:st.strength, 4) . '  EN: ' . a:st.energy . '/' . l:stage.max_energy,
        \ 'Evo XP: [' . s:bar(l:prog, 100, 12) . '] ' . l:prog . '%  Train:' . a:st.training_count . '  W/L:' . a:st.battles_won . '-' . a:st.battles_lost,
        \ 'Vim: ' . a:st.vim_stats.keystrokes . 'k ' . a:st.vim_stats.commands . 'c ' . a:st.vim_stats.saves . 's | XP: ' . s:xp_rate_tag(a:st),
        \ 'Event: ' . a:st.last_event,
        \ '[f]eed [v]it [t]rn [c]ln [h]eal [l]ight [b]tl [p]rof [?]help',
        \ ]

  let l:lines = []
  let l:rows = max([len(l:pix), len(l:info)])
  let l:top_pad = (l:rows - len(l:pix)) / 2
  for l:i in range(l:rows)
    let l:pi = l:i - l:top_pad
    let l:ltxt = (l:pi >= 0 && l:pi < len(l:pix)) ? s:center(l:pix[l:pi], l:left_w) : repeat(' ', l:left_w)
    let l:rtxt = l:i < len(l:info) ? s:pad(l:info[l:i], l:right_w) : repeat(' ', l:right_w)
    call add(l:lines, l:ltxt . ' ' . l:vbar . ' ' . l:rtxt)
  endfor
  return l:lines
endfunction

function! s:render_full(st, lcd, width, height, now) abort
  let l:sp = digimon#species#get(a:st.species)
  let l:stage = digimon#species#stage_info(a:st.stage)
  let l:prog = digimon#engine#evolution_progress(a:st)
  let l:u = digimon#config#get('use_unicode')
  let l:h = l:u ? '─' : '-'
  let l:v = l:u ? '│' : '|'
  let l:tl = l:u ? '┌' : '+'
  let l:tr = l:u ? '┐' : '+'
  let l:bl = l:u ? '└' : '+'
  let l:br = l:u ? '┘' : '+'
  let l:ml = l:u ? '├' : '+'
  let l:mr = l:u ? '┤' : '+'

  let l:box_w = max([24, a:width])
  let l:inner_w = l:box_w - 2
  let l:top = l:tl . repeat(l:h, l:inner_w) . l:tr
  let l:mid = l:ml . repeat(l:h, l:inner_w) . l:mr
  let l:bot = l:bl . repeat(l:h, l:inner_w) . l:br

  let l:call_tag = a:st.care_call ? ' [!] CALL' : (' Gen ' . a:st.generation)
  let l:hdr = '[DIGIVIM:' . a:st.profile . ']' . l:call_tag

  let l:lines = []
  call add(l:lines, l:top)
  call add(l:lines, l:v . s:center(l:hdr, l:inner_w) . l:v)
  call add(l:lines, l:v . s:center(l:sp.name . '  (' . l:stage.label . ')', l:inner_w) . l:v)
  call add(l:lines, l:mid)

  " 32x16 Pixel LCD Screen (8 rows of half-blocks + 1 status row)
  for l:arow in s:render_lcd_arena(a:st, a:lcd, l:inner_w, a:now)
    call add(l:lines, l:v . l:arow . l:v)
  endfor

  call add(l:lines, l:mid)

  " Vitals block
  let l:bar_w = max([6, min([16, l:inner_w - 16])])
  call add(l:lines, l:v . s:pad(' Hunger:   ' . s:hearts(a:st.hunger, 4) . '   Wt: ' . a:st.weight . 'g', l:inner_w) . l:v)
  call add(l:lines, l:v . s:pad(' Strength: ' . s:hearts(a:st.strength, 4) . '  Age: ' . digimon#engine#age_days(a:st) . 'd', l:inner_w) . l:v)
  call add(l:lines, l:v . s:pad(' Energy:   ' . s:bar(a:st.energy, max([1, l:stage.max_energy]), l:bar_w) . ' ' . a:st.energy . '/' . l:stage.max_energy, l:inner_w) . l:v)
  call add(l:lines, l:v . s:pad(' Evo XP:   ' . s:bar(l:prog, 100, l:bar_w) . ' ' . l:prog . '%', l:inner_w) . l:v)

  if a:height >= 22
    call add(l:lines, l:mid)
    call add(l:lines, l:v . s:pad(' Train: ' . a:st.training_count . '  Win/Loss: ' . a:st.battles_won . '-' . a:st.battles_lost . '  CM: ' . a:st.care_mistakes, l:inner_w) . l:v)
    call add(l:lines, l:v . s:pad(' Vim: ' . a:st.vim_stats.keystrokes . 'k ' . a:st.vim_stats.commands . 'c ' . a:st.vim_stats.saves . 's | ' . s:xp_rate_tag(a:st), l:inner_w) . l:v)
  endif

  call add(l:lines, l:mid)
  call add(l:lines, l:v . s:pad(' ' . a:st.last_event, l:inner_w) . l:v)
  call add(l:lines, l:mid)
  call add(l:lines, l:v . s:center('[f]eed [v]it [t]rn [c]ln [h]eal', l:inner_w) . l:v)
  call add(l:lines, l:v . s:center('[l]ight [b]tl [p]rof [i]nfo [?]', l:inner_w) . l:v)
  call add(l:lines, l:bot)

  return l:lines
endfunction

function! digimon#window#build_lines(st, width, height, now) abort
  if s:show_help
    return s:render_help(a:width)
  endif
  let l:lcd = digimon#sprites#compose_lcd(a:st, a:now)
  if a:height <= 11 && a:width >= 44
    return s:render_horizontal(a:st, l:lcd, a:width, a:height, a:now)
  elseif a:width < 26 || a:height < 14
    return s:render_mini(a:st, l:lcd, a:width, a:height, a:now)
  endif
  return s:render_full(a:st, l:lcd, a:width, a:height, a:now)
endfunction

function! digimon#window#render(...) abort
  let l:bnr = digimon#window#bufnr()
  if l:bnr == -1
    call s:hide_image_popup()
    return 0
  endif
  let l:wid = digimon#window#winid()
  if l:wid == -1
    call s:hide_image_popup()
    return 0
  endif

  let l:now = a:0 > 0 && a:1 > 0 ? a:1 : localtime()
  let l:st = digimon#state#get()
  let l:w = max([16, winwidth(l:wid)])
  let l:h = max([4, winheight(l:wid)])
  let l:lcd = digimon#sprites#compose_lcd(l:st, l:now)
  let l:lines = digimon#window#build_lines(l:st, l:w, l:h, l:now)

  " Update buffer in place without changing windows, cursor, or mode
  call setbufvar(l:bnr, '&modifiable', 1)
  call setbufline(l:bnr, 1, l:lines)
  let l:cur_len = len(getbufline(l:bnr, 1, '$'))
  if l:cur_len > len(l:lines)
    call deletebufline(l:bnr, len(l:lines) + 1, '$')
  endif
  call setbufvar(l:bnr, '&modifiable', 0)

  " Optionally overlay a graphical 32x16 retro LCD image on Vim 9.2 (+image_popup)
  let l:inner_w = max([24, l:w]) - 2
  let l:arena_left = 1 + max([0, (l:inner_w - 32) / 2])
  if !(l:h <= 11 && l:w >= 44) && l:w >= 34 && l:h >= 14
    call s:update_image_popup(l:wid, l:lcd, l:w, l:h, 4, l:arena_left)
  else
    call s:hide_image_popup()
  endif

  return 1
endfunction
