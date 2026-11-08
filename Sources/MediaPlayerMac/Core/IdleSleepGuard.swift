import Foundation
import IOKit.pwr_mgt

/// Keeps the Mac awake (no display sleep / screensaver) while media is actively playing.
final class IdleSleepGuard {
    private var assertionID: IOPMAssertionID = 0
    private var active = false

    /// Update from playback state. Call on the main queue.
    func setPlaying(_ playing: Bool) {
        if playing {
            acquire()
        } else {
            release()
        }
    }

    private func acquire() {
        guard !active else { return }
        let reason = "Media Player playback" as CFString
        // Prevents display sleep and the screensaver animation during movies.
        let status = IOPMAssertionCreateWithName(
            kIOPMAssertionTypeNoDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason,
            &assertionID
        )
        active = status == kIOReturnSuccess
        if !active {
            NSLog("IdleSleepGuard: failed to create NoDisplaySleep assertion (\(status))")
        }
    }

    private func release() {
        guard active else { return }
        IOPMAssertionRelease(assertionID)
        assertionID = 0
        active = false
    }

    deinit { release() }
}
