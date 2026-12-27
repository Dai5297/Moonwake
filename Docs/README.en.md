# Moonwake

[中文](../README.md) · [macOS download](https://github.com/Dai5297/Moonwake/releases/latest) · [15-second preview with sound](https://github.com/Dai5297/Moonwake/releases/download/v0.1.0/Moonwake-preview.mp4)

![Silver dragon and moonlit lake over a dark example surface](lake.jpg)

Moonwake adds a silver particle intro and an animated lakeside scene to the ChatGPT desktop experience on Apple Silicon Macs. The two menu bar apps work independently. Both use local media and leave the installed ChatGPT bundle unchanged.

## Quick start

Download the arm64 ZIP and move one or both apps to Applications. The binaries are ad hoc signed and have not been notarized by Apple. If macOS blocks them, you can build from source below. The deployment target is macOS 13. The installed ChatGPT desktop app must support your OS and use the bundle identifier `com.openai.codex`. Menus are in Simplified Chinese.

- **Moonwake Launch** opens ChatGPT on first manual launch. Leave the sparkle icon running to catch future cold starts. Restoring, switching to or reopening an existing process skips playback. To replay, quit ChatGPT with ⌘Q and start it again while Launch is running. The optional login item waits silently.
- **Moonwake Lake** overlays the frontmost ChatGPT window with a click-through panel. Use the moon icon to adjust intensity, composition, mist, pointer fading and motion. Pausing or reducing motion keeps the scene still. Hide the overlay if it interferes with reading. The preview uses a plain dark surface to illustrate the effect.
- Skip the intro with Esc, Space, Return or a click. Press M to toggle mute. Choose **设置本地昵称** to set a local display name of up to 24 characters. Clear it to restore **Welcome back**. The spoken greeting stays generic.
- The emblem flies toward an estimated location near the window's upper left. With no matching window on the same screen, it fades out. App layout changes may affect alignment.

The helpers use process and window metadata and the pointer position. They do not capture the desktop, read chat messages or contact a server. To uninstall, disable the optional login item, quit both helpers from their menus and remove the apps.

## Build and verify

Use a native Apple Silicon terminal, Xcode Command Line Tools with a macOS 14 or newer SDK, and FFmpeg with libx264.

```bash
git clone https://github.com/Dai5297/Moonwake.git
cd Moonwake
bash Scripts/build.sh
open dist
```

The first build renders the intro and dragon loop locally and runs tests. Run `bash Scripts/test.sh` for fast logic tests, `bash Scripts/preview.sh` after a build to regenerate the off-screen preview, or `bash Scripts/package.sh` for a checked ZIP and SHA-256 file.

## Companion art

[Silver](../Assets/Silver.png) and [Companion](../Assets/Companion.png) are standalone sprite sheets. They contain 8 columns and 11 rows of 192 × 208 cells. Use 6, 8, 8, 4, 5, 8, 6, 6, 6, 8 and 8 frames per row. Installing the apps leaves existing companion settings alone.

[MIT for code](../LICENSE) · [CC BY 4.0 for original artwork, audio and renders](../Assets/LICENSE.md)

This independent project is unaffiliated with OpenAI. ChatGPT is mentioned only for compatibility.
