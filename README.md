# iPad Presenter

<a href="docs/images/presenter.png"><img align="right" width="26%" src="docs/images/presenter.png" alt="Orbit on iPhone, with the current slide above a preview of the next slide and editable speaker notes"></a>

Present HTML slides from an iPad or iPhone. Preview the next slide and edit speaker notes without leaving the current one.

**SwiftUI** · **iOS 17+** · [Example deck](Examples/Orbit.html) · [MIT license](LICENSE)

## Run the demo

1. Open [IpadPresenter.xcodeproj](IpadPresenter.xcodeproj) in Xcode on macOS.
2. Select the **IpadPresenter** scheme, choose an iPad or iPhone simulator and press **⌘R**.
3. In the empty library, select **Open Example**.

The app opens **Orbit**, a three-slide talk about the Moon. Use the arrows to move between slides and watch the notes change with each one. The deck stays in the local library.

## Import a presentation

The **+** menu in the library offers two ways to import slides.

- **Import Single File** opens a deck from one HTML file.
- **Import Multiple Files** opens a list of files to arrange in presentation order.

<br clear="right">

## HTML format

Use one lowercase `<section>` per slide. A `NOTES:` comment inside the section supplies the speaker notes for that slide.

```html
<section>
  <!-- NOTES: Ask what would happen if the Moon stopped moving sideways. -->
  <h1>Why does the Moon stay in orbit?</h1>
</section>

<section>
  <!-- NOTES: Point out the direction of gravity. -->
  <h1>Gravity pulls the Moon toward Earth.</h1>
</section>
```

The [importer](Ipad%20Presenter/Services/SlideDecoder.swift) splits the file at each opening `<section>` tag. Keep sections flat and slides self-contained. Relative paths to images and stylesheets may break after import.

> [!NOTE]
> Slides run in a web view and can execute scripts or load remote resources. Only import trusted files. Speaker notes remain in the HTML source when the file is shared.

## Development

Running on a physical device requires a signing team and a unique bundle identifier.

The screenshot shows the iPhone simulator. Apple Pencil input and slide output on a separate display still need hardware testing.

<details>
<summary><strong>Build for the simulator and run the smoke tests</strong></summary>

Run both commands from the repository root on macOS with Xcode installed.

```sh
xcodebuild -project IpadPresenter.xcodeproj -scheme IpadPresenter \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build

./Tests/run.sh
```

The [smoke tests](Tests/Smoke.swift) cover slide parsing, speaker notes, JSON round trips, navigation at the first and last slides, and the auto-advance toggle.

</details>
