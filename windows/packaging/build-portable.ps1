# Baut Better Stundenplan als portable Windows-App (ohne Installer, ohne
# Admin-Rechte):
#   build\windows-release\BetterStundenplan-<version>.exe      (eine Datei)
#   build\windows-release\BetterStundenplan-<version>-windows-portable.zip
#   build\windows-release\SHA256SUMS.txt
#
# Die Einzel-EXE entpackt die App beim ersten Start nach
# %LOCALAPPDATA%\BetterStundenplan und startet sie von dort (siehe
# windows\launcher\launcher.cpp).
#
# Voraussetzungen auf dem Build-PC: Flutter und Visual Studio 2022 mit der
# Workload "Desktopentwicklung mit C++".
#
# Aufruf aus dem Projektordner:  windows\packaging\build-portable.bat
#                       oder:    powershell -File windows\packaging\build-portable.ps1

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..\..')

$version = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([^+\s]+)').Matches[0].Groups[1].Value
$name = "BetterStundenplan-$version-windows-portable"
$out = 'build\windows-release'
$dir = Join-Path $out $name

Write-Host "==> Better Stundenplan $version fuer Windows bauen"
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get fehlgeschlagen' }
flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw 'flutter build windows fehlgeschlagen' }

$release = 'build\windows\x64\runner\Release'
if (-not (Test-Path "$release\better_stundenplan.exe")) {
  throw "Build-Ergebnis nicht gefunden: $release"
}

Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $dir | Out-Null
Copy-Item "$release\*" $dir -Recurse

# Microsoft-C++-Laufzeit neben die .exe legen ("app-local"): Dann startet
# die App auch auf PCs ohne installiertes "Visual C++ Redistributable" -
# ohne Installation und ohne Admin-Rechte. Bevorzugt aus Visual Studio,
# sonst aus System32 des Build-PCs.
$dlls = 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll'
$crt = $null
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path $vswhere) {
  $vs = & $vswhere -latest -products * -property installationPath
  if ($vs) {
    $crt = Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory -ErrorAction SilentlyContinue |
      Sort-Object FullName | Select-Object -Last 1
  }
}
foreach ($dll in $dlls) {
  $source = $null
  if ($crt -and (Test-Path (Join-Path $crt.FullName $dll))) {
    $source = Join-Path $crt.FullName $dll
  } elseif (Test-Path "$env:WINDIR\System32\$dll") {
    $source = "$env:WINDIR\System32\$dll"
  }
  if ($source) {
    Copy-Item $source $dir
  } else {
    Write-Warning "$dll nicht gefunden - die App braucht dann das Visual C++ Redistributable."
  }
}

@"
Better Stundenplan $version - portable Windows-Version
=======================================================

Starten:  better_stundenplan.exe doppelklicken.

- Keine Installation und keine Admin-Rechte noetig. Den Ordner einfach
  irgendwohin kopieren (z. B. Desktop, Dokumente oder USB-Stick).
- Alle Dateien in diesem Ordner gehoeren zusammen - die .exe allein
  funktioniert nicht.
- Beim ersten Start kann Windows SmartScreen warnen ("Der Computer wurde
  durch Windows geschuetzt"), weil die App nicht signiert ist:
  "Weitere Informationen" -> "Trotzdem ausfuehren".
- Anmeldung, Einstellungen und Hausaufgaben speichert die App in deinem
  Benutzerprofil (%APPDATA%). Zugangsdaten liegen verschluesselt in der
  Windows-Anmeldeinformationsverwaltung.
- Deinstallieren: Ordner loeschen.
"@ | Set-Content -Path (Join-Path $dir 'LIESMICH.txt') -Encoding UTF8

$zip = Join-Path $out "$name.zip"
Compress-Archive -Path $dir -DestinationPath $zip

# --- Einzel-EXE ---------------------------------------------------------------
Write-Host "==> Einzel-EXE bauen"
$cmake = (Get-Command cmake -ErrorAction SilentlyContinue).Source
if (-not $cmake -and $vs) {
  $candidate = "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
  if (Test-Path $candidate) { $cmake = $candidate }
}
if (-not $cmake) { throw 'CMake nicht gefunden (gehoert zu Visual Studio).' }

$launcherBuild = 'build\windows-launcher'
& $cmake -S 'windows\launcher' -B $launcherBuild -A x64
if ($LASTEXITCODE -ne 0) { throw 'CMake-Konfiguration des Starters fehlgeschlagen' }
& $cmake --build $launcherBuild --config Release
if ($LASTEXITCODE -ne 0) { throw 'Bau des Starters fehlgeschlagen' }
$launcher = (Resolve-Path "$launcherBuild\Release\launcher.exe").Path

$exe = Join-Path (Resolve-Path $out).Path "BetterStundenplan-$version.exe"
$appDir = (Resolve-Path $dir).Path
$pack = Start-Process -FilePath $launcher -ArgumentList '--pack', "`"$appDir`"", "`"$exe`"" -Wait -PassThru
if ($pack.ExitCode -ne 0) { throw "Packen der Einzel-EXE fehlgeschlagen (Code $($pack.ExitCode))" }

$sums = foreach ($file in @("BetterStundenplan-$version.exe", "$name.zip")) {
  $hash = (Get-FileHash (Join-Path $out $file) -Algorithm SHA256).Hash.ToLower()
  "$hash  $file"
}
$sums | Set-Content -Path (Join-Path $out 'SHA256SUMS.txt') -Encoding ASCII

Write-Host "==> Fertig:"
Get-ChildItem $out | Format-Table Name, Length
Write-Host "Einzel-EXE: $exe"
Write-Host "Portable Ordner: $dir"
