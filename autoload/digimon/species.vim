" autoload/digimon/species.vim - Original Digital Monster Ver. 1 roster, stages & evolution trees
if exists('g:loaded_digimon_species')
  finish
endif
let g:loaded_digimon_species = 1

let s:stages = {
      \ 'egg':      {'order': 0, 'label': 'Digitama',    'min_weight': 0,  'max_energy': 0,  'power_base': 0,  'can_battle': 0, 'can_train': 0},
      \ 'baby1':    {'order': 1, 'label': 'Baby I',      'min_weight': 5,  'max_energy': 10, 'power_base': 5,  'can_battle': 0, 'can_train': 0},
      \ 'baby2':    {'order': 2, 'label': 'Baby II',     'min_weight': 10, 'max_energy': 15, 'power_base': 12, 'can_battle': 0, 'can_train': 1},
      \ 'rookie':   {'order': 3, 'label': 'Rookie',      'min_weight': 20, 'max_energy': 20, 'power_base': 25, 'can_battle': 1, 'can_train': 1},
      \ 'champion': {'order': 4, 'label': 'Champion',    'min_weight': 30, 'max_energy': 25, 'power_base': 50, 'can_battle': 1, 'can_train': 1},
      \ 'ultimate': {'order': 5, 'label': 'Ultimate',    'min_weight': 40, 'max_energy': 30, 'power_base': 85, 'can_battle': 1, 'can_train': 1},
      \ 'deceased': {'order': 6, 'label': 'Digitama',    'min_weight': 0,  'max_energy': 0,  'power_base': 0,  'can_battle': 0, 'can_train': 0},
      \ }

let s:species = {
      \ 'digitama': {
      \   'name': 'Digitama',
      \   'stage': 'egg',
      \   'attribute': 'Data',
      \   'power': 0,
      \   'min_weight': 0,
      \   'lifespan_days': 99,
      \   'desc': 'A warm digital egg pulsing with keystrokes.',
      \ },
      \ 'botamon': {
      \   'name': 'Botamon',
      \   'stage': 'baby1',
      \   'attribute': 'Free',
      \   'power': 6,
      \   'min_weight': 5,
      \   'lifespan_days': 4,
      \   'desc': 'Freshly hatched digital slime with bright eyes.',
      \ },
      \ 'koromon': {
      \   'name': 'Koromon',
      \   'stage': 'baby2',
      \   'attribute': 'Free',
      \   'power': 14,
      \   'min_weight': 10,
      \   'lifespan_days': 6,
      \   'desc': 'Energetic round head with floppy ears and tiny fangs.',
      \ },
      \ 'agumon': {
      \   'name': 'Agumon',
      \   'stage': 'rookie',
      \   'attribute': 'Vaccine',
      \   'power': 30,
      \   'min_weight': 20,
      \   'lifespan_days': 12,
      \   'desc': 'Brave little reptile with fiery Pepper Breath.',
      \ },
      \ 'betamon': {
      \   'name': 'Betamon',
      \   'stage': 'rookie',
      \   'attribute': 'Virus',
      \   'power': 28,
      \   'min_weight': 20,
      \   'lifespan_days': 12,
      \   'desc': 'Docile amphibian with an electric dorsal fin.',
      \ },
      \ 'greymon': {
      \   'name': 'Greymon',
      \   'stage': 'champion',
      \   'attribute': 'Vaccine',
      \   'power': 60,
      \   'min_weight': 30,
      \   'lifespan_days': 18,
      \   'desc': 'Horned dinosaur warrior wielding Nova Blast.',
      \ },
      \ 'tyranomon': {
      \   'name': 'Tyranomon',
      \   'stage': 'champion',
      \   'attribute': 'Data',
      \   'power': 54,
      \   'min_weight': 30,
      \   'lifespan_days': 18,
      \   'desc': 'Fierce yet friendly crimson dinosaur.',
      \ },
      \ 'devimon': {
      \   'name': 'Devimon',
      \   'stage': 'champion',
      \   'attribute': 'Virus',
      \   'power': 58,
      \   'min_weight': 30,
      \   'lifespan_days': 18,
      \   'desc': 'Shadow-winged fiend with long lethal claws.',
      \ },
      \ 'meramon': {
      \   'name': 'Meramon',
      \   'stage': 'champion',
      \   'attribute': 'Data',
      \   'power': 55,
      \   'min_weight': 30,
      \   'lifespan_days': 18,
      \   'desc': 'Blazing flame spirit forged in firewall heat.',
      \ },
      \ 'airdramon': {
      \   'name': 'Airdramon',
      \   'stage': 'champion',
      \   'attribute': 'Vaccine',
      \   'power': 56,
      \   'min_weight': 30,
      \   'lifespan_days': 18,
      \   'desc': 'Mythical winged sky serpent of high winds.',
      \ },
      \ 'seadramon': {
      \   'name': 'Seadramon',
      \   'stage': 'champion',
      \   'attribute': 'Data',
      \   'power': 54,
      \   'min_weight': 30,
      \   'lifespan_days': 18,
      \   'desc': 'Sleek aquatic serpent riding digital tides.',
      \ },
      \ 'numemon': {
      \   'name': 'Numemon',
      \   'stage': 'champion',
      \   'attribute': 'Virus',
      \   'power': 38,
      \   'min_weight': 25,
      \   'lifespan_days': 15,
      \   'desc': 'Quirky slime survivor with hidden potential.',
      \ },
      \ 'metalgreymon': {
      \   'name': 'MetalGreymon',
      \   'stage': 'ultimate',
      \   'attribute': 'Virus',
      \   'power': 96,
      \   'min_weight': 40,
      \   'lifespan_days': 30,
      \   'desc': 'Cyborg champion armed with Giga Blaster.',
      \ },
      \ 'mamemon': {
      \   'name': 'Mamemon',
      \   'stage': 'ultimate',
      \   'attribute': 'Data',
      \   'power': 90,
      \   'min_weight': 40,
      \   'lifespan_days': 30,
      \   'desc': 'Tiny martial powerhouse with Smiley Bomb.',
      \ },
      \ 'monzaemon': {
      \   'name': 'Monzaemon',
      \   'stage': 'ultimate',
      \   'attribute': 'Vaccine',
      \   'power': 94,
      \   'min_weight': 40,
      \   'lifespan_days': 30,
      \   'desc': 'Mysterious plush powerhouse wielding Hearts Attack.',
      \ },
      \ 'gravestone': {
      \   'name': 'Digital Rest',
      \   'stage': 'deceased',
      \   'attribute': 'Free',
      \   'power': 0,
      \   'min_weight': 0,
      \   'lifespan_days': 0,
      \   'desc': 'Returned to raw data. Press R to hatch a new egg.',
      \ },
      \ }

function! digimon#species#get(id) abort
  return get(s:species, a:id, s:species['digitama'])
endfunction

function! digimon#species#stage_info(stage) abort
  return get(s:stages, a:stage, s:stages['egg'])
endfunction

function! digimon#species#all_discoverable() abort
  return [
        \ 'botamon', 'koromon',
        \ 'agumon', 'betamon',
        \ 'greymon', 'tyranomon', 'devimon', 'meramon', 'airdramon', 'seadramon', 'numemon',
        \ 'metalgreymon', 'mamemon', 'monzaemon',
        \ ]
endfunction

function! digimon#species#frame(id, action, frame_idx) abort
  return digimon#sprites#bitmap(a:id, a:action, a:frame_idx)
endfunction

" Original Digital Monster Ver. 1 evolution branching
function! digimon#species#next_evolution(state) abort
  let l:sp = a:state.species
  let l:cm = a:state.care_mistakes
  let l:tr = a:state.training_count
  let l:overfeed = a:state.overfeed_count
  let l:battles = a:state.battles_won + a:state.battles_lost
  let l:win_rate = l:battles > 0 ? (100 * a:state.battles_won) / l:battles : 0

  if l:sp ==# 'digitama'
    return 'botamon'
  elseif l:sp ==# 'botamon'
    return 'koromon'
  elseif l:sp ==# 'koromon'
    return l:cm <= 2 ? 'agumon' : 'betamon'
  elseif l:sp ==# 'agumon'
    if l:cm <= 2
      if l:tr >= 12 && l:overfeed <= 2
        return 'greymon'
      elseif l:tr >= 4
        return 'tyranomon'
      else
        return 'meramon'
      endif
    else
      if l:tr >= 10
        return 'devimon'
      elseif l:tr >= 4
        return 'meramon'
      else
        return 'numemon'
      endif
    endif
  elseif l:sp ==# 'betamon'
    if l:cm <= 2
      if l:tr >= 12
        return 'devimon'
      elseif l:tr >= 5
        return 'seadramon'
      else
        return 'airdramon'
      endif
    else
      if l:tr >= 10
        return 'meramon'
      elseif l:tr >= 4
        return 'airdramon'
      else
        return 'numemon'
      endif
    endif
  elseif l:sp ==# 'greymon' || l:sp ==# 'devimon' || l:sp ==# 'airdramon'
    if l:cm <= 3 && ((l:battles >= 5 && l:win_rate >= 60) || l:tr >= 28)
      return 'metalgreymon'
    endif
    return ''
  elseif l:sp ==# 'tyranomon' || l:sp ==# 'meramon' || l:sp ==# 'seadramon'
    if l:cm <= 3 && ((l:battles >= 5 && l:win_rate >= 60) || l:tr >= 28)
      return 'mamemon'
    endif
    return ''
  elseif l:sp ==# 'numemon'
    if (l:battles >= 5 && l:win_rate >= 70) || l:tr >= 32
      return 'monzaemon'
    endif
    return ''
  endif

  return ''
endfunction

function! digimon#species#opponent_for_stage(stage, seed) abort
  if a:stage ==# 'rookie'
    let l:pool = ['agumon', 'betamon']
  elseif a:stage ==# 'champion'
    let l:pool = ['greymon', 'tyranomon', 'devimon', 'meramon', 'airdramon', 'seadramon', 'numemon']
  elseif a:stage ==# 'ultimate'
    let l:pool = ['metalgreymon', 'mamemon', 'monzaemon']
  else
    let l:pool = ['koromon']
  endif
  return l:pool[abs(a:seed) % len(l:pool)]
endfunction
