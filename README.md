# Noutra

Noutra translates the text you highlight, in any app, with a keyboard shortcut. Translation runs on your Mac using a local model through llama.cpp or Apple Intelligence. No text leaves your machine.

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

Open **Settings → Translation Model** to choose your engine. **Gemma 4 E4B** (~5 GB) is the recommended download and the default on fresh installs. Apple Intelligence uses the system model. Existing selections and previously downloaded models stay available.

- **Add Model…** lets you select one or more compatible local GGUF files. Select a row to use it. Keep the files in place. The minus button removes a model from the list and leaves the file on disk.
- **Other Downloads** offers Hy-MT2 7B (~4.6 GB) and Qwen 3.5 9B (~5.7 GB). Noutra stores downloads in `~/Library/Application Support/Noutra/Models`. Existing installations keep using `~/Library/Application Support/Presto/Models`. Downloads only start when requested.
- **Fallback** lets you choose another engine, including an added GGUF, if the primary is unavailable. If neither is ready, Noutra can reuse the last built-in local model used in this session.

Noutra checks the GGUF file header when adding files. Model architecture and chat template support depend on the bundled llama.cpp version.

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
| `--bundle-model [file.gguf]` | Ship a local model inside the app (Gemma 4 E4B by default) |

## License

MIT. See [LICENSE](LICENSE).
