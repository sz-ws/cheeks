import Foundation
import Testing
@testable import CheeksModel

@Suite struct UpdatePhaseTests {
    private static let offer = UpdateOffer(version: "0.2.0", notes: nil, isDownloaded: false)
    private static let fetched = UpdateOffer(version: "0.2.0", notes: nil, isDownloaded: true)

    @Test func theCheeksHoldAsMuchAsHasArrived() {
        #expect(UpdatePhase.downloading(received: 0, expected: 200).fullness == 0)
        #expect(UpdatePhase.downloading(received: 50, expected: 200).fullness == 0.25)
        #expect(UpdatePhase.downloading(received: 200, expected: 200).fullness == 1)
    }

    @Test func aDownloadOfUnknownSizeDoesNotPretendToProgress() {
        #expect(UpdatePhase.downloading(received: 900, expected: 0).fullness == 0)
    }

    @Test func theCheeksAreFullOnceTheUpdateIsHere() {
        #expect(UpdatePhase.found(Self.fetched).fullness == 1)
        #expect(UpdatePhase.preparing.fullness == 1)
        #expect(UpdatePhase.installing.fullness == 1)
    }

    @Test func theCheeksAreEmptyWhenNothingIsIn() {
        #expect(UpdatePhase.checking.fullness == 0)
        #expect(UpdatePhase.found(Self.offer).fullness == 0)
        #expect(UpdatePhase.upToDate.fullness == 0)
        #expect(UpdatePhase.failed("no").fullness == 0)
    }

    @Test func dataAddsUp() {
        let phase = UpdatePhase.downloading(received: 0, expected: 300).receiving(100).receiving(50)
        #expect(phase == .downloading(received: 150, expected: 300))
    }

    @Test func aServerThatAnnouncedTooLittleIsCorrected() {
        let phase = UpdatePhase.downloading(received: 90, expected: 100).receiving(40)
        #expect(phase == .downloading(received: 130, expected: 130))
        #expect(phase.fullness == 1)
    }

    @Test func theSizeMayArriveLateOrTwice() {
        let late = UpdatePhase.downloading(received: 40, expected: 0).expecting(200)
        #expect(late == .downloading(received: 40, expected: 200))
        #expect(late.expecting(30) == .downloading(received: 40, expected: 40))
        #expect(late.expecting(0) == .downloading(received: 40, expected: 0))
    }

    @Test func anUnknownSizeStaysUnknownAsDataArrives() {
        #expect(UpdatePhase.downloading(received: 0, expected: 0).receiving(10) == .downloading(received: 10, expected: 0))
    }

    @Test func dataOutsideADownloadChangesNothing() {
        #expect(UpdatePhase.preparing.receiving(10) == .preparing)
        #expect(UpdatePhase.checking.expecting(10) == .checking)
    }

    @Test func closingTheWindowAnswers() {
        #expect(UpdatePhase.checking.closeAnswer == .cancel)
        #expect(UpdatePhase.found(Self.offer).closeAnswer == .later)
        #expect(UpdatePhase.downloading(received: 1, expected: 2).closeAnswer == .cancel)
        #expect(UpdatePhase.upToDate.closeAnswer == .acknowledge)
        #expect(UpdatePhase.failed("no").closeAnswer == .acknowledge)
    }

    @Test func closingDuringTheLastStepsLetsThemFinish() {
        #expect(UpdatePhase.preparing.closeAnswer == nil)
        #expect(UpdatePhase.installing.closeAnswer == nil)
    }

    @Test func sizesReadInMegabytes() {
        #expect(UpdatePhase.downloading(received: 1_240_000, expected: 2_843_677).downloadedText == "1.2 / 2.8 MB")
        #expect(UpdatePhase.downloading(received: 1_240_000, expected: 0).downloadedText == "1.2 MB")
        #expect(UpdatePhase.downloading(received: 0, expected: 2_843_677).downloadedText == "0.0 / 2.8 MB")
        #expect(UpdatePhase.preparing.downloadedText == nil)
    }
}

@Suite struct UpdateNotesTests {
    private static let both = "修正展開區的捲動。\n\n- 更快\n\n---\n\nFixes scrolling in the shelf.\n\n- Faster\n"

    @Test func eachReaderGetsTheirLanguage() {
        #expect(UpdateNotes.pick(from: Self.both, format: "markdown", language: .chinese) == "修正展開區的捲動。\n\n- 更快")
        #expect(UpdateNotes.pick(from: Self.both, format: "markdown", language: .english) == "Fixes scrolling in the shelf.\n\n- Faster")
    }

    @Test func notesInOneLanguageAreForEveryone() {
        #expect(UpdateNotes.pick(from: "Only this.", format: nil, language: .chinese) == "Only this.")
        #expect(UpdateNotes.pick(from: "Only this.", format: nil, language: .english) == "Only this.")
    }

    @Test func theDividerMayHaveSpacesAroundIt() {
        #expect(UpdateNotes.pick(from: "中文\n  ---  \nEnglish", format: "markdown", language: .english) == "English")
    }

    @Test func aDividerInsideALineIsText() {
        #expect(UpdateNotes.pick(from: "a --- b", format: "markdown", language: .english) == "a --- b")
    }

    @Test func nothingWrittenShowsNothing() {
        #expect(UpdateNotes.pick(from: nil, format: "markdown") == nil)
        #expect(UpdateNotes.pick(from: "  \n\n ", format: "markdown") == nil)
        #expect(UpdateNotes.pick(from: "---", format: "markdown") == nil)
    }

    @Test func anEmptyHalfFallsBackToTheOther() {
        #expect(UpdateNotes.pick(from: "中文\n---\n", format: "markdown", language: .english) == "中文")
    }

    @Test func htmlIsLeftOut() {
        #expect(UpdateNotes.pick(from: "<p>Hi</p>", format: "html") == nil)
        #expect(UpdateNotes.pick(from: "<p>Hi</p>", format: "HTML") == nil)
    }
}
