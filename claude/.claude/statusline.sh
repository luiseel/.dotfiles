#!/bin/bash
input=$(cat)

# Parse all fields in one jq call. Numbers become integers so bash arithmetic is safe.
# The 0x1f separator keeps empty fields (a tab separator would collapse them).
# Control characters in values become spaces so one value cannot split the line.
IFS=$'\x1f' read -r MODEL DIR PCT DURATION_MS REPO WORKTREE WT_BRANCH RL5 RL7 EFFORT SESSION < <(
  printf '%s' "$input" | jq -r '
    def int: if type == "number" then floor else empty end;
    [
      .model.display_name // "",
      .workspace.current_dir // "",
      (.context_window.used_percentage | int) // 0,
      (.cost.total_duration_ms | int) // 0,
      (.workspace.repo | if . then "\(.owner)/\(.name)" else "" end),
      .worktree.name // .workspace.git_worktree // "",
      .worktree.branch // "",
      (.rate_limits.five_hour.used_percentage | int) // "",
      (.rate_limits.seven_day.used_percentage | int) // "",
      .effort.level // "",
      .session_name // ""
    ] | map(tostring | gsub("[[:cntrl:]]"; " ")) | join("\u001f")'
)

CYAN='\033[36m'; GREEN='\033[32m'; YELLOW='\033[33m'; RED='\033[31m'; RESET='\033[0m'

# Color a percentage: green < 70, yellow < 90, red otherwise
pct_color() {
  if [ "$1" -ge 90 ]; then echo "$RED"; elif [ "$1" -ge 70 ]; then echo "$YELLOW"; else echo "$GREEN"; fi
}

# Draw a 10-cell bar for a percentage
make_bar() {
  local filled=$(($1 > 100 ? 10 : $1 / 10)) fill pad
  printf -v fill "%${filled}s" ""; printf -v pad "%$((10 - filled))s" ""
  echo "${fill// /█}${pad// /░}"
}

# Bar of what is left of a rate limit, colored by how much is used
limit_left() {
  local left=$(($1 > 100 ? 0 : 100 - $1))
  echo "$(pct_color "$1")$(make_bar "$left")${RESET}"
}

BAR_COLOR=$(pct_color "$PCT")
BAR=$(make_bar "$PCT")

MINS=$((DURATION_MS / 60000)); SECS=$(((DURATION_MS % 60000) / 1000))

# Prefer the worktree branch from Claude Code, else ask git in the session directory
BRANCH="$WT_BRANCH"
[ -z "$BRANCH" ] && [ -n "$DIR" ] && BRANCH=$(git -C "$DIR" branch --show-current 2>/dev/null)

# Mark uncommitted changes, untracked files included. No optional locks, so this
# never blocks a git command that runs at the same time.
DIRTY=""
[ -n "$BRANCH" ] && [ -n "$DIR" ] &&
  [ -n "$(git --no-optional-locks -C "$DIR" status --porcelain 2>/dev/null | head -n 1)" ] && DIRTY="*"

LIMITS=""
[ -n "$RL5" ] && LIMITS+=" | s: $(limit_left "$RL5")"
[ -n "$RL7" ] && LIMITS+=" | w: $(limit_left "$RL7")"

[ -n "$EFFORT" ] && MODEL="$MODEL · $EFFORT"

LOC="${DIR##*/}"
[ -n "$REPO" ] && LOC="$REPO"

# Dynamic text goes through %s so backslashes in names are not interpreted
printf '%b[%s]%b %s' "$CYAN" "$MODEL" "$RESET" "$LOC"
[ -n "$BRANCH" ] && printf ' | %s%b%s%b' "$BRANCH" "$YELLOW" "$DIRTY" "$RESET"
[ -n "$WORKTREE" ] && printf ' | %bwt:%s%b' "$YELLOW" "$WORKTREE" "$RESET"
[ -n "$SESSION" ] && printf ' | %s' "$SESSION"
printf '\n'
printf '%b%s%b %s%%%b | %sm %ss\n' \
  "$BAR_COLOR" "$BAR" "$RESET" "$PCT" "$LIMITS" "$MINS" "$SECS"
