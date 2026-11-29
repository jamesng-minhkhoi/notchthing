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

    @Test("Reorders library tracks and Up Next queue items deterministically")
    func reorderLibraryAndQueue() throws {
        let store = makeInMemoryStore(isPro: true)
        let u1 = try #require(URL(string: "https://www.youtube.com/watch?v=r1"))
        let u2 = try #require(URL(string: "https://www.youtube.com/watch?v=r2"))
        let u3 = try #require(URL(string: "https://www.youtube.com/watch?v=r3"))

        guard case .added(let t1) = store.addTrack(title: "First", artist: "A", source: .youtube, url: u1),
              case .added(let t2) = store.addTrack(title: "Second", artist: "B", source: .youtube, url: u2),
              case .added(let t3) = store.addTrack(title: "Third", artist: "C", source: .youtube, url: u3) else {
            Issue.record("Expected three tracks added")
            return
        }
        // Newest-first insertion order: [t3, t2, t1]
        #expect(store.tracks.map(\.id) == [t3.id, t2.id, t1.id])

        // Drag top track (t3) to bottom slot (t1) -> [t2, t1, t3]
        store.reorderTrack(movingID: t3.id, toTargetID: t1.id, inUpNext: false)
        #expect(store.tracks.map(\.id) == [t2.id, t1.id, t3.id])

        // Enqueue t1, t2, t3 (enqueueNext inserts at front -> [t3, t2, t1])
        store.enqueueNext(t1)
        store.enqueueNext(t2)
        store.enqueueNext(t3)
        #expect(store.upNextQueue.map(\.id) == [t3.id, t2.id, t1.id])

        // Drag bottom queue item (t1) to top slot (t3) -> [t1, t3, t2]
        store.reorderTrack(movingID: t1.id, toTargetID: t3.id, inUpNext: true)
        #expect(store.upNextQueue.map(\.id) == [t1.id, t3.id, t2.id])
    }
}
