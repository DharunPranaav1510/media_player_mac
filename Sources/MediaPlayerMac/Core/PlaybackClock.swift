import Foundation

/// Position/duration live in their own object so only the scrubber/lyrics (leaf views) re-render per tick.
final class PlaybackClock: ObservableObject {
    @Published var position: Double = 0
    @Published var duration: Double = 0
    @Published var cacheAhead: Double = 0
}
