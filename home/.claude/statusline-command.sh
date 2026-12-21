#!/bin/sh

export PATH="/home/linuxbrew/.linuxbrew/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

# --- config ---
CACHE_FILE="${CLAUDE_USAGE_CACHE_FILE:-/tmp/.claude_usage_cache}"

# --- colors (Catppuccin Mocha palette, aligned with Codex & Antigravity) ---
C_RESET="\033[0m"
C_BOLD="\033[1m"
C_OVERLAY="\033[38;2;108;112;134m"   # separator / muted
C_PEACH="\033[38;2;250;179;135m"     # model
C_TEAL="\033[38;2;148;226;213m"      # dir
C_MAUVE="\033[38;2;203;166;247m"     # git branch
C_YELLOW="\033[38;2;249;226;175m"    # 5h label / warn
C_SAPPHIRE="\033[38;2;116;199;236m"  # 7d label
C_GREEN="\033[38;2;166;227;161m"     # healthy
C_RED="\033[38;2;243;139;168m"       # critical
SEP="${C_OVERLAY} · ${C_RESET}"

# Parse an ISO 8601 timestamp to epoch seconds (GNU date then BSD date).
iso_to_epoch() {
  date -d "$1" "+%s" 2>/dev/null && return 0
  clean=$(printf '%s' "$1" | sed -E 's/\.[0-9]+//; s/Z$/+0000/; s/([+-][0-9][0-9]):([0-9][0-9])$/\1\2/')
  [ -n "$clean" ] || return 1
  date -j -f "%Y-%m-%dT%H:%M:%S%z" "$clean" "+%s" 2>/dev/null \
    || date -u -j -f "%Y-%m-%dT%H:%M:%S" "$clean" "+%s" 2>/dev/null
}

# Compact ceiling-minute countdown: 4h35m, 6d23h, 45m, 1m, now.
format_countdown() {
  reset_epoch=$(iso_to_epoch "$1") || return
  [ -n "$reset_epoch" ] || return
  now_epoch=$(date -u "+%s")
  secs=$(( reset_epoch - now_epoch ))
  if [ "$secs" -le 0 ]; then
    printf "now"
    return
  fi
  total_mins=$(( (secs + 59) / 60 ))
  days=$(( total_mins / 1440 ))
  hours=$(( (total_mins % 1440) / 60 ))
  mins=$(( total_mins % 60 ))
  if [ "$days" -gt 0 ]; then
    if [ "$hours" -gt 0 ]; then
      printf "%dd%dh" "$days" "$hours"
    else
      printf "%dd" "$days"
    fi
  elif [ "$hours" -gt 0 ]; then
    if [ "$mins" -gt 0 ]; then
      printf "%dh%dm" "$hours" "$mins"
    else
      printf "%dh" "$hours"
    fi
  else
    printf "%dm" "$mins"
  fi
}

color_for_remaining() {
  if [ "$1" -le 15 ]; then
    printf "%s" "$C_RED"
  elif [ "$1" -le 35 ]; then
    printf "%s" "$C_YELLOW"
  else
    printf "%s" "$C_GREEN"
  fi
}

color_for_used() {
  if [ "$1" -ge 80 ]; then
    printf "%s" "$C_RED"
  elif [ "$1" -ge 51 ]; then
    printf "%s" "$C_YELLOW"
  else
    printf "%s" "$C_GREEN"
  fi
}

clamp_remaining() {
  rem=$(( 100 - $1 ))
  if [ "$rem" -lt 0 ]; then
    rem=0
  elif [ "$rem" -gt 100 ]; then
    rem=100
  fi
  printf "%d" "$rem"
}

append_part() {
  [ -n "$1" ] || return 0
  if [ -n "$OUT" ]; then
    OUT="${OUT}${SEP}${1}"
  else
    OUT="$1"
  fi
}

format_quota_part() {
  label="$1"
  label_color="$2"
  used_pct="$3"
  reset_ts="$4"

  [ -n "$used_pct" ] || return 0
  rem_pct=$(clamp_remaining "$used_pct")
  val_color=$(color_for_remaining "$rem_pct")

  reset_str=""
  if [ -n "$reset_ts" ]; then
    delta=$(format_countdown "$reset_ts")
    if [ -n "$delta" ]; then
      reset_str="${C_OVERLAY}(${delta})${C_RESET}"
    fi
  fi

  printf "%s%s%s %s%s%%%s%s" "$label_color" "$label" "$C_RESET" "$val_color" "$rem_pct" "$C_RESET" "$reset_str"
}

input=$(cat)
[ -n "$input" ] || exit 0

parsed=$(printf '%s' "$input" | jq -r '
  def clean: tostring | gsub("[\r\n]"; " ");
  [
    ((.model.display_name // "") | clean),
    ((.workspace.current_dir // .cwd // "") | clean),
    (if .context_window.used_percentage != null then (.context_window.used_percentage | round | tostring) else "" end)
  ] | .[]
' 2>/dev/null)

model=$(printf '%s\n' "$parsed" | sed -n '1p')
dir=$(printf '%s\n' "$parsed" | sed -n '2p')
ctx_pct=$(printf '%s\n' "$parsed" | sed -n '3p')

five_h_used=""
seven_d_used=""
five_h_reset=""
seven_d_reset=""
if [ -f "$CACHE_FILE" ]; then
  five_h_used=$(sed -n '1p' "$CACHE_FILE")
  seven_d_used=$(sed -n '2p' "$CACHE_FILE")
  five_h_reset=$(sed -n '3p' "$CACHE_FILE")
  seven_d_reset=$(sed -n '4p' "$CACHE_FILE")
else
  bash "$HOME/.claude/fetch-usage.sh" >/dev/null 2>&1 &
fi

OUT=""

# 1. Model
if [ -n "$model" ]; then
  append_part "${C_PEACH}${C_BOLD}${model}${C_RESET}"
fi

# 2. Current directory
if [ -n "$dir" ]; then
  if [ "$dir" = "$HOME" ]; then
    dir_name="~"
  else
    dir_name=$(basename "$dir")
  fi
  append_part "${C_TEAL}${dir_name}${C_RESET}"
fi

# 3. Git branch
if [ -n "$dir" ] && [ -d "$dir" ]; then
  branch=$(git -C "$dir" symbolic-ref --short HEAD 2>/dev/null \
        || git -C "$dir" rev-parse --short HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    append_part "${C_MAUVE}${branch}${C_RESET}"
  fi
fi

# 4. Context used
if [ -n "$ctx_pct" ]; then
  ctx_color=$(color_for_used "$ctx_pct")
  append_part "${C_OVERLAY}ctx${C_RESET} ${ctx_color}${ctx_pct}%${C_RESET}"
fi

# 5. 5h remaining quota (+ minutes until reset)
q5_part=$(format_quota_part "5h" "$C_YELLOW" "$five_h_used" "$five_h_reset")
append_part "$q5_part"

# 6. 7d remaining quota
q7_part=$(format_quota_part "7d" "$C_SAPPHIRE" "$seven_d_used" "$seven_d_reset")
append_part "$q7_part"

[ -n "$OUT" ] && printf "%b\n" "$OUT"
exit 0
