$hash = "83675ed27633283e7fc296c8bca22e841224c096"
$ver = "1.0.0-$hash"
$repo = "C:\Users\toble\flutter-maven"
$base = "https://storage.googleapis.com/download.flutter.io/io/flutter"
$log = "C:\Users\toble\sykthus\app\motor.log"

"MOTOR-START $(Get-Date -Format HH:mm:ss)" | Out-File $log -Encoding utf8

# Alle artefaktene Gradle trenger for et release-bygg. flutter_embedding_release
# er selve Java-laget; de tre andre er motorens .so-filer per CPU-arkitektur.
$artefakter = @(
    "flutter_embedding_release",
    "arm64_v8a_release",
    "armeabi_v7a_release",
    "x86_64_release"
)

$feil = 0
foreach ($a in $artefakter) {
    $dir = "$repo\io\flutter\$a\$ver"
    New-Item -ItemType Directory -Force $dir | Out-Null
    foreach ($ext in @("jar", "pom")) {
        $fil = "$dir\$a-$ver.$ext"
        $url = "$base/$a/$ver/$a-$ver.$ext"
        # -C - gjenopptar; --retry takler det ustabile nettet som drepte Gradle.
        curl.exe -sL -C - --retry 5 --retry-delay 3 --retry-all-errors -o $fil $url 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $fil) -or (Get-Item $fil).Length -eq 0) {
            "FEIL: $a.$ext (exit $LASTEXITCODE)" | Out-File $log -Encoding utf8 -Append
            $feil++
        } else {
            "OK: $a.$ext ($([math]::Round((Get-Item $fil).Length/1MB,2)) MB)" | Out-File $log -Encoding utf8 -Append
        }
    }
}
"MOTOR-SLUTT: $feil feil" | Out-File $log -Encoding utf8 -Append
