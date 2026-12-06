# 一键测试：往 COM5 发 5 帧角度命令，打印回包
# 使用前请先让 VOFA+ 断开 COM5，否则端口被占用无法测试

$ErrorActionPreference = "Continue"
$port = "COM5"
$baud = 115200

Write-Host "=== STM32 舵机串口测试 ===" -ForegroundColor Cyan

# 1. 检查设备
$dev = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
       Where-Object { $_.InstanceId -like "*VID_0483&PID_5740*" }
if (-not $dev) {
    Write-Host "[失败] 没找到 STM32 虚拟串口，请检查板载 USB 是否插好" -ForegroundColor Red
    Read-Host "按回车退出"
    exit 1
}

$stlink = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
          Where-Object { $_.InstanceId -like "*VID_0483&PID_3748*" }
if ($stlink) {
    Write-Host "[警告] ST-Link 还插着，COM5 会无法工作，请先拔掉" -ForegroundColor Yellow
}

# 2. 打开串口
try {
    $sp = New-Object System.IO.Ports.SerialPort($port, $baud, "None", 8, "One")
    $sp.ReadTimeout = 900
    $sp.Open()
} catch {
    Write-Host "[失败] 打不开 $port ：$($_.Exception.Message)" -ForegroundColor Red
    Write-Host "       如果是'拒绝访问'，说明 VOFA+ 正占用，请先在 VOFA+ 里断开" -ForegroundColor Yellow
    Read-Host "按回车退出"
    exit 1
}

Write-Host "[成功] $port 已打开" -ForegroundColor Green
Write-Host ""

# 3. 五帧测试
$cases = @(
    @{ Name = "0 度";   Send = @(0xA5, 0x00, 0x90); Expect = "00" },
    @{ Name = "45 度";  Send = @(0xA5, 0x2D, 0x4E); Expect = "2D" },
    @{ Name = "90 度";  Send = @(0xA5, 0x5A, 0x35); Expect = "5A" },
    @{ Name = "135 度"; Send = @(0xA5, 0x87, 0x9F); Expect = "87" },
    @{ Name = "180 度"; Send = @(0xA5, 0xB4, 0xC3); Expect = "B4" }
)

$pass = 0
foreach ($c in $cases) {
    $sp.DiscardInBuffer()
    $sp.Write([byte[]]$c.Send, 0, 3)
    Start-Sleep -Milliseconds 900

    $n = $sp.BytesToRead
    $hex = "无回包"
    if ($n -gt 0) {
        $buf = New-Object byte[] $n
        $sp.Read($buf, 0, $n) | Out-Null
        $hex = ($buf | ForEach-Object { $_.ToString("X2") }) -join " "
    }

    $sendStr = ($c.Send | ForEach-Object { $_.ToString("X2") }) -join " "
    if ($hex -eq $c.Expect) {
        Write-Host ("{0,-7} 发 {1}  ->  回 {2}   正确" -f $c.Name, $sendStr, $hex) -ForegroundColor Green
        $pass++
    } else {
        Write-Host ("{0,-7} 发 {1}  ->  回 {2}   应为 {3}" -f $c.Name, $sendStr, $hex, $c.Expect) -ForegroundColor Red
    }
}

$sp.Close()

Write-Host ""
if ($pass -eq 5) {
    Write-Host "全部通过 5/5，舵机应已依次转到 0/45/90/135/180 度" -ForegroundColor Green
} else {
    Write-Host "通过 $pass/5" -ForegroundColor Yellow
    Write-Host "若全是'无回包'，说明板子里是原始固件（USB 只发不收），需要从 CH340 那一路发命令" -ForegroundColor Yellow
}
Read-Host "按回车退出"