# Task: visual redesign

- Task ID: 2026-12-24-visual-redesign
- Status: VERIFIED on the Android emulator; iOS not built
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
