# Micro-HCT

For Blood development read [blood](skills/blood/SKILL.md). For verification and independent review use [blood-of-ut](skills/blood-of-ut/SKILL.md) and its [verification guide](skills/blood-of-ut/references/verification.md). These are project-local copies from SampleBias/Blood-Skillz-.

Micro-HCT targets Blood 0.0.30. Run `blood check`, `blood lint`, `blood test` and `blood build -o micro-hct`. Exercise the entry point for CLI changes. Keep the model fixed to the Blood coding GGUF.

For releases, sync `version` in `package.blood` with `VERSION` in `src/ui/theme.blood`, add the newest entry first in the README version history and run `./tests/smoke.sh` after building. Release tags use `vMAJOR.MINOR.PATCH`.
