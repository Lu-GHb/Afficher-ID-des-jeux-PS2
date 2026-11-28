@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul 2>&1
title Renommage des ISO PS2

rem ======================================================================
rem  Renommage des ISO PS2 : ajoute [SERIAL] lu dans SYSTEM.CNF
rem
rem  Methode (sans montage, sans droits administrateur) :
rem    1. FINDSTR (natif) cherche la ligne "BOOT2 = cdrom0:..." directement
rem       dans le contenu binaire de l'ISO et l'ecrit dans un petit fichier.
rem    2. CERTUTIL (natif) convertit ce petit fichier en hexadecimal.
rem    3. Le BAT decode l'identifiant (ex: SLUS_203.70 => SLUS-20370).
rem    4. Le fichier est renomme : Nom [SLUS-20370].iso
rem
rem  Les noms de fichiers sont traites SANS expansion retardee : les "!"
rem  sont donc preserves.
rem
rem  DEBUG=1 : conserve les fichiers temporaires pour diagnostic.
rem ======================================================================

set "DEBUG=0"

pushd "%~dp0" || goto :nopath

set /a nOK=0
set /a nIGN=0
set /a nERR=0
set "LIST=%TEMP%\ps2_iso_list.txt"
set "BIN=%TEMP%\ps2_line.bin"
set "HEX=%TEMP%\ps2_line.hex"

echo.
echo ==================== Renommage des ISO PS2 ====================
echo   Dossier : %CD%
echo   (la lecture d'un gros ISO peut prendre quelques dizaines de secondes)
echo.

rem Liste figee des ISO (evite de retraiter les fichiers deja renommes)
dir /b /a-d "*.iso" >"%LIST%" 2>nul

for /f "usebackq eol=| delims=" %%F in ("%LIST%") do (
    if /i "%%~xF"==".iso" (
        set "CUR=%%F"
        set "CURFULL=%%~fF"
        set "CURNAME=%%~nF"
        set "CUREXT=%%~xF"
        call :process
    )
)

del /f /q "%LIST%" >nul 2>&1
if "%DEBUG%"=="0" (
    del /f /q "%BIN%" >nul 2>&1
    del /f /q "%HEX%" >nul 2>&1
)

echo.
echo ========================== RESUME ==========================
echo   Renommes ...... [OK]      : %nOK%
echo   Ignores ....... [IGNORE]  : %nIGN%
echo   Erreurs ....... [ERREUR]  : %nERR%
echo ============================================================
echo.
popd
echo Appuyez sur une touche pour fermer cette fenetre...
pause >nul
exit /b 0

:nopath
echo [ERREUR] Impossible d'acceder au dossier du script.
pause
exit /b 1


rem ----------------------------------------------------------------------
:process
rem ----------------------------------------------------------------------
set "ID="
set "REASON="
set "GID="

rem 1) Deja un identifiant [XXXX-00000] dans le nom ?
echo "%CUR%"|findstr /r /i /c:"\[[A-Z][A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]\]" >nul
if not errorlevel 1 goto :p_already

set "MSG=  ... lecture : %CUR%"
call :print

if exist "%BIN%" del /f /q "%BIN%" >nul 2>&1
if exist "%HEX%" del /f /q "%HEX%" >nul 2>&1

rem 2) Recherche de la ligne BOOT2 dans l'ISO (recherche litterale = rapide)
findstr /l /c:"BOOT2 = cdrom0:" "%CURFULL%" >"%BIN%" 2>nul
if errorlevel 2 goto :p_unreadable
if errorlevel 1 goto :p_regex
goto :p_have

:p_regex
rem Variante avec espaces differents autour du "="
findstr /r /c:"BOOT2 *= *cdrom0:" "%CURFULL%" >"%BIN%" 2>nul
if errorlevel 2 goto :p_unreadable
if errorlevel 1 goto :p_noboot

:p_have
set "SZ=0"
for %%S in ("%BIN%") do set "SZ=%%~zS"
if "%SZ%"=="0" goto :p_noboot
if %SZ% gtr 2000000 goto :p_toolong

rem 3) Conversion en hexadecimal (CERTUTIL, natif Windows)
certutil -encodehex -f "%BIN%" "%HEX%" 12 >nul 2>&1
if not exist "%HEX%" certutil -encodehex -f "%BIN%" "%HEX%" 4 >nul 2>&1
if not exist "%HEX%" goto :p_nocertutil

rem 4) Decodage de l'identifiant
call :parsehex
if not defined GID goto :p_noparse

echo %GID%|findstr /r /c:"^[A-Z][A-Z][A-Z][A-Z]_[0-9][0-9][0-9]\.[0-9][0-9]$" /c:"^[A-Z][A-Z][A-Z][A-Z]_[0-9][0-9][0-9][0-9][0-9]$" >nul
if errorlevel 1 goto :p_badid

set "ID=%GID:_=-%"
set "ID=%ID:.=%"

rem 5) Renommage (jamais d'ecrasement)
set "NEWNAME=%CURNAME% [%ID%]%CUREXT%"
if exist "%NEWNAME%" (
    set "REASON=le fichier cible existe deja (non ecrase)"
    goto :p_fail
)
ren "%CUR%" "%NEWNAME%" 2>nul
if errorlevel 1 (
    set "REASON=renommage impossible (fichier utilise ou acces refuse)"
    goto :p_fail
)
set "MSG=[OK] %CUR% => %NEWNAME%"
call :print
set /a nOK+=1
exit /b

:p_already
set "MSG=[IGNORE] %CUR% (identifiant deja present)"
call :print
set /a nIGN+=1
exit /b

:p_unreadable
set "REASON=lecture du fichier impossible"
goto :p_fail
:p_noboot
set "REASON=ligne BOOT2 de SYSTEM.CNF introuvable (ISO non PS2, jeu PS1 ou format inhabituel)"
goto :p_fail
:p_toolong
set "REASON=donnees lues trop volumineuses, ISO non exploitable par cette methode"
goto :p_fail
:p_nocertutil
set "REASON=CERTUTIL indisponible ou en echec"
goto :p_fail
:p_noparse
set "REASON=impossible de decoder l'identifiant"
goto :p_fail
:p_badid
set "REASON=identifiant au format inattendu : %GID%"
goto :p_fail

:p_fail
if "%DEBUG%"=="0" (
    del /f /q "%BIN%" >nul 2>&1
    del /f /q "%HEX%" >nul 2>&1
)
set "MSG=[ERREUR] %CUR% : %REASON%"
call :print
set /a nERR+=1
exit /b


rem ----------------------------------------------------------------------
:parsehex
rem Lit %HEX% (octets en hexa), repere "cdrom0:" puis decode l'identifiant.
rem Sortie : GID (ex: SLUS_203.70) ou vide.
rem ----------------------------------------------------------------------
setlocal EnableDelayedExpansion
set "W="
set "REST="
set "K=6364726f6d303a"

for %%d in (0 1 2 3 4 5 6 7 8 9) do set "H_3%%d=%%d"
set "H_41=A" & set "H_42=B" & set "H_43=C" & set "H_44=D" & set "H_45=E"
set "H_46=F" & set "H_47=G" & set "H_48=H" & set "H_49=I" & set "H_4A=J"
set "H_4B=K" & set "H_4C=L" & set "H_4D=M" & set "H_4E=N" & set "H_4F=O"
set "H_50=P" & set "H_51=Q" & set "H_52=R" & set "H_53=S" & set "H_54=T"
set "H_55=U" & set "H_56=V" & set "H_57=W" & set "H_58=X" & set "H_59=Y"
set "H_5A=Z" & set "H_5F=_" & set "H_2E=." & set "H_2D=-"

for /f "usebackq delims=" %%L in ("%HEX%") do (
    set "X=%%L"
    set "X=!X: =!"
    set "W=!W!!X!"
    if not "!W:%K%=!"=="!W!" (
        set "REST=!W:*%K%=!"
        if not "!REST:~40,1!"=="" goto :ph_done
    ) else (
        if not "!W:~2000,1!"=="" set "W=!W:~-60!"
    )
)
:ph_done
if not defined REST (
    endlocal
    exit /b
)

set "S="
set "R=!REST!"
if /i "!R:~0,2!"=="5c" set "R=!R:~2!"
set /a N=0
:ph_loop
set "P=!R:~0,2!"
if "!P!"=="" goto :ph_fin
if not defined H_!P! goto :ph_fin
for %%p in (!P!) do set "S=!S!!H_%%p!"
set "R=!R:~2!"
set /a N+=1
if !N! lss 12 goto :ph_loop
:ph_fin
endlocal & set "GID=%S%"
exit /b


rem ----------------------------------------------------------------------
:print
rem Affichage sur : "&", "^" et "!" dans les noms ne posent pas de probleme
rem ----------------------------------------------------------------------
<nul set /p "=%MSG%"
echo(
exit /b
