# TURZX Bootlogo Tool – Windows

**Version 1.0 · Experimental · English documentation**

This PowerShell tool replaces the first boot logo stored in SPI flash on a compatible TURZX 5-inch display. It does not intentionally modify the later album startup image. Access is provided by a microSD card and Allwinner FEL mode, without soldering, UART, SSH or ADB.

## 1. Safety and compatibility

**Use at your own risk.** Flashing errors, power loss or selecting the wrong disk may cause data loss or render the display unusable. Only modify devices you own. The microSD card will be overwritten. The complete script has not yet been tested end-to-end on a clean Windows installation; manual FEL access and flash reading were successfully demonstrated on the reference device.

| Feature | Supported reference layout |
|---|---|
| Display | TURZX 5-inch, 800 × 480 |
| Reference firmware | chs_5inch.dev1_rom1.88 |
| SoC | Allwinner F1C100s/F1C200s, ID 00001663 |
| FEL USB ID | 1F3A:EFE8 |
| Flash | Winbond SPI NOR, model ID 40h, 16 MiB |
| Boot logo | Offset 0x080000, length 0x178000 (1,540,096 bytes) |
| End (exclusive) | 0x1F8000 |
| Image format | BMP, 800 × 480, 32-bit, uncompressed, pixel offset 54 |

Other models, NAND flash, different capacities and different partition layouts are not supported. The firmware name alone does not guarantee compatibility. The tool checks specific layout characteristics, not every possible hardware variation.

## 2. Requirements

- Windows 10 or 11 x64, Windows PowerShell 5.1, administrator privileges.
- Internet access, USB data cable, expendable microSD card (8 GB used on the reference device), card reader.
- Access to the display's microSD slot; carefully open the enclosure if necessary.
- `TURZX_Bootlogo_Tool.ps1` and a custom PNG, JPG, JPEG or BMP image.
- Sufficient free disk space (at least 200 MB recommended).

The tool automatically downloads the FEL bootloader and sunxi-tools. Win32 Disk Imager and Zadig are installed manually when needed; the script opens their websites. TURZX software and Python are not required.

## 3. Launching the tool

Save the script in your Downloads folder. Open **Windows PowerShell as administrator** and run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd "$env:USERPROFILE\Downloads"
.\TURZX_Bootlogo_Tool.ps1
```

The execution policy change applies only to this session. Review the script and its download sources before running it. The tool uses the actual Windows Desktop path rather than a hard-coded username. The script's prompts are in German; the instructions below explain their meaning.

## 4. Guided workflow

1. Select `N` for a new logo or `R` to restore the original partition.
2. The tool creates working directories, downloads files, checks the `eGON.BT0` bootloader header and creates a 16 MiB SD image with the bootloader at byte offset 8192.
3. Disconnect the display and any other FEL devices. Connect an expendable microSD card to the PC and press ENTER. The disk list is informational; the script does not automatically select a disk.
4. If you already have a prepared FEL card, enter `JA` (German for yes). Otherwise install and run Win32 Disk Imager as administrator. Select the displayed `TURZX_FEL.img`, identify only the microSD card by capacity and drive letter, and click **Write**. All data on the card will be lost. Cancel any subsequent Windows formatting prompt. Rufus may reject this image.
5. Safely remove the card, insert it into the powered-off display, connect USB and press ENTER. A black screen is normal in FEL mode.
6. If the driver is missing, run Zadig as administrator, select `Options > List All Devices`, and select only USB ID `1F3A EFE8` (possibly named Unknown Device #1). Install WinUSB. Do not replace unrelated USB drivers. Press ENTER.
7. The tool requires exactly one FEL device, checks the SoC and flash chip, then reads the entire flash twice. Both files must be 16 MiB and have identical SHA256 hashes.
8. The partition table and BMP header are checked. The tool stops if they differ from the expected layout. The existing boot logo partition is saved separately.
9. In mode N, select your image. It is scaled proportionally and centered on a black background without distortion; existing image margins are retained. A preview opens. In mode R, select the full original backup from this exact display instead.
10. Check the preview and backup. Enter exactly `FLASH` only if everything is correct. Any other input exits without issuing a flash write command. The tool reads and compares the existing partition again before writing.
11. Do not disconnect USB, power or the microSD card while writing. Afterwards the tool reads the entire flash again and compares it with the expected complete image using SHA256.
12. Only after successful verification, disconnect USB, remove the microSD card, reconnect USB and observe the first boot logo.

## 5. Files and backups

Working directory: `Desktop\TURZX_FEL_Tool`. Downloads are stored in `tools`; each run has a separate `Run_YYYYMMDD_HHMMSS_fff` directory.

| File | Purpose |
|---|---|
| log.txt | PowerShell transcript |
| Flash_Original.bin | Complete flash before the current run |
| Flash_Verification.bin | Second backup for comparison |
| Bootlogo_Original.bin | Existing boot logo partition |
| Preview.png | Image preview (mode N) |
| Bootlogo_New.bin | Prepared target partition |
| Before_Write.bin | Readback before writing |
| Flash_After.bin | Complete flash after writing |
| Flash_Expected.bin | Expected complete flash image |

Files are created progressively. Keep the first untouched full backup on a separate storage device. Later runs save the current state, not necessarily the factory logo. Backups may contain device-specific information; do not share them publicly.

## 6. Restoration

Launch the tool again, select `R` and use the FEL card. Select the original complete `Flash_Original.bin` from **this exact display**. The tool checks the layout, the area preceding the boot logo partition, the header and the partition tail. After confirmation with `FLASH`, it restores only the boot logo partition and verifies the entire flash.

This is not a full firmware repair utility. If the current layout is damaged, restoration mode may also stop. If an error occurs after writing starts, leave the FEL card inserted, preserve the backup and log, and do not attempt further speculative write commands. Restoration has not been practically validated.

## 7. Troubleshooting

| Problem | Action |
|---|---|
| Script execution blocked | Open Windows PowerShell 5.1 as administrator and apply the process policy above. |
| Download fails | Check internet access, proxy and URLs; remove incomplete `.partial` files in tools and restart. |
| Rufus rejects image | Use Win32 Disk Imager. |
| Windows asks to format SD | Cancel; the card contains a raw image. |
| Normal TURZX logo appears | Check SD image, card seating and cold boot; SD boot is not guaranteed on every board. |
| FEL device missing | Check USB data cable, port and card; disconnect other FEL devices. |
| FEL device status Error | Check Zadig/WinUSB for exactly 1F3A:EFE8. |
| SoC, flash or layout mismatch | Stop; do not bypass checks. |
| Backups differ | Do not flash; check connection and repeat backup. |
| Post-write verification fails | Leave FEL card inserted; preserve logs and backups. |
| New logo does not appear | Distinguish the first logo from the later album image; consider restoration. |

## 8. Technical details and limitations

The tool replaces BMP pixels in bottom-up order (BGRA, alpha 255), preserving the first 54 header bytes and the partition tail starting at byte 1,536,054. The reference BMP header declares a file size of 1,536,056 bytes. It writes only the intended partition range and subsequently checks the entire flash image. Successful SHA256 verification confirms the bytes, not actual image rendering or future bootability.

Downloads are not authenticated against pinned cryptographic vendor hashes; existing downloads are reused. The Windows build is supplied by a third party. The script interface remains German even when using this English README. Automatic recovery after errors and full firmware restoration are not guaranteed.

## 9. Sources and tools

- sunxi-tools: https://github.com/linux-sunxi/sunxi-tools
- FEL bootloader: https://raw.githubusercontent.com/linux-sunxi/sunxi-tools/master/bin/fel-sdboot.sunxi
- Windows build: https://github.com/eperie/build-scripts/releases/download/v1.3/sunxi-tools-mingw64-530adfa.zip
- Win32 Disk Imager: https://sourceforge.net/projects/win32diskimager/
- Zadig: https://zadig.akeo.ie/

These links match the sources used by the script; their current availability was not rechecked for this README. Third-party tools are subject to their respective licenses. This is an experimental, unofficial project and is not affiliated with TURZX or NZXT.
