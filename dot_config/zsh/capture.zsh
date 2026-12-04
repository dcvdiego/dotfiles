# Capture: get things out of your head in under 5 seconds. See homelab docs/productivity.md.
# Works in zsh and bash.
#
#   j                 open the vault inbox at a new line, in insert mode (adds today's heading)
#   j buy bin bags    append "- buy bin bags" without opening anything
#   j - [ ] a task    lines starting with - are kept as typed (bullet-journal syntax)
#   t fix the tap     new Vikunja task in Inbox     (t +me …, t +home … for those projects)
#
# j needs VAULT (your Obsidian vault folder), e.g. in ~/.config/zsh/secrets.zsh or ~/.bashrc:
#   export VAULT="$HOME/Obsidian/vault"
# t needs ~/.config/vikunja/{token,env}: run homelab/scripts/vikunja-bootstrap.py once.

_capture_j() {
  if [[ -n ${BASH_VERSION:-} ]]; then set +f; fi   # bash alias turned globbing off for the args
  if [[ -z ${VAULT:-} ]]; then printf 'j: set VAULT to your Obsidian vault folder\n' >&2; return 1; fi
  local inbox="$VAULT/00 Inbox/inbox.md" today line
  if [[ ! -f $inbox ]]; then printf 'j: no inbox at %s\n' "$inbox" >&2; return 1; fi
  today="## $(date +%F)"
  grep -qxF -- "$today" "$inbox" || printf '\n%s\n' "$today" >> "$inbox"
  if (( $# )); then
    line="$*"
    [[ $line == -* ]] || line="- $line"
    printf '%s\n' "$line" >> "$inbox" && printf '→ inbox\n'
  else
    printf -- '- \n' >> "$inbox"
    ${EDITOR:-nvim} + -c 'startinsert!' "$inbox"
    # Nothing typed? Drop the empty bullet again.
    if [[ $(tail -n 1 "$inbox") == '- ' ]]; then sed -i.bak '$d' "$inbox" && rm -f "$inbox.bak"; fi
  fi
}

_capture_t() {
  if [[ -n ${BASH_VERSION:-} ]]; then set +f; fi
  local cfg="$HOME/.config/vikunja" VIKUNJA_URL VIKUNJA_INBOX VIKUNJA_ME VIKUNJA_HOME project
  if [[ ! -r $cfg/token || ! -r $cfg/env ]]; then
    printf 't: run homelab/scripts/vikunja-bootstrap.py first\n' >&2; return 1
  fi
  source "$cfg/env"
  project=$VIKUNJA_INBOX
  case ${1:-} in
    +me)   project=$VIKUNJA_ME;   shift ;;
    +home) project=$VIKUNJA_HOME; shift ;;
  esac
  if (( ! $# )); then printf 'usage: t [+me|+home] <task>\n' >&2; return 1; fi
  # Token via a header file (process substitution) so it never shows up in `ps`.
  jq -n --arg t "$*" '{title: $t}' |
    curl -fsS -X PUT "$VIKUNJA_URL/api/v1/projects/$project/tasks" \
      -H @<(printf 'Authorization: Bearer %s\n' "$(<"$cfg/token")") \
      -H 'Content-Type: application/json' --data @- |
    jq -r '"→ \(.identifier) \(.title)"'
}

# Type `j - ? why is the NAS loud` or `t buy milk!` without quoting: no globbing for the args.
if [[ -n ${ZSH_VERSION:-} ]]; then
  alias j='noglob _capture_j' t='noglob _capture_t'
else
  alias j='set -f; _capture_j' t='set -f; _capture_t'
fi
