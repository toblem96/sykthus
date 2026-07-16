$env:JAVA_HOME = "C:\Users\toble\java\jdk-17.0.19+10"
$env:ANDROID_HOME = "C:\Users\toble\android-sdk"
$env:Path = "C:\Users\toble\flutter\bin;$env:JAVA_HOME\bin;$env:Path"
Set-Location C:\Users\toble\sykthus\app
"BYGG-START $(Get-Date -Format HH:mm:ss)" | Out-File build_apk.log -Encoding utf8
flutter build apk --release *>&1 | Out-File build_apk.log -Encoding utf8 -Append
"BYGG-SLUTT: $LASTEXITCODE" | Out-File build_apk.log -Encoding utf8 -Append
