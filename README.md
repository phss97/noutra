# Noutra

Highlight text and press a shortcut to replace it with a translation in the same app. Noutra runs on your Mac using a local GGUF model or Apple Intelligence.

![Noutra’s Iris app icon and macOS menu bar preview](docs/noutra.png)

| Shortcut | Action |
| --- | --- |
| `⌃⌥T` | Translate the selection to your default language and replace it |
| `⌃⌥⇧T` | Pick a language, then translate the selection |

You can change both shortcuts in settings.

## Install from source

Use macOS 26 or later and Swift 6.2 or newer. Install Apple’s Command Line Tools with `xcode-select --install` if needed. This build has been tested on Apple Silicon.

```sh
git clone https://github.com/phss97/presto.git noutra
cd noutra
./scripts/build-app.sh --install
open /Applications/Noutra.app
```

The build script fetches a pinned llama.cpp framework, checks its SHA-256 digest, and signs the app locally. Run `./scripts/build-app.sh` without `--install` to build only.

### Upgrading from Presto

The installer closes the old app and saves a ZIP in `~/Library/Application Support/Noutra/Backups` before replacing it. Noutra reuses your settings, shortcuts and downloaded models. The repository URL and macOS bundle identifier still use the original name.

### First launch

1. Grant Noutra Accessibility access in System Settings → Privacy & Security → Accessibility.
2. Pick a target language, then download Gemma or choose an available engine. Apple Intelligence needs to be enabled for the system model.
3. Close Settings to continue in the background. Open Noutra again to change settings or quit. The installed app requests login startup on first launch. You can turn it off under General.

## Privacy

Noutra uses macOS Accessibility to read highlighted text. It can temporarily use the system clipboard to copy and paste text, then attempts to restore the previous contents. Clipboard managers may still see that text. Noutra does not send selections to a translation server. The build downloads llama.cpp from GitHub and model downloads contact Hugging Face.

## Translation model

Open **Settings → Translation Model** to choose your engine. **Gemma 4 E4B** (~5 GB) is the recommended download and the default on fresh installs. Apple Intelligence uses the system model. Existing selections and previously downloaded models stay available.

- **Add Model…** lets you select one or more compatible local GGUF files. Select a row to use it. Keep the files in place. The minus button removes a model from the list and leaves the file on disk.
- **Other Downloads** offers Hy-MT2 7B (~4.6 GB) and Qwen 3.5 9B (~5.7 GB). Noutra stores downloads in `~/Library/Application Support/Noutra/Models`. Existing installations keep using `~/Library/Application Support/Presto/Models`. Downloads only start when requested.
- **Fallback** lets you choose another engine, including an added GGUF, if the primary is unavailable. If neither is ready, Noutra can reuse the last built-in local model used in this session.

Noutra checks the GGUF file header when adding files. Model architecture and chat template support depend on the bundled llama.cpp version.

Under **Settings → Advanced → Prompt & Behavior**, you can toggle keeping embedded foreign words when mixing languages (on by default) and add custom instructions to the translation system prompt.

## Keep Accessibility access across rebuilds

By default the build is signed ad hoc, so macOS treats every rebuild as a new app and you must grant Accessibility again. To avoid that, create a local signing certificate once if you don’t already have one.

1. Open Keychain Access → Certificate Assistant → Create a Certificate.
2. Name it `Noutra Local Signing`, choose **Self Signed Root** and **Code Signing**, then click Create.

The build script reuses an existing `Presto Local Signing` certificate when present. To select a certificate explicitly, set `NOUTRA_SIGN_IDENTITY`. The previous `PRESTO_SIGN_IDENTITY` variable also works.

## Build options

| Option | Effect |
| --- | --- |
| `--install [dir]` | Install the app to `/Applications`, or to `dir` |
| `--bundle-model [file.gguf]` | Ship a local model inside the app (Gemma 4 E4B by default) |

## Tests and distribution

Run `./scripts/setup-llamacpp.sh` before `swift test` on a new checkout. For local disk images, Developer ID signing, GitHub Releases and a Homebrew tap, see the [release guide](docs/RELEASING.md).

## License

Noutra is distributed under the [MIT license](LICENSE). The app includes [llama.cpp](Licenses/llama.cpp.txt) and [Plus Jakarta Sans](Sources/Noutra/Fonts/OFL.txt) under their respective licenses. Model weights are downloaded separately. Check the terms for [Gemma](https://huggingface.co/google/gemma-4-E4B-it), [Hy-MT2](https://huggingface.co/tencent/Hy-MT2-7B) or [Qwen](https://huggingface.co/Qwen/Qwen3.5-9B) before redistributing a model.
