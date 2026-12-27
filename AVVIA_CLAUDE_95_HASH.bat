@echo off
rem Apre Claude nella cartella 95_HASH, in una scheda di Windows Terminal con etichetta "95_HASH" e il colore del livello.
rem La logica sta nel bat della cartella madre; colore, etichetta e cartella nel profilo "RUST 95_HASH",
rem che si aggiorna con BAT\AVVIA_CLAUDE_AGGIORNA_PROFILI_WT.ps1 (97_REGOLE\REGOLE.md, regola 2.5).
call "%~dp0..\AVVIA_CLAUDE_RUST_PROJECT.bat" 95_HASH
