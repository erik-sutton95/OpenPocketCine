import Foundation
import OpenCineApple
import OpenCineCore
import OpenCineDJIApple
import OpenPocketViewCore

/// The DJI member link Pocket supplies (spec's settled call): each tile's own datalink, identity
/// check, live view start, watchdog repair and Auto LUT, behind OpenCine's `MultiviewMemberLink`.
/// OpenCine's `MultiviewCoordinator` owns the rest: guards, address reservations, discovery, the
/// rejoin budget, the path-loss rule and the tile's copy and control host, which it derives from
/// the link's `onStatus`.
extension MultiviewSession.Tile: MultiviewMemberLink {
    typealias Camera = DjiAppleSighting

    var session: any OpenCineCore.CameraSession { control }

    var snapshot: CameraSnapshot { control.current }

    /// The camera's own latest take report on this link (0x02/0x80), as the stage's record
    /// freshness and confirmation read it. Its state comes from the observed `recordingActive`
    /// (it changes only on a REC flip), so the stage's border, lamp and Stop/Start follow the flip
    /// itself; the per-frame stamp stays unobserved.
    var recordReport: MultiviewRecordReport? {
        guard let recording = recordingActive, let observation = recordingObservation else {
            return nil
        }
        return MultiviewRecordReport(recording: recording, receivedAt: observation.received)
    }

    /// Longer than any DJI repair's own bound (the decoder repair's two 16 s windows, the UDP
    /// renegotiation's 15 s station deadline), so the race never cuts a DJI repair short.
    var repairDeadline: Duration { .seconds(60) }

    func probe(_ address: String, on network: StationNetwork) async -> Bool {
        guard let local = SharedWiFiPath().address(hotspot: network.hotspot) else { return false }
        return await DjiAppleNetworkDiscovery().probe(address, localAddress: local)
    }

    func open(
        _ camera: DjiAppleSighting, at address: String, expecting identity: [UInt8]?,
        on network: StationNetwork
    ) async throws -> [UInt8] {
        close()
        // A new link starts DJI's watchdog ladder over; the member's budget stays the coordinator's.
        recovery = MultiviewRecovery()
        playbackExit = StrayPlaybackExit()
        latestSettings.inPlayback = false
        responses.removeAll()
        recordingObservation = nil
        publishing = false
        previewStarted = nil
        decoder.onHandoffNeedsIDR = nil
        pendingAssistHandoff = false
        enableSends = 0
        lastEnable = .distantPast
        if hasPicture { decoder.beginIDRHold() } else { decoder.reset() }
        onStatus?(.opening)
        let driver = DjiAppleDatalink(
            port: UInt16(camera.model.datalinkPort), tcpPoke: camera.model.tcpPoke,
            pairingToken: camera.model.pairingToken,
            stationHost: address, stationHotspot: network.hotspot,
            subscriptionKeys: Commands.subscriptionKeys(for: camera.model), host: .pocket)
        self.driver = driver
        driver.onStatusFrame = { [weak self, weak driver] frame in
            guard let tile = self, let driver, tile.driver === driver else { return }
            if frame.flags & 128 != 0 {
                if tile.responses.count > 128 { tile.responses.removeAll() }
                tile.responses[frame.seq] = frame
            }
            guard tile.controlLinkUp else { return }
            tile.updateSettings(frame)
            tile.liveModel?.session.receiveMultiview(frame)
            if frame.cmdSet == 2 && frame.cmdId == 0x80 && frame.payload.count >= 13 {
                var status = CameraStatus()
                CameraStatusDecoder.apply(frame, to: &status, model: camera.model)
                tile.recordingObservation = (status.isRecording, Date())
            }
        }
        try await driver.open(identityOnly: true)
        let proven = try await verifyStation(driver, expecting: identity)
        stationHotspot = network.hotspot
        return proven
    }

    private func verifyStation(_ driver: DjiAppleDatalink, expecting identity: [UInt8]?) async throws -> [UInt8] {
        guard self.driver === driver, !Task.isCancelled else { throw CancellationError() }
        responses.removeAll()
        let identitySeq = driver.send(Commands.getWifiSsid(id: 0))
        let deadline = Date().addingTimeInterval(8)
        while responses[identitySeq] == nil && Date() < deadline {
            guard self.driver === driver, !driver.isClosed else { throw CancellationError() }
            try await Task.sleep(for: .milliseconds(50))
        }
        guard self.driver === driver, !Task.isCancelled else { throw CancellationError() }
        guard let reply = responses.removeValue(forKey: identitySeq), !reply.payload.isEmpty,
            reply.cmdSet == 7, reply.cmdId == 7, identity.map({ reply.payload == $0 }) ?? true
        else {
            throw MultiviewFailure.message(
                "This network connection did not identify the selected camera.")
        }
        return reply.payload
    }

    func startPreview(_ camera: DjiAppleSighting) async throws {
        guard let driver else { throw CancellationError() }
        driver.completeRegistration()
        controlLinkUp = true
        onStatus?(.controlling)
        if let session = liveModel?.session { lendEndpoint(to: session) }
        ControlLiveLog.line("multiview: station camera identity verified")
        decoder.onHandoffNeedsIDR = { [weak self, weak driver] in
            guard let tile = self, let driver, tile.driver === driver, tile.controlLinkUp else {
                return
            }
            tile.pendingAssistHandoff = true
            tile.recoverAssistHandoff()
        }
        bindPreviewInput(driver)
        let nanoGate = camera.model.usesNanoLiveViewGate
        if nanoGate { driver.send(Commands.nanoLiveViewGate(start: true)) }
        if camera.model.sendsLiveViewPrepare {
            driver.send(Commands.liveViewPrepare())
        }
        driver.startLiveView(receiver: camera.model.liveViewEnableReceiver)
        lastEnable = Date()
        enableSends = 1
        publishing = true
        previewStarted = Date()
        onStatus?(.awaitingPicture)
    }

    /// The stage's 1 Hz tick on this tile: the link's keepalive, a pending assist hand-off and the
    /// picture's health sample.
    func keepalive() async {
        if controlLinkUp { driver?.keepalive() }
        recoverAssistHandoff()
        samplePreviewHealth()
    }

    func close() {
        let outgoing = driver
        driver = nil
        outgoing?.close()
    }

    var autoLUT: MultiviewAutoLUT { autoLUT(for: autoLUTSource) }

    var autoLUTSource: LUTSource {
        LUTResolver.builtInAutoSource(
            colorMode: settings.colorMode, profile: camera?.model.captureProfile?.looks)
    }

    func autoLUT(for source: LUTSource) -> MultiviewAutoLUT {
        let conversion: String?
        if case .dji(let lut) = source { conversion = lut.title } else { conversion = nil }
        return MultiviewAutoLUT(colorMode: settings.colorMode?.label, conversion: conversion)
    }

    /// A camera left in playback (its own gallery, or Media closed by a disconnect) keeps sending
    /// status but refuses every live view enable. Nil when it is not in playback: the watchdog
    /// ladder runs. Otherwise the tile leaves playback first, and enables once when that clears.
    private func leavePlayback(
        _ snapshot: FeedWatchdog.Snapshot, driver: DjiAppleDatalink
    ) -> MultiviewRepairStep? {
        let reported = FeedWatchdog.controlReceiveAlive(snapshot) ? latestSettings.inPlayback : nil
        switch playbackExit.step(inPlayback: reported) {
        case .clear: return nil
        case .exitPlayback:
            driver.exitPlayback()
            status = MediaLiveResume.leavingPlaybackText
            ControlLiveLog.line("multiview: camera in playback, sent exit")
        case .enableLiveView:
            guard let camera else { return nil }
            driver.startLiveView(receiver: camera.model.liveViewEnableReceiver)
            pendingAssistHandoff = false
            lastEnable = Date()
            enableSends += 1
            // The stream stopped for playback, not for a fault: its ladder starts over.
            recovery.watchdog = FeedWatchdog()
            previewStarted = lastEnable
            decoder.beginIDRHold()
            onStatus?(.awaitingPicture)
            ControlLiveLog.line("multiview: playback left, live view enabled")
        case .exhausted:
            ControlLiveLog.line("multiview: camera kept playback, waiting for the operator")
            return .waitForOperator(MediaLiveResume.stillInPlaybackText)
        }
        return .handled
    }

    /// DJI's feed watchdog ladder on this tile's own link, once a second while it publishes.
    func repair(_ context: MultiviewRepairContext) -> MultiviewRepairStep {
        guard let driver, !browsingMedia, let previewStarted else { return .handled }
        // An interrupted rebind has no authority to resume a feed on the old address.
        if !controlLinkUp {
            return context.pathReady ? .repair { .rejoin } : .healthy
        }
        let now = Date()
        guard let snapshot = watchdogSnapshot(now: now, pathReady: context.pathReady) else {
            return .handled
        }
        let preview = previewSample(snapshot, since: previewStarted, now: now)
        context.observeHealth(preview.hasFreshPicture)
        if checkForegroundDecoder && FeedWatchdog.udpReceiveAlive(snapshot) {
            checkForegroundDecoder = false
            if decoder.displayLayer.status == .failed
                || decoder.displayLayer.requiresFlushToResumeDecoding
            {
                decoder.prepareAfterForeground()
                decoder.noteCompressedDiscontinuity()
                ControlLiveLog.line(
                    "multiview: foreground display resumed; watchdog owns references")
                return .handled
            }
        }
        if let step = leavePlayback(snapshot, driver: driver) { return step }
        let previousRecovery = recovery
        let action = preview.action(using: &recovery)
        if decoder.awaitingIDR, decoder.canReleaseIDRHold,
            FeedWatchdog.shouldReleaseIDRHold(
                awaitingIDR: true, udpReceiveAlive: FeedWatchdog.udpReceiveAlive(snapshot),
                secondsSinceLastEnable: snapshot.secondsSinceLastEnable,
                hasPresentedPicture: decoder.lastPresentedAt != nil)
        {
            decoder.endIDRHold()
        }
        guard action != .none else {
            // The coordinator also uses this result to apply its shared path-loss deadline.
            return preview.hasFreshPicture || !context.pathReady ? .healthy : .handled
        }
        ControlLiveLog.line("multiview: repair action=\(action)")
        if action == .requestKeyframe {
            guard decoder.isPresentationReady, let camera else {
                recovery = previousRecovery
                return .handled
            }
            // Nothing broke: the last picture stays up, and the decoder takes the keyframe.
            driver.startLiveView(receiver: camera.model.liveViewEnableReceiver)
            pendingAssistHandoff = false
            lastEnable = now
            enableSends += 1
            return .handled
        }
        onStatus?(.reconnecting)
        if action == .resendLiveViewEnable {
            guard decoder.isPresentationReady, let camera else {
                recovery = previousRecovery
                return .handled
            }
            driver.reRegister()
            driver.startLiveView(receiver: camera.model.liveViewEnableReceiver)
            lastEnable = now
            enableSends += 1
            decoder.beginIDRHold()
            return .handled
        }
        if action == .rebuildVTSession {
            guard
                decoder.rebuildPresentationIfNeeded(
                    referenceLossOnly: snapshot.referenceRecoveryNeeded)
            else {
                recovery = previousRecovery
                return .handled
            }
            return .repair { [weak self, weak driver] in
                guard let tile = self, let driver else { return .done }
                let requestedAt = Date()
                var sentAt: Date?
                while context.running(), !Task.isCancelled, tile.driver === driver,
                    context.applicationActive(), context.foregroundUnchanged(),
                    !tile.browsingMedia, !tile.latestSettings.inPlayback,
                    Self.decoderRepairHasTime(requestedAt: requestedAt, sentAt: sentAt)
                {
                    if let sentAt, tile.hasFreshPicture(since: sentAt) {
                        tile.recovery.watchdog = FeedWatchdog()
                        ControlLiveLog.line("multiview: decoder repair restored fresh picture")
                        return .done
                    }
                    if sentAt == nil, context.applicationActive(), tile.decoder.isPresentationReady,
                        context.pathAvailable(), let camera = tile.camera
                    {
                        driver.startLiveView(receiver: camera.model.liveViewEnableReceiver)
                        tile.pendingAssistHandoff = false
                        tile.lastEnable = Date()
                        tile.enableSends += 1
                        sentAt = tile.lastEnable
                        ControlLiveLog.line("multiview: decoder repair enable, socket retained")
                    }
                    try? await Task.sleep(for: .milliseconds(200))
                }
                guard context.running(), !Task.isCancelled, tile.driver === driver,
                    // Playback has no picture to wait for; the next tick leaves it first.
                    !tile.browsingMedia, !tile.latestSettings.inPlayback
                else {
                    return .done
                }
                return tile.finishDecoderRepair(
                    previous: previousRecovery, sentAt: sentAt,
                    applicationActive: context.applicationActive(),
                    foregroundUnchanged: context.foregroundUnchanged()) ? .rejoin : .done
            }
        }
        if action == .fullSessionRejoin { return .repair { .rejoin } }
        return .repair { [weak self] in
            guard let tile = self else { return .done }
            @MainActor func current() -> Bool {
                context.running() && !Task.isCancelled && tile.driver === driver
                    && context.applicationActive() && context.foregroundUnchanged()
                    && context.pathAvailable()
            }
            guard current() else { return .done }
            do {
                guard let identity = tile.identity else { return .rejoin }
                tile.revokeEndpoint()
                try await driver.rebuildUDP(reason: "multiview watchdog")
                _ = try await tile.verifyStation(driver, expecting: identity)
                guard tile.driver === driver, !driver.isClosed, let camera = tile.camera else { return .done }
                tile.controlLinkUp = true
                if let session = tile.liveModel?.session { tile.lendEndpoint(to: session) }
                tile.previewStarted = Date()
                guard current(), !tile.browsingMedia else { return .done }
                driver.startLiveView(receiver: camera.model.liveViewEnableReceiver)
                tile.lastEnable = Date()
                tile.enableSends += 1
                tile.decoder.beginIDRHold()
                return .done
            } catch {
                return current() ? .rejoin : .done
            }
        }
    }
}
