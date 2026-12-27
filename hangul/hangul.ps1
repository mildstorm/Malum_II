# Malum II 한글 올리기: SSC(슬롯 2, 9600-8-N-1)로 한글 프로그램을 RAM $0800-$19FF에 보내고 켠다.
# 먼저 Malum II에서 IN#2 와 RETURN을 친다.  -Port tcp 는 에뮬레이터 시험용(localhost:1977).
param([string]$Port = 'COM17', [int]$CharDelay = 25)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$img = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'hangul.bin'))
$script:sp = $null; $script:net = $null

function Send-Bytes([byte[]]$b) { if ($script:sp) { $script:sp.Write($b, 0, $b.Length) } else { $script:net.GetStream().Write($b, 0, $b.Length) } }
function Read-Available {
    $s = ''
    if ($script:sp) { while ($script:sp.BytesToRead) { $s += [char]($script:sp.ReadByte() -band 0x7F) } }
    else { while ($script:net.Available) { $s += [char]($script:net.GetStream().ReadByte() -band 0x7F) } }
    $s
}
function Send-Text([string]$t) { foreach ($c in $t.ToCharArray()) { Send-Bytes ([byte[]]@([byte]$c)); Start-Sleep -Milliseconds $CharDelay } }
# 커서 글자(prompt)가 줄 맨 앞에 나올 때까지 읽는다. 안 나오면 $null
function Wait-Prompt([string]$prompt, [int]$ms) {
    $s = ''; $t = [Diagnostics.Stopwatch]::StartNew()
    while ($t.ElapsedMilliseconds -lt $ms) {
        $n = Read-Available
        if ($n) { $s += $n } elseif ($s -match ('[\r\n]' + [regex]::Escape($prompt) + '$')) { return ($s -replace "`r`n?", "`n") }
        Start-Sleep -Milliseconds 30
    }
    $null
}
function Send-Line([string]$l, [string]$prompt, [int]$ms = 5000) {
    Send-Text ($l + "`r"); $r = Wait-Prompt $prompt $ms
    if ($null -eq $r) { throw "응답이 없습니다 ($l). Malum II에서 CTRL-RESET을 누르고 IN#2 부터 다시 해 주세요." }
    $r
}
function Get-Memory([string]$range) {
    $r = Send-Line $range '*'
    $h = ([regex]::Matches($r, '(?m)^[0-9A-F]{4}-([ 0-9A-F]+)') | ForEach-Object { $_.Groups[1].Value.Trim() }) -join ' '
    $h -split ' ' | ForEach-Object { [Convert]::ToInt32($_, 16) }
}
function Write-Code([int]$addr, [string]$hex) {
    $b = $hex -split ' '
    for ($i = 0; $i -lt $b.Count; $i += 16) {
        [void](Send-Line ('{0:X}:{1}' -f ($addr + $i), ($b[$i..([Math]::Min($i + 15, $b.Count - 1))] -join ' ')) '*')
    }
    $got = (Get-Memory ('{0:X}.{1:X}' -f $addr, ($addr + $b.Count - 1)) | ForEach-Object { $_.ToString('X2') }) -join ' '
    if ($got -ne $hex) { throw '보조 프로그램이 잘못 전송되었습니다. 다시 실행해 주세요.' }
}

# $0300: ACIA에서 4608바이트를 받아 $0800부터 저장
$receiver = 'A9 00 85 06 A9 08 85 07 A0 00 AD A9 C0 29 08 F0 F9 AD A8 C0 91 06 C8 D0 F1 E6 07 A5 07 C9 1A D0 E9 60'
# $0322: $0800-$19FF 체크섬(16비트 왼쪽 회전 + 더하기) -> $03A0/$03A1
$checker = 'A9 00 85 06 8D A0 03 8D A1 03 A8 A9 08 85 07 0E A0 03 2E A1 03 AD A0 03 71 06 8D A0 03 90 03 EE A1 03 C8 D0 EA E6 07 A5 07 C9 1A D0 E2 60'

$exit = 1
try {
    if ($Port -eq 'tcp') { $script:net = New-Object Net.Sockets.TcpClient 'localhost', 1977 }
    else {
        $names = [IO.Ports.SerialPort]::GetPortNames()
        if ($names -notcontains $Port) { throw "$Port 이(가) 없습니다. 지금 있는 포트: $($names -join ', ')`n케이블을 확인하거나 hangul.bat 포트이름 으로 실행하세요." }
        $script:sp = New-Object IO.Ports.SerialPort $Port, 9600, 'None', 8, 'One'
        $script:sp.DtrEnable = $true; $script:sp.RtsEnable = $true; $script:sp.WriteTimeout = 10000
        try { $script:sp.Open() } catch { throw "$Port 을(를) 열 수 없습니다. 다른 프로그램이 쓰고 있는지 확인하세요." }
    }
    Start-Sleep -Milliseconds 300; [void](Read-Available)

    Write-Host '1/4 Malum II에 연결하는 중...'
    [void](Send-Line 'PR#2' ']')
    $r = Send-Line 'PRINT PEEK(PEEK(103)+256*PEEK(104)+1)' ']'
    if ($r -notmatch '(?m)^(\d+)\s*$') { throw 'BASIC의 응답을 알아볼 수 없습니다. CTRL-RESET 뒤 IN#2 부터 다시 해 주세요.' }
    if ([int]$Matches[1] -ne 0) {
        Write-Host '    Malum II에 BASIC 프로그램이 들어 있습니다. 계속하면 지워집니다.' -ForegroundColor Yellow
        if ((Read-Host '    계속할까요? (y/n)') -ne 'y') { throw '취소했습니다. Malum II의 프로그램은 그대로 있습니다. 키보드로 돌아가려면 CTRL-RESET을 누르세요.' }
    }

    Write-Host '2/4 한글 프로그램을 보내는 중... (약 5초)'
    [void](Send-Line 'CALL-151' '*')
    Write-Code 0x300 $receiver
    Write-Code 0x322 $checker
    Send-Text "300G`r"; Start-Sleep -Milliseconds 400; [void](Read-Available)
    for ($o = 0; $o -lt $img.Length; $o += 128) { Send-Bytes ([byte[]]$img[$o..([Math]::Min($o + 127, $img.Length - 1))]) }
    if ($null -eq (Wait-Prompt '*' 15000)) { throw '전송이 끝나지 않았습니다. CTRL-RESET을 누르고 IN#2 부터 다시 해 주세요.' }

    Write-Host '3/4 제대로 들어갔는지 검사하는 중...'
    $lo = 0; $hi = 0
    foreach ($b in $img) {
        $c1 = $lo -shr 7; $lo = ($lo * 2) -band 255; $c2 = $hi -shr 7; $hi = (($hi * 2) -band 255) -bor $c1
        $s = $lo + $b + $c2; $lo = $s -band 255; if ($s -gt 255) { $hi = ($hi + 1) -band 255 }
    }
    [void](Send-Line '322G' '*')
    $sum = @(Get-Memory '3A0.3A1')
    if ($sum[0] -ne $lo -or $sum[1] -ne $hi) { throw '검사에서 틀린 곳이 나왔습니다. CTRL-RESET을 누르고 IN#2 부터 다시 해 주세요.' }

    Write-Host '4/4 한글을 켜는 중...'
    # $03EA: DOS가 있으면(4C xx A8) 그대로 두고, 없으면 RTS를 넣는다. 안 넣으면 & 에서 멈춘다.
    $dos = @(Get-Memory '3EA.3EC')
    if (-not ($dos[0] -eq 0x4C -and $dos[2] -eq 0xA8)) { [void](Send-Line '3EA:60' '*') }
    [void](Send-Line '3F5:4C FA 0C' '*')      # & -> $0CFA
    [void](Send-Line '4000:0' '*'); [void](Send-Line '67:01 40' '*')   # BASIC 프로그램 시작 = $4001
    [void](Send-Line ([string][char]3) ']')
    [void](Send-Line 'NEW' ']')
    Send-Text "&`r"; Start-Sleep -Milliseconds 500
    Write-Host ''
    Write-Host '끝났습니다. Malum II에 한글 화면과 네모 커서가 보이면 키보드로 치세요.' -ForegroundColor Green
    Write-Host '  CTRL-K 한글   CTRL-A 영문   CTRL-RESET 원래 화면   & 다시 한글 화면'
    $exit = 0
} catch { Write-Host ''; Write-Host $_.Exception.Message -ForegroundColor Red }
finally {
    if ($script:sp) { if ($script:sp.IsOpen) { $script:sp.Close() }; $script:sp.Dispose() }
    if ($script:net) { $script:net.Close() }
}
exit $exit