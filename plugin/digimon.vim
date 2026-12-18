" plugin/digimon.vim - Digivim: Digimon Virtual Pet plugin for Vim
" Tracks Vim typing & controls, persists profile state, syncs across sessions,
" and renders in a standard movable/resizable Vim window.

if exists('g:loaded_digimon') || &compatible
  finish
endif
if !exists('*json_encode')
  echohl WarningMsg
  echomsg '[Digivim] Requires Vim 8+ / Neovim with JSON support.'
  echohl None
  finish
endif
let g:loaded_digimon = 1

" ---------- Completion helpers ----------

function! s:complete_profiles(arglead, cmdline, cursorpos) abort
  let l:profiles = digimon#config#list_profiles()
  return filter(l:profiles, 'v:val =~# "^" . a:arglead')
endfunction

function! s:complete_food(arglead, cmdline, cursorpos) abort
  return filter(['meat', 'vitamin'], 'v:val =~# "^" . a:arglead')
endfunction

" ---------- User Commands ----------

command! -nargs=0 DigimonOpen    call digimon#window#open(1)
command! -nargs=0 DigimonClose   call digimon#window#close()
command! -nargs=0 DigimonToggle  call digimon#window#toggle()
command! -nargs=? -complete=customlist,s:complete_food DigimonFeed call digimon#actions#feed(<q-args>)
command! -nargs=0 DigimonTrain   call digimon#actions#train()
command! -nargs=0 DigimonClean   call digimon#actions#clean()
command! -nargs=0 DigimonHeal    call digimon#actions#heal()
command! -nargs=0 DigimonLights  call digimon#actions#lights()
command! -nargs=0 DigimonBattle  call digimon#actions#battle()
command! -nargs=0 DigimonStatus  call digimon#actions#status()
command! -nargs=? -complete=customlist,s:complete_profiles DigimonProfile call digimon#actions#profile(<q-args>)
command! -bang -nargs=0 DigimonReset call digimon#actions#reset(<bang>0)
command! -nargs=0 DigimonSync    call digimon#window#force_refresh()

" ---------- Autocommands ----------

function! s:on_vim_enter() abort
  try
    call digimon#state#sync(0)
    call digimon#state#start_timer()
    if digimon#config#get('auto_open')
      call digimon#window#open(1)
    endif
  catch
  endtry
endfunction

augroup DigimonPlugin
  autocmd!
  autocmd VimEnter * call s:on_vim_enter()
  autocmd InsertCharPre * call digimon#tracker#on_insert_char()
  autocmd TextChangedI * call digimon#tracker#on_text_changed_i()
  autocmd TextChanged * call digimon#tracker#on_text_changed()
  if exists('##TextYankPost')
    autocmd TextYankPost * call digimon#tracker#on_yank()
  endif
  autocmd BufWritePost * call digimon#tracker#on_save()
  if exists('##CmdlineLeave')
    autocmd CmdlineLeave * call digimon#tracker#on_cmdline_leave()
  endif
  autocmd CursorMoved * call digimon#tracker#on_cursor_moved()
  autocmd WinEnter * call digimon#tracker#on_win_enter()
  autocmd VimResized * call digimon#window#on_resized()
  if exists('##WinResized')
    autocmd WinResized * call digimon#window#on_resized()
  endif
  autocmd TabEnter * call digimon#window#on_tab_change()
  if exists('##WinClosed')
    autocmd WinClosed * call digimon#window#on_tab_change()
  endif
  autocmd FocusGained * call digimon#tracker#on_focus_gained()
  autocmd FocusLost * call digimon#tracker#on_focus_lost()
  autocmd VimLeavePre * call digimon#tracker#on_vim_leave()
augroup END
