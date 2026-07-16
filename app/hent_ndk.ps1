$dl = "C:\Users\toble\AppData\Local\Temp\claude\C--Users-toble-sykthus\572d2c39-65ae-45e4-a7ca-77a92fd89911\scratchpad\dl"
$zip = "$dl\ndk.zip"
$log = "C:\Users\toble\sykthus\app\ndk.log"

"NDK-START $(Get-Date -Format HH:mm:ss)" | Out-File $log -Encoding utf8

# -C - gjenopptar hvis nettet ryker midt i (som det gjorde for Gradle).
curl.exe -sL -C - -o $zip "https://dl.google.com/android/repository/android-ndk-r28c-windows.zip" 2>&1 |
    Out-File $log -Encoding utf8 -Append
"NEDLASTING-EXIT: $LASTEXITCODE ($([math]::Round((Get-Item $zip).Length/1MB,1)) MB)" |
    Out-File $log -Encoding utf8 -Append

if ($LASTEXITCODE -eq 0) {
    "PAKKER UT ..." | Out-File $log -Encoding utf8 -Append
    tar.exe -xf $zip -C "C:\Users\toble\android-sdk" 2>&1 | Out-File $log -Encoding utf8 -Append

    $utpakket = "C:\Users\toble\android-sdk\android-ndk-r28c"
    $mal = "C:\Users\toble\android-sdk\ndk\28.2.13676358"
    New-Item -ItemType Directory -Force "C:\Users\toble\android-sdk\ndk" | Out-Null
    if (Test-Path $mal) { Remove-Item $mal -Recurse -Force }
    Move-Item $utpakket $mal

    # AGP krever at source.properties finnes og at Pkg.Revision stemmer med ndkVersion.
    $rev = (Select-String -Path "$mal\source.properties" -Pattern 'Pkg.Revision').Line
    "INSTALLERT: $rev" | Out-File $log -Encoding utf8 -Append
}
"NDK-SLUTT: $LASTEXITCODE" | Out-File $log -Encoding utf8 -Append
