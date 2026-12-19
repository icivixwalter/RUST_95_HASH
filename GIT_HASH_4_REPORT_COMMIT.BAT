@echo off
REM GIT_HASH_4_REPORT_COMMIT.BAT - RUST_95_HASH (95_HASH): report dei commit, collettivi e singoli.
REM Generato da BAT\GENERA_BAT_GIT.ps1: non modificare a mano. La logica e' in BAT\GIT_REPOSITORY.ps1 (97_REGOLE\REGOLE.md, regola 2.1 Git).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\BAT\GIT_REPOSITORY.ps1" -Azione ReportCommit -Cartella "95_HASH"
if not defined NAVIGATORE_RUST pause
