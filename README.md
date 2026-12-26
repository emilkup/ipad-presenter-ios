# iPad Presenter

An HTML slide presenter for iPad, designed for use with AirPlay.

On the iPad, the current slide sits alongside a preview of the next slide and editable speaker notes. When iPadOS provides a separate display, the [audience view](Ipad%20Presenter/Views/ExternalDisplayView.swift) shows just the current slide.

[Example deck](Examples/Orbit.html) · [iPhone preview](docs/images/presenter.png) · [MIT license](LICENSE)

### Try it with Orbit

Open [IpadPresenter.xcodeproj](IpadPresenter.xcodeproj) in Xcode, select the **IpadPresenter** scheme and run it on an iPad simulator with **⌘R**. Choose **Open Example** in the empty library to start a three-slide talk about the Moon.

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

The [smoke tests](Tests/Smoke.swift) cover HTML import, notes, JSON round trips, slide navigation and auto-advance. The demo has also been checked in the iPhone simulator. Apple Pencil input still needs testing on an iPad.

</details>
