const fs = require('fs');
const path = require('path');
const { createHash } = require('crypto');
const { getClaudeDir, readModeFlag, writeModeFlag } = require('./ponytail-config');

const statePath = path.join(getClaudeDir(), '.ponytail-active');

// Claude Code hands every hook its project dir, so the live mode is kept per
// project and concurrent sessions in different repos stop overwriting each other.
// shortcut: sessions in the SAME repo still share one mode, and the band reads the
// shared flag (last write wins); key by session_id if either matters.
const projectDir = (process.env.CLAUDE_PROJECT_DIR || '').trim();
const projectStatePath = projectDir
  ? path.join(getClaudeDir(), 'ponytail-modes',
    createHash('sha256').update(path.normalize(projectDir)).digest('hex'))
  : null;

// The shared flag is still written, for the band.
function setMode(mode) {
  for (const file of [projectStatePath, statePath]) {
    if (file) writeModeFlag(file, mode);
  }
}

function clearMode() {
  for (const file of [projectStatePath, statePath]) {
    if (file) try { fs.unlinkSync(file); } catch (e) {}
  }
}

// Live mode written by activate/mode-tracker. Absent flag = ponytail off.
// Anything but a known mode counts as absent: callers echo it into the model's context.
function readMode() {
  return readModeFlag(projectStatePath || statePath);
}

// Synchronous: every hook calls process.exit() right after this, and on macOS a pipe
// write is async, so a pending write died with the process.
function writeOut(text) {
  fs.writeSync(1, text);
}

// SessionStart and UserPromptSubmit accept raw stdout, but SubagentStart needs the
// hookSpecificOutput JSON form or the context is dropped.
function writeHookOutput(event, context = '') {
  if (event === 'SubagentStart') {
    writeOut(JSON.stringify(
      { hookSpecificOutput: { hookEventName: event, additionalContext: context } }));
    return;
  }
  writeOut(context);
}

module.exports = {
  clearMode,
  readMode,
  setMode,
  writeHookOutput,
};
