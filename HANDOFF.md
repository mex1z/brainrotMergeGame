# MERGESLOP handoff

This is a Roblox game project at `C:\Users\Dell\OneDrive\Documents\RobloxProjects\MERGESLOP`. Read `AGENTS.md` before changing code. The user prefers assistants to complete authorized work and test it instead of repeatedly stopping after inspection.

## Project and workflow

- `default.project.json` maps `src/client` to StarterPlayerScripts, `src/server` to ServerScriptService, `src/shared` to ReplicatedStorage, and `src/characters` to both character templates and ServerStorage. The project has been synced to the open Roblox Studio place using Rojo. Check the current Studio connection and sync state before editing or testing.
- The most recently connected Studio place was **Merge the Brainrots!**, place ID `82796422374643`, universe ID `10779787562`. An existing playtest was open when the latest skull change synced to the Edit source. Start a fresh playtest to see it in the running UI.
- The worktree already contains many modified and untracked files from earlier work. Treat them as the user's work; inspect before editing and do not reset or overwrite them. Do not assume all uncommitted changes were made in the most recent task.
- Studio reported that API services were available and player data would be saved. Avoid using the player's real profile for tests that grant items, spend currency, wipe progress, or otherwise change persistent game data. Restore any temporary preference changes made during tests.
- Before Roblox tasks, use available Roblox Studio tools to list studios and Roblox skills, load relevant skills, and consult current best practices. The user's `AGENTS.md` also requires targeted Studio script reads and `npx roblox-optimum --check <files>` for touched Luau files.
- Publication of the changes in this handoff has not been confirmed.

## AFK Rewards

- Connected AFK farming starts after 120 seconds without activity and pauses new shard drops. The reward is 10% of nominal shards per second, with up to five hours of combined connected idle and offline time per continuous absence. The server credits the shards when the player resumes activity or rejoins.
- `src/server/Services/AfkRewardService.luau` owns the calculation, cap, and fractional carry. `src/server/init.server.luau` supplies server time and production, checkpoints the existing ProfileStore profile, and publishes the `AfkRewardNotice` attribute after seeing the notice in saved data. `src/shared/Remotes/AfkRewards.model.json` carries activity and acknowledgement messages.
- `src/client/UI/AfkRewardsWindow.luau` shows the saved payout and lets the player dismiss it with **Okay** or the close button. It defers the popup during pack cinematics and respects animation and sound preferences. [AFK Rewards Figma](https://www.figma.com/design/yeozdWNOqD82qO7LGWszPy/AFKRewardsUI?node-id=1-4)
- The header uses the Figma skull from `ResourcePacks/figma-afk-skull.png` (asset `128209718459440`) and a transparent Coral Pixels title from `ResourcePacks/figma-afk-title.png` (asset `107901320327271`). The last edit moved only the skull from Y `-25` to `-32` in design pixels. Its position is now `(-29, -32)` and its size is `146 × 146`.
- Studio tests covered the combined five-hour cap, production changes, fractional carry, and duplicate settlement at the same timestamp. The popup was checked with synthetic notices at desktop and `390 × 844` portrait sizes, and **Okay** was clicked in a playtest. A later live preview confirmed that both header assets load. The latest 7-pixel shift was verified in Studio Edit source. It still needs a fresh runtime visual check, and the full accrual, save, and rejoin path has not been tested end to end with an isolated profile.

## Daily Rewards

- Players can claim 100 cash every 24 hours. The streak resets after 48 hours without a claim. Exact milestone days grant an additional single Release Pack on day 3, a progress-preserving rebirth on day 7, and a 10-pack of Release Packs on day 30.
- The schedule is in `src/shared/Modules/DailyRewards.luau`. `src/server/Services/DailyRewardService.luau` applies the rewards, `src/server/Services/ReleaseRewardService.luau` grants pack contents, and `src/server/init.server.luau` confirms the save before acknowledging the claim. At maximum rebirth, the player still receives the daily cash and the streak advances.
- `src/client/UI/DailyRewardsWindow.luau` uses the `DailyRewards` RemoteEvent for status and claims. The bare red gift sits to the left of the settings gear. Rays indicate a claim is ready and respect Reduced Effects. [Daily Rewards Figma](https://www.figma.com/design/1kdoB12CdTTsxEx6Q4OTGN/DailyRewardsUI?node-id=0-1)
- `docs/daily-rewards.md` has the original remote contract. Its note about rewards being unconfigured predates the current schedule. Use the current modules for reward types and amounts.

## Settings

The user requested a settings panel matching their Figma design, a top-right gear that spins on click, SFX and music toggles, reduced effects, and skipping animations while retaining rewards. The local implementation is in:

- `src/client/UI/Settings.luau`: menu, toggle controls, gear, animation, and local world-effect suppression.
- `src/client/init.client.luau`: creates the settings UI.
- `src/server/init.server.luau`: stores boolean settings in the existing player profile and validates the `SetSetting` remote action.
- `src/client/UI/GameSfx.luau`: responds to the sound-effects setting.
- `src/client/UI/PackOpening.luau` and `src/client/Controllers/DiscoveryReveal.client.luau`: skip presentations and show notifications, including interruption of active presentations.
- `src/client/Controllers/DropVisuals.client.luau`: filters other players' drops when reduced effects is enabled.
- `src/client/UI/PackCinematicStage.luau` and `src/client/Controllers/CashPurchaseVisual.client.luau`: reduce visual effects and skip cash-purchase celebration where applicable.

Music is not in the game yet; its toggle currently stores the preference for a future music system. The menu uses existing stud and close-icon assets and approximates the Figma design. The settings Figma link is https://www.figma.com/design/ySzUYS2327erLgzVep2kRh/Untitled?node-id=0-1&p=f&t=fbdrl6Fux4paS9HO-0 . Verify the design against Figma if further visual fidelity is requested.

### Verification and open work

- Studio playtest verified the settings UI appears, the sound fader mutes and restores, a test particle emitter is disabled and restored, and the music setting persists across a stop/start. Temporary test settings were restored.
- A synthetic server `ReleaseOpening` event with ten reward indices skipped the cinematic and displayed the reward notification. A second synthetic event verified that turning the setting on while a cinematic was active closed it. These events did **not** grant items.
- The server purchase path was inspected: it adds rewards to `releaseOwned`, saves the profile, waits for the saved receipt, and only then sends `ReleaseOpening`. The code-redemption path also saves before sending the opening event.
- **Still needed:** a safe, isolated end-to-end test that actually grants a pack reward with skipping enabled and confirms the saved inventory after reload. The previous test did not make a real purchase or prove persistence of an actual granted item. Use an isolated test account/profile or another non-production test setup; avoid changing the user's real inventory. Also verify settings across mobile sizes and two players if those checks are requested.
- The last `npx roblox-optimum --check` on the touched settings-related Luau files completed with exit code 0.

## Other useful context

- The in-game admin panel currently supports selecting a player in the same server, setting their cash to a specified amount, and wiping progress. Setting cash replaces their current balance. It does not directly open a lucky box for another player.
- `RELEASE!` is the intended redeem code. Existing server data retains the older `BRAINROT!` key as the redemption marker; do not change that key casually because it protects existing redemptions.
- `src/client/Controllers/PlayerProduction.client.luau` uses the server's `ShardProduction` attribute to display each player's SPS overhead with tier colors and aura. This same production figure feeds AFK rewards.
- `src/client/UI/BuyControl.luau` builds the illustrated brainrot buy button and quantity selector. The artwork darkens and wobbles on hover, then depresses and springs back on press. The hit areas stay in place across the animation. Studio verified hover, repeat hover, press, release, and reset using a standalone Guffo control with no purchase callback.
- The user may involve another LLM. Coordinate edits, avoid simultaneous changes to the same files or Studio session, and use separate branches or worktrees for larger parallel tasks.

## Required Luau invariant card

The following is copied verbatim from `AGENTS.md`; the full file remains authoritative.

```text
ROBLOX LUAU SKILL - INVARIANT CARD
1  Three sections, this order:
   -- // VARIABLES // --   Services > Modules > Objects > Configuration > State Management
   -- // FUNCTIONS // --   definitions only (ModuleScript: Private before Public)
   -- // INITIALIZATION // --   everything that runs
   Omit a section that would be empty. Never write a placeholder header.
2  Documentation Comments (Luau Comments) - default style, adapts to the project.
   Default block: --[[ ]] above the function, desc > @param > @return.
   Moonwave --[=[ ]=] or --- is equally correct when that is the project's style.
   - Desc <= 3 lines and <= 250 chars, contract-level, states PURPOSE.
   - Desc never names what the body does to get there: no APIs, algorithms,
     collaborators, data structures, or code paths.
   - Desc carries NO volatile content: no numbers, thresholds, tunable names,
     feature names, or anything that needs editing when the body is retuned.
     When a detail cannot be avoided, state it at the most general level
     that stays true after the body changes.
   - Tags use Moonwave syntax: @param <name> <type> -- <description>
     and @return <type> -- <description>. Only when they add what the
     signature cannot show.
   - English preferred. No em dashes or double-hyphen dashes as punctuation
     (the -- in a tag is a separator, not punctuation). No emoji.
   - IN-BODY COMMENTS: banned in code you write. Make names and structure say
     it; put the why in the block above. Never delete an existing one;
     propose removal once, Advisory only.
   - Tool directives (--!strict, -- selene:, -- stylua:, -- roblox-optimum:)
     are not commentary. Never remove one. Never add a suppression unasked:
     fix the code, or report the finding and let the user decide.
   - Self-documenting code outranks commentary everywhere.
   - Existing project comment style wins. Recommend this style when the user
     asks to restyle; never impose it.
3  Server is authoritative. Validate every remote arg: type, range, ownership, rate.
4  Clean up everything created. Every connection has an owner and a teardown path.
5  No avoidable per-frame garbage. Never poll what has a signal.
   Cold paths are exempt, and periodic work on a timer is scheduling.
6  UpdateAsync + backoff. Save on PlayerRemoving. Flush on BindToClose.
7  Re-validate after every yield: player gone? instance dead? session changed?
   Only where a yield sits between the check and its use.
8  Never add --!strict unbidden. Never make a [Beta] feature the production default.
9  Reuse before writing: project, then stdlib, then engine API. No wrapper or
   abstraction without a caller. But brevity has two hard limits:
   - It NEVER reduces what was asked for. Short because it does less = failed.
   - It NEVER costs readability. One statement per line, descriptive names,
     blank lines kept. Less code means less WORK, not less whitespace.
10 No deprecated APIs: wait, spawn, delay, tick, lowercase :connect,
   Humanoid:LoadAnimation, SetPrimaryPartCFrame, Body* movers.
11 Facts are cited, not remembered, the engine's and the project's alike.
   Confirm a newer API against the version dump or an in-Studio probe.
   Never describe what a file contains without opening it: a confident
   guess about code reads exactly like knowledge and is not.
12 User authority outranks these rules. Recommend; never refactor unasked.
```
