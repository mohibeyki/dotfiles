state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/monitor-menu"
state_file="$state_dir/choice"

fail() {
  printf '%s\n' "$1" >&2
  notify-send --app-name="Monitor menu" "Monitor menu" "$1" || true
  exit 1
}

monitor_field() {
  jq -r --arg name "$1" --arg field "$2" '.[] | select(.name == $name) | .[$field]' "$MONITOR_DATA"
}

if [ -n "${NIRI_SOCKET:-}" ]; then
  list_outputs() {
    niri msg --json outputs |
      jq -r '.[] | ["\(.make) \(.model) \(.serial // "Unknown")", .current_mode != null] | @tsv'
  }
  set_output() {
    niri msg output "$(monitor_field "$1" description)" "$2" >/dev/null
  }
else
  list_outputs() {
    hyprctl -j monitors all | jq -r '.[] | [.description, .disabled != true] | @tsv'
  }
  set_output() {
    local result
    result="$(hyprctl eval "$(monitor_field "$1" "$2Lua")")"
    [[ $result == ok* ]] || {
      printf '%s\n' "$result" >&2
      return 1
    }
  }
fi

refresh_outputs() {
  outputs="$(list_outputs)" || fail "Cannot read the monitors"
}

has_state() {
  grep -qxF -- "$(monitor_field "$1" description)"$'\t'"$2" <<<"$outputs"
}

is_connected() {
  has_state "$1" true || has_state "$1" false
}

label_of() {
  if [ "$1" = all ]; then
    printf '%s\n' "Both monitors"
  else
    printf '%s\n' "${1^} only"
  fi
}

saved_choice() {
  cat "$state_file" 2>/dev/null || printf '%s\n' all
}

pick_choice() {
  local choices=(all "${names[@]}") labels=() selected status=0 i
  for i in "${choices[@]}"; do
    labels+=("$(label_of "$i")")
  done

  selected="$(printf '%s\n' "${labels[@]}" |
    dms dmenu --prompt "Monitors" --no-custom --disable-history --select "$(label_of "$(saved_choice)")")" || status=$?
  case "$status" in
    0) ;;
    1) exit 0 ;;
    *) fail "Dux cannot show the menu" ;;
  esac

  for i in "${!labels[@]}"; do
    if [ "${labels[$i]}" = "$selected" ]; then
      choice="${choices[$i]}"
      return
    fi
  done
  exit 0
}

wait_until_enabled() {
  local name missing
  for _ in {1..30}; do
    refresh_outputs
    missing=false
    for name in "$@"; do
      has_state "$name" true || missing=true
    done
    [ "$missing" = false ] && return
    sleep 0.1
  done
  fail "A monitor did not turn on. No monitor was turned off"
}

mapfile -t names < <(jq -r '.[].name' "$MONITOR_DATA")
choice="${1:-}"
[ -n "$choice" ] || pick_choice

mkdir -p "$state_dir"
exec 9>"$state_dir/lock"
flock 9
refresh_outputs

persist=true
if [ "$choice" = apply ]; then
  persist=false
  choice="$(saved_choice)"
  if [ "$choice" != all ] && ! { [[ " ${names[*]} " == *" $choice "* ]] && is_connected "$choice"; }; then
    choice=all
  fi
fi

wanted=()
if [ "$choice" = all ]; then
  for name in "${names[@]}"; do
    if is_connected "$name"; then
      wanted+=("$name")
    fi
  done
  [ "${#wanted[@]}" -gt 0 ] || fail "No configured monitor is connected"
else
  [[ " ${names[*]} " == *" $choice "* ]] || fail "Unknown choice: $choice"
  is_connected "$choice" || fail "The $choice monitor is not connected"
  wanted=("$choice")
fi

for name in "${wanted[@]}"; do
  has_state "$name" true || set_output "$name" on || fail "Cannot turn on the $name monitor"
done
wait_until_enabled "${wanted[@]}"

for name in "${names[@]}"; do
  if [[ " ${wanted[*]} " != *" $name "* ]] && has_state "$name" true; then
    set_output "$name" off || fail "Cannot turn off the $name monitor"
  fi
done

if [ "$persist" = true ]; then
  printf '%s\n' "$choice" >"$state_file"
fi
