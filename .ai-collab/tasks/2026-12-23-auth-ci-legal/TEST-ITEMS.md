# Evidence

Run by the main session on 2026-12-24 (JST), PostgreSQL 16.15, scratch database `daipetto_v17`, port 18081, default limits. Dropped afterwards. The build before V17 issued the first token; the current build then started on the same database.

```text
before V17: schema version 16, plain tokens (JWT form): 1
after start: schema version 17
refresh with a token issued before V17: 200
reuse of the old token: 401 AUTH-003
rotated token: 200
login with a wrong password x7: 401 AUTH-001 x5, 429 AUTH-007 x2
another account, same IP: 200
26 refreshes with an unknown token: 401 AUTH-003 x22, 429 AUTH-007 x4 (8 logins + 22 = 30 per IP)
login in the next minute: 200
stored tokens: 5, of which 64 lowercase hex characters: 5
```

Regression batches on a running server (2026-12-23, limits raised by environment variable): S1 24 PASS, N2 23 PASS, N3 23 PASS.

- N2-01 failed at first because its script looked up the token in plain text. It passed after the script looked up the hash.
- N2-21 (rate limiting) was not run in that batch: its text says "not implemented" and is out of date. The lines above cover it.

Automated: Spring `./gradlew test` BUILD SUCCESSFUL, Flutter 147 tests.
