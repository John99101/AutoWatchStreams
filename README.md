# AutoWatchStreams

AutoWatchStreams opens screen shares in your current Discord call. It supports one-to-one calls, group DMs, and server voice channels.

Use **Auto Watch Streams** in the call's **⋯** menu. When enabled, it opens incoming screen shares in parallel and hides voice-only participants and your own screen share in your view. Your last On or Off choice is saved.

## Install on Windows

1. [Download the Windows ZIP](./AutoWatchStreams-Windows.zip?raw=1) and extract it to a permanent folder.
2. Fully quit Discord using its icon next to the Windows clock.
3. Double-click **Install AutoWatchStreams.cmd** in the extracted folder. Select your Discord installation when prompted.
4. Open Discord and enable **AutoWatchStreams** in **Settings → Vencord → Plugins**.

The ZIP includes a prebuilt Vencord desktop build and an English readme. The launcher downloads the official Vencord installer from GitHub. Keep the extracted folder in place.

## Update

Quit Discord, extract the latest ZIP, then copy its **Vencord** folder into the folder you originally installed from. Replace the existing files and reopen Discord.

## Source

The [plugin source](./src/autoWatchStreams/index.tsx) is available under GPL-3.0-or-later. The ZIP also includes the corresponding Vencord source and license in `Vencord-Source.zip`.
