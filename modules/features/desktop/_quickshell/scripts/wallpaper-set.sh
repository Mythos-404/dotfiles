# Included by writeShellApplication, which supplies bash and strict mode.
temporary_theme=''

die() {
  printf 'wallpaper-set: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  [[ -z "$temporary_theme" ]] || rm -f -- "$temporary_theme"
}

read_setting() {
  local theme_file=$1 key=$2 fallback=$3
  jq -er --arg key "$key" '.[$key] // empty' "$theme_file" 2> /dev/null || printf '%s\n' "$fallback"
}

generate_theme() {
  local image=$1 mode=$2 scheme=$3 matugen_mode=$2

  if [[ $matugen_mode == auto ]]; then
    matugen_mode=smart
  fi

  timeout 60 matugen image "$image" --dry-run --json hex --mode "$matugen_mode" \
    --type "$scheme" --source-color-index 0 |
    jq -e --arg wallpaper "$image" --arg scheme "$scheme" '
      . as $root
      | {
          version: 1,
          wallpaper: $wallpaper,
          mode: $root.mode,
          scheme: $scheme,
          colors: (.colors | with_entries(.value = .value[$root.mode].color))
        }
      | if (.mode == "dark" or .mode == "light")
          and (.colors | has("primary") and has("surface") and has("on_surface"))
          and all(.colors[]; type == "string" and test("^#[0-9a-fA-F]{6}$"))
        then .
        else error("Invalid Material palette or mode")
        end
    '
}

update_rofi_link() {
  local image=$1 directory="${XDG_CONFIG_HOME:-$HOME/.config}/rofi"
  mkdir -p -- "$directory" && ln -sfn -- "$image" "$directory/.current_wallpaper"
}

main() {
  [[ $# -ge 1 && $# -le 3 ]] || die 'Usage: wallpaper-set IMAGE [auto|dark|light] [SCHEME]'
  local image state_directory theme_file mode scheme
  image=$(realpath -e -- "$1") || die 'Wallpaper does not exist'
  [[ -f "$image" ]] || die 'Wallpaper is not a file'

  state_directory="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell"
  theme_file="$state_directory/theme.json"
  mkdir -p -- "$state_directory"

  # Serialize CLI and Quickshell calls through the same lock.
  exec 9> "$state_directory/wallpaper.lock"
  flock -w 30 9 || die 'Another wallpaper change is still running'

  mode=${2:-auto}
  scheme=${3:-$(read_setting "$theme_file" scheme scheme-tonal-spot)}
  case "$mode" in
    auto | dark | light) ;;
    *) die 'Theme mode must be auto, dark or light' ;;
  esac

  # Prepare everything before changing the desktop. Publish only after success.
  temporary_theme=$(mktemp "$state_directory/.theme.XXXXXX")
  generate_theme "$image" "$mode" "$scheme" > "$temporary_theme"
  timeout 15 awww img "$image" --transition-type grow --transition-duration 1.5 --transition-fps 60
  mv -f -- "$temporary_theme" "$theme_file"

  # Rofi is optional; its compatibility link does not own the theme state.
  update_rofi_link "$image" || printf 'wallpaper-set: could not update Rofi wallpaper link\n' >&2
}

trap cleanup EXIT
main "$@"
