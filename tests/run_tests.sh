#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "=== 1. Running unit & window integration tests ==="
vim -Nu NONE -i NONE -Es \
  --cmd "set rtp+=$ROOT_DIR" \
  --cmd "let g:digimon_test_out = '$TMP_DIR/unit.log'" \
  -c "runtime plugin/digimon.vim" \
  -S "$ROOT_DIR/tests/test_digimon.vim" || {
    cat "$TMP_DIR/unit.log" 2>/dev/null || true
    exit 1
  }
cat "$TMP_DIR/unit.log"

echo ""
echo "=== 2. Running real two-process multi-session Vim sync test ==="

DATA_DIR="$TMP_DIR/shared_data"
SYNC_TS=1700100000

# Launch Session A and Session B concurrently sharing the exact same user profile
vim -Nu NONE -i NONE -Es \
  --cmd "set rtp+=$ROOT_DIR" \
  --cmd "let g:digimon_data_dir = '$DATA_DIR'" \
  --cmd "let g:digimon_profile = 'shared'" \
  --cmd "let g:digimon_time_scale = 'fast'" \
  --cmd "let g:digimon_notify_events = 0" \
  -c "runtime plugin/digimon.vim" \
  -c "call digimon#state#sync(1)" \
  -c "call digimon#state#record_vim_activity('keystrokes', 12)" \
  -c "call digimon#state#record_vim_activity('saves', 1)" \
  -c "call digimon#state#flush()" \
  -c "qall!" &
PID_A=$!

vim -Nu NONE -i NONE -Es \
  --cmd "set rtp+=$ROOT_DIR" \
  --cmd "let g:digimon_data_dir = '$DATA_DIR'" \
  --cmd "let g:digimon_profile = 'shared'" \
  --cmd "let g:digimon_time_scale = 'fast'" \
  --cmd "let g:digimon_notify_events = 0" \
  -c "runtime plugin/digimon.vim" \
  -c "call digimon#state#sync(1)" \
  -c "call digimon#state#record_vim_activity('keystrokes', 8)" \
  -c "call digimon#state#record_vim_activity('yanks', 2)" \
  -c "call digimon#state#flush()" \
  -c "qall!" &
PID_B=$!

wait "$PID_A"
wait "$PID_B"

# Now verify BOTH sessions' contributions merged cleanly without data loss,
# then Session A performs a care action and both Session A & B render the exact same frame!
vim -Nu NONE -i NONE -Es \
  --cmd "set rtp+=$ROOT_DIR" \
  --cmd "let g:digimon_data_dir = '$DATA_DIR'" \
  --cmd "let g:digimon_profile = 'shared'" \
  --cmd "let g:digimon_time_scale = 'fast'" \
  --cmd "let g:digimon_notify_events = 0" \
  -c "runtime plugin/digimon.vim" \
  -c "let st = digimon#state#sync(0)" \
  -c "if st.vim_stats.keystrokes != 20 | echo 'FAIL keystrokes=' . st.vim_stats.keystrokes | cquit! | endif" \
  -c "if st.vim_stats.saves != 1 | echo 'FAIL saves=' . st.vim_stats.saves | cquit! | endif" \
  -c "if st.vim_stats.yanks != 2 | echo 'FAIL yanks=' . st.vim_stats.yanks | cquit! | endif" \
  -c "if st.species !=# 'botamon' | echo 'FAIL species=' . st.species | cquit! | endif" \
  -c "call digimon#state#apply_action('feed_meat', $SYNC_TS)" \
  -c "let linesA = digimon#window#build_lines(digimon#state#get(), 38, 24, $SYNC_TS)" \
  -c "call writefile(linesA, '$TMP_DIR/frame_a.txt')" \
  -c "qall!"

vim -Nu NONE -i NONE -Es \
  --cmd "set rtp+=$ROOT_DIR" \
  --cmd "let g:digimon_data_dir = '$DATA_DIR'" \
  --cmd "let g:digimon_profile = 'shared'" \
  --cmd "let g:digimon_time_scale = 'fast'" \
  --cmd "let g:digimon_notify_events = 0" \
  -c "runtime plugin/digimon.vim" \
  -c "let stB = digimon#state#sync(0, $SYNC_TS)" \
  -c "if stB.current_action !=# 'eating' | echo 'FAIL session B did not see eating action: ' . stB.current_action | cquit! | endif" \
  -c "let linesB = digimon#window#build_lines(stB, 38, 24, $SYNC_TS)" \
  -c "call writefile(linesB, '$TMP_DIR/frame_b.txt')" \
  -c "qall!"

diff -u "$TMP_DIR/frame_a.txt" "$TMP_DIR/frame_b.txt"
echo "MULTI_SESSION_SYNC: PASS (both sessions merged concurrent edits & rendered identical frames!)"
echo ""
echo "=== Sample rendered Digimon window ==="
cat "$TMP_DIR/frame_a.txt"
