@echo off
REM GIT_HASH_1_STATO.BAT - RUST_95_HASH (95_HASH): stato git della cartella e dei micro che ha sotto (sola lettura).
REM Generato da BAT\GENERA_BAT_GIT.ps1: non modificare a mano. La logica e' in BAT\GIT_REPOSITORY.ps1 (97_REGOLE\PROCESSO.md, sezione Git).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\BAT\GIT_REPOSITORY.ps1" -Azione Stato -Cartella "95_HASH"
if not defined NAVIGATORE_RUST pause
