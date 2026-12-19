#!/usr/bin/env bash
# UI audit capture matrix (refs #397): one screen per run, day/dusk/night.
# Wipes user:// before each run for a deterministic fresh-boot state, except
# the title-continue shot which deliberately keeps the pause-autosaved file.
# Runs N-capture batches in parallel (software GL is ~0.6 fps single-run).
set -u
cd /root/projects/delhi-stories-godot
GODOT=/opt/godot/Godot_v4.7.2-stable_linux.x86_64
OUT=/root/projects/delhi-stories-godot/.agent/ui397
USERDIR="/root/.local/share/godot/app_userdata/Delhi Freetown Loot"
mkdir -p "$OUT"

DAY=0.5    # noon
DUSK=0.78  # golden hour
NIGHT=0.97 # deep night
BASE="--weather clear --frames 60"
PAR=${PAR:-2}

cap () {
  local name="$1"; shift
  if [ -f "$OUT/$name.png" ]; then echo "SKIP $name"; exit 0; fi
  rm -rf "$USERDIR"
  timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . \
    --rendering-driver opengl3 res://scenes/screenshot.tscn \
    -- --out "$OUT/$name.png" $BASE "$@" > "$OUT/$name.log" 2>&1
  if [ -f "$OUT/$name.png" ]; then
    echo "OK  $name  ($(grep -c 'ui screen captured' "$OUT/$name.log" 2>/dev/null) screen-tag)"
  else
    echo "FAIL $name"
  fi
}

JOBS=()

# 1. Title / legend select (time-invariant board)
JOBS+=("title|--title|90")

# 2. HUD (cards dismissed, heat for stars)
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("hud-${T%%:*}|--day ${T#*:} --no-card --no-onboard --heat 3|60")
done

# 3. First-boot controls card (fresh boot, card up)
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("firstboot-${T%%:*}|--day ${T#*:}|60")
done

# 4. Onboarding checklist (controls card dismissed)
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("onboard-${T%%:*}|--day ${T#*:} --no-card|60")
done

# 5. Toast
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("toast-${T%%:*}|--day ${T#*:} --no-card --no-onboard --toast CHANDNI-CHOWK·moonlight-bazaar|60")
done

# 6. Pause menu (+ settings-expanded variant at day)
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("pause-${T%%:*}|--day ${T#*:} --no-card --no-onboard --pause|60")
done
JOBS+=("pause-settings-day|--day $DAY --no-card --no-onboard --pause --settings|60")

# 7. Stats page + credits (day, over pause)
JOBS+=("stats-day|--day $DAY --no-card --no-onboard --stats|60")
JOBS+=("credits-day|--day $DAY --no-card --no-onboard --credits|60")

# 8. Map screen
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("map-${T%%:*}|--day ${T#*:} --no-card --no-onboard --map|60")
done

# 9. Garage prompt
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("garage-${T%%:*}|--day ${T#*:} --no-card --no-onboard --garage|60")
done

# 10. Street-food shop prompt
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("food-${T%%:*}|--day ${T#*:} --no-card --no-onboard --food|60")
done

# 11. Paan bribe prompt (heat + counter)
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("paan-${T%%:*}|--day ${T#*:} --no-card --no-onboard --paan --heat 2|60")
done

# 12. Busted / GAYA cards (extra 75-frame in-script wait)
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("busted-${T%%:*}|--day ${T#*:} --no-card --no-onboard --card busted|60")
done
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("gaya-${T%%:*}|--day ${T#*:} --no-card --no-onboard --card gaya|60")
done

# 13. Day's books ledger
for T in "day:$DAY" "dusk:$DUSK" "night:$NIGHT"; do
  JOBS+=("ledger-${T%%:*}|--day ${T#*:} --no-card --no-onboard --ledger|60")
done

# 14. Touch pad layout (forced visible, day)
JOBS+=("touch-day|--day $DAY --no-card --no-onboard --touch|60")

# 15. Title with CONTINUE runs sequentially AFTER this matrix (needs the
# pause-autosaved save.json to still be present — parallel wipes are racy).

printf '%s\n' "${JOBS[@]}" | xargs -P "$PAR" -I{} bash -c '
  IFS="|" read -r name flags frames <<< "{}"
  cd /root/projects/delhi-stories-godot
  GODOT=/opt/godot/Godot_v4.7.2-stable_linux.x86_64
  OUT=/root/projects/delhi-stories-godot/.agent/ui397
  USERDIR="/root/.local/share/godot/app_userdata/Delhi Freetown Loot"
  if [ -f "$OUT/$name.png" ]; then echo "SKIP $name"; exit 0; fi
  rm -rf "$USERDIR"
  timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . \
    --rendering-driver opengl3 res://scenes/screenshot.tscn \
    -- --out "$OUT/$name.png" --weather clear --frames "$frames" $flags \
    > "$OUT/$name.log" 2>&1
  if [ -f "$OUT/$name.png" ]; then echo "OK   $name"; else echo "FAIL $name"; fi
'
echo "=== matrix done: $(ls $OUT/*.png 2>/dev/null | wc -l) captures ==="
