import Foundation

@main
struct Smoke {
    @MainActor static func main() throws {
        let html = try String(contentsOfFile: "Examples/Orbit.html", encoding: .utf8)
        let slides = SlideDecoder.decode(htmlContent: html)
        precondition(slides.count == 3)
        precondition(slides[0].content.contains("stay in orbit?"))
        precondition(!slides[0].content.contains("Gravity pulls"))
        precondition(slides[1].notes == "Point out the direction of gravity.")
        precondition(slides[2].content.contains("keep missing Earth"))
        precondition(SlideDecoder.decode(htmlContent: "  ").first?.content.contains("Empty Content") == true)
        let single = SlideDecoder.decode(htmlContent: "<p>One</p>")
        precondition(single.count == 1 && single[0].content.contains("One"))

        let deck = Presentation(fileName: "Orbit", slides: slides)
        let data = try JSONEncoder().encode(deck)
        let restored = try JSONDecoder().decode(Presentation.self, from: data)
        precondition(restored == deck)

        let state = PresentationState()
        state.start(presentation: restored)
        precondition(state.currentSlide == slides[0] && state.nextSlide == slides[1])
        state.goToPreviousSlide()
        precondition(state.currentSlideIndex == 0)
        state.goToNextSlide()
        precondition(state.currentSlide == slides[1])
        state.goToSlide(3)
        precondition(state.currentSlideIndex == 1)
        state.goToNextSlide()
        state.goToNextSlide()
        precondition(state.currentSlide == slides[2] && state.nextSlide == nil)
        state.goToPreviousSlide()
        precondition(state.currentSlideIndex == 1)
        state.toggleAutoAdvance()
        precondition(state.isAutoAdvanceEnabled)
        state.toggleAutoAdvance()
        precondition(!state.isAutoAdvanceEnabled)
        state.stop()
        precondition(!state.isPresenting && state.currentSlide == nil)
        print("PASS: HTML import, notes, serialization, slide navigation and auto-advance toggle")
    }
}
