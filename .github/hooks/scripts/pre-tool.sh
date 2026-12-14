#!/usr/bin/env bash
# preToolUse: the same command, path and secret policies Claude Code enforces.
#
# Verdicts: "deny" blocks the call. "ask" prompts a human on interactive
# surfaces; the cloud agent has nobody to ask and treats it as a denial, which
# is the intended result for guardrail files. Staying silent allows the call.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

copilot_require_jq
copilot_read_input

case "$TOOL_NAME" in
  bash | powershell | shell)
    command="$(arg '.command // .script')"
    [[ -n "$command" ]] || exit 0
    apply_copilot_policy "$POLICY_DIR/command-policy.sh" "$command"
    ;;

  view | read | grep | glob)
    path="$(target_path)"
    [[ -n "$path" ]] || exit 0
    apply_copilot_policy "$POLICY_DIR/path-policy.sh" read "$path"
    ;;

  create | edit | write | str_replace | insert | apply_patch)
    path="$(target_path)"
    [[ -z "$path" ]] || apply_copilot_policy "$POLICY_DIR/path-policy.sh" write "$path"
    case "$path" in
      .claude/hooks/policy/secret-patterns.txt | scripts/agent-config/tests/*) exit 0 ;;
    esac
    # Scanned even when no path was recognised (a patch names its files inside
    # its own text), so a credential cannot ride in on an unknown payload shape.
    content="$(arg '.file_text // .content // .new_str // .new_string // .newString // .patch // .input')"
    if [[ -n "$content" ]]; then
      apply_copilot_policy "$POLICY_DIR/secret-scan.sh" <<<"$content"
    fi
    ;;
esac

exit 0
