$out = & {
$cs = Get-CimInstance Win32_ComputerSystem
$bb = Get-CimInstance Win32_BaseBoard
$model = $cs.Model; $marka = $cs.Manufacturer; $sn = (Get-CimInstance Win32_BIOS).SerialNumber
if ($marka -match "Lenovo") { $model = (Get-CimInstance Win32_ComputerSystemProduct).Version + " (" + $cs.Model + ")" }
if ($model -match "System Product Name|To be filled|Default string") { $marka = "Toplama (" + $bb.Manufacturer + ")"; $model = $bb.Product + " (anakart)"; $sn = $bb.SerialNumber + " (anakart)" }
$office = (Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration -EA 0).ProductReleaseIds
if (-not $office) { $office = (Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*, HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | ? {$PSItem.DisplayName -match "^Microsoft (Office|365)" -and $PSItem.DisplayName -notmatch "MUI|Proof|Language|Dil|Click|Shared|Component|Tools|Viewer|Update|Web"} | Select -First 1).DisplayName }
if (-not $office) {
  $xl = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\excel.exe" -EA 0).'(default)'
  if ($xl -and (Test-Path $xl)) { $v = (Get-Item $xl).VersionInfo.ProductVersion; $p = $v.Split('.')
    $office = switch ($p[0]) { "16" { if ([int]$p[2] -lt 6000) {"Office 2016"} else {"Office 2019/2021/365"} } "15" {"Office 2013"} "14" {"Office 2010"} default {"Office"} }
    $office += " (Excel $v)" } }
if (-not $office) { $office = "Bulunamadi" }
$hf = (Get-HotFix | Sort InstalledOn -Desc | Select -First 1).InstalledOn
$ips = @(Get-NetIPAddress -AddressFamily IPv4 -EA 0 | ? {$PSItem.IPAddress -like "10.175.*"})
"Bilgisayar Adi : " + $env:COMPUTERNAME
"Kullanici      : " + (whoami)
"Domain         : " + $(if ($cs.PartOfDomain) { $cs.Domain } else { "YOK (domain'e bagli degil)" })
"Tip            : " + $(if ($cs.PCSystemType -eq 2) {"Dizustu"} else {"Masaustu"})
"Marka          : " + $marka
"Model          : " + $model
"Seri No        : " + $sn
"Isletim Sistemi: " + (Get-CimInstance Win32_OperatingSystem).Caption
"Office         : " + $office
"Son Guncelleme : " + $(if ($hf) { $hf.ToString("dd.MM.yyyy") })
"Windows Guncel : " + $(if ($hf -and ((Get-Date) - $hf).Days -le 30) {"Evet"} else {"Hayir"})
"Trend Micro    : " + $(if ((Get-CimInstance -Namespace root/SecurityCenter2 AntiVirusProduct).displayName -match "Trend") {"Evet"} else {"Hayir"})
$ssid = ((netsh wlan show interfaces) -match '^\s+SSID\s+:' | Select -First 1) -replace '^\s+SSID\s+:\s*',''
$ag = Get-NetIPConfiguration -EA 0 | ? { $PSItem.IPv4DefaultGateway -and $PSItem.NetAdapter.Status -eq "Up" }
if ($ag) { $ag | % { $tur = if ($PSItem.NetAdapter.PhysicalMediaType -match "802.11|Wireless|Kablosuz") { "Wi-Fi" + $(if ($ssid) {" ($ssid)"}) } else { "Kablolu" }; "IP Adresi      : " + $PSItem.IPv4Address.IPAddress + " / " + $tur + " / " + $PSItem.InterfaceAlias } } else { "IP Adresi      : Baglanti yok" }
"Sirket Agi     : " + $(if ($cs.PartOfDomain -and $ips.Count -gt 0) {"Evet"} else {"Hayir"})
$mon = Get-CimInstance -Namespace root/wmi WmiMonitorID -EA 0 | % { $n = (-join [char[]]@($PSItem.UserFriendlyName | ? {$PSItem -gt 32})).Trim(); $s = (-join [char[]]@($PSItem.SerialNumberID | ? {$PSItem -gt 32})).Trim(); if ($n -and -not ($n -match "^LEN|^BOE|^AUO|^LGD|^CMN|^SDC|^NCP|^IVO")) { "Monitor        : $n / SN: $s" } }
if ($mon) { $mon } else { "Monitor        : Yok (harici monitor algilanmadi)" }
Get-Printer -EA 0 | ? {$PSItem.Name -notmatch "PDF|XPS|OneNote|Fax|AnyDesk"} | % {
  $ip = (Get-PrinterPort -Name $PSItem.PortName -EA 0).PrinterHostAddress
  if (-not $ip -and $PSItem.PortName -match "([0-9A-F]{12})$") { $mac = ($matches[1] -split '(..)' -ne '') -join '-'; $ip = (Get-NetNeighbor -LinkLayerAddress $mac -EA 0 | Select -First 1).IPAddress }
  "Yazici         : " + $PSItem.DriverName + $(if ($ip) {" / IP: $ip"} elseif ($PSItem.PortName -match "USB") {" / USB"} else {" / Port: " + $PSItem.PortName})
}
}
Clear-Host; $out; $out | Set-Clipboard; ""; "Sonuc panoya kopyalandi."
