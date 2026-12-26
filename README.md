# iPad Presenter

An HTML slide presenter for iPad, designed for use with AirPlay.

The presenter sees the current slide, a preview of the next slide and editable speaker notes. When iPadOS provides a separate display, the [audience view](Ipad%20Presenter/Views/ExternalDisplayView.swift) shows only the current slide.

[![Orbit on an 11-inch iPad Pro in landscape. The current slide is on the left, with the next slide and speaker notes on the right.](docs/images/landscape.png)](docs/images/landscape.png)

<details>
<summary>Library and presenter view in portrait · 11-inch iPad Pro simulator</summary>

<p align="center">
  <a href="docs/images/library.png"><img src="docs/images/library.png" width="46%" alt="Presentation library showing the Orbit deck"></a>
  &nbsp;
  <a href="docs/images/presenter.png"><img src="docs/images/presenter.png" width="46%" alt="Orbit in portrait with a preview of the next slide and speaker notes"></a>
</p>

</details>

### Try it with Orbit

Open [IpadPresenter.xcodeproj](IpadPresenter.xcodeproj) in Xcode, select the **IpadPresenter** scheme and run it on an iPad simulator with **⌘R**. Choose **Open Example** in the empty library to start a three-slide talk about the Moon. [View the HTML](Examples/Orbit.html)

For another deck, tap **+**. Import a single HTML file or select several files and arrange them in presentation order. The library is stored on the device.

### Present with AirPlay

Connect the iPad to an AirPlay display and check the audience screen before starting. If it mirrors the whole iPad, speaker notes will be visible too. Separate slide output over AirPlay still needs testing on hardware.

<details>
<summary><strong>Writing slides and speaker notes</strong></summary>

Each lowercase `<section>` starts a slide. A `NOTES:` comment inside it supplies the speaker notes.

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

The [importer](Ipad%20Presenter/Services/SlideDecoder.swift) works best with self-contained slides. Avoid nested sections and relative asset paths. Notes stay in the HTML source when a file is shared.

Only import trusted files. Slides run in a web view and can execute scripts or load remote resources.

</details>

<details>
<summary><strong>Building and testing</strong></summary>

The SwiftUI app targets iPadOS and iOS 17 or later. A physical device requires a signing team and a unique bundle identifier. Both commands run from the project root on macOS with Xcode installed.

```sh
xcodebuild -project IpadPresenter.xcodeproj -scheme IpadPresenter \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build

./Tests/run.sh
```

The [smoke tests](Tests/Smoke.swift) cover HTML import, notes, JSON round trips, slide navigation and auto-advance. The screenshots show the Orbit demo on an 11-inch iPad Pro (M5) simulator running iPadOS 27.2. Apple Pencil input still needs testing on a physical iPad.

</details>

[MIT license](LICENSE)
