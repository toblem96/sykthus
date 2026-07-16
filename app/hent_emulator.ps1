$dl = "C:\Users\toble\AppData\Local\Temp\claude\C--Users-toble-sykthus\572d2c39-65ae-45e4-a7ca-77a92fd89911\scratchpad\dl"
$sdk = "C:\Users\toble\android-sdk"
$log = "C:\Users\toble\sykthus\app\emulator.log"
$base = "https://dl.google.com/android/repository"

"EMU-START $(Get-Date -Format HH:mm:ss)" | Out-File $log -Encoding utf8

function Hent($url, $fil, $navn) {
    # -C - gjenopptar der nettet brøt; --retry takler «Connection reset» som drepte sdkmanager.
    curl.exe -sL -C - --retry 8 --retry-delay 5 --retry-all-errors -o $fil $url 2>&1 | Out-Null
    $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $fil)
    $mb = if (Test-Path $fil) { [math]::Round((Get-Item $fil).Length / 1MB, 1) } else { 0 }
    "$navn : exit $LASTEXITCODE, $mb MB" | Out-File $log -Encoding utf8 -Append
    return $ok
}

$emuOk = Hent "$base/emulator-windows_x64-15828024.zip" "$dl\emulator.zip" "EMULATOR"
$imgOk = Hent "$base/sys-img/google_apis/x86_64-35_r09.zip" "$dl\sysimg.zip" "SYSTEMBILDE"

if ($emuOk) {
    "PAKKER UT EMULATOR ..." | Out-File $log -Encoding utf8 -Append
    if (Test-Path "$sdk\emulator") { Remove-Item "$sdk\emulator" -Recurse -Force }
    tar.exe -xf "$dl\emulator.zip" -C $sdk 2>&1 | Out-File $log -Encoding utf8 -Append
}

if ($imgOk) {
    "PAKKER UT SYSTEMBILDE ..." | Out-File $log -Encoding utf8 -Append
    $mal = "$sdk\system-images\android-35\google_apis"
    New-Item -ItemType Directory -Force $mal | Out-Null
    if (Test-Path "$mal\x86_64") { Remove-Item "$mal\x86_64" -Recurse -Force }
    # Zippen har «x86_64/» som toppnivåmappe, så den pakkes rett inn i google_apis-mappa.
    tar.exe -xf "$dl\sysimg.zip" -C $mal 2>&1 | Out-File $log -Encoding utf8 -Append
}

"EMU-BIN: $(Test-Path "$sdk\emulator\emulator.exe")" | Out-File $log -Encoding utf8 -Append
"SYSIMG: $(Test-Path "$sdk\system-images\android-35\google_apis\x86_64\system.img")" | Out-File $log -Encoding utf8 -Append
"EMU-SLUTT: 0" | Out-File $log -Encoding utf8 -Append
