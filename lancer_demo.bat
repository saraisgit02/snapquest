@echo off
REM Lance la démo navigateur de SnapQuest : serveur IA (port 8000) + appli web (port 8080).
REM Prérequis : avoir suivi la section 12.2 du README (dossier backend\venv créé).
start "Serveur SnapQuest (IA)" cmd /k "cd /d %~dp0backend && call venv\Scripts\activate && uvicorn app.main:app --host 0.0.0.0 --port 8000"
start "Demo web SnapQuest" cmd /k "cd /d %~dp0demo_web && python -m http.server 8080"
echo Attente du demarrage du serveur (le modele IA peut prendre 1 a 2 minutes au premier lancement)...
timeout /t 8 >nul
start http://localhost:8080
