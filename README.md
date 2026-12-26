# iPad Presenter

A SwiftUI app for presenting HTML slides. The presenter sees the current slide, a preview of the next one and editable speaker notes. The external display view is designed to show just the slide.

## Orbit

[Orbit](Examples/Orbit.html) is a three-slide talk about the Moon. On first launch, **Open Example** adds it to the library and starts the presentation. The **+** menu imports a single HTML file or a selection of files.

Each slide in the example is a `<section>`. Speaker notes live in HTML comments.

```html
<section>
  <!-- NOTES: Ask for a prediction before advancing. -->
  <h1>Why does the Moon stay in orbit?</h1>
</section>
```

The [importer](Ipad%20Presenter/Services/SlideDecoder.swift) works best with simple, self-contained files. It splits slides at lowercase `<section>` tags. Nested sections and relative asset paths can give unexpected results. Slides render in a web view and may contain scripts or load remote resources. Only trusted decks should be imported.

## Build

Open [IpadPresenter.xcodeproj](IpadPresenter.xcodeproj) in Xcode, select the **IpadPresenter** scheme and choose an iPad or iPhone simulator. The deployment target is iOS 17. A physical device requires a signing team and a unique bundle identifier.

```sh
xcodebuild -project IpadPresenter.xcodeproj -scheme IpadPresenter \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

## Checks

`./Tests/run.sh` runs the [smoke tests](Tests/Smoke.swift) on macOS with Xcode. They cover HTML import, speaker notes, saving and restoring a deck as JSON, slide navigation and the auto-advance toggle.

The library uses local app storage. Notes embedded in the HTML remain part of the original file. Pencil input and presentation on a separate display still need testing on hardware.

## License

[MIT](LICENSE)
