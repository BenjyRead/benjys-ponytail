#!/usr/bin/env bash
# ponytail — SubagentStart: SessionStart context never reaches subagents, so send them the rules too.
# PONYTAIL_SUBAGENT_MATCHER (an extended regex, case-insensitive) limits this to matching agent types.
. "$(dirname "$0")/lib.sh"

mode=$(read_mode)
case $mode in lite | full | ultra) ;; *) exit 0 ;; esac

# Skip only on a definite mismatch: no agent type or a bad regex (grep status 2) still injects.
if [ -n "${PONYTAIL_SUBAGENT_MATCHER:-}" ]; then
  read_input
  agent=$(json_str agent_type)
  if [ -n "$agent" ]; then
    printf '%s' "$agent" | grep -Eiq -- "$PONYTAIL_SUBAGENT_MATCHER" 2>/dev/null
    [ $? -ne 1 ] || exit 0
  fi
fi

# SubagentStart drops plain stdout: it needs the hookSpecificOutput JSON form.
text=$(rules "$mode"; printf x)
text=${text%x}
text=${text//\\/\\\\}
text=${text//\"/\\\"}
text=${text//$'\t'/\\t}
text=${text//$'\r'/\\r}
text=${text//$'\n'/\\n}
printf '{"hookSpecificOutput":{"hookEventName":"SubagentStart","additionalContext":"%s"}}' "$text"
