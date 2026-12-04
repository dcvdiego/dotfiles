# Capture: get things out of your head in under 5 seconds. See homelab docs/productivity.md.
#
#   j                 open the vault inbox at a new line, in insert mode (adds today's heading)
#   j buy bin bags    append "- buy bin bags" without opening anything
#   j - [ ] a task    lines starting with - are kept as typed (bullet-journal syntax)
#   t fix the tap     new Vikunja task in Inbox     (t +me …, t +home … for those projects)
#
# j needs VAULT (your Obsidian vault folder), e.g. in ~/.config/zsh/secrets.zsh or ~/.zshenv:
#   export VAULT="$HOME/Obsidian/vault"
# t needs ~/.config/vikunja/{token,env}: run homelab/scripts/vikunja-bootstrap.py once.

_capture_j() {
  if [[ -z $VAULT ]]; then print -u2 'j: set VAULT to your Obsidian vault folder'; return 1; fi
  local inbox="$VAULT/00 Inbox/inbox.md" today
  if [[ ! -f $inbox ]]; then print -u2 "j: no inbox at $inbox"; return 1; fi
  today="## $(date +%F)"
  grep -qxF -- "$today" "$inbox" || print -r -- $'\n'"$today" >> "$inbox"
  if (( $# )); then
    local line="$*"
    [[ $line == -* ]] || line="- $line"   # `j - [ ] task` keeps your own bullet
    print -r -- "$line" >> "$inbox" && print '→ inbox'
  else
    print -r -- '- ' >> "$inbox"
    ${EDITOR:-nvim} + -c 'startinsert!' "$inbox"
    # Nothing typed? Drop the empty bullet again.
    [[ $(tail -n 1 "$inbox") == '- ' ]] && sed -i.bak '$d' "$inbox" && rm -f "$inbox.bak"
  fi
}

_capture_t() {
  local cfg="$HOME/.config/vikunja" VIKUNJA_URL VIKUNJA_INBOX VIKUNJA_ME VIKUNJA_HOME project
  if [[ ! -r $cfg/token || ! -r $cfg/env ]]; then
    print -u2 't: run homelab/scripts/vikunja-bootstrap.py first'; return 1
  fi
  source "$cfg/env"
  project=$VIKUNJA_INBOX
  case $1 in
    +me)   project=$VIKUNJA_ME;   shift ;;
    +home) project=$VIKUNJA_HOME; shift ;;
  esac
  if (( ! $# )); then print -u2 'usage: t [+me|+home] <task>'; return 1; fi
  # Token via a header file (process substitution) so it never shows up in `ps`.
  jq -n --arg t "$*" '{title: $t}' |
    curl -fsS -X PUT "$VIKUNJA_URL/api/v1/projects/$project/tasks" \
      -H @<(print -r -- "Authorization: Bearer $(<"$cfg/token")") \
      -H 'Content-Type: application/json' --data @- |
    jq -r '"→ \(.identifier) \(.title)"'
}

# noglob: type `j - ? why is the NAS loud` or `t buy milk!` without quoting.
alias j='noglob _capture_j' t='noglob _capture_t'
