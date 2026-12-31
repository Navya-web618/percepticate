# PERCEPTICATE Upgrade Implementation Plan

**Goal:** Upgrade `PERCEPTICATE` in 4 staged releases—pausing after each stage for user testing—delivering a cobalt/cool-white toy-like visual overhaul with an interactive duck mascot Home screen, bespoke 60 FPS physics animations per game, 2 new skill mechanics (`pouring`, `pathDraw`) + extensible Tutorial, and server-verified IST Daily Challenges with private rank-only leaderboards and cross-device Profile history.

**Architecture:** Keep `app/index.html` self-contained (inline CSS + JS, dynamic Firebase compat SDKs on `https://`) so it works identically on Firebase Hosting (`https://percepticate-navya-803d1.web.app`), GitHub Pages, Android Capacitor APK, and local preview without `file://` CORS issues. Preserve all 10 existing mini-game modes and 100 levels while migrating existing `localStorage` (`percepticate_v3`) save state seamlessly.

---

## Global Constraints
- **Palette:** `#F7F9FC` cool white background, `#111318` near-black ink/shadows, `#2F5BFF` cobalt accent, `#B8F33D` lime success. **No cream (`#F6F2E9`, `#EBE5D8`, `#EFE9DC`), no gradients, no glow.**
- **UI Style:** Soft, chunky toy-like geometry with crisp `2px–4px` solid offset shadows, fewer nested boxes/borders, large readable typography, responsive fluid layout across phones and tablets.
- **Performance & Accessibility:** Target 60 FPS canvas loop, instant touch feedback, short non-blocking transitions, WebAudio + `navigator.vibrate` haptics with persistent Mute and Reduced Motion toggles.
- **Backwards Compatibility:** Keep all 100 existing levels (`AllLevels`) and existing 10 mechanics playable and migrate prior player stars/progress.

---

## Stage 1: New Look & Interactive Duck Home Screen
**Files:**
- Modify: `app/index.html` (CSS design tokens, responsive layout, splash, Home screen, live Duck Mascot `<canvas>` scene, Levels/Tutorial/Profile screen polish)
- Modify: `app/manifest.json` (`theme_color` -> `#2F5BFF`, `background_color` -> `#F7F9FC`)
- Modify: `app/icon.svg` (align palette to `#111318`, `#F7F9FC`, `#2F5BFF`, `#B8F33D`)

**Details:**
1. **Design Tokens & Responsive Layout:**
   - Replace cream variables with `--bg: #F7F9FC`, `--surface: #FFFFFF`, `--surface-soft: #EDF1F7`, `--ink: #111318`, `--accent: #2F5BFF`, `--success: #B8F33D`.
   - Remove outer phone-narrow border/clipping so `.app-shell` fills small phones cleanly and expands into a centered responsive multi-column layout on tablets (`>= 768px`).
   - Reduce heavy borders and card stacks into airy toy-like pills/tiles with clean 8px grid spacing.
2. **Interactive Duck Mascot Scene (`HomeDuckScene`):**
   - Full-width interactive stage at the center/top of Home rendered at 60 FPS on `<canvas>`:
   - Original chunky vector duck with soft outline, cobalt scarf/badge, blinking eyes on randomized intervals, breathing squash/stretch cycle, pupils smoothly tracking `pointermove` across the entire Home screen, and playful tap reactions (happy bounce, wing flap, splash rings, floating bubbles/feathers, quack synth + haptic tap).
   - Interactive pond/toy backdrop (rippling rings on pond tap, bobbing buoy/lilypad that tilts on tap).
3. **Home Navigation (4 Clear Choices):**
   - **Levels** (continues/browses Worlds & 100 Levels)
   - **Daily Challenge** (opens Today's 5-game challenge)
   - **Tutorial** (opens playable tutorial picker / walkthrough)
   - **Profile** (opens player profile, settings, and rank/history placeholder for Stage 4)
   - Keep Mute & Reduced Motion controls accessible in top bar / Profile.

**Pause Gate 1:** Deploy/test Stage 1 and pause for user review.

---

## Stage 2: Bespoke Physics Feel & Animations (All Games)
**Files:**
- Modify: `app/index.html` (`Sound` + `Haptics`, `GameEngine` physics & VFX layer, screen transitions)

**Details:**
1. **Instant Touch & Tactile Feedback:**
   - Frame-0 pointer ripples, active object squash/stretch on grab/release, velocity-scaled audio + safe `navigator.vibrate` haptics respecting Mute and Reduced Motion.
   - Short (`<= 220ms`) spring screen/modal transitions that never block rapid restarts.
2. **Object Physics & Material Weight:**
   - Heavy rigid objects (`mug`, `balance` weights) settle with low bounce and heavy thuds; bouncy objects (`duck`, `basketball`, `pool` balls) squash on wall/floor impact and wobble; surface friction (`ice` vs `sand`) emits distinct trail/dust particles.
3. **Per-Game Custom Success & Failure Animations:**
   - **`slice`:** Cut opening animates progressively behind the blade (`cutProgress` 0→1), then halves separate and tumble/settle with gravity + angular damping; lime checkmark flare on pass, red shatter wobble on fail.
   - **`projectile` & `pool`:** Dotted arc/skid reveal, pin/flag pop & confetti burst on pass vs crater dust/miss ping on fail.
   - **`mirror`:** Animated beam travel from emitter -> mirror -> target; sensor core charges & pulses lime on hit vs red spark scatter on miss.
   - **`slingshot` & `tipping`:** Stretch rubber band snap + friction dust; target flag wave on pass vs cliff topple rotation splash or barrier thud on fail.
   - **`pendulum`:** Snapped rope recoil curl + net catch stretch on pass vs floor squash splat on fail.
   - **`gravityDrop`:** Blackout curtain slides open revealing live drop height + lime ruler flash vs red miss delta marker.
   - **`balance`:** Damped harmonic beam sway + lime bubble center lock vs tilted slide-off crash.
   - **`orbit`:** Curved gravitational slingshot trail + ring spin celebration vs planet collision puff / void drift.
   - **`pouring` & `pathDraw`:** Integrated in Stage 3 with liquid slosh/splash and runner finish/bump animations.

**Pause Gate 2:** Deploy/test Stage 2 and pause for user review.

---

## Stage 3: Games & Extensible Playable Tutorial
**Files:**
- Modify: `app/index.html` (`TutorialRegistry`, `pouring` & `pathDraw` engines, `AllLevels` mix & difficulty curve, Tutorial Screen UI)

**Details:**
1. **Two New Physics Mechanics (Keeping All 10 Existing Modes Working):**
   - **`pouring` (Precision Pour):** Hold to tilt a cobalt beaker/pitcher; simulated flow rate increases with tilt angle, fills a target glass with dynamic slosh & surface wave, and scores accuracy against target fill line (without overflowing).
   - **`pathDraw` (Drawn Trajectory):** Draw a smooth continuous path with your finger around obstacles to a target goal; a chunky toy bot rides the drawn spline with realistic speed/banking physics, sparks near obstacles, and scores on reaching the goal within margin/obstacle clearance.
2. **Levels & Gradual Difficulty Curve:**
   - Keep all 100 levels in `AllLevels` intact while integrating `pouring` and `pathDraw` cleanly into the multi-round mix and escalating tolerances/speeds/obstacles across Worlds 1–5.
3. **Extensible Data-Driven `TutorialRegistry`:**
   - Every registered game mode in `GameRegistry` automatically registers `{ mode, title, gestureType, demoScript, prompt }`. Any future game type added to `GameRegistry` appears automatically in the Tutorial sequence and selector.
   - **Short Playable Format:** Shows a single looping animated ghost gesture (1–2s), lets the player perform it live immediately, shows instant lime pass feedback, and advances with **Next** (or **Skip** anytime; fully replayable from Home -> **Tutorial**).

**Pause Gate 3:** Deploy/test Stage 3 and pause for user review.

---

## Stage 4: Server-Authoritative Daily Challenge, Privacy-Locked Ranking & Profile
**Files:**
- Create: `functions/index.js` & `functions/package.json` (or Cloudflare/Vercel serverless endpoint — see choice below)
- Modify: `firebase.json` (hosting rewrites / functions config)
- Modify: `firestore.rules` (authored via `firestore-rules-author` subagent)
- Modify: `firestore.indexes.json`
- Modify: `app/index.html` (Server Daily sync, Anonymous + optional Google Sign-In linking, Profile & Date History UI)

**Details:**
1. **Server Time (IST) & Identical Seeded Daily Challenge:**
   - Endpoint `GET /api/daily` reads authoritative server UTC time, converts to `Asia/Kolkata` (`YYYY-MM-DD`, rolling over strictly at **00:00:00 IST**), computes `msUntilMidnightIST`, and deterministically seeds the **5 daily games** (mode, shape, positions, speeds, targets) identically for every player worldwide regardless of device clock.
2. **First-Attempt Ranking Lock + Practice Replays:**
   - On launch, players authenticate silently via **Firebase Anonymous Auth** (no friction), or optionally sign in/link with **Google** (`linkWithPopup` / `signInWithPopup`) so history syncs across phones.
   - Endpoint `POST /api/daily/submit` validates the Firebase Auth ID token, verifies `istDateKey` matches server IST time, checks `0 <= score <= 1000`, records **only the first attempt per `(uid, istDateKey)`** inside a Firestore transaction, and marks subsequent plays that day as **Practice (unranked)**.
3. **Server-Side Competition Ranking & Strict Privacy Rules:**
   - Server computes competition rank with ties sharing a rank (`rank = 1 + count(entries where score > myScore)`) and `totalPlayers` for that `istDateKey`.
   - `firestore.rules` (updated via `firestore-rules-author`) strictly enforces:
     - `dailyScores/{dateKey}/entries/{uid}`: **client read/write denied** (`allow read, write: if false`) so no player can ever read other players' names, UIDs, or scores!
     - `users/{uid}/history/{dateKey}`: readable **only** by `request.auth.uid == uid`; writable only by server Admin SDK.
4. **Profile Screen:**
   - Shows **Today's Score**, **Today's Live Rank** (`#rank of N`, switches to **FINAL** once past midnight IST using persisted final rank snapshot), and **History by Date** (every past day played with score & final rank).
   - **Optional Google Sign-In** card on Profile (syncs Anonymous history seamlessly to Google account across devices).
   - Daily Leaderboard preview displays **only** your own rank + total players today (never other people's names or scores).

**Pause Gate 4:** Deploy rules, server endpoint, hosting, and APK build; verify live cross-device sync and security rules.
