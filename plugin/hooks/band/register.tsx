import { atom, read, update } from "claude-code";
import type { EngineInterface, Register } from "claude-code";

import type { Band } from "./types";

const LEVELS = ["off", "lite", "full", "ultra"];
const band = atom(
    { plugin: "benjys-ponytail", key: "band" } as const,
    { level: "off" } as Band,
);

// Windows sets USERPROFILE, not HOME.
const home = async ($: EngineInterface) =>
    (await $.env.get("HOME")) ?? (await $.env.get("USERPROFILE"));
const claudeDir = async ($: EngineInterface) =>
    (await $.env.get("CLAUDE_CONFIG_DIR")) ?? `${await home($)}/.claude`;

// `/ponytail band off` (the prompt hook) leaves "off" here to hide the band. Absent flag = shown.
// $.fs.read rejects on a missing file; read that as empty.
const readFlag = async ($: EngineInterface, name: string) =>
    (await $.fs.read(`${await claudeDir($)}/${name}`).catch(() => "")).trim();

const bandHidden = async ($: EngineInterface) =>
    (await readFlag($, ".ponytail-band")) === "off";

// The level ponytail's own hooks write. Absent flag = off.
// shortcut: the shared flag, so two sessions in different repos show the last switch; read the per-project flag if that matters.
async function readLevel($: EngineInterface): Promise<string> {
    const level = await readFlag($, ".ponytail-active");
    return LEVELS.includes(level) ? level : "off";
}

const refresh = async ($: EngineInterface) => {
    const level = await readLevel($);
    await update($, band, () => ({ level }));
};

export const register: Register = (on) => {
    on("session.start", async ($, e, next) => {
        await refresh($);
        return next(e);
    }).catch(($, e, next) => next(e));

    // Level switches land in the flag during the turn; show them once it ends.
    on("turn.complete", async ($, e, next) => {
        if (e.agentId === undefined) await refresh($);
        return next(e);
    }).catch(($, e, next) => next(e));

    // /clear, /resume and /branch go on under another session id with no session.start.
    on(
        "command.run",
        { command: ["clear", "resume", "branch"] },
        async ($, e, next) => {
            const result = await next(e);
            await refresh($);
            return result;
        },
    ).catch(($, e, next) => next(e));

    on("ui.render", { component: "AbovePrompt" }, async ($, e, next) => {
        if (e.props.hasSurvey || (await bandHidden($))) return next(e);
        // Other mods share this slot: draw theirs below ours instead of replacing it.
        // next(e) rejects only when nothing answers beneath (the test harness): the band still draws.
        const below = await next(e).catch(() => undefined);

        const { level } = await read($, band);
        // A click moves to the next level through the same command a person types.
        const cycle = async () => {
            const nextLevel =
                LEVELS[(LEVELS.indexOf(level) + 1) % LEVELS.length];
            await update($, band, () => ({ level: nextLevel }));
            await $.command.run({
                command: "benjys-ponytail:ponytail",
                args: nextLevel,
            });
        };

        const { Box, Text, Button } = $.ui.resolve(e);
        const mine = (
            <Box flexDirection="row" alignItems="center">
                <Button key="level" plain onPress={cycle}>
                    <Text color={level === "off" ? "inactive" : "suggestion"}>
                        ●
                    </Text>{" "}
                    {level}
                </Button>
            </Box>
        );
        return below ? (
            <Box flexDirection="column">
                {mine}
                {below}
            </Box>
        ) : (
            mine
        );
    }).catch(($, e, next) => next(e));
};
