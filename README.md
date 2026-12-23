# Noutra

Noutra translates the text you highlight, in any app, with a keyboard shortcut. Translation runs on your Mac: it uses Apple Intelligence when available and falls back to a local model through llama.cpp. No text leaves your machine.

| Shortcut | Action |
| --- | --- |
| `⌃⌥T` | Translate the selection to your default language and replace it |
| `⌃⌥⇧T` | Pick a language, then translate the selection |

You can change both shortcuts in settings.

## Requirements

- macOS 26 or later
- Apple's Command Line Tools with Swift 6.2 or later (`xcode-select --install`)
- For the Apple Intelligence engine, a Mac with Apple Intelligence turned on. Otherwise pick a local model in settings, which you download once.

## Translation model

Settings → Translation Model lists one row per engine, each with its own action:

| Option | Notes |
| --- | --- |
| Hy-MT2 7B (Recommended) | Tencent translation-tuned model, ~4.6 GB. Follows custom rules across 33 languages |
| Gemma 4 E4B | Google generalist model with natural phrasing, ~5.0 GB. 140+ languages |
| Qwen 3.5 9B | Alibaba generalist model, ~5.7 GB. Strongest context & custom rules across 201 languages |
| Apple Intelligence | No download. Some text may be refused by Apple's on-device model |
| Custom GGUF | Any GGUF file on your Mac, chosen with the file picker |

Click **Download** on a local model and Noutra stores it in `~/Library/Application Support/Noutra/Models`. Switching back to a model you already downloaded is instant.

**Fallback** picks a second model for when the selected one isn't ready — for example while a new model is downloading, or when Apple Intelligence is unavailable. Noutra never starts a download on its own, so an unconfigured model shows a reminder instead of a progress bar.

Under **Settings → Advanced → Prompt & Behavior**, you can toggle keeping embedded foreign words when mixing languages (on by default) and add custom instructions to the translation system prompt.

## Install

```bash
git clone https://github.com/phss97/presto.git noutra
cd noutra
./scripts/build-app.sh --install
```

The script downloads llama.cpp, builds the app and installs it to `/Applications/Noutra.app`. Then open Noutra from Applications or Spotlight.

When upgrading from Presto, keep only one copy running at a time. Both names use the same macOS bundle identifier, preferences and keyboard shortcuts. The installer leaves the old app in place.

### First launch

1. Grant **Accessibility** access when asked (System Settings → Privacy & Security → Accessibility). Noutra needs it to read and replace the highlighted text.
2. Choose your default language and check the shortcuts.
3. Close the window. Noutra keeps running in the background and starts at login. Open the app again whenever you want to change settings.

## Keep Accessibility access across rebuilds

By default the build is signed ad hoc, so macOS treats every rebuild as a new app and you must grant Accessibility again. To avoid that, create a local signing certificate once if you don’t already have one.

1. Open Keychain Access → Certificate Assistant → Create a Certificate.
2. Name it `Noutra Local Signing`, choose **Self Signed Root** and **Code Signing**, then click Create.

The build script reuses an existing `Presto Local Signing` certificate when present. To select a certificate explicitly, set `NOUTRA_SIGN_IDENTITY`. The previous `PRESTO_SIGN_IDENTITY` variable also works. When macOS asks to use the key in your login keychain, enter your Mac login password and click **Always Allow**.

## Build options

| Option | Effect |
| --- | --- |
| `--install [dir]` | Install the app to `/Applications`, or to `dir` |
| `--bundle-model [file.gguf]` | Ship a local model inside the app (Hy-MT2 7B by default) |

## License

MIT. See [LICENSE](LICENSE).
