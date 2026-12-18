import Foundation
import Testing
@testable import CheeksModel

@Suite struct UpdateFeedTests {
    private static let key = Data(repeating: 7, count: 32).base64EncodedString()
    private static let feed = "https://example.com/appcast.xml"

    @Test func aFeedAndAKeyTogetherTurnUpdatesOn() {
        #expect(UpdateFeed.isConfigured(["SUFeedURL": Self.feed, "SUPublicEDKey": Self.key]))
    }

    @Test func aDevelopmentBuildHasNeither() {
        #expect(!UpdateFeed.isConfigured([:]))
    }

    @Test func oneWithoutTheOtherIsNotEnough() {
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": Self.feed]))
        #expect(!UpdateFeed.isConfigured(["SUPublicEDKey": Self.key]))
    }

    @Test func theFeedMustBeHTTPS() {
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": "http://example.com/appcast.xml", "SUPublicEDKey": Self.key]))
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": "appcast.xml", "SUPublicEDKey": Self.key]))
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": "", "SUPublicEDKey": Self.key]))
    }

    @Test func plainHTTPIsOnlyForThisMac() {
        #expect(UpdateFeed.isConfigured(["SUFeedURL": "http://localhost:8000/appcast.xml", "SUPublicEDKey": Self.key]))
        #expect(UpdateFeed.isConfigured(["SUFeedURL": "http://127.0.0.1:8000/appcast.xml", "SUPublicEDKey": Self.key]))
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": "http://localhost.example.com/appcast.xml", "SUPublicEDKey": Self.key]))
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": "http://192.168.1.4/appcast.xml", "SUPublicEDKey": Self.key]))
    }

    @Test func theKeyMustBeAnEd25519PublicKey() {
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": Self.feed, "SUPublicEDKey": ""]))
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": Self.feed, "SUPublicEDKey": "not base64 at all"]))
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": Self.feed, "SUPublicEDKey": Data(repeating: 7, count: 16).base64EncodedString()]))
    }

    @Test func valuesOfTheWrongTypeAreIgnored() {
        #expect(!UpdateFeed.isConfigured(["SUFeedURL": 3, "SUPublicEDKey": true]))
    }
}
