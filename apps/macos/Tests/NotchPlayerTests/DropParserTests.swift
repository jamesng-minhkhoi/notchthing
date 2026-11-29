import Foundation
import Testing
@testable import NotchPlayer

@Suite("DropParser")
struct DropParserTests {
    @Test("Classifies YouTube watch, youtu.be, and shorts as canonical tracks")
    func youtubeTracks() throws {
        let watch = try #require(URL(string: "https://www.youtube.com/watch?v=dQw4w9WgXcQ&si=abc"))
        let short = try #require(URL(string: "https://youtu.be/dQw4w9WgXcQ?t=12"))
        let shorts = try #require(URL(string: "https://www.youtube.com/shorts/dQw4w9WgXcQ"))

        for url in [watch, short, shorts] {
            let parsed = DropParser.parse(url: url)
            #expect(parsed == .track(source: .youtube, canonicalURL: URL(string: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")!))
            #expect(DropParser.canonicalKey(for: url, source: .youtube) == "yt:dQw4w9WgXcQ")
        }
    }

    @Test("Classifies YouTube playlists and infinite RD mixes")
    func youtubePlaylists() throws {
        let pl = try #require(URL(string: "https://www.youtube.com/playlist?list=PL123"))
        let mix = try #require(URL(string: "https://www.youtube.com/watch?v=abc&list=RDabc"))

        #expect(DropParser.parse(url: pl) == .playlist(source: .youtube, canonicalURL: pl, isInfiniteMix: false))
        #expect(DropParser.parse(url: mix) == .playlist(source: .youtube, canonicalURL: mix, isInfiniteMix: true))
    }

    @Test("Normalizes Spotify web URLs and spotify: URIs")
    func spotifyLinks() throws {
        let web = try #require(URL(string: "https://open.spotify.com/track/4uLU6hMCjMI75M1A2tKUQC?si=xyz"))
        let uri = try #require(URL(string: "spotify:track:4uLU6hMCjMI75M1A2tKUQC"))
        let album = try #require(URL(string: "https://open.spotify.com/album/123"))

        let expected = URL(string: "https://open.spotify.com/track/4uLU6hMCjMI75M1A2tKUQC")!
        #expect(DropParser.parse(url: web) == .track(source: .spotify, canonicalURL: expected))
        #expect(DropParser.parse(url: uri) == .track(source: .spotify, canonicalURL: expected))
        #expect(DropParser.canonicalKey(for: web, source: .spotify) == DropParser.canonicalKey(for: uri, source: .spotify))
        #expect(DropParser.parse(url: album) == .playlist(source: .spotify, canonicalURL: album, isInfiniteMix: false))
    }

    @Test("Classifies SoundCloud tracks and sets")
    func soundcloudLinks() throws {
        let track = try #require(URL(string: "https://soundcloud.com/fredagain/boiler-room?utm_source=x"))
        let set = try #require(URL(string: "https://soundcloud.com/artist/sets/chill-mix"))

        #expect(DropParser.parse(url: track) == .track(source: .soundcloud, canonicalURL: URL(string: "https://soundcloud.com/fredagain/boiler-room")!))
        #expect(DropParser.parse(url: set) == .playlist(source: .soundcloud, canonicalURL: set, isInfiniteMix: false))
    }

    @Test("Accepts supported local audio and rejects .m4p DRM and .pdf")
    func localFiles() {
        let mp3 = URL(fileURLWithPath: "/tmp/demo.mp3")
        let m4p = URL(fileURLWithPath: "/tmp/protected.m4p")
        let pdf = URL(fileURLWithPath: "/tmp/notes.pdf")

        #expect(DropParser.parse(url: mp3) == .track(source: .local, canonicalURL: mp3.standardizedFileURL))
        if case .unsupported(let reason) = DropParser.parse(url: m4p) {
            #expect(reason.contains("m4p"))
        } else {
            Issue.record("Expected .m4p to be unsupported")
        }
        if case .unsupported = DropParser.parse(url: pdf) {} else {
            Issue.record("Expected .pdf to be unsupported")
        }
    }

    @Test("Extracts YouTube radio mix URLs from raw text and resolves infinite mix to single video")
    func extractLinksAndRadioMix() throws {
        let raw = "  https://www.youtube.com/watch?v=HjdwKU5z8zk&list=RDHjdwKU5z8zk&start_radio=1&pp=oAcB  "
        let extracted = NotchDropLoader.extractLinks(from: raw)
        #expect(extracted.count == 1)
        let url = try #require(extracted.first)
        #expect(DropParser.parse(url: url) == .playlist(source: .youtube, canonicalURL: url, isInfiniteMix: true))
        let resolved = AppCoordinator.resolvedPlaylistURL(url, source: .youtube, isInfiniteMix: true)
        #expect(resolved.absoluteString == "https://www.youtube.com/watch?v=HjdwKU5z8zk")
    }
}
