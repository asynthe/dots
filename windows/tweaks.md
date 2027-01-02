# Tweaks

Small changes that make Windows feel like home. Plain steps, nothing clever.

## NixOS icon

All NixOS shortcuts use the flat light blue snowflake: `assets/icons/nixos.ico`.

- Desktop and taskbar shortcuts: made by `shortcuts.ps1`.
- Start menu "NixOS" and the Windows Terminal profile belong to WSL. They take
  their picture from `shortcut.ico` inside the NixOS folder
  (`%LOCALAPPDATA%\wsl\{...}\`). `shortcuts.ps1` copies our icon over it and keeps
  the old one as `shortcut.ico.orig`.
- If WSL is reinstalled the old colourful icon comes back. Run `shortcuts.ps1` again.
- Still showing the old icon? Windows is caching it. Sign out and back in.

## Square window corners

Windows 11 rounds every window corner. We turn that off with **Windhawk**.

1. Open Windhawk.
2. Settings > Advanced settings > Process inclusion list: add `dwm.exe`, save.
   (Without this the mod does nothing and says nothing.)
3. Explore > "Disable rounded corners in Windows 11" > Install.

To get round corners back: turn the mod off.

Why not the original tool (valinet/Win11DisableRoundedCorners)? It edits a
Windows system file (`uDWM.dll`). Every Windows update undoes it, and on a newer
Windows build it can leave you with a black screen. Windhawk does the same thing
safely while Windows is running, without touching system files.

## Caps Lock = Ctrl

Caps Lock works as Ctrl, same as on NixOS (`ctrl:nocaps`). Done with **PowerToys
Keyboard Manager**. The key map is one file, `powertoys/keyboard.json`,
and `link.ps1` links it into PowerToys (quit PowerToys first), so changes made in the PowerToys window
land in dots.

Need real Caps Lock for a moment? Turn Keyboard Manager off in PowerToys.

## Copilot key = Hermes

The Copilot key opens Hermes Desktop (same as on NixOS, where it was F13).

- Hermes is installed with its own PowerShell installer (not winget/Store):
  `iex (irm https://hermesagent.com/install.ps1)`. It lives in
  `%LOCALAPPDATA%\hermes`. First time: run `hermes setup`.
- The Copilot key is really Win + Shift + F23. PowerToys Keyboard Manager catches
  that shortcut and runs `hermes-toggle.exe`: it brings Hermes forward, or
  minimizes it if it is already in front. Same key map file as Caps Lock.
- The key opens it at about 90% of the screen, same gap on all sides (`Gap` in
  `hermes-toggle.cs`).
  The desktop, Start and taskbar shortcuts open it maximized (`--full`); `build.ps1`
  sets them up, so run it again if Hermes recreates them.
- In Hermes, turn on Settings > Appearance > Minimize to tray. Otherwise closing
  the window quits it and the next open is a slow full load.
- PowerToys must run at startup (its General settings), or the key does nothing.
- Hermes also starts at login, minimized, because its first load after a boot is
  slow. Turn it off in Task Manager > Startup apps (`hermes-toggle`).
- Set up or rebuild: `powershell -ExecutionPolicy Bypass -File windows\hermes-toggle\build.ps1`

## Quick fixes

| Problem | Fix |
|---|---|
| Keys not remapped | PowerToys must be running, with Keyboard Manager on |
| Corners round again | Windhawk running? `dwm.exe` still in the inclusion list? |
| Old NixOS icon | run `shortcuts.ps1`, sign out and in |
