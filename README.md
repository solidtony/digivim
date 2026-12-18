# Digivim — Digimon Virtual Pet for Vim

A native Vim plugin that raises a classic **Digital Monster (Ver. 1)** virtual pet right inside Vim. Your Digimon hatches from a Digitama and progresses through every life stage based on your Vim typing, motions, edits, commands, saves, and care actions.

## Features

- **Authentic V-Pet Lifecycle**: Full Digital Monster Ver. 1 roster and branching evolution tree:
  - **Egg**: `Digitama` (typing warms & hatches it faster!)
  - **Baby I**: `Botamon`
  - **Baby II**: `Koromon`
  - **Rookie**: `Agumon`, `Betamon`
  - **Champion**: `Greymon`, `Tyranomon`, `Devimon`, `Meramon`, `Airdramon`, `Seadramon`, `Numemon`
  - **Ultimate**: `MetalGreymon`, `Mamemon`, `Monzaemon`
- **Authentic 16×16 V-Pet Pixel Sprites (32×16 LCD Screen)**:
  - Every Digimon and V-Pet prop (`poop`, `meat`, `vitamin`, `skull`, `zzz`, `dumbbell`, `CRT gravestone`) is rendered from **16×16 / 8×8 monochrome dot-matrix pixel bitmaps** composited onto a classic **32×16 Digital Monster LCD screen** (no ASCII art).
  - Renders with crisp square **Unicode half-block pixels (`▀▄█`)** in any terminal, compact **Braille pixels** in small horizontal/mini panes, and automatically upgrades to **native Vim 9.2 graphical LCD images** (`+image_popup` over Kitty/Sixel/GUI) when available!
- **Driven by Vim Controls & Typing (Anti-Spam Cooldown + Variety MAX XP)**:
  - Tracks 6 distinct Vim control categories: insert **typing**, cursor/window **motions**, normal-mode **edits**, **yanks/deletes**, **Ex commands**, and buffer **saves**.
  - **Anti-Spam Cooldown**: Repeating the same key (e.g., holding `a` or `j`) or spamming a single command builds cooldown heat and rapidly diminishes XP (`100% → 60% → 30% → 10% → 0%`) until the cooldown clears (`g:digimon_spam_cooldown`) or you switch controls.
  - **Variety MAX XP Bonus**: Mixing a rich variety of Vim controls within `g:digimon_variety_window` scales XP from `70%` (1 control) up to **`150% MAX XP`** when all 6 Vim control categories are active!
- **Real Movable & Resizable Vim Window**: Lives in a genuine Vim split window (`__Digimon__`) that responds to all standard `Ctrl-W` commands (`Ctrl-W H/J/K/L`, `Ctrl-W >/<`, `Ctrl-W +/-`, `Ctrl-W =`). Automatically adapts between **Full LCD**, **Horizontal Dock Strip**, and **Mini** layouts as you resize or move it.
- **Persistent Configurable Profiles**: Saves state across sessions automatically to a `default` profile in your user data directory (`~/.local/share/digivim/profiles/default/state.json`), or switch/create named profiles via `g:digimon_profile`, `$DIGIMON_PROFILE`, or `:DigimonProfile <name>`.
- **Multi-Session Shared State & Synchronized Behavior**: Open two (or more) Vim sessions for the same user/profile and both share the exact same Digimon using atomic file locking and atomic JSON writes. Typing or feeding in Session A immediately updates Session B, and deterministic wall-clock animation keeps the pet moving and acting in lockstep across all open sessions.

## Installation

### Native Vim 8/9 Packages

```sh
git clone <repo-url> ~/.vim/pack/plugins/start/digivim
```

### vim-plug

```vim
Plug '/path/to/tamagotchi'
```

### Quick Trial Without Installing

```sh
vim --cmd "set rtp+=/home/solidtony/Downloads/projs/tamagotchi" -c DigimonOpen
```

## Usage

### Commands

| Command | Description |
| :--- | :--- |
| `:DigimonOpen` | Open the Digimon window (keeps cursor in your file) |
| `:DigimonClose` | Hide the Digimon window (pet keeps living in background) |
| `:DigimonToggle` | Toggle the Digimon window |
| `:DigimonFeed [meat\|vitamin]` | Feed meat (`+Hunger`) or vitamin (`+Strength/+Energy`) |
| `:DigimonTrain` | Train (`+Training`, `+Strength`, `+XP`, `-Weight`) |
| `:DigimonClean` | Flush poop before it causes sickness |
| `:DigimonHeal` | Give medicine when sick/injured |
| `:DigimonLights` | Toggle lights off/on (sleep/wake) |
| `:DigimonBattle` | Spar against a wild Digimon (`+XP`, tracks win rate) |
| `:DigimonStatus` | Show full vitals, Vim stats, battle record, and Dex |
| `:DigimonProfile [name]` | List or switch/create profiles |
| `:DigimonReset[!]` | Hatch a new Digitama (keeps discovered Dex) |
| `:DigimonSync` | Force immediate sync and redraw |

### In-Window Controls

Switch into the Digimon window (`Ctrl-W w` or `Ctrl-W l`) and press:

- `f` Feed Meat | `v` Give Vitamin | `t` Train | `b` Battle
- `c` Clean Poop | `h` Heal | `l` Toggle Lights
- `p` Switch Profile | `i` Full Status | `R` New Egg | `r` Sync Now | `?` Help | `q` Hide Window

### Moving & Resizing the Window

Because `__Digimon__` is a standard Vim window, every `Ctrl-W` shortcut works naturally:

- `Ctrl-W J` / `Ctrl-W K` — Dock horizontally at the bottom or top (switches to compact strip layout!)
- `Ctrl-W H` / `Ctrl-W L` — Dock vertically on the left or right
- `Ctrl-W >` / `Ctrl-W <` / `Ctrl-W +` / `Ctrl-W -` / `Ctrl-W =` — Resize freely

## Configuration

Add to your `~/.vimrc`:

```vim
" Profile to load on startup (defaults to 'default' in user data dir)
let g:digimon_profile = 'default'

" Open the Digimon window automatically when starting Vim
let g:digimon_auto_open = 1

" Lifecycle speed: 'fast' (demo/minutes), 'session' (default), 'realtime' (classic days), or number
let g:digimon_time_scale = 'session'

" Offline decay while Vim is closed: 'gentle' (default, won't kill pet overnight) or 'strict'
let g:digimon_offline_decay = 'gentle'

" Anti-spam cooldown (seconds) & variety bonus rolling window (seconds)
let g:digimon_spam_cooldown = 15
let g:digimon_variety_window = 90

" Initial split placement & dimensions
let g:digimon_window_position = 'botright vsplit'
let g:digimon_window_width = 38
let g:digimon_window_height = 23

" Sprite renderer: 'bitmap' (default, crisp Unicode half-block pixels everywhere),
" 'braille' (compact Braille pixels), or 'image' (opt-in Vim 9.2 Kitty/Sixel/GUI image)
let g:digimon_renderer = 'bitmap'
let g:digimon_image_scale = 5

" Set to 0 for pure ASCII fallback UI
let g:digimon_use_unicode = 1
```

## Running Tests

```sh
./tests/run_tests.sh
```
