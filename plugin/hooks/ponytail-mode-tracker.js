#!/usr/bin/env node
// ponytail — UserPromptSubmit hook to track which ponytail mode is active
// Inspects user input for /ponytail commands and writes mode to flag file

const fs = require('fs');
const path = require('path');
const { getClaudeDir, getDefaultMode, isDeactivationCommand, writeDefaultMode } = require('./ponytail-config');
const { clearMode, readMode, setMode, writeHookOutput } = require('./ponytail-runtime');

// Every form the level skill can be typed in: bare, plugin-namespaced, or upstream's namespace.
const COMMANDS = ['/ponytail', '/benjys-ponytail:ponytail', '/ponytail:ponytail'];

let input = '';
let done = false;

function finish() {
  if (done) return;
  done = true;
  try {
    // Strip UTF-8 BOM some shells prepend when piping (breaks JSON.parse)
    const data = JSON.parse(input.replace(/^﻿/, ''));
    const prompt = (data.prompt || '').trim().toLowerCase();
    const parts = prompt.split(/\s+/);

    if (COMMANDS.includes(parts[0])) {
      const arg = parts[1] || '';

      // `/ponytail default <mode>` persists the default to config (survives
      // restarts). Plain switches stay session-scoped ("sticks until session
      // end"), so this is the only path that writes config.
      if (arg === 'default') {
        const dmode = parts[2];
        if (dmode === 'off' || dmode === 'lite' || dmode === 'full' || dmode === 'ultra') {
          let notice;
          try {
            writeDefaultMode(dmode);
            notice = 'PONYTAIL DEFAULT SET — new sessions start in ' + dmode + '.';
          } catch (error) {
            if (error.code !== 'PONYTAIL_CONFIG_HARDLINK' && error.code !== 'PONYTAIL_CONFIG_INVALID') throw error;
            notice = 'PONYTAIL DEFAULT NOT SAVED. ' + error.message;
          }
          writeHookOutput('UserPromptSubmit', notice);
        }
        return; // don't fall through to the session-mode switch
      }

      // `/ponytail band [on|off]` shows or hides the band above the prompt
      // (hooks/band reads this flag). It outlives the session; absent = shown.
      if (arg === 'band') {
        const flag = path.join(getClaudeDir(), '.ponytail-band');
        let hidden = false;
        try { hidden = fs.readFileSync(flag, 'utf8').trim() === 'off'; } catch (e) {}
        const show = parts[2] === 'on' ? true : parts[2] === 'off' ? false : hidden;
        if (show) {
          try { fs.unlinkSync(flag); } catch (e) {}
        } else {
          fs.mkdirSync(path.dirname(flag), { recursive: true });
          fs.writeFileSync(flag, 'off');
        }
        writeHookOutput('UserPromptSubmit', show
          ? 'PONYTAIL BAND ON: the band shows above the prompt again. The ponytail level is unchanged. Confirm in one short line.'
          : 'PONYTAIL BAND OFF: the band above the prompt is hidden, `/ponytail band` brings it back. The ponytail level is unchanged. Confirm in one short line.');
        return;
      }

      if (arg === 'off') {
        clearMode();
        writeHookOutput('UserPromptSubmit', 'PONYTAIL MODE OFF');
        return;
      }

      if (arg === 'lite' || arg === 'full' || arg === 'ultra') {
        setMode(arg);
        writeHookOutput('UserPromptSubmit', 'PONYTAIL MODE CHANGED — level: ' + arg);
        return;
      }

      if (arg === '') {
        // Bare /ponytail switches ponytail on: off → the default level (full if
        // the default is off too); already on → keep the level, report it.
        const live = readMode();
        if (live && live !== 'off') {
          writeHookOutput('UserPromptSubmit', 'PONYTAIL MODE ACTIVE — level: ' + live);
        } else {
          const mode = getDefaultMode() === 'off' ? 'full' : getDefaultMode();
          setMode(mode);
          writeHookOutput('UserPromptSubmit', 'PONYTAIL MODE CHANGED — level: ' + mode);
        }
      }
      return;
    }

    if (isDeactivationCommand(prompt)) {
      clearMode();
      writeHookOutput('UserPromptSubmit', 'PONYTAIL MODE OFF');
    }
  } catch (e) {
    // Silent fail
  }
}

process.stdin.setEncoding('utf8');
process.stdin.on('data', chunk => { input += chunk; });
// Exit on 'end', not just finish(): the fallback timer below must stay ref'd so it
// can fire when stdin is stuck, and would otherwise keep the process alive 1000ms.
process.stdin.on('end', () => { finish(); process.exit(0); });
// Never hang the session: on error, or after a short fallback, process whatever
// arrived and exit.
process.stdin.on('error', () => { finish(); process.exit(0); });
setTimeout(() => { finish(); process.exit(0); }, 1000);
