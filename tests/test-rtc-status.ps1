param([string]$Source = (Join-Path $PSScriptRoot '..\bin\rtc.bat'))
$ErrorActionPreference = 'Stop'
$text = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $Source))
$real = 'schtasks /run /tn rtc >nul 2>&1'
if ([regex]::Matches($text, [regex]::Escape($real)).Count -ne 1) { throw 'Expected one exact scheduler call' }
# Replace the launch boundary only: never invoke Task Scheduler in this fixture.
$mock = $text.Replace($real, 'cmd.exe /d /c exit /b %RTC_TEST_EXIT% >nul 2>&1')
if ($mock -match '(?im)^\s*schtasks(?:\.exe)?\b') { throw 'Unexpected real scheduler call' }
$dir = Join-Path ([IO.Path]::GetTempPath()) ('rtc-status-fixture-' + [guid]::NewGuid().ToString('N'))
$prior = $env:RTC_TEST_EXIT
try {
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    $bat = Join-Path $dir 'rtc-fixture.bat'
    [IO.File]::WriteAllText($bat, $mock, [Text.Encoding]::ASCII)
    foreach ($case in @(@{Code=0; Expected=0; Pattern='accepted'; Forbidden='reconnected successfully'}, @{Code=5; Expected=1; Pattern='Failed to start scheduled task'; Forbidden='accepted'})) {
        $env:RTC_TEST_EXIT = [string]$case.Code
        $cmd = 'call "' + $bat + '" & set "fixture_rc=!errorlevel!" & echo CALLER_ALIVE & exit /b !fixture_rc!'
        $out = & $env:ComSpec /d /v:on /c $cmd
        $rc = $LASTEXITCODE
        $joined = $out -join "`n"
        if ($rc -ne $case.Expected -or $joined -notmatch 'CALLER_ALIVE' -or $joined -notmatch $case.Pattern -or $joined -match $case.Forbidden) {
            throw ('Fixture failure: mock exit ' + $case.Code + '; actual ' + $rc + '; output: ' + $joined)
        }
    }
    'RTC synthetic scheduler acceptance/rejection PASS'
} finally {
    $env:RTC_TEST_EXIT = $prior
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
}
