# Design System — CCSE Prep

## Product Context
- **What this is:** Mobile-first study tool for the Spanish citizenship exam (CCSE). 297 questions across 5 categories with gamification and progress tracking.
- **Who it's for:** People preparing for the CCSE exam who want to feel confident they'll pass.
- **Space/industry:** Education/study tools, exam prep apps.
- **Project type:** Flutter mobile app (Android first, iOS later).
- **Language:** Spanish only. All UI text in Spanish (matching the exam). CCSE exam requires Spanish proficiency, so all users are Spanish speakers.

## Aesthetic Direction
- **Direction:** Refined Minimal — Clean, confident, professional. Typography does the work.
- **Decoration level:** Minimal — No decorative elements. Whitespace and typography create hierarchy.
- **Mood:** Confident, assured, in-control. The user should feel "I will pass this exam." Not playful (too casual), not stuffy (too academic), but certain.
- **Reference sites:** N/A — worked from design knowledge, no competitive research.

## Typography
- **Display/Hero:** Outfit — Modern, confident, authoritative. Not overused like Poppins or Roboto. Feels assured without being stuffy.
- **Body:** DM Sans — Clean, readable, professional. Better than Inter (overused) or Roboto (default). Designed for screen reading.
- **UI/Labels:** Same as body (DM Sans)
- **Data/Tables:** Roboto Mono — Tabular-nums for scores, timers, accuracy percentages. Monospaced for alignment in stats.
- **Code:** Roboto Mono
- **Loading:** Google Fonts CDN (Outfit, DM Sans, Roboto Mono)
- **Scale:** 32sp (large headings), 24sp (section headings), 16sp (body), 14sp (secondary text), 12sp (captions)

## Color
- **Approach:** Restrained — Primary blue for trust, amber-orange for warm motivation. Color is used sparingly and meaningfully.
- **Primary:** #0D47A1 (deep blue) — Trustworthy, confident, authoritative. Deeper than standard Material blue (#1976D2), feels more serious. Used for primary actions, headings, key UI elements.
- **Secondary:** #FF6F00 (amber-orange) — Energetic, motivating, warm. Used sparingly for gamification elements (points, achievements, progress). Warmer than green (overused) or purple (AI-slop default).
- **Neutrals:** Cool grays — #FAFAFA (background), #FFFFFF (surface), #212121 (text primary), #757575 (text secondary), #9E9E9E (text muted), #E0E0E0 (borders)
- **Semantic:** 
  - Success: #2E7D32 (green) — Correct answers, progress made
  - Error: #C62828 (red) — Incorrect answers, needs work
  - Warning: #F57F17 (amber) — Warnings, low question counts
  - Info: #0277BD (blue) — Informational messages, achievements
- **Dark mode:** Strategy: Redesign surfaces (dark grays #121212 background, #1E1E1E surface), reduce saturation 10-20% for colors. Deferred to v2.

## Spacing
- **Base unit:** 8dp
- **Density:** Comfortable — Not cramped, not spacious. Organized, in-control.
- **Scale:** 4dp (xs), 8dp (sm), 16dp (md), 24dp (lg), 32dp (xl), 48dp (2xl), 64dp (3xl)

## Layout
- **Approach:** Grid-disciplined — Predictable, organized, in-control. Users always know where things are.
- **Grid:** 4 columns (mobile), 8 columns (tablet), 12 columns (desktop)
- **Max content width:** 600dp (mobile-first, centered on larger screens)
- **Border radius:** 4dp (small elements), 8dp (cards), 12dp (large containers), 9999dp (pills)

## Motion
- **Approach:** Intentional — Subtle entrance animations, meaningful state transitions. Not playful (too casual), not minimal (too boring).
- **Easing:** enter(ease-out), exit(ease-in), move(ease-in-out)
- **Duration:** micro(50-100ms), short(150-250ms), medium(250-400ms), long(400-700ms)
- **Specific animations:**
  - Screen transitions: 200ms ease-out
  - Achievement unlock: 300ms scale animation
  - Answer feedback: 200ms color fade
  - Button hover: 100ms transform

## Decisions Log
| Date | Decision | Rationale |
|------|----------|-----------|
| 2026-07-25 | Initial design system created | Created by /design-consultation. User wanted "I am certain I will pass" feeling. Refined Minimal aesthetic with deep blue + amber-orange. Outfit font for confident authority. |
| 2026-07-25 | Deep blue (#0D47A1) over standard Material blue | More authoritative, less generic. Most study apps use brighter blues. This feels more serious. |
| 2026-07-25 | Outfit font for display | More distinctive than Poppins or Roboto. Modern, confident. Risk: might feel too "tech startup." Reward: memorable, not generic. |
| 2026-07-25 | Amber-orange secondary instead of green/purple | Warmer, more energetic. Green is overused for gamification. Purple is AI-slop default. Amber-orange feels motivating without being childish. |
| 2026-07-25 | Spanish-only UI | All UI text in Spanish. CCSE exam requires Spanish proficiency, so all users are Spanish speakers. Matches the question language. No i18n needed for v1. |
