# Daily rewards integration

The server tracks a continuous streak in the player's existing profile. A claim is available 24 hours after the previous claim. The current default resets the streak after 48 hours without a claim. A milestone reward is granted in addition to the normal reward. Milestones are exact streak counts, so day 7 happens once per uninterrupted streak; add other counts explicitly.

`src/shared/Modules/DailyRewards.luau` contains the interval, reset grace, normal reward and milestone definitions. Rewards are deliberately unconfigured, and claims are disabled, until the game's reward amounts are chosen. Supported definitions are `{kind = "Cash", amount = ...}`, `{kind = "Shards", amount = ...}` and `{kind = "Exclusive", index = ..., amount = ...}`, where the exclusive index refers to `ReleaseBox.rewards`.

The UI can use `ReplicatedStorage.Shared.Remotes.DailyRewards`:

- Send `FireServer("GetStatus")` after connecting its listener, and `FireServer("Claim")` when the player presses claim. No client-provided reward, amount, streak, or time is accepted.
- `OnClientEvent("Status", status)` sends `streak`, `nextStreak`, `nextClaimAt` (Unix seconds, zero for an initial claim), `milestone`, `configured`, `available`, and `saving`. Use `workspace:GetServerTimeNow()` for a consistent countdown and refresh status after it expires. `available` is a snapshot; do not use it as authority for granting rewards.
- `OnClientEvent("Claimed", result)` sends `streak` and `rewards`; it is emitted after the claim and reward are observed in the saved profile. Each reward contains `kind`, `amount`, and optionally `index`.
- `OnClientEvent("Error", message)` reports an unavailable, invalid, or still-saving claim. The UI may retry a saving claim; the server retains the pending transaction rather than granting it twice.

Normal and milestone rewards are recorded with the streak in the same saved profile. The server owns eligibility and amounts. The profile is saved on claim using the existing ProfileStore session; a failed or delayed save does not lead to a second grant on retry.
