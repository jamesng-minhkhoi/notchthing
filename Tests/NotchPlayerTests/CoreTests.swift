import Foundation
import Testing
@testable import NotchPlayer

@Suite("CoreStoreAndPlayback")
struct CoreTests {
    private func makeInMemoryStore(isPro: Bool = false) -> LibraryStore {
        LibraryStore(storageURL: nil, isPro: isPro)
    }

    @Test("Enforces 35-track Free cap and canonical duplicate check")
    func freeCapAndDuplicates() throws {
        let store = makeInMemoryStore(isPro: false)
        let firstURL = try #require(URL(string: "https://www.youtube.com/watch?v=id0"))
        let dupURL = try #require(URL(string: "https://youtu.be/id0"))

        let res1 = store.addTrack(title: "Track 0", artist: "Artist", source: .youtube, url: firstURL)
        if case .added = res1 {} else { Issue.record("Expected first track added") }

        let dupRes = store.addTrack(title: "Track 0 Dup", artist: "Artist", source: .youtube, url: dupURL)
        if case .duplicate = dupRes {} else { Issue.record("Expected canonical duplicate") }

        for i in 1..<35 {
            let url = try #require(URL(string: "https://www.youtube.com/watch?v=id\(i)"))
            _ = store.addTrack(title: "Track \(i)", artist: "Artist", source: .youtube, url: url)
        }
        #expect(store.tracks.count == 35)

        let overURL = try #require(URL(string: "https://www.youtube.com/watch?v=over36"))
        let overRes = store.addTrack(title: "Track 36", artist: "Artist", source: .youtube, url: overURL)
        #expect(overRes == .freeCapReached)
    }

    @Test("Normalizes tags, deletes folders non-destructively, and supports JSON/M3U round-trip")
    func tagsFoldersAndBackup() throws {
        let store = makeInMemoryStore(isPro: true)
        let folder = try #require(store.createFolder(named: "Chill"))
        let url = try #require(URL(string: "https://soundcloud.com/artist/track-1"))

        guard case .added(let track) = store.addTrack(
            title: "Luv", artist: "Nujabes", source: .soundcloud, url: url, folderName: "Chill"
        ) else {
            Issue.record("Expected track added")
            return
        }
        store.addTag("  #LateNight ", to: track)
        #expect(store.tracks.first?.tags == ["latenight"])

        store.deleteFolderNonDestructively(folder)
        #expect(store.tracks.first?.folderName == "Inbox")
        #expect(store.folders.isEmpty)

        let json = try LibraryBackup.exportJSON(from: store)
        let m3u = LibraryBackup.exportM3U(tracks: store.tracks)
        #expect(m3u.contains("#EXTM3U"))

        let store2 = makeInMemoryStore(isPro: true)
        let imported = try LibraryBackup.importJSON(json, into: store2)
        #expect(imported == 1)
        #expect(store2.tracks.first?.tags == ["latenight"])
    }

    @Test("Filters 500 tracks in under 50ms")
    func searchPerformance500Tracks() throws {
        let store = makeInMemoryStore(isPro: true)
        for i in 0..<500 {
            let url = try #require(URL(string: "https://www.youtube.com/watch?v=v\(i)"))
            _ = store.addTrack(title: "Track \(i)", artist: i == 420 ? "Nujabes" : "Artist \(i)", source: .youtube, url: url)
        }
        let clock = ContinuousClock()
        var results: [TrackRecord] = []
        let elapsed = clock.measure {
            results = store.filteredTracks(query: "Nujabes", folder: nil, tag: nil)
        }
        #expect(results.count == 1)
        #expect(elapsed < .milliseconds(50))
    }

    @Test("Dual-Mode Now Playing does not hijack paused stash and speed respects source adapter")
    func dualModeAndSpeed() throws {
        let engine = PlaybackEngine(enableSystemAdapters: false)
        let spURL = try #require(URL(string: "https://open.spotify.com/track/4uLU6hMCjMI75M1A2tKUQC"))
        let spTrack = TrackRecord(title: "Let It Happen", artist: "Tame Impala", source: .spotify, urlString: spURL.absoluteString)

        engine.play(spTrack)
        #expect(engine.supportsSpeedControl == false)
        engine.pause()
        engine.updateExternalMirror(title: "Other Song", artist: "Other", isExternalPlaying: true)
        #expect(engine.status == .paused)

        engine.stop()
        engine.updateExternalMirror(title: "Other Song", artist: "Other", isExternalPlaying: true)
        #expect(engine.status == .mirroringExternal)
    }
}
