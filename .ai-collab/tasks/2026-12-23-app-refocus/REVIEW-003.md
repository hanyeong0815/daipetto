# Review 3: 2026-12-23-app-refocus, Part B (Flutter app, first round)

- Reviewed code: tree `44b93edf`, two independent opus reviewers (core/auth/platform; feature screens)
- Verdict: CHANGES_REQUESTED (both). No P0 or P1
- Baseline run by both reviewers: `flutter analyze` clean, `flutter test` 82 passed

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| C-01 | P2 | Stored refresh token deleted only after the logout request ends | sent to fix |
| C-02 | P2 | Logout does not revoke on the server with an expired or missing access token | sent to fix |
| C-03 | P3 | Every 401 refreshes, including PET-002 | sent to fix |
| C-04 | P3 | A proxy's 403 on refresh ends the session | sent to fix |
| C-05 | P3 | Non-string `code` escapes error mapping | sent to fix |
| C-06 | P3 | Profile builds accept http; URL with query accepted | sent to fix |
| C-07 | P3 | Android 12+ device transfer not excluded | sent to fix |
| C-08 | P3 | Session tests miss branches (shown by mutation) | sent to fix |
| F-01 | P2 | Leaving a screen during a write leaves other screens stale | sent to fix |
| F-02 | P2 | Home and notifications never refetch; day labels go stale after midnight | sent to fix |
| F-03 | P2 | "Mark all as read" lost against React | sent to fix |
| F-04 | P2 | Dashboard health summary lost against React | sent to fix |
| F-05 | P3 | Unknown pet type or gender overwritten on edit | sent to fix |
| F-06 | P3 | No test protects the analysis invalidation (shown by mutation) | sent to fix |
| F-07 | P3 | Filter ignores a typed, unsubmitted keyword | sent to fix |
| F-08 | P3 | Overflow in landscape with keyboard; chart labels at 320 px and scale 3.1 | sent to fix |
| F-09 | P3 | Inconsistent wording and duplicated helpers | sent to fix |
| F-10 | P3 | Chart axis below 0 | sent to fix |

Known limits accepted: a lost refresh response requires a new login; the cached role lasts until the next profile load (the server enforces the role); iOS keychain items survive an uninstall; two devices editing the same health record overwrite each other's filled fields.

Not checked in this round: devices, iOS build, live server.
