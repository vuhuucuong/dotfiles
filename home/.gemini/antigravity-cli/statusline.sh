#!/usr/bin/env bash
set -euo pipefail

export PATH="/home/linuxbrew/.linuxbrew/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

# Catppuccin Mocha palette (aligned with Codex & Claude status lines)
C_RESET="\033[0m"
C_BOLD="\033[1m"
C_OVERLAY="\033[38;2;108;112;134m"   # separator / muted
C_PEACH="\033[38;2;250;179;135m"     # model
C_TEAL="\033[38;2;148;226;213m"      # dir
C_MAUVE="\033[38;2;203;166;247m"     # git branch
C_BLUE="\033[38;2;137;180;250m"      # cycle mode
C_YELLOW="\033[38;2;249;226;175m"    # 5h label / warn
C_SAPPHIRE="\033[38;2;116;199;236m"  # 7d label
C_GREEN="\033[38;2;166;227;161m"     # healthy
C_RED="\033[38;2;243;139;168m"       # critical
SEP="${C_OVERLAY} · ${C_RESET}"

format_countdown() {
  local secs="${1:-0}"
  if (( secs <= 0 )); then
    printf "now"
    return
  fi
  local total_mins=$(( (secs + 59) / 60 ))
  local days=$(( total_mins / 1440 ))
  local hours=$(( (total_mins % 1440) / 60 ))
  local mins=$(( total_mins % 60 ))
  if (( days > 0 )); then
    if (( hours > 0 )); then
      printf "%dd%dh" "$days" "$hours"
    else
      printf "%dd" "$days"
    fi
  elif (( hours > 0 )); then
    if (( mins > 0 )); then
      printf "%dh%dm" "$hours" "$mins"
    else
      printf "%dh" "$hours"
    fi
  else
    printf "%dm" "$mins"
  fi
}

color_for_remaining() {
  local pct="$1"
  if (( pct <= 15 )); then
    printf "%s" "$C_RED"
  elif (( pct <= 35 )); then
    printf "%s" "$C_YELLOW"
  else
    printf "%s" "$C_GREEN"
  fi
}

color_for_used() {
  local pct="$1"
  if (( pct >= 80 )); then
    printf "%s" "$C_RED"
  elif (( pct >= 51 )); then
    printf "%s" "$C_YELLOW"
  else
    printf "%s" "$C_GREEN"
  fi
}

append_part() {
  local part="$1"
  [ -n "$part" ] || return 0
  if [ -n "$OUT" ]; then
    OUT="${OUT}${SEP}${part}"
  else
    OUT="$part"
  fi
}

format_quota_part() {
  local label="$1"
  local label_color="$2"
  local val="$3"
  local pct="$4"
  local reset_secs="$5"

  [ -n "$val" ] || return 0

  local val_color="$C_GREEN"
  if [ "$pct" -ge 0 ] 2>/dev/null; then
    val_color="$(color_for_remaining "$pct")"
  fi

  local reset_str=""
  if [ "$reset_secs" -ge 0 ] 2>/dev/null; then
    reset_str="${C_OVERLAY}($(format_countdown "$reset_secs"))${C_RESET}"
  fi

  printf "%s%s%s %s%s%s%s" "$label_color" "$label" "$C_RESET" "$val_color" "$val" "$C_RESET" "$reset_str"
}

INPUT="$(cat)"
[ -n "$INPUT" ] || exit 0

MODEL=""
DIR=""
CYCLE_MODE=""
CTX_PCT=""
Q5_VAL=""
Q5_PCT="-1"
Q5_RESET="-1"
Q7_VAL=""
Q7_PCT="-1"
Q7_RESET="-1"

{
  IFS= read -r MODEL || true
  IFS= read -r DIR || true
  IFS= read -r CYCLE_MODE || true
  IFS= read -r CTX_PCT || true
  IFS= read -r Q5_VAL || true
  IFS= read -r Q5_PCT || true
  IFS= read -r Q5_RESET || true
  IFS= read -r Q7_VAL || true
  IFS= read -r Q7_PCT || true
  IFS= read -r Q7_RESET || true
} < <(
  printf "%s" "$INPUT" | jq -r '
    def clean: tostring | gsub("[\r\n]"; " ");
    def is_active: (.value.disabled // false) != true;
    def fmt_val:
      if .value.remaining_fraction != null then
        ((.value.remaining_fraction * 100) | round | tostring) + "%"
      elif .value.remaining_amount != null then
        (.value.remaining_amount | tostring)
      else
        ""
      end;
    def fmt_pct:
      if .value.remaining_fraction != null then
        ((.value.remaining_fraction * 100) | round | tostring)
      else
        "-1"
      end;
    def fmt_reset:
      if .value.reset_in_seconds != null then
        ([(.value.reset_in_seconds | floor), 0] | max | tostring)
      elif (.value.reset_time // "") != "" then
        (((.value.reset_time | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601?) // null) as $t
          | if $t != null then ([($t - now) | floor, 0] | max | tostring) else "-1" end)
      else
        "-1"
      end;
    def pick_bucket($entries; $pool; $kind):
      ($entries | map(
        if $kind == "5h" then
          select(
            (.key | test("5h|hour"; "i"))
            or (
              (.key | test("weekly|week|7d"; "i") | not)
              and ((.value.reset_in_seconds // 0) > 0)
              and ((.value.reset_in_seconds // 0) <= 86400)
            )
          )
        else
          select(
            (.key | test("weekly|week|7d"; "i"))
            or ((.value.reset_in_seconds // 0) > 86400)
          )
        end
      )) as $candidates
      | ($candidates | map(select(.key | test($pool; "i")))) as $pooled
      | (if ($pooled | length) > 0 then $pooled else $candidates end)
      | sort_by(.key)
      | .[0];

    (.model.display_name // .model.id // "") as $mname
    | (.model.effort // "") as $effort
    | (
        if $mname == "" then ""
        elif ($effort != "" and ($mname | test($effort; "i") | not)) then "\($mname) (\($effort))"
        else $mname
        end
      ) as $model
    | (if (($model + " " + (.model.id // "")) | test("claude|gpt|opus|sonnet|haiku|3p"; "i")) then "^3p" else "^gemini" end) as $pool
    | (.workspace.current_dir // .cwd // "") as $dir
    | (.cycle_mode // "") as $mode
    | (if .context_window.used_percentage != null then (.context_window.used_percentage | round | tostring) else "" end) as $ctx
    | ((.quota // {}) | to_entries | map(select(is_active))) as $entries
    | pick_bucket($entries; $pool; "5h") as $q5
    | pick_bucket($entries; $pool; "weekly") as $q7
    | [
        ($model | clean),
        ($dir | clean),
        ($mode | clean),
        ($ctx | clean),
        (if $q5 != null then ($q5 | fmt_val | clean) else "" end),
        (if $q5 != null then ($q5 | fmt_pct | clean) else "-1" end),
        (if $q5 != null then ($q5 | fmt_reset | clean) else "-1" end),
        (if $q7 != null then ($q7 | fmt_val | clean) else "" end),
        (if $q7 != null then ($q7 | fmt_pct | clean) else "-1" end),
        (if $q7 != null then ($q7 | fmt_reset | clean) else "-1" end)
      ]
    | .[]
  ' 2>/dev/null || true
)

OUT=""

# 1. Model (with effort)
if [ -n "$MODEL" ]; then
  append_part "${C_PEACH}${C_BOLD}${MODEL}${C_RESET}"
fi

# 2. Current directory
DIR_LABEL=""
if [ -n "$DIR" ]; then
  if [ "$DIR" = "$HOME" ]; then
    DIR_LABEL="~"
  else
    DIR_LABEL="$(basename "$DIR")"
  fi
  append_part "${C_TEAL}${DIR_LABEL}${C_RESET}"
fi

# 3. Git branch
if [ -n "$DIR" ] && [ -d "$DIR" ]; then
  BRANCH="$(git -C "$DIR" symbolic-ref --short HEAD 2>/dev/null \
    || git -C "$DIR" rev-parse --short HEAD 2>/dev/null || true)"
  if [ -n "$BRANCH" ]; then
    append_part "${C_MAUVE}${BRANCH}${C_RESET}"
  fi
fi

# 4. Mode (approval / cycle mode)
if [ -n "$CYCLE_MODE" ]; then
  append_part "${C_BLUE}${CYCLE_MODE}${C_RESET}"
fi

# 5. Context used
if [ -n "$CTX_PCT" ]; then
  CTX_COLOR="$(color_for_used "$CTX_PCT")"
  append_part "${C_OVERLAY}ctx${C_RESET} ${CTX_COLOR}${CTX_PCT}%${C_RESET}"
fi

# 6. 5h remaining quota (+ minutes until reset)
Q5_PART="$(format_quota_part "5h" "$C_YELLOW" "$Q5_VAL" "$Q5_PCT" "$Q5_RESET")"
append_part "$Q5_PART"

# 7. 7d (weekly) remaining quota
Q7_PART="$(format_quota_part "7d" "$C_SAPPHIRE" "$Q7_VAL" "$Q7_PCT" "$Q7_RESET")"
append_part "$Q7_PART"

[ -n "$OUT" ] && printf "%b\n" "$OUT"
exit 0
