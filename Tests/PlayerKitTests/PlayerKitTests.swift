import XCTest
@testable import PlayerKit

final class TimeFormatTests: XCTestCase {
    func testClock() {
        XCTAssertEqual(TimeFormat.clock(0), "0:00")
        XCTAssertEqual(TimeFormat.clock(59.9), "0:59")
        XCTAssertEqual(TimeFormat.clock(125), "2:05")
        XCTAssertEqual(TimeFormat.clock(3723), "1:02:03")
        XCTAssertEqual(TimeFormat.clock(-5), "0:00")
        XCTAssertEqual(TimeFormat.clock(.nan), "0:00")
    }
    func testSummary() {
        XCTAssertEqual(TimeFormat.summary(6120), "1 hr 42 min")
        XCTAssertEqual(TimeFormat.summary(2520), "42 min")
        XCTAssertEqual(TimeFormat.summary(238), "3:58")
    }
}

final class TitleCleanerTests: XCTestCase {
    func testScene() {
        XCTAssertEqual(TitleCleaner.clean("The.Movie.2019.1080p.BluRay.x264-GRP.mkv"), "The Movie (2019)")
        XCTAssertEqual(TitleCleaner.clean("Some_Show_S01E02_720p.mkv"), "Some Show S01E02")
        XCTAssertEqual(TitleCleaner.clean("Holiday Video.mp4"), "Holiday Video")
        XCTAssertEqual(TitleCleaner.clean("2001.A.Space.Odyssey.1968.mkv"), "2001 A Space Odyssey (1968)")
    }
}

final class LRCTests: XCTestCase {
    func testParseAndActive() {
        let lrc = LRC(parsing: """
        [ti:Song]
        [00:01.50]First
        [00:05.00][00:20.00]Chorus
        [01:00.25]Last
        """)
        XCTAssertEqual(lrc.lines.count, 4)
        XCTAssertNil(lrc.activeIndex(at: 0.5))
        XCTAssertEqual(lrc.lines[lrc.activeIndex(at: 6)!].text, "Chorus")
        XCTAssertEqual(lrc.lines[lrc.activeIndex(at: 20.5)!].text, "Chorus")
        XCTAssertEqual(lrc.lines[lrc.activeIndex(at: 999)!].text, "Last")
    }
    func testOffset() {
        let lrc = LRC(parsing: "[offset:500]\n[00:01.00]A")
        XCTAssertEqual(lrc.lines[0].time, 1.5, accuracy: 0.001)
    }
}

final class FLACTests: XCTestCase {
    /// Builds a tiny FLAC header (no audio frames) with STREAMINFO + VORBIS_COMMENT + PICTURE.
    func makeFLAC() -> Data {
        var d = Data("fLaC".utf8)
        func block(_ type: UInt8, last: Bool, _ body: Data) {
            d.append((last ? 0x80 : 0) | type)
            let n = body.count
            d.append(contentsOf: [UInt8((n >> 16) & 0xFF), UInt8((n >> 8) & 0xFF), UInt8(n & 0xFF)])
            d.append(body)
        }
        // STREAMINFO: 96000 Hz, 2 ch, 24 bit, 96000*10 samples
        var si = Data(count: 10)
        let rate: UInt64 = 96000, ch: UInt64 = 1, bps: UInt64 = 23, total: UInt64 = 960000
        let packed = (rate << 44) | (ch << 41) | (bps << 36) | total
        for i in (0..<8).reversed() { si.append(UInt8((packed >> (8 * UInt64(i))) & 0xFF)) }
        si.append(Data(count: 16))
        block(0, last: false, si)
        // VORBIS_COMMENT
        var vc = Data()
        func le32(_ n: Int) { vc.append(contentsOf: (0..<4).map { UInt8((n >> (8 * $0)) & 0xFF) }) }
        let vendor = "test"; le32(vendor.utf8.count); vc.append(Data(vendor.utf8))
        let comments = ["TITLE=Hello", "artist=World", "TRACKNUMBER=3/12"]
        le32(comments.count)
        for c in comments { le32(c.utf8.count); vc.append(Data(c.utf8)) }
        block(4, last: false, vc)
        // PICTURE
        var pic = Data()
        func be32(_ n: Int) { pic.append(contentsOf: (0..<4).reversed().map { UInt8((n >> (8 * $0)) & 0xFF) }) }
        be32(3); be32(10); pic.append(Data("image/jpeg".utf8)); be32(0)
        pic.append(Data(count: 16))
        let img = Data([0xFF, 0xD8, 0xFF, 0xD9]); be32(img.count); pic.append(img)
        block(6, last: true, pic)
        return d
    }

    func testParse() throws {
        let m = try FLACMetadata.parse(data: makeFLAC())
        XCTAssertEqual(m.sampleRate, 96000)
        XCTAssertEqual(m.channels, 2)
        XCTAssertEqual(m.bitsPerSample, 24)
        XCTAssertEqual(m.duration, 10, accuracy: 0.001)
        XCTAssertEqual(m.first("title"), "Hello")
        XCTAssertEqual(m.first("ARTIST"), "World")
        XCTAssertEqual(m.pictureMIME, "image/jpeg")
        XCTAssertEqual(m.pictureData, Data([0xFF, 0xD8, 0xFF, 0xD9]))
    }
    func testRejectsNonFLAC() {
        XCTAssertThrowsError(try FLACMetadata.parse(data: Data("RIFFxxxx".utf8)))
    }
    func testTruncatedDoesNotCrash() {
        let d = makeFLAC()
        for cut in stride(from: 4, to: d.count, by: 7) {
            _ = try? FLACMetadata.parse(data: d.prefix(cut))
        }
    }
}

final class GroupingTests: XCTestCase {
    func testAlbumsAndOrdering() {
        let t = [
            TrackInfo(path: "/m/a/2.flac", title: "B", artist: "X", albumArtist: "X", album: "Alpha", trackNumber: 2),
            TrackInfo(path: "/m/a/1.flac", title: "A", artist: "X", albumArtist: "X", album: "Alpha", trackNumber: 1),
            TrackInfo(path: "/m/b/1.flac", title: "C", artist: "Y", album: "Beta", trackNumber: 1, year: 2001),
        ]
        let albums = LibraryGrouping.albums(from: t)
        XCTAssertEqual(albums.count, 2)
        XCTAssertEqual(albums[0].title, "Alpha")
        XCTAssertEqual(albums[0].tracks.map(\.title), ["A", "B"])
        XCTAssertEqual(albums[1].year, 2001)
    }
    func testMultiDiscFolders() {
        let t = [
            TrackInfo(path: "/m/x/CD1/1.flac", title: "a", album: "Big", trackNumber: 1, discNumber: 1),
            TrackInfo(path: "/m/x/CD2/1.flac", title: "b", album: "Big", trackNumber: 1, discNumber: 2),
        ]
        let albums = LibraryGrouping.albums(from: t)
        XCTAssertEqual(albums.count, 1)
        XCTAssertEqual(albums[0].tracks.map(\.title), ["a", "b"])
    }
    func testFormatBadge() {
        let t = TrackInfo(path: "/x.flac", title: "t", sampleRate: 96000, bitDepth: 24, codec: "flac")
        XCTAssertEqual(t.formatBadge, "FLAC 24/96")
        XCTAssertTrue(t.isHiRes)
        let c = TrackInfo(path: "/y.flac", title: "t", sampleRate: 44100, bitDepth: 16, codec: "flac")
        XCTAssertEqual(c.formatBadge, "FLAC 16/44.1")
        XCTAssertFalse(c.isHiRes)
    }
}

final class MediaKindsTests: XCTestCase {
    func testKinds() {
        XCTAssertTrue(MediaKinds.isAudio(URL(fileURLWithPath: "/a/b.FLAC")))
        XCTAssertTrue(MediaKinds.isVideo(URL(fileURLWithPath: "/a/b.mkv")))
        XCTAssertFalse(MediaKinds.isMedia(URL(fileURLWithPath: "/a/b.txt")))
    }
}

final class CinemaLinkProtocolTests: XCTestCase {
    func testParseCommands() throws {
        func data(_ s: String) -> Data { Data(s.utf8) }
        XCTAssertEqual(try CinemaLinkCommand.parse(json: data(#"{"op":"play"}"#)).get().op, .play)
        XCTAssertEqual(try CinemaLinkCommand.parse(json: data(#"{"op":"pause"}"#)).get().op, .pause)
        XCTAssertEqual(try CinemaLinkCommand.parse(json: data(#"{"op":"toggle"}"#)).get().op, .toggle)
        let seek = try CinemaLinkCommand.parse(json: data(#"{"op":"seek","position":12.5}"#)).get()
        XCTAssertEqual(seek.op, .seek)
        XCTAssertEqual(seek.position, 12.5)
        let by = try CinemaLinkCommand.parse(json: data(#"{"op":"seekBy","delta":-10}"#)).get()
        XCTAssertEqual(by.op, .seekBy)
        XCTAssertEqual(by.delta, -10)
        let vol = try CinemaLinkCommand.parse(json: data(#"{"op":"volume","value":80}"#)).get()
        XCTAssertEqual(vol.value, 80)
        let sub = try CinemaLinkCommand.parse(json: data(#"{"op":"selectSubtitle","trackId":3}"#)).get()
        XCTAssertEqual(sub.trackId, 3)
        let off = try CinemaLinkCommand.parse(json: data(#"{"op":"selectSubtitle","trackId":null}"#)).get()
        XCTAssertTrue(off.clearTrack)
        XCTAssertEqual(try CinemaLinkCommand.parse(json: data(#"{"op":"mute"}"#)).get().op, .mute)
        XCTAssertEqual(CinemaLinkCommand.parse(json: data(#"{"op":"seek"}"#)), .failure(.missingField("position")))
        XCTAssertEqual(CinemaLinkCommand.parse(json: data(#"{"op":"nope"}"#)), .failure(.unknownOp))
    }

    func testStatusJSON() throws {
        let s = CinemaLinkStatus(
            paused: false, idle: false, position: 1.5, duration: 10,
            title: "T", artist: "A", album: "Al", volume: 80, muted: false, speed: 1.25,
            hasVideo: true, audioTracks: [CinemaLinkTrackInfo(id: 1, title: "Eng", lang: "eng", selected: true)],
            subtitleTracks: [CinemaLinkTrackInfo(id: 2, title: "Subs", lang: "en", selected: true)]
        )
        let obj = try JSONSerialization.jsonObject(with: s.jsonData()) as? [String: Any]
        XCTAssertEqual(obj?["type"] as? String, "status")
        XCTAssertEqual(obj?["title"] as? String, "T")
        XCTAssertEqual(obj?["paused"] as? Bool, false)
        XCTAssertEqual((obj?["volume"] as? NSNumber)?.doubleValue, 80)
        XCTAssertEqual((obj?["selectedAudioId"] as? NSNumber)?.intValue, 1)
        XCTAssertEqual((obj?["selectedSubtitleId"] as? NSNumber)?.intValue, 2)
    }

    func testTokenFormat() {
        let t = CinemaLinkToken.generate(byteCount: 16)
        XCTAssertEqual(t.count, 32)
        XCTAssertTrue(CinemaLinkToken.isValidFormat(t))
        XCTAssertFalse(CinemaLinkToken.isValidFormat("short"))
        XCTAssertFalse(CinemaLinkToken.isValidFormat("zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz"))
    }
}
