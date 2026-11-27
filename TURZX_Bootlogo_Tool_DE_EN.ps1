# Windows PowerShell 5.1, x64 Windows 10/11
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

Write-Host "`nTURZX Bootlogo Tool - DE / EN" -ForegroundColor Cyan
Write-Host '1 - Deutsch'
Write-Host '2 - English'
do { $choice = Read-Host 'Sprache / Language (1/2)' } until ($choice -in @('1','2'))
$script:language = $choice
function L($de,$en) { if ($script:language -eq '1') { return $de } else { return $en } }

function Pause-Step($message) { Write-Host "`n$message" -ForegroundColor Cyan; [void](Read-Host (L 'ENTER zum Fortfahren (Strg+C zum Abbrechen)' 'Press ENTER to continue (Ctrl+C to cancel)')) }
function Assert($condition,$message) { if (-not $condition) { throw $message } }
function Hash($path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
function Download($url,$path) { if (-not (Test-Path -LiteralPath $path)) { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile "$path.partial"; Move-Item "$path.partial" $path } }
function Fel { & $script:fel @args; if ($LASTEXITCODE -ne 0) { throw (L "sunxi-fel Fehler: $LASTEXITCODE" "sunxi-fel error: $LASTEXITCODE") } }
function TextAt($bytes,$offset,$length) { [Text.Encoding]::ASCII.GetString($bytes,$offset,$length).Trim([char]0) }
function U32($bytes,$offset) { [BitConverter]::ToUInt32($bytes,$offset) }
function Slice($bytes,$offset,$length) { $r=New-Object byte[] $length; [Array]::Copy($bytes,$offset,$r,0,$length); return ,$r }
function Same($a,$b) { [Convert]::ToBase64String($a) -ceq [Convert]::ToBase64String($b) }
try {
 $principal=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
 Assert ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) (L 'Bitte Windows PowerShell als Administrator starten.' 'Please start Windows PowerShell as administrator.')
 [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
 $root=Join-Path ([Environment]::GetFolderPath('Desktop')) 'TURZX_FEL_Tool'
 $tools=Join-Path $root 'tools'; New-Item -ItemType Directory -Force $tools | Out-Null
 $run=Join-Path $root ('Run_'+(Get-Date -Format 'yyyyMMdd_HHmmss_fff')); New-Item -ItemType Directory $run | Out-Null
 Start-Transcript -Path (Join-Path $run 'log.txt') | Out-Null
 Write-Host (L 'TURZX 5 inch / F1C100s-F1C200s / 16 MiB SPI NOR - experimentelles Tool' 'TURZX 5 inch / F1C100s-F1C200s / 16 MiB SPI NOR - experimental tool') -ForegroundColor Cyan
 Write-Host (L 'Nur fuer eigene Geraete. Flashen auf eigenes Risiko. Keine anderen Modelle.' 'For your own devices only. Flash at your own risk. Do not use on other models.')
 $mode=Read-Host (L 'N = neues Logo, R = Originalpartition aus eigenem Backup wiederherstellen' 'N = new logo, R = restore original partition from your own backup')
 Assert ($mode -in @('N','R')) (L 'Ungueltige Auswahl.' 'Invalid selection.')
 Write-Host (L '[1/6] Werkzeuge vorbereiten' '[1/6] Prepare tools') -ForegroundColor Cyan
 $boot=Join-Path $tools 'fel-sdboot.sunxi'; $zip=Join-Path $tools 'sunxi-tools.zip'
 Download 'https://raw.githubusercontent.com/linux-sunxi/sunxi-tools/master/bin/fel-sdboot.sunxi' $boot
 Download 'https://github.com/eperie/build-scripts/releases/download/v1.3/sunxi-tools-mingw64-530adfa.zip' $zip
 $b=[IO.File]::ReadAllBytes($boot); Assert ($b.Length -eq 8192 -and (TextAt $b 4 8) -ceq 'eGON.BT0') (L 'Unerwarteter FEL-Bootloader.' 'Unexpected FEL bootloader.')
 $img=Join-Path $tools 'TURZX_FEL.img'; $image=New-Object byte[] (16MB); [Array]::Copy($b,0,$image,8192,$b.Length); [IO.File]::WriteAllBytes($img,$image)
 Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $tools 'sunxi') -Force
 $exe=Get-ChildItem (Join-Path $tools 'sunxi') -Recurse -Filter sunxi-fel.exe | Select-Object -First 1
 Assert ($null -ne $exe) (L 'sunxi-fel fehlt.' 'sunxi-fel not found.'); $script:fel=$exe.FullName
 Write-Host (L 'Downloads stammen aus sunxi-tools und einem Drittanbieter-Build. Keine fest hinterlegten Hersteller-Pruefsummen.' 'Downloads come from sunxi-tools and a third-party build. No pinned vendor checksums.')
 Write-Host (L '[2/6] FEL-Karte vorbereiten' '[2/6] Prepare FEL card') -ForegroundColor Cyan
 Pause-Step (L 'TURZX abziehen. Andere FEL-Geraete abziehen. Leere microSD am PC anschliessen. Falls bereits FEL-Karte vorhanden, kann das Schreiben uebersprungen werden.' 'Disconnect TURZX and all other FEL devices. Insert an empty microSD into your PC. If you already have a FEL card, you can skip writing it.')
 Get-Disk | Format-Table Number,FriendlyName,BusType,Size,IsBoot,IsSystem | Out-Host
 if ((Read-Host (L 'FEL-Karte bereits vorbereitet? JA zum Ueberspringen' 'FEL card already prepared? Type YES to skip')) -cne (L 'JA' 'YES')) {
  Start-Process 'https://sourceforge.net/projects/win32diskimager/'
  Write-Host "Image: $img"
  Pause-Step (L 'Win32 Disk Imager installieren und als Administrator starten. Ausschliesslich die microSD anhand Groesse und Laufwerksbuchstabe waehlen. Image oben auswaehlen, Write klicken. Alle Daten der Karte werden geloescht. Formatierungsaufforderung danach abbrechen.' 'Install Win32 Disk Imager and run as administrator. Select ONLY the microSD by capacity and drive letter. Select the image shown above and click Write. All card data will be lost. Cancel any subsequent format prompt.')
 }
 Pause-Step (L 'microSD sicher entfernen, in ausgeschaltetes TURZX einsetzen und USB-C anschliessen.' 'Safely eject the microSD, insert it into the powered-off TURZX and connect USB-C.')
 $dev=@(Get-PnpDevice -PresentOnly | Where-Object InstanceId -match 'VID_1F3A&PID_EFE8')
 Assert ($dev.Count -eq 1) (L 'Genau ein FEL-Geraet erforderlich. Karte und USB pruefen.' 'Exactly one FEL device is required. Check the card and USB connection.')
 if ($dev[0].Status -ne 'OK') {
  Start-Process 'https://zadig.akeo.ie/'
  Pause-Step (L 'Zadig herunterladen und als Administrator starten. Options > List All Devices. NUR USB-ID 1F3A EFE8 waehlen, WinUSB installieren. Keine anderen Treiber ersetzen.' 'Download Zadig and run as administrator. Options > List All Devices. Select ONLY USB ID 1F3A EFE8 and install WinUSB. Do not replace other drivers.')
 }
 $dev=@(Get-PnpDevice -PresentOnly | Where-Object InstanceId -match 'VID_1F3A&PID_EFE8')
 Assert ($dev.Count -eq 1 -and $dev[0].Status -eq 'OK') (L 'FEL-Treiber nicht bereit.' 'FEL driver is not ready.')
 Write-Host (L '[3/6] Hardware pruefen' '[3/6] Check hardware') -ForegroundColor Cyan
 $v=(Fel version | Out-String); Write-Host $v; Assert ($v -match 'soc=00001663') (L 'Nicht unterstuetzter SoC.' 'Unsupported SoC.')
 $info=(Fel spiflash-info | Out-String); Write-Host $info; Assert ($info -match 'Winbond' -and $info -match 'model:\s*40h' -and $info -match '16777216') (L 'Nicht unterstuetzter Flashchip.' 'Unsupported flash chip.')
 Write-Host (L '[4/6] Firmware sichern' '[4/6] Back up firmware') -ForegroundColor Cyan
 $full=Join-Path $run 'Flash_Original.bin'; $second=Join-Path $run 'Flash_Verification.bin'
 Fel -p spiflash-read 0 16777216 $full; Fel -p spiflash-read 0 16777216 $second
 Assert ((Get-Item $full).Length -eq 16MB -and (Get-Item $second).Length -eq 16MB -and (Hash $full) -eq (Hash $second)) (L 'Backup-Verifikation fehlgeschlagen.' 'Backup verification failed.')
 $flash=[IO.File]::ReadAllBytes($full); $offset=0x80000; $size=0x178000
 function CheckLayout($f) {
  Assert ($f.Length -eq 16MB) (L 'Falsche Flashgroesse.' 'Incorrect flash size.')
  Assert ((TextAt $f 0x7c008 8) -ceq 'softw411' -and (TextAt $f 0x7c040 16) -ceq 'bootlogo' -and (TextAt $f 0x7c0c0 16) -ceq 'env') (L 'Unbekannte Partitionstabelle.' 'Unknown partition table.')
  Assert ((U32 $f 0x7c024) -eq 0x20 -and (U32 $f 0x7c02c) -eq 0xbc0 -and (U32 $f 0x7c0a4) -eq 0xbe0) (L 'Abweichende Partitionsgrenzen.' 'Unexpected partition boundaries.')
  Assert ((TextAt $f $offset 2) -ceq 'BM' -and (U32 $f ($offset+2)) -eq 1536056 -and (U32 $f ($offset+10)) -eq 54 -and (U32 $f ($offset+14)) -eq 40 -and (U32 $f ($offset+18)) -eq 800 -and (U32 $f ($offset+22)) -eq 480 -and [BitConverter]::ToUInt16($f,$offset+26) -eq 1 -and [BitConverter]::ToUInt16($f,$offset+28) -eq 32 -and (U32 $f ($offset+30)) -eq 0) (L 'Unbekanntes BMP-Format.' 'Unknown BMP format.')
 }
 CheckLayout $flash
 Write-Host (L '[5/6] Bootlogo vorbereiten' '[5/6] Prepare boot logo') -ForegroundColor Cyan
 $old=Slice $flash $offset $size; $oldPath=Join-Path $run 'Bootlogo_Original.bin'; [IO.File]::WriteAllBytes($oldPath,$old)
 $new=Slice $old 0 $size
 Add-Type -AssemblyName System.Drawing
 Add-Type -AssemblyName System.Windows.Forms
 function Pick($filter) { $d=New-Object Windows.Forms.OpenFileDialog; $d.Filter=$filter; try { Assert ($d.ShowDialog() -eq 'OK') (L 'Keine Datei ausgewaehlt.' 'No file selected.'); return $d.FileName } finally {$d.Dispose()} }
 if ($mode -eq 'R') {
  Pause-Step (L 'Waehle jetzt das vollstaendige Original-Backup DIESES Displays aus einem frueheren Lauf.' 'Select the complete original backup of THIS display from an earlier run.')
  $source=Pick 'Flash backup (*.bin)|*.bin'; $restore=[IO.File]::ReadAllBytes($source); CheckLayout $restore
  Assert (Same (Slice $restore 0 $offset) (Slice $flash 0 $offset)) (L 'Bootloader/Partitionstabelle weichen ab.' 'Bootloader or partition table differs.')
  $new=Slice $restore $offset $size
 } else {
  Pause-Step (L 'Waehle dein neues Logo (PNG, JPG oder BMP). Es wird proportional auf schwarzem Hintergrund zentriert.' 'Select your new logo (PNG, JPG or BMP). It will be scaled proportionally and centered on black.')
  $source=Pick (L 'Bilder|*.png;*.jpg;*.jpeg;*.bmp' 'Images|*.png;*.jpg;*.jpeg;*.bmp')
  $src=[Drawing.Image]::FromFile($source); $bmp=New-Object Drawing.Bitmap(800,480); $g=[Drawing.Graphics]::FromImage($bmp)
  try {
   $g.Clear([Drawing.Color]::Black); $g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
   $scale=[Math]::Min(800.0/$src.Width,480.0/$src.Height); $w=[int][Math]::Round($src.Width*$scale); $h=[int][Math]::Round($src.Height*$scale)
   $g.DrawImage($src,[int]((800-$w)/2),[int]((480-$h)/2),$w,$h)
   $preview=Join-Path $run 'Preview.png'; $bmp.Save($preview,[Drawing.Imaging.ImageFormat]::Png)
   for($y=0;$y -lt 480;$y++){ for($x=0;$x -lt 800;$x++){ $c=$bmp.GetPixel($x,$y); $i=54+((479-$y)*800+$x)*4; $new[$i]=$c.B; $new[$i+1]=$c.G; $new[$i+2]=$c.R; $new[$i+3]=255 } }
  } finally {$g.Dispose();$bmp.Dispose();$src.Dispose()}
  Start-Process $preview
 }
 $target=Join-Path $run 'Bootlogo_New.bin'; [IO.File]::WriteAllBytes($target,$new)
 Assert ($new.Length -eq $size -and (Same (Slice $new 0 54) (Slice $old 0 54)) -and (Same (Slice $new 1536054 ($size-1536054)) (Slice $old 1536054 ($size-1536054)))) (L 'Header oder Partitionsrest weicht ab.' 'Header or partition remainder differs.')
 Write-Host (L "Backup: $full`nSHA256: $(Hash $full)`nZiel: 0x080000, $size Bytes`nNeue SHA256: $(Hash $target)" "Backup: $full`nSHA256: $(Hash $full)`nTarget: 0x080000, $size bytes`nNew SHA256: $(Hash $target)")
 Write-Host (L 'Strom und USB nicht trennen. microSD eingesteckt lassen. Flashen kann das Geraet unbrauchbar machen.' 'Do not disconnect power or USB. Leave the microSD inserted. Flashing may render the device unusable.') -ForegroundColor Yellow
 if ((Read-Host (L 'Vorschau geprueft? Zum Schreiben FLASH eingeben' 'Preview checked? Type FLASH to write')) -cne 'FLASH') { return }
 Write-Host (L '[6/6] Schreiben und verifizieren' '[6/6] Write and verify') -ForegroundColor Cyan
 $before=Join-Path $run 'Before_Write.bin'; Fel -p spiflash-read 0x080000 $size $before; Assert ((Hash $before) -eq (Hash $oldPath)) (L 'Flashinhalt hat sich geaendert.' 'Flash contents have changed.')
 Fel -p spiflash-write 0x080000 $target
 $after=Join-Path $run 'Flash_After.bin'; Fel -p spiflash-read 0 16777216 $after
 $expected=Slice $flash 0 $flash.Length; [Array]::Copy($new,0,$expected,$offset,$size)
 $expectedPath=Join-Path $run 'Flash_Expected.bin'; [IO.File]::WriteAllBytes($expectedPath,$expected)
 Assert ((Hash $after) -eq (Hash $expectedPath)) (L 'Gesamtflash-Verifikation fehlgeschlagen! FEL-Karte eingesteckt lassen.' 'Full flash verification failed! Leave the FEL card inserted.')
 Write-Host (L 'Gesamter Flash erfolgreich verifiziert. Alle anderen Bereiche unveraendert.' 'Entire flash verified successfully. All other regions are unchanged.') -ForegroundColor Green
 Pause-Step (L 'USB abziehen, microSD entfernen, USB wieder anschliessen und erstes Bootlogo kontrollieren.' 'Disconnect USB, remove the microSD, reconnect USB and check the first boot logo.')
} catch { Write-Host $_.Exception.Message -ForegroundColor Red; Write-Host (L 'Bei Fehler nach Schreibbeginn: FEL-Karte eingesteckt lassen. Backup und Log aufbewahren.' 'If an error occurs after writing starts, leave the FEL card inserted. Keep the backup and log.') } finally { try { Stop-Transcript | Out-Null } catch {} }
