@echo off
REM GIT_HASH_6_APRI_GITHUB.BAT - RUST_95_HASH (95_HASH): apre nel browser la pagina GitHub della cartella.
REM Generato da BAT\GENERA_BAT_GIT.ps1: non modificare a mano. La logica e' in BAT\GIT_REPOSITORY.ps1 (97_REGOLE\REGOLE.md, regola 2.1 Git).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\BAT\GIT_REPOSITORY.ps1" -Azione GitHub -Cartella "95_HASH"
if not defined NAVIGATORE_RUST pause
