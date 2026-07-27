# Bygger webversjonen og publiserer den til gh-pages-grenen (GitHub Pages).
$env:Path = "C:\Users\toble\flutter\bin;$env:Path"
Set-Location C:\Users\toble\sykthus\app
$log = "C:\Users\toble\sykthus\app\publiser_web.log"
"PUBLISER-START $(Get-Date -Format HH:mm:ss)" | Out-File $log -Encoding utf8
flutter build web --release --base-href /sykthus/ *>&1 | Out-File $log -Encoding utf8 -Append
if ($LASTEXITCODE -ne 0) {
    "BYGG FEILET: $LASTEXITCODE" | Out-File $log -Encoding utf8 -Append
    exit 1
}
$fjern = git -C C:\Users\toble\sykthus remote get-url origin
Set-Location C:\Users\toble\sykthus\app\build\web
"" | Out-File ".nojekyll" -Encoding ascii
git init -q
git add -A
git commit -q -m "publisering $(Get-Date -Format yyyy-MM-dd_HH:mm)"
git push -f $fjern HEAD:gh-pages *>&1 | Out-File $log -Encoding utf8 -Append
$kode = $LASTEXITCODE
Remove-Item -Recurse -Force .git
"PUBLISER-SLUTT: $kode" | Out-File $log -Encoding utf8 -Append
exit $kode
