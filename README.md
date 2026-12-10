# Copy Text Content

<img src="Resources/AppIcon-macOS.png" alt="Copy Text Content app icon: a black cat wearing a turquoise collar with a gold copy-symbol tag" width="144">

Right-click a file in Finder and choose **Copy Text Content**, then paste with **⌘V**. The app copies one plain-text file at a time, including CSV, JSON, Markdown, and source code such as Swift, Python, JavaScript, and TypeScript. It reads ASCII, UTF-8, and UTF-16 or UTF-32 with a byte-order mark, regardless of the file extension. PDF, Word, and image text extraction are outside this version’s scope.

## Screenshots

**Finder right-click menu**

<img src="docs/screenshots/finder-menu.png" alt="Finder’s right-click menu with Copy Text Content highlighted for a JSON file" width="640">

**App settings**

<img src="docs/screenshots/settings.png" alt="Settings showing Launch at Login, the meow toggle and sound picker, and the file-size confirmation limit" width="640">

## Build and try it

On macOS 13 or later with Apple’s Command Line Tools installed, run:

```sh
bash build.sh
open 'build/Copy Text Content.app'
```

On recent macOS versions, enable **Copy Text Content** in **System Settings → General → Login Items & Extensions**. Look under **Finder** or **Added Extensions**. On macOS 13 and 14, look under **Privacy & Security → Extensions → Finder Extensions**.

Finder chooses where the command appears in the right-click menu. Try it on a plain-text file in a local folder first. In locations where Finder omits the extension, such as some cloud-provider folders, use **Services → Copy Text Content**. You can also assign that service a shortcut in **System Settings → Keyboard → Keyboard Shortcuts → Services**.

For regular use, move the app to your Applications folder and open it from there. The build is ad hoc signed for local use.

## Settings and large files

Open the app or choose **Settings…** from its clipboard icon in the menu bar. Set the confirmation limit to **10 MB** (the default), **100 MB**, **1 GB**, or **Never**. Files larger than the selected limit show a dialog. **Never** skips the confirmation. Choose **Copy Text** to continue, or **Cancel** to leave the clipboard as it was.

The menu bar icon stays visible when the settings window is closed. Use **Quit Copy Text Content** to exit the app. A Finder copy action can start the app again.

Turn on **Launch at Login** in the app’s Settings to start it automatically in the menu bar when you sign in. If macOS asks you to approve it, use **Open Login Items…** next to the switch.

Successful copies play **Punchy Meow** by default. Choose a different **Meow sound** in Settings to select and preview it. Use **Meow after copying** to mute successful copies. Turning it back on previews the selected sound. [Recording credits](Resources/Meows/CREDITS.md)

## View logs

To watch live logs, run this in Terminal. Then open the app or right-click a file and choose **Copy Text Content** in Finder. Press **Control-C** to stop streaming.

```sh
log stream --style compact --predicate 'subsystem == "com.geluso.CopyTextContent"'
```

To see what happened in the last 15 minutes, run:

```sh
log show --last 15m --style compact --predicate 'subsystem == "com.geluso.CopyTextContent"'
```

- **Finder** shows when the extension loads and when you choose its right-click command.
- **Service** shows when the app receives a copy request, asks for confirmation, copies the text, or encounters an error. A successful copy ends with `Copied text to the clipboard.`
- **Lifecycle** shows when the app starts, refreshes Services, or opens Settings.

Copy errors play the system alert sound. When the request reaches the app, an alert explains the failure.

The log messages omit file names and copied text.

## How it works

The bundled Finder Sync extension adds the command when one file is selected. It forwards the file URL to the app’s macOS Service through a request pasteboard. Both Finder commands use the same size check and clipboard writer.
