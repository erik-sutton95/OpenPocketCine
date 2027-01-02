import OpenPocketViewCore
import Testing

@Suite struct MultiviewPreviewTests {
    private func fragments(at time: Double) -> FeedWatchdog.Snapshot {
        FeedWatchdog.Snapshot(
            now: time, lastDecodedFrameAge: nil, lastVideoPacketAge: 0.02,
            lastAccessUnitAge: nil, lastStatusAge: 0.1, flowHealthy: true,
            pathReady: true, hasFormat: false, decoderFailed: false, live: true,
            sawPicture: false, hadVideo: true, secondsSinceLastEnable: time - 100)
    }

    private func sample(_ snapshot: FeedWatchdog.Snapshot, started: Double = 100,
        source: Double? = nil, presented: Double? = nil) -> MultiviewPreview
    {
        MultiviewPreview(snapshot: snapshot, startedAt: started, sourceAge: source, presentationAge: presented)
    }

    @Test func continuousFragmentsCannotHoldTheFirstPictureForever() {
        var recovery = MultiviewRecovery()
        for second in 101..<116 {
            #expect(sample(fragments(at: Double(second))).action(using: &recovery) == .none)
        }
        #expect(sample(fragments(at: 116)).action(using: &recovery) == .fullSessionRejoin)
    }

    @Test func newHandshakeAndReadinessGatesProtectThePictureDeadline() {
        var recovery = MultiviewRecovery()
        var input = fragments(at: 120)
        input.lastDecodedFrameAge = 30
        #expect(sample(input, started: 119, source: 30, presented: 30).action(using: &recovery) == .none)
        input.repairReady = false
        #expect(sample(input).action(using: &recovery) == .none)
        input.repairReady = true
        input.pathReady = false
        #expect(sample(input).action(using: &recovery) == .none)
        input.pathReady = true
        input.secondsSinceLastEnable = 1
        #expect(sample(input).action(using: &recovery) == .none)
    }

    @Test func freshInputAndCachedRedrawCannotStandInForOutputAndPresentation() {
        var recovery = MultiviewRecovery()
        var input = fragments(at: 120)
        input.lastAccessUnitAge = 0.1
        input.decoderOutputExpected = true
        #expect(sample(input).action(using: &recovery) == .fullSessionRejoin)
        input.lastDecoderOutputAge = 0.1
        #expect(sample(input, source: 0.1).action(using: &recovery) == .fullSessionRejoin)
        #expect(!sample(input, source: 30, presented: 0.1).hasFreshPicture)
        #expect(!sample(input, source: 0.1, presented: 30).hasFreshPicture)
        let recovered = sample(input, source: 0.1, presented: 0.1)
        #expect(recovered.hasFreshPicture)
        #expect(recovered.action(using: &recovery) == .none)
    }
}
