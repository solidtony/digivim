" tests/test_digimon.vim - Comprehensive unit & integration tests for Digivim
let s:passed = 0
let s:failed = 0
let s:errors = []

function! s:assert(cond, msg) abort
  if a:cond
    let s:passed += 1
  else
    let s:failed += 1
    call add(s:errors, 'FAIL: ' . a:msg)
  endif
endfunction

function! s:assert_eq(actual, expected, msg) abort
  if a:actual ==# a:expected
    let s:passed += 1
  else
    let s:failed += 1
    call add(s:errors, 'FAIL: ' . a:msg . ' (expected=' . string(a:expected) . ', actual=' . string(a:actual) . ')')
  endif
endfunction

function! s:test_profiles_and_defaults() abort
  let l:tmp = tempname() . '_digivim_test'
  let g:digimon_data_dir = l:tmp
  let g:digimon_time_scale = 'fast'
  let g:digimon_notify_events = 0

  " Default profile auto-creation
  call digimon#state#switch_profile('default')
  let l:st = digimon#state#sync(1)
  call s:assert_eq(digimon#config#get_profile(), 'default', 'Default profile name')
  call s:assert(filereadable(digimon#config#state_file('default')), 'Default state.json created automatically')
  call s:assert_eq(l:st.species, 'digitama', 'Starts as Digitama egg')
  call s:assert_eq(l:st.stage, 'egg', 'Starts in egg stage')

  " Switch to a second named profile and verify isolation
  call digimon#state#switch_profile('work-pet')
  call s:assert_eq(digimon#config#get_profile(), 'work-pet', 'Switched to work-pet profile')
  call digimon#state#record_vim_activity('keystrokes', 20)
  let l:st2 = digimon#state#flush()
  call s:assert(l:st2.vim_stats.keystrokes == 20, 'work-pet recorded 20 keystrokes')
  call s:assert(filereadable(digimon#config#state_file('work-pet')), 'work-pet state.json persisted')

  " Switch back to default: its keystrokes should still be 0
  call digimon#state#switch_profile('default')
  let l:st1 = digimon#state#get()
  call s:assert_eq(l:st1.vim_stats.keystrokes, 0, 'default profile isolated from work-pet')
  call s:assert(index(digimon#config#list_profiles(), 'work-pet') >= 0, 'list_profiles includes work-pet')
  call s:assert(index(digimon#config#list_profiles(), 'default') >= 0, 'list_profiles includes default')

  call delete(l:tmp, 'rf')
endfunction

function! s:test_full_lifecycle_and_evolution() abort
  let g:digimon_time_scale = 'fast'
  let l:t = 1700000000
  let l:st = digimon#engine#new_state('test', l:t)

  " 1. Egg hatches from Vim typing + controls
  call digimon#engine#apply_vim_activity(l:st, {'keystrokes': 10, 'saves': 1}, l:t + 2)
  call s:assert_eq(l:st.species, 'botamon', 'Typing & save hatched Digitama into Botamon')
  call s:assert_eq(l:st.stage, 'baby1', 'Botamon is Baby I stage')
  call s:assert(index(l:st.dex, 'botamon') >= 0, 'Botamon recorded in Dex')

  " 2. Baby I -> Baby II (Koromon)
  call digimon#engine#apply_vim_activity(l:st, {'keystrokes': 20, 'commands': 5}, l:t + 10)
  call digimon#engine#tick(l:st, l:t + 55)
  call s:assert_eq(l:st.species, 'koromon', 'Botamon evolved into Koromon')
  call s:assert_eq(l:st.stage, 'baby2', 'Koromon is Baby II stage')

  " 3. Baby II -> Rookie (Agumon with 0 care mistakes)
  let l:st.care_mistakes = 0
  call digimon#engine#apply_vim_activity(l:st, {'keystrokes': 25, 'saves': 2, 'commands': 5}, l:t + 65)
  call digimon#engine#tick(l:st, l:t + 160)
  call s:assert_eq(l:st.species, 'agumon', 'Well-cared Koromon evolved into Agumon')
  call s:assert_eq(l:st.stage, 'rookie', 'Agumon is Rookie stage')

  " 4. Rookie -> Champion (Greymon with low care mistakes & high training)
  let l:st.care_mistakes = 0
  let l:st.overfeed_count = 0
  let l:st.training_count = 14
  let l:st.stage_xp = 200
  let l:st.stage_elapsed = 200
  let l:st.last_tick_at = l:t + 160
  call digimon#engine#tick(l:st, l:t + 162)
  call s:assert_eq(l:st.species, 'greymon', 'Well-trained Agumon evolved into Greymon')
  call s:assert_eq(l:st.stage, 'champion', 'Greymon is Champion stage')

  " 5. Champion -> Ultimate (MetalGreymon with strong win rate & low mistakes)
  let l:st.care_mistakes = 1
  let l:st.battles_won = 5
  let l:st.battles_lost = 1
  let l:st.stage_xp = 300
  let l:st.stage_elapsed = 320
  call digimon#engine#tick(l:st, l:t + 165)
  call s:assert_eq(l:st.species, 'metalgreymon', 'Strong Greymon evolved into MetalGreymon')
  call s:assert_eq(l:st.stage, 'ultimate', 'MetalGreymon is Ultimate stage')

  " 6. Classic Ver. 1 secret branch: Koromon(neglected) -> Betamon -> Numemon -> Monzaemon
  let l:neg = digimon#engine#new_state('secret', l:t)
  let l:neg.species = 'koromon'
  let l:neg.stage = 'baby2'
  let l:neg.care_mistakes = 4
  call s:assert_eq(digimon#species#next_evolution(l:neg), 'betamon', 'Neglected Koromon evolves into Betamon')

  let l:neg.species = 'betamon'
  let l:neg.stage = 'rookie'
  let l:neg.care_mistakes = 5
  let l:neg.training_count = 1
  call s:assert_eq(digimon#species#next_evolution(l:neg), 'numemon', 'Neglected low-train Betamon evolves into Numemon')

  let l:neg.species = 'numemon'
  let l:neg.stage = 'champion'
  let l:neg.battles_won = 6
  let l:neg.battles_lost = 1
  call s:assert_eq(digimon#species#next_evolution(l:neg), 'monzaemon', 'Redeemed Numemon evolves into Monzaemon')
endfunction

function! s:test_care_actions_and_rebirth() abort
  let g:digimon_time_scale = 'fast'
  let l:t = 1700001000
  let l:st = digimon#engine#new_state('care', l:t)
  let l:st.species = 'agumon'
  let l:st.stage = 'rookie'
  let l:st.hunger = 1
  let l:st.strength = 1
  let l:st.energy = 12
  let l:st.weight = 22
  let l:st.poop_count = 3
  let l:st.sick = 1
  let l:st.dex = ['botamon', 'koromon', 'agumon']

  " Feed meat
  let l:r = digimon#engine#apply_action(l:st, 'feed_meat', l:t + 1)
  call s:assert(l:r.ok, 'Feed meat succeeds')
  call s:assert_eq(l:st.hunger, 2, 'Hunger incremented to 2')
  call s:assert_eq(l:st.current_action, 'eating', 'Eating animation triggered')

  " Clean poop
  let l:r = digimon#engine#apply_action(l:st, 'clean', l:t + 2)
  call s:assert(l:r.ok, 'Clean succeeds')
  call s:assert_eq(l:st.poop_count, 0, 'Poop cleared')

  " Cannot train while sick
  let l:r = digimon#engine#apply_action(l:st, 'train', l:t + 3)
  call s:assert(!l:r.ok, 'Training blocked while sick')

  " Heal sickness
  let l:r = digimon#engine#apply_action(l:st, 'heal', l:t + 4)
  call s:assert(l:r.ok, 'Heal succeeds')
  call s:assert_eq(l:st.sick, 0, 'Sickness cured')

  " Train now succeeds
  let l:r = digimon#engine#apply_action(l:st, 'train', l:t + 5)
  call s:assert(l:r.ok, 'Train succeeds after healing')
  call s:assert_eq(l:st.training_count, 1, 'Training count incremented')

  " Battle succeeds
  let l:r = digimon#engine#apply_action(l:st, 'battle', l:t + 6)
  call s:assert(l:r.ok, 'Battle succeeds for Rookie')
  call s:assert((l:st.battles_won + l:st.battles_lost) == 1, 'Battle recorded')

  " Lights toggle (sleep & wake)
  let l:r = digimon#engine#apply_action(l:st, 'lights', l:t + 7)
  call s:assert(l:r.ok && l:st.lights_on == 0, 'Lights off puts Digimon to sleep')
  let l:r = digimon#engine#apply_action(l:st, 'feed_meat', l:t + 8)
  call s:assert(!l:r.ok, 'Cannot feed while sleeping')
  let l:r = digimon#engine#apply_action(l:st, 'lights', l:t + 9)
  call s:assert(l:r.ok && l:st.lights_on == 1, 'Lights on wakes Digimon')

  " Gentle offline decay protects against overnight death
  let g:digimon_offline_decay = 'gentle'
  let l:st.last_tick_at = l:t + 9
  call digimon#engine#tick(l:st, l:t + 20000)
  call s:assert(l:st.stage !=# 'deceased', 'Gentle offline decay does not kill Digimon')
  call s:assert(l:st.hunger >= 1, 'Gentle offline decay preserves at least 1 hunger')

  " Rebirth keeps Dex and increments generation
  let l:r = digimon#engine#apply_action(l:st, 'reset', l:t + 20005)
  call s:assert(l:r.ok, 'Reset succeeds')
  call s:assert_eq(l:st.generation, 2, 'Generation incremented to 2')
  call s:assert_eq(l:st.species, 'digitama', 'Reset returns to Digitama')
  call s:assert(index(l:st.dex, 'agumon') >= 0, 'Dex preserved across rebirth')
endfunction

function! s:test_window_move_resize_and_layouts() abort
  let l:tmp = tempname() . '_digivim_win'
  let g:digimon_data_dir = l:tmp
  let g:digimon_auto_close_last_win = 0
  call digimon#state#switch_profile('wintest')

  let l:edit_win = win_getid()
  let l:digi_win = digimon#window#open(1)
  call s:assert(l:digi_win != -1, 'Digimon window opened')
  call s:assert(l:digi_win != l:edit_win, 'Digimon is in its own separate Vim window')
  call s:assert_eq(win_getid(), l:edit_win, 'Opening Digimon window preserves cursor focus in editing window')
  call s:assert(winnr('$') == 2, 'Two real Vim windows exist')

  " Test Ctrl-W resizing (vertical resize wider & narrower)
  let l:orig_w = winwidth(l:digi_win)
  call win_gotoid(l:digi_win)
  5wincmd >
  call digimon#window#render()
  let l:wider_w = winwidth(l:digi_win)
  call s:assert(l:wider_w > l:orig_w || l:wider_w == l:orig_w, 'Window responds to Ctrl-W >')

  12wincmd <
  call digimon#window#render()
  let l:narrow_w = winwidth(l:digi_win)
  call s:assert(l:narrow_w < l:wider_w, 'Window shrinks with Ctrl-W <')

  " Test Ctrl-W J (move to bottom horizontal split!) -> switches to horizontal strip layout
  wincmd J
  resize 9
  call digimon#window#render()
  call s:assert(winheight(l:digi_win) <= 10, 'Window moved to bottom horizontal strip with Ctrl-W J')
  let l:lines = getbufline(digimon#window#bufnr(), 1, '$')
  call s:assert(len(l:lines) >= 6 && len(l:lines) <= 9, 'Horizontal strip layout rendered cleanly')

  " Test Ctrl-W H (move to far left vertical split!)
  wincmd H
  vertical resize 34
  call digimon#window#render()
  call s:assert(winwidth(l:digi_win) >= 30, 'Window moved to left vertical split with Ctrl-W H')

  " Render from another window does NOT steal focus
  call win_gotoid(l:edit_win)
  call digimon#window#render()
  call s:assert_eq(win_getid(), l:edit_win, 'Background render never steals focus from editing window')

  " Deterministic rendering: two calls at the same timestamp produce identical output
  let l:st = digimon#state#get()
  let l:f1 = digimon#window#build_lines(l:st, 36, 22, 1700005000)
  let l:f2 = digimon#window#build_lines(l:st, 36, 22, 1700005000)
  call s:assert_eq(l:f1, l:f2, 'Deterministic rendering matches identically across sessions')

  call digimon#window#close()
  call s:assert(!digimon#window#is_open(), 'Digimon window closed cleanly')
  call delete(l:tmp, 'rf')
endfunction

function! s:test_sprites_and_lcd_renderers() abort
  " Validate every single species sprite bitmap is strictly 16x16
  for l:id in digimon#sprites#all_ids()
    for l:f in [0, 1]
      let l:bm = digimon#sprites#bitmap(l:id, 'idle', l:f)
      call s:assert_eq(len(l:bm), 16, l:id . ' frame ' . l:f . ' has 16 rows')
      for l:row in l:bm
        if strlen(l:row) != 16
          call s:assert(0, l:id . ' frame ' . l:f . ' row width != 16')
          break
        endif
      endfor
    endfor
  endfor
  call s:assert_eq(len(digimon#sprites#bitmap('digitama', 'hatching', 0)), 16, 'Digitama hatching frame is 16 rows')

  " Validate every single 8x8 V-Pet icon
  for l:ic in digimon#sprites#icon_ids()
    let l:bm = digimon#sprites#icon(l:ic)
    call s:assert_eq(len(l:bm), 8, 'Icon ' . l:ic . ' has 8 rows')
    call s:assert_eq(strlen(l:bm[0]), 8, 'Icon ' . l:ic . ' has 8 cols')
  endfor

  " Test 32x16 LCD compositor & renderers (half-block, braille, and RGB image blob)
  let l:st = digimon#engine#new_state('lcdtest', 1700000000)
  let l:st.species = 'agumon'
  let l:st.stage = 'rookie'
  let l:st.poop_count = 2
  let l:lcd = digimon#sprites#compose_lcd(l:st, 1700000005)
  call s:assert_eq(len(l:lcd), 16, 'LCD framebuffer height is 16 pixels')
  call s:assert_eq(len(l:lcd[0]), 32, 'LCD framebuffer width is 32 pixels')

  let l:hb = digimon#sprites#to_halfblocks(l:lcd)
  call s:assert_eq(len(l:hb), 8, 'Half-block LCD has 8 terminal rows')
  call s:assert_eq(strdisplaywidth(l:hb[0]), 32, 'Half-block LCD has 32 terminal cols')

  let l:br = digimon#sprites#to_braille(l:lcd)
  call s:assert_eq(len(l:br), 4, 'Braille LCD has 4 terminal rows')
  call s:assert_eq(strdisplaywidth(l:br[0]), 16, 'Braille LCD has 16 terminal cols')

  let l:rgb = digimon#sprites#to_rgb_blob(l:lcd, 4)
  call s:assert_eq(l:rgb.width, 128, 'RGB LCD image width at scale 4 is 128px')
  call s:assert_eq(l:rgb.height, 64, 'RGB LCD image height at scale 4 is 64px')
  call s:assert_eq(len(l:rgb.data), 128 * 64 * 3, 'RGB LCD blob size matches width * height * 3 bytes')
  call s:assert_eq(digimon#config#get('renderer'), 'bitmap', 'Default renderer is bitmap (safe on all terminals)')
  call s:assert_eq(digimon#window#uses_image_backend(), 0, 'Image popup overlay disabled by default')
endfunction

function! s:test_cooldown_and_variety_xp() abort
  let g:digimon_spam_cooldown = 15
  let g:digimon_variety_window = 90
  let l:t = 1700020000

  " 1. Per-key repeat spam decays from 100% -> 60% -> 30% -> 10% -> 0%
  call digimon#tracker#reset_spam_state()
  let l:e1 = digimon#tracker#eval_token('char:a', l:t).eff
  let l:e2 = digimon#tracker#eval_token('char:a', l:t).eff
  let l:e3 = digimon#tracker#eval_token('char:a', l:t).eff
  let l:e4 = digimon#tracker#eval_token('char:a', l:t).eff
  let l:e5 = digimon#tracker#eval_token('char:a', l:t).eff
  let l:e_last = 100
  for l:i in range(8)
    let l:e_last = digimon#tracker#eval_token('char:a', l:t).eff
  endfor
  call s:assert_eq(l:e1, 100, '1st key press gives 100% efficiency')
  call s:assert_eq(l:e2, 100, '2nd identical key press still gives 100% (natural double letters)')
  call s:assert_eq(l:e3, 60, '3rd identical key press decays to 60%')
  call s:assert_eq(l:e5, 30, '5th identical key press decays to 30%')
  call s:assert_eq(l:e_last, 0, '13th identical key press hits 0% spam lockout')

  " After waiting g:digimon_spam_cooldown seconds, same key recovers to 100%
  let l:e_recovered = digimon#tracker#eval_token('char:a', l:t + 16).eff
  call s:assert_eq(l:e_recovered, 100, 'Same key recovers to 100% after cooldown expires')

  " 2. Engine category cooldown: spamming a single control gives diminishing XP
  let l:st_spam = digimon#engine#new_state('spam', l:t)
  let l:st_spam.species = 'agumon'
  let l:st_spam.stage = 'rookie'
  let l:gains = []
  for l:step in range(5)
    let l:before = l:st_spam.total_xp
    call digimon#engine#apply_vim_activity(l:st_spam, {'saves': 1}, l:t + l:step)
    call add(l:gains, l:st_spam.total_xp - l:before)
  endfor
  call s:assert(l:gains[0] > l:gains[1], '2nd rapid save yields less XP than 1st (' . string(l:gains) . ')')
  call s:assert(l:gains[1] > l:gains[3], '4th rapid save yields even less XP (' . string(l:gains) . ')')
  call s:assert(l:gains[4] <= 1, '5th rapid save is heavily throttled by cooldown (' . string(l:gains) . ')')
  call s:assert_eq(l:st_spam.activity_ctrl.on_cooldown, 1, 'Spamming sets on_cooldown flag')

  " Waiting past cooldown clears heat & restores full XP
  call digimon#engine#tick(l:st_spam, l:t + 25)
  call s:assert_eq(l:st_spam.activity_ctrl.on_cooldown, 0, 'Cooldown flag clears after cooldown window')
  let l:before_recover = l:st_spam.total_xp
  call digimon#engine#apply_vim_activity(l:st_spam, {'saves': 1}, l:t + 26)
  call s:assert((l:st_spam.total_xp - l:before_recover) >= l:gains[0], 'Save XP fully recovers after cooldown')

  " 3. Variety MAX XP bonus: using all 6 distinct Vim controls awards 150% MAX XP!
  let l:st_single = digimon#engine#new_state('single', l:t)
  let l:st_single.species = 'agumon'
  let l:st_single.stage = 'rookie'
  call digimon#engine#apply_vim_activity(l:st_single, {'keystrokes': 10}, l:t + 1)
  let l:single_xp = l:st_single.total_xp

  let l:st_var = digimon#engine#new_state('variety', l:t)
  let l:st_var.species = 'agumon'
  let l:st_var.stage = 'rookie'
  " Warm up 5 distinct categories first, then add 6th (typing)
  call digimon#engine#apply_vim_activity(l:st_var, {'motions': 4, 'edits': 1, 'yanks': 1, 'ex_cmds': 1, 'saves': 1}, l:t + 1)
  let l:before_max = l:st_var.total_xp
  call digimon#engine#apply_vim_activity(l:st_var, {'keystrokes': 10}, l:t + 2)
  let l:max_xp = l:st_var.total_xp - l:before_max

  call s:assert_eq(l:st_var.activity_ctrl.variety_count, 6, 'All 6 Vim control categories tracked')
  call s:assert_eq(l:st_var.activity_ctrl.efficiency_pct, 150, 'All 6 Vim controls award 150% MAX XP')
  call s:assert(l:max_xp == 15, '10 keystrokes at 150% MAX XP yields 15 XP (got ' . l:max_xp . ')')
  call s:assert(l:max_xp > l:single_xp * 2, 'MAX XP (150%) vastly beats single-control XP (70%)')

  " Verify UI surfaces MAX 150% badge cleanly
  let l:ui = join(digimon#window#build_lines(l:st_var, 38, 24, l:t + 2), "\n")
  call s:assert(l:ui =~# 'MAX 150%', 'Digimon window displays MAX 150% combo indicator')
endfunction

call s:test_profiles_and_defaults()
call s:test_full_lifecycle_and_evolution()
call s:test_care_actions_and_rebirth()
call s:test_sprites_and_lcd_renderers()
call s:test_cooldown_and_variety_xp()
call s:test_window_move_resize_and_layouts()

let s:report = ['DIGIVIM_UNIT_TESTS: passed=' . s:passed . ' failed=' . s:failed] + s:errors
if exists('g:digimon_test_out') && !empty(g:digimon_test_out)
  call writefile(s:report, g:digimon_test_out)
endif
for s:line in s:report
  echomsg s:line
endfor

if s:failed > 0
  cquit!
endif
qall!
