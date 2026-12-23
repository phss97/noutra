# Noutra

**Translate selected text in place on your Mac.** Highlight a sentence in an editable field and press **⌃⌥T** to replace it with a translation. Noutra runs locally with a GGUF model or Apple Intelligence.

![Noutra’s Iris app icon and macOS menu bar preview](docs/noutra.png)

## Install

Noutra is available as a **source build** for macOS 26 or later, tested on Apple Silicon. There is no published DMG or Homebrew cask yet.

You need Apple’s Command Line Tools or Xcode with Swift 6.2+ and the macOS 26 SDK or newer. If you don’t have the tools, run `xcode-select --install` in Terminal and finish the installation first.

In a folder where you want to keep the source, run this command once.

```sh
git clone https://github.com/phss97/noutra.git && ./noutra/install.sh
```

The [installer](install.sh) downloads a pinned llama.cpp framework from GitHub, verifies its SHA-256 checksum, builds and signs Noutra locally, then opens `/Applications/Noutra.app`. Model downloads are optional and start only when you request one. Keep the `noutra` folder for updates.

## Your first translation

1. In Noutra, click **Open Accessibility Settings** and enable Noutra. This lets it read and replace selected text.
2. Under **Shortcuts & Language**, choose your default target language.
3. Under **Translation Model**, download **Gemma 4 E4B** (~5 GB), select **Apple Intelligence** if available, or use **Add Model…** to choose a local GGUF.
4. Open TextEdit, select a sentence and try a shortcut.

| Shortcut | Action |
| --- | --- |
| `⌃⌥T` (Control + Option + T) | Translate to your default language |
| `⌃⌥⇧T` (Control + Option + Shift + T) | Choose a target language for this translation |

Closing Settings keeps Noutra running. Reopen it from Applications to change shortcuts or quit. On first launch from `/Applications`, Noutra requests startup at login. Turn it off under **General → Open at Login**.

## Update

From the folder containing your `noutra` checkout, run the following command. Save any work in progress first, since the installer closes the previous copy.

```sh
git -C noutra pull --ff-only && ./noutra/install.sh
```

**Upgrading from Presto?** Use the install command above for a new checkout. Noutra keeps Presto’s bundle identifier and reuses your settings, shortcuts and models. The installer backs up a matching Presto app in the destination folder to `~/Library/Application Support/Noutra/Backups` before replacing it.

## Troubleshooting

- **The shortcut does nothing.** Check that Noutra is running, the model is ready and Accessibility shows **Granted**. After a rebuild, you may need to remove the old entry under **System Settings → Privacy & Security → Accessibility** and add the installed app again.
- **You can’t write to /Applications.** From the source folder, run `mkdir -p "$HOME/Applications" && ./install.sh --dir "$HOME/Applications"`. Use the same destination for updates. Automatic login setup only runs for installs in `/Applications`.
- **You already have the source.** Run `./install.sh` inside the checkout. Use `./install.sh --no-open` to install without launching the app.

## Privacy

Noutra uses macOS Accessibility to read highlighted text. It can temporarily use the system clipboard to copy and paste text, then attempts to restore the previous contents. Clipboard managers may still see that text. Noutra does not send selections to a translation server. The build downloads llama.cpp from GitHub and model downloads contact Hugging Face.

## Translation model

Open **Settings → Translation Model** to choose your engine. **Gemma 4 E4B** (~5 GB) is the recommended download and the default on fresh installs. Apple Intelligence uses the system model. Existing selections and previously downloaded models stay available.

- **Add Model…** lets you select one or more compatible local GGUF files. Select a row to use it. Keep the files in place. The minus button removes a model from the list and leaves the file on disk.
- **Other Downloads** offers Hy-MT2 7B (~4.6 GB) and Qwen 3.5 9B (~5.7 GB). Noutra stores downloads in `~/Library/Application Support/Noutra/Models`. Existing installations keep using `~/Library/Application Support/Presto/Models`. Downloads only start when requested.
- **Fallback** lets you choose another engine, including an added GGUF, if the primary is unavailable. If neither is ready, Noutra can reuse the last built-in local model used in this session.

Noutra checks the GGUF file header when adding files. Model architecture and chat template support depend on the bundled llama.cpp version.

Under **Settings → Advanced → Prompt & Behavior**, you can toggle keeping embedded foreign words when mixing languages (on by default) and add custom instructions to the translation system prompt.

## Building from source

Run these commands inside the checkout.

| Command | Action |
| --- | --- |
| `./scripts/build-app.sh` | Build and verify `dist/Noutra.app` without installing it |
| `./scripts/build-app.sh --bundle-model [file.gguf]` | Include a local model in the bundle, using Gemma 4 E4B by default |
| `./scripts/setup-llamacpp.sh && swift test` | Prepare the framework and run the tests |

### Keep Accessibility access across rebuilds

Without a local signing identity the build uses an ad hoc signature. To help macOS recognize the app across rebuilds, you can create a local signing certificate once.

1. Open Keychain Access → Certificate Assistant → Create a Certificate.
2. Name it `Noutra Local Signing`, choose **Self Signed Root** and **Code Signing**, then click Create.

The build script reuses an existing `Presto Local Signing` certificate when present. To select a certificate explicitly, set `NOUTRA_SIGN_IDENTITY`. The previous `PRESTO_SIGN_IDENTITY` variable also works.

### Distribution

For local disk images, Developer ID signing, GitHub Releases and a Homebrew tap, see the [release guide](docs/RELEASING.md).

## License

Noutra is distributed under the [MIT license](LICENSE). The app includes [llama.cpp](Licenses/llama.cpp.txt) and [Plus Jakarta Sans](Sources/Noutra/Fonts/OFL.txt) under their respective licenses. Model weights are downloaded separately. Check the terms for [Gemma](https://huggingface.co/google/gemma-4-E4B-it), [Hy-MT2](https://huggingface.co/tencent/Hy-MT2-7B) or [Qwen](https://huggingface.co/Qwen/Qwen3.5-9B) before redistributing a model.
