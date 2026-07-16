$dl = "C:\Users\toble\AppData\Local\Temp\claude\C--Users-toble-sykthus\572d2c39-65ae-45e4-a7ca-77a92fd89911\scratchpad\dl"
$zip = "$dl\cmake.zip"
$ut = "$dl\cmake_ut"
$log = "C:\Users\toble\sykthus\app\cmake.log"

"CMAKE-START $(Get-Date -Format HH:mm:ss)" | Out-File $log -Encoding utf8

curl.exe -sL -C - -o $zip "https://dl.google.com/android/repository/cmake-3.22.1-windows.zip" 2>&1 |
    Out-File $log -Encoding utf8 -Append
"NEDLASTING-EXIT: $LASTEXITCODE ($([math]::Round((Get-Item $zip).Length/1MB,1)) MB)" |
    Out-File $log -Encoding utf8 -Append

if (Test-Path $ut) { Remove-Item $ut -Recurse -Force }
New-Item -ItemType Directory -Force $ut | Out-Null
tar.exe -xf $zip -C $ut 2>&1 | Out-File $log -Encoding utf8 -Append

# Finn mappa som faktisk inneholder source.properties (zippen kan ha toppnivåmappe eller ikke).
$rot = if (Test-Path "$ut\source.properties") {
    $ut
} else {
    (Get-ChildItem $ut -Directory | Where-Object { Test-Path "$($_.FullName)\source.properties" } |
        Select-Object -First 1).FullName
}
"ROT: $rot" | Out-File $log -Encoding utf8 -Append

if ($rot) {
    $mal = "C:\Users\toble\android-sdk\cmake\3.22.1"
    New-Item -ItemType Directory -Force "C:\Users\toble\android-sdk\cmake" | Out-Null
    if (Test-Path $mal) { Remove-Item $mal -Recurse -Force }
    Move-Item $rot $mal
    $rev = (Select-String -Path "$mal\source.properties" -Pattern 'Pkg.Revision').Line
    "INSTALLERT: $rev" | Out-File $log -Encoding utf8 -Append
    "CMAKE-BIN: $(Test-Path "$mal\bin\cmake.exe")" | Out-File $log -Encoding utf8 -Append
} else {
    "FEIL: fant ikke source.properties i zippen" | Out-File $log -Encoding utf8 -Append
    Get-ChildItem $ut | ForEach-Object { $_.Name } | Out-File $log -Encoding utf8 -Append
}
"CMAKE-SLUTT: 0" | Out-File $log -Encoding utf8 -Append
