import Foundation
import OpenCineDJI

/// A retained picture can outlive several handshakes. Each stage has to advance
/// on this link, even when the previous stage has never stopped delivering.
public struct MultiviewPreview {
    public let snapshot: FeedWatchdog.Snapshot
    private let elapsed: TimeInterval
    private let sourceAge: TimeInterval?
    private let presentationAge: TimeInterval?

    public init(
        snapshot: FeedWatchdog.Snapshot, startedAt: TimeInterval,
        sourceAge: TimeInterval?, presentationAge: TimeInterval?
    ) {
        self.snapshot = snapshot
        elapsed = max(0, snapshot.now - startedAt)
        self.sourceAge = sourceAge
        self.presentationAge = presentationAge
    }

    private func fresh(_ age: TimeInterval?) -> Bool {
        guard let age else { return false }
        return age >= 0 && age < min(elapsed, FeedWatchdog.stallThreshold)
    }

    public var hasFreshPicture: Bool {
        fresh(snapshot.lastVideoPacketAge) && fresh(snapshot.lastAccessUnitAge)
            && (!snapshot.decoderOutputExpected || fresh(snapshot.lastDecoderOutputAge))
            && fresh(sourceAge) && fresh(presentationAge) && !snapshot.referenceRecoveryNeeded
    }

    /// The packet deadline and all enable requests belong to the watchdog.
    /// Its receive-alive hold can otherwise last forever on a partial stream.
    public func action(using recovery: inout MultiviewRecovery) -> FeedWatchdog.Action {
        let action = recovery.action(snapshot)
        guard action == .none, !recovery.failed, !hasFreshPicture else { return action }
        switch recovery.watchdog.lastHold {
        case .receiveAlive, .outputNotExpected, .accessUnitStale: break
        default: return action
        }
        guard snapshot.live, snapshot.pathReady, snapshot.repairReady,
            !FeedWatchdog.shouldHoldForCameraSet(
                secondsSinceSet: snapshot.secondsSinceCameraSet,
                lastVideoPacketAge: snapshot.lastVideoPacketAge),
            !FeedWatchdog.shouldHoldForGOPReset(
                secondsSinceLastEnable: snapshot.secondsSinceLastEnable,
                lastVideoPacketAge: snapshot.lastVideoPacketAge)
        else { return action }
        // A missing timestamp starts at the handshake. A timestamp from a prior
        // endpoint cannot consume this endpoint's allowance.
        func expired(_ age: TimeInterval?) -> Bool {
            min(elapsed, age ?? elapsed) >= FeedWatchdog.decoderRepairDeadline
        }
        if expired(snapshot.lastAccessUnitAge)
            || (snapshot.decoderOutputExpected && expired(snapshot.lastDecoderOutputAge))
            || expired(sourceAge) || expired(presentationAge)
        {
            return .fullSessionRejoin
        }
        return .none
    }
}
