$env:JAVA_HOME = "C:\Users\toble\java\jdk-17.0.19+10"
$env:Path = "C:\Users\toble\flutter\bin;$env:JAVA_HOME\bin;$env:Path"
Set-Location C:\Users\toble\sykthus\app
$log = "C:\Users\toble\sykthus\app\build_web.log"
"WEB-START $(Get-Date -Format HH:mm:ss)" | Out-File $log -Encoding utf8
flutter build web --release *>&1 | Out-File $log -Encoding utf8 -Append
"WEB-SLUTT: $LASTEXITCODE" | Out-File $log -Encoding utf8 -Append
