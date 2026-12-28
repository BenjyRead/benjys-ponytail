#!/usr/bin/env bash
# ponytail — UserPromptSubmit: /ponytail commands and the stop phrases change the level.
. "$(dirname "$0")/lib.sh"

read_input
prompt=$(json_str prompt)
prompt=${prompt//\\n/ }
prompt=${prompt//\\t/ }
prompt=${prompt//\\r/ }
prompt=$(printf '%s' "$prompt" | tr '[:upper:]' '[:lower:]')
read -r cmd arg arg2 _ <<<"$prompt"

case $cmd in
  /ponytail | /benjys-ponytail:ponytail) ;;
  *)
    # Only the whole message counts: "add a normal mode toggle" must not switch ponytail off.
    phrase=$(printf '%s' "$prompt" | sed 's/^[[:space:]]*//; s/[.!?[:space:]]*$//')
    if [ "$phrase" = 'stop ponytail' ] || [ "$phrase" = 'normal mode' ]; then
      clear_mode
      printf 'PONYTAIL MODE OFF'
    fi
    exit 0
    ;;
esac

case $arg in
  default)
    # The only command that outlives the session: new sessions start at this level.
    case $arg2 in
      off | lite | full | ultra)
        if write_flag "$DEFAULT_FILE" "$arg2"; then
          printf 'PONYTAIL DEFAULT SET — new sessions start in %s.' "$arg2"
        else
          printf 'PONYTAIL DEFAULT NOT SAVED. Cannot write %s.' "$DEFAULT_FILE"
        fi
        ;;
    esac
    ;;
  band)
    # hooks/band reads this flag; absent = shown.
    flag=$CLAUDE_DIR/.ponytail-band
    case $arg2 in
      on) show=1 ;;
      off) show= ;;
      *) [ "$(read_file "$flag" | tr -d '[:space:]')" = off ] && show=1 || show= ;;
    esac
    if [ -n "$show" ]; then
      rm -f "$flag"
      printf 'PONYTAIL BAND ON: the band shows above the prompt again. The ponytail level is unchanged. Confirm in one short line.'
    else
      write_flag "$flag" off
      # shellcheck disable=SC2016 # the backticks are markdown for the model
      printf 'PONYTAIL BAND OFF: the band above the prompt is hidden, `/ponytail band` brings it back. The ponytail level is unchanged. Confirm in one short line.'
    fi
    ;;
  off)
    clear_mode
    printf 'PONYTAIL MODE OFF'
    ;;
  lite | full | ultra)
    set_mode "$arg"
    printf 'PONYTAIL MODE CHANGED — level: %s' "$arg"
    ;;
  '')
    # Bare /ponytail: on → report the level; off → the default level (full if that is off too).
    live=$(read_mode)
    if [ -n "$live" ] && [ "$live" != off ]; then
      printf 'PONYTAIL MODE ACTIVE — level: %s' "$live"
    else
      mode=$(default_mode)
      [ "$mode" != off ] || mode=full
      set_mode "$mode"
      printf 'PONYTAIL MODE CHANGED — level: %s' "$mode"
    fi
    ;;
esac
