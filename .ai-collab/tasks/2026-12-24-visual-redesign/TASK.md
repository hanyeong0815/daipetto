# Task: visual redesign

- Task ID: 2026-12-24-visual-redesign
- Status: CLOSED. Round 2 was tried and merged by the user (PR #30, 2026-12-24); round 1 was rejected after trying it
- User request (2026-12-24): the terms and privacy buttons on sign-up are hard to see; selected type and gender chips are gray and look disabled; fonts and design look generic and nothing stands out
- Branch: `feat/app/visual-redesign` from `feat/spring/erase-on-delete`

## Decisions

- Concept: a pet health handbook and a collar name tag. White background, collar green, bell yellow only for name tags and the add button.
- Lists are rows with a bottom line instead of cards. `AppCard` keeps its name because every screen uses it.
- Fonts: LINE Seed JP (GitHub release v20260828) and LINE Seed KR (seed.line.me, 2023.09.06), both OFL 1.1, weights 400 and 700, bundled. The license text is registered in the license list. This adds about 14 MB of font files before compression.
- The home header has the same dark green in dark mode, because the light green of the dark scheme glares on a large area.
- Date pickers cap the text scale at 1.3 (fits 320 px wide screens), because the day cells have a fixed width and cut off two-digit days above that.
- The missing-consent error moved from the top of the form to right above the submit button.

## Acceptance criteria

- VR-01 Sign-up: each required item is a bordered panel; the read buttons are outlined buttons in the same panel. With an item missing, its panel turns red and the reason is visible above the submit button. No request is sent.
- VR-02 Selected chips use the primary color with a check, in light and dark mode.
- VR-03 All screens use the bundled fonts in Japanese and Korean; the license is in the license list.
- VR-04 Contrast 4.5:1 for text and 3:1 for icons and input borders in both modes. Launch background equals the theme background.
- VR-05 No overflow at 2.0x text in Japanese and Korean.
- VR-06 No change to requests, navigation or data handling, except the new license entry in settings (VR-03).

## Out of scope

App icon, animations, pet photos.

# Round 2 (user feedback after round 1)

The user tried round 1 and said: pull-to-refresh on home and pet details has no purpose because the data does not change from outside, and the spinner appears in the wrong place; the layout of the pet image is odd and nobody can tell what the small gray circle is; the design is still not good. They asked to study other apps and design advice, then redesign.

## What well-rated apps do (store screenshots viewed: PetNote Plus, Digitail, Pet Diary, DogCat, Petfetti, Fitpet)

- The animal's face is the main element, and each pet is one block with its data.
- A tinted page background with white, rounded, borderless surfaces; grouping by surface and space, not by lines.
- Key figures are large numbers with a small unit and a mini chart, not sentences.
- Dates of appointments are calendar tiles with weekday, large day number and month.
- One clear action per block. Overdue is a filled label.
- Google's expressive design research: large, high-contrast containers make the key action faster to find; keep familiar lists and text labels.

## Direction

- **Pet face:** `PetTag` is removed. Each species has an illustration (`app/assets/pets/`, Microsoft Fluent Emoji 3D, MIT) on a soft tile in a color of its species. It needs no explanation. The type choice on the pet form shows the same faces.
- **Surfaces:** softly tinted page background, white rounded surfaces without outlines or lines around them. Forms are a white surface too. Dark mode uses raised dark surfaces.
- **Home:** no green slab. Greeting is small text at the top; notifications are a bell with a count badge or a slim row. Then overdue or upcoming vaccinations, then one block per pet that joins the former sections "health" and "my pets": face, name, type; the latest weight as a large number with the change since last time and a small trend line; the latest symptom. The same pet never appears twice.
- **Pet details:** face and name are the opening; then health, analysis and vaccination as clear entries; then the facts one per row.
- **Lists:** weight as a large number, date as the secondary text. Vaccinations use calendar tiles.
- **Type:** few sizes with clear steps; secondary text in the secondary color.

## Acceptance criteria of round 2

- R2-1 Pull-to-refresh exists only on notifications (made by the server) and user management (changed by other people). All other screens refetch after each save, and home on return to the app. Every failed load still has a retry button.
- R2-2 No decoration that needs an explanation; no yellow tag or ring is left anywhere.
- R2-3 On home each pet appears once, and its latest weight is the largest text of its block.
- R2-4 VR-01, VR-02, VR-04, VR-05 and VR-06 still hold.
- R2-5 Accepted by `design-reviewer` from screenshots and by `reviewer` for correctness.

## Design review findings of round 2 (D-01 to D-21)

Fixed in the working tree. Exception to VR-06 decided with the review (D-02): pet details watches the existing `healthRecordsProvider(petId)`, so opening it sends one more GET for health records; the health tile shows the latest recorded weight and the analysis tile its trend line. No score request is added.

- D-01: the only "current" weight shown is the latest health record. The list shows none; the pet form field is labelled as the weight at registration and is sent as before.
- D-09: home shows every pet; from the fourth a compact row without a health request.
