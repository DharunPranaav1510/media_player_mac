import AppKit
import MediaPlayer

/// System Now Playing + media keys (play/pause, next/previous, scrubbing from Control Center / AirPods).
final class NowPlayingCenter {
    weak var model: AppModel?

    func install(model: AppModel) {
        self.model = model
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak model] _ in model?.setPaused(false); return .success }
        c.pauseCommand.addTarget { [weak model] _ in model?.setPaused(true); return .success }
        c.togglePlayPauseCommand.addTarget { [weak model] _ in model?.togglePause(); return .success }
        c.nextTrackCommand.addTarget { [weak model] _ in model?.next(); return .success }
        c.previousTrackCommand.addTarget { [weak model] _ in model?.previous(); return .success }
        c.changePlaybackPositionCommand.addTarget { [weak model] e in
            guard let e = e as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            model?.seek(to: e.positionTime); return .success
        }
        c.skipForwardCommand.preferredIntervals = [10]
        c.skipBackwardCommand.preferredIntervals = [10]
        c.skipForwardCommand.addTarget { [weak model] _ in model?.seek(by: 10); return .success }
        c.skipBackwardCommand.addTarget { [weak model] _ in model?.seek(by: -10); return .success }
    }

    func update(title: String, artist: String?, album: String?, duration: Double, position: Double,
                playing: Bool, artwork: NSImage?) {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0,
        ]
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        if let artist { info[MPMediaItemPropertyArtist] = artist }
        if let album { info[MPMediaItemPropertyAlbumTitle] = album }
        if let artwork {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: artwork.size) { _ in artwork }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = playing ? .playing : .paused
    }

    func clear() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        MPNowPlayingInfoCenter.default().playbackState = .stopped
    }
}
