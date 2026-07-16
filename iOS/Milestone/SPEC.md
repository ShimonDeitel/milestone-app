# Milestone — SPEC

**App Store Title:** Life Timeline
**Subtitle:** Your age and milestones, exact
**Bundle id:** `com.shimondeitel.milestone`
**Pro product (one-time, $0.99 non-consumable):** `milestone_pro_unlock`
**Min iOS:** 17.0 · iPhone only · Portrait

## What it does

Milestone shows your **exact age, ticking** — years, months, days, hours, minutes,
seconds — and builds a personal **timeline** of the moments that matter (graduations,
jobs, moves, and more). It surfaces **upcoming milestone anniversaries**, lets you
**compare two people's ages** to the day, and projects future life dates.

All dates stay entirely on the device. No accounts, no sign-in, no servers, no
third-party SDKs, no AI, no ads, no tracking. Works fully offline.

## Free vs Pro

| Feature | Free | Pro |
| --- | --- | --- |
| Own live age (ticking) | Yes | Yes |
| Milestones | Up to 5 | Unlimited |
| Upcoming anniversaries | Yes | Yes |
| Compare two people | — | Yes |
| Future projections (10k days, turn 50/100) | — | Yes |
| Share life card (PNG) | — | Yes |

Pro is a single non-consumable unlock. Pro status is **never persisted as truth** — it
is derived live from StoreKit `Transaction.currentEntitlements` (see `Store.swift`).

## Screens

- **Home** (`HomeView`) — live ticking age card, day-count + next-birthday tiles,
  upcoming anniversaries, the chronological milestone timeline, and an "Add milestone"
  action. On first run it asks for the owner's name (optional) and birthdate.
- **Add milestone** (`AddMilestoneView`) — quick-add suggestion chips, label, date,
  category (with SF Symbol). Enforces the free 5-milestone cap (routes to the paywall).
- **Compare** (`CompareView`) — Pro. Two ages side by side plus the exact gap
  (years/months/days and total days). Add and switch between people.
- **Settings** (`SettingsView`) — Pro unlock/restore, projections (Pro), edit owner,
  theme (system/light/dark), delete all data, about.
- **Paywall** (`PaywallView`) and **Life card** (`ShareCardView`).

## Architecture

- **Data:** SwiftData `@Model` types `Person(name, birthdate, isMe, …)` and
  `Milestone(label, date, category, symbol, …)` (all properties defaulted, no unique
  constraints). Container built in `AppModel.makeContainer()`: local on-device store,
  falling back to in-memory only if the persistent store can't be opened.
- **Pure logic:** `AgeMath` — calendar-correct age breakdown, total days, next
  anniversary, anniversary number, age projections, and two-person gap. No I/O; fully
  unit-tested in `MilestoneTests/AgeMathTests.swift`.
- **State:** `AppModel` owns the store, the owner, people, milestones, the free-tier
  gate, and upcoming-anniversary derivation. Tested in `AppModelTests.swift`.
- **Bundled dataset:** `Milestone/Resources/categories.json` — original category +
  quick-add suggestion list, loaded at launch by `Catalog.load()`.
- **Identity:** None. The app launches straight into the timeline — no sign-in, no
  account. Pro gating comes entirely from StoreKit `currentEntitlements`.
- **Design:** shared minimalist system in `Design.swift` / `Components.swift` —
  black & white surfaces + a single Apple-blue (`#007AFF`) accent, flat, no gradients,
  SF Symbols only, **no emojis** anywhere.

## Permissions / privacy

Zero device permissions (no camera, photos, mic, location, contacts, health, motion)
and no accounts or network identity. `PrivacyInfo.xcprivacy` declares no tracking and
no collected data types.

## Build

XcodeGen project (`project.yml`). Two targets only: app `Milestone` and unit-test
`MilestoneTests` (widget + UI-test targets removed; App Group entitlement dropped).

```
xcodegen generate
xcodebuild -project Milestone.xcodeproj -scheme Milestone \
  -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath /tmp/milestone_dd CODE_SIGNING_ALLOWED=NO build
```

DEBUG-only env switches: `MILESTONE_FORCE_PRO=1` (force Pro UI),
`MILESTONE_SEED=1` (seed sample data), `MILESTONE_NO_SK=1` (skip StoreKit fetch
for headless runs).
