# n-up

A native macOS app that takes a PDF with small pages and arranges them onto letter-size (8.5" × 11") sheets. It fits as many source pages as possible per sheet, keeps at least 0.25" margins, and optionally adds 2 pt cut gaps between pages.

## Requirements

- macOS 13 or later
- Apple Command Line Tools (includes `swift`, `swiftc`, `sips`, and `iconutil`)

For building in Xcode (optional):

- Xcode 15+ for general development
- Xcode 26+ if you want the Tahoe Liquid Glass icon compiled via `actool`

## Build from the command line

From the project root:

```bash
chmod +x build.sh scripts/build-icons.sh
./build.sh
```

This will:

1. Generate the app icon assets
2. Compile the Swift sources into `build/n-up.app`

Run the app:

```bash
open build/n-up.app
```

## Build with Xcode

1. Open `n-up.xcodeproj` in Xcode.
2. Select the **n-up** scheme.
3. Press **⌘R** to build and run.

The Xcode project includes `Assets.xcassets`, `AppIcon.icns`, and `AppIcon.icon` for legacy and Tahoe icon support.

## Regenerate icons only

If you change the icon design in `scripts/generate-icon.swift`:

```bash
./scripts/build-icons.sh
./build.sh
```

## Command-line tool (optional)

A small CLI is included for testing PDF conversion without the GUI:

```bash
swiftc n-up/NUpLayout.swift n-up/NUpProcessor.swift n-up-cli.swift \
  -parse-as-library \
  -o build/n-up-cli \
  -framework PDFKit

./build/n-up-cli input.pdf output.pdf
```

## Using the app

1. Drop a PDF onto the window, or click **Choose PDF…**
2. Optionally enable **Add 2 pt cut gaps between pages**
3. Review the layout summary (for example, `2 × 3 = 6` pages per sheet)
4. Click **Create n-up PDF** and choose where to save

Closing the app window quits the application.

## Project layout

```
n-up/                  Swift source and Info.plist
AppIcon.icon/          Tahoe Liquid Glass icon bundle
scripts/               Icon generation and build helpers
build.sh               Command-line app build script
n-up.xcodeproj/        Xcode project
n-up-cli.swift         Optional command-line converter
```
