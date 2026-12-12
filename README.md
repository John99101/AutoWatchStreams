# AutoWatchStreams

> Vibe-coded with AI assistance. Use at your own risk. Review the source code before running the installer or using the plugin.

AutoWatchStreams opens screen shares in your current Discord call. It supports one-to-one calls, group DMs, and server voice channels.

Use **Auto Watch Streams** in the call's **⋯** menu. When enabled, it opens incoming screen shares in parallel and hides voice-only participants and your own screen share in your view. Your last On or Off choice is saved.

## Install on Windows

1. Open [Install AutoWatchStreams.bat](./Install%20AutoWatchStreams.bat) and click **Download raw file**.
2. Fully quit Discord using its icon next to the Windows clock, then double-click the BAT.
3. Open Discord and find **Auto Watch Streams** in the call's **⋯** menu.

The BAT downloads the prebuilt Windows package and uses the official Vencord installer. It installs under `%LOCALAPPDATA%\AutoWatchStreams`. The plugin is enabled by default on new installs. Saved settings carry over.

While this repository is private, downloads require repository access. The BAT uses GitHub credentials from Git Credential Manager if available. You can also use a fine-grained GitHub token with **Contents: Read-only** access to this repository. A public repository can be downloaded without signing in.

## Update

Quit Discord and run the same BAT again. It downloads the current build from `main` and reapplies it to Discord. This build uses the BAT for updates and ships with Vencord's built-in updater disabled.

## Source

The [plugin source](./src/autoWatchStreams/index.tsx) is available under GPL-3.0-or-later. The [Windows package](./AutoWatchStreams-Windows.zip) includes the matching Vencord source and license in `Vencord-Source.zip`. This custom build is based on Vencord 1.15.22 (`d2ca11f`), modified on December 12, 2026 to include AutoWatchStreams and use the BAT for updates.
