die() {
  printf 'clipboard-action: %s\n' "$*" >&2
  exit 1
}

[[ $# -eq 2 ]] || die 'Usage: clipboard-action copy|delete ID'
action=$1
identifier=$2
[[ "$identifier" =~ ^[0-9]+$ ]] || die 'Clipboard entry ID must be numeric'

case "$action" in
  copy)
    # Decode fully before touching the clipboard: a missing ID must leave it intact.
    content=$(mktemp)
    trap 'rm -f -- "$content"' EXIT
    printf '%s' "$identifier" | cliphist decode > "$content" || die 'Could not decode clipboard entry'

    # One path for both text and images; bytes never enter shell variables or QML.
    mime=$(file --brief --mime-type -- "$content")
    wl-copy --type "$mime" < "$content"
    ;;
  delete)
    printf '%s' "$identifier" | cliphist delete
    ;;
  *) die 'Action must be copy or delete' ;;
esac
