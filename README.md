# Stremio ASS Fix

![Platform](https://img.shields.io/badge/Platform-Windows-blue)
![License](https://img.shields.io/badge/License-MIT-green)
![Size](https://img.shields.io/badge/Size-10.5_KB-brightgreen)
![Dependencies](https://img.shields.io/badge/Dependencies-Zero-success)
![Version](https://img.shields.io/badge/Version-0.1.0_Beta-orange)

A tiny, unofficial patch that unlocks local ASS subtitle support in Stremio without changing subtitle files or replacing the existing rendering engine.

**No Python. No Node.js. No additional libraries. No background processes.**

[![Download](https://img.shields.io/badge/Download-Stremio_ASS_Fix-7955C7?style=for-the-badge)](https://github.com/q8fft/Stremio-ASS-Fix/releases/download/v0.1.0/Stremio-ASS-Fix-beta.cmd)

## Features

- Direct ASS subtitle drag-and-drop.
- Original ASS colors, positioning, sizes, and styling.
- Automatic access to installed system fonts.
- Fixes missing Arabic glyphs.
- Preserves original subtitle files.
- One-file installation.
- Built-in backup and restore.
- Approximately 10.5 KB.
<img width="733" height="373" alt="image" src="https://github.com/user-attachments/assets/7a7578d2-5bee-4e27-8be0-80a0bfe52cc0" />

## Installation

1. Download `Stremio-ASS-Fix-beta.cmd`.
2. Double-click the downloaded file.
3. Select `1` — Install fix.
4. Confirm when prompted.
5. Open Stremio and drag an ASS subtitle file into the player.

Enable **Style ASS subtitles** in Stremio's player settings.

## Restore

Run the same file and select `2` — Restore original.

To check whether the patch is installed, select `3` — Check status.

## How It Works

The patch enables local ASS subtitle support and extends Stremio's existing subtitle renderer to access the required system fonts.

It modifies the locally cached JavaScript, not the Stremio executable. A temporary local debugging connection is used during installation, and the original cached file is backed up.

## Compatibility

| Component | Tested version |
|---|---|
| Platform | Windows |
| Stremio App | 6.1.3 |
| Stremio Shell | 5.0.28 |
| Stremio Server | 4.22.6 |

## Limitations

- Stremio updates may overwrite the patch.
- Unsupported builds are rejected.
- Original fonts must be installed locally for accurate rendering.
- System font access may require permission.
- An external Noto Arabic fallback font is used when needed.
- This is an experimental beta release.

## Disclaimer

This is an independent, unofficial project and is not affiliated with Stremio.

## License

MIT License.

---

Developed by **[AthbiStudio](https://athbistudio.pages.dev)**.

*Less code. More functionality.*
