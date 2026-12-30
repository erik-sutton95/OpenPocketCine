package com.opencapture.openpocketcine.media

import com.opencapture.opencine.media.QuickTimeKeys
import android.content.Context
import com.opencapture.opencine.vocabulary.ConnectionPhase
import com.opencapture.opencine.vocabulary.ClipColorProfile
import com.opencapture.opencine.dji.colorModeFromMp4
import com.opencapture.opencine.dji.DjiAndroidMediaGalleryCover
import com.opencapture.opencine.dji.DjiAndroidMediaService
import com.opencapture.opencine.dji.DjiAndroidMediaMutationSubmission
import com.opencapture.opencine.dji.DjiCameraSession
import com.opencapture.opencine.dji.DJIMediaCatalogRecordSource
import com.opencapture.opencine.dji.DJIMediaHTTPError
import com.opencapture.opencine.dji.DJIMediaHTTPSource
import com.opencapture.opencine.dji.DJIMediaRouteAnswer
import com.opencapture.opencine.dji.DjiAndroidMediaIdentity
import com.opencapture.opencine.vocabulary.MediaRoute
import com.opencapture.openpocketcine.diagnostics.DiagnosticCenter
import com.opencapture.opencine.cameracontrols.MediaLibraryCopy
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import com.opencapture.opencine.media.CameraMediaService
import com.opencapture.opencine.media.MediaCatalog
import com.opencapture.opencine.media.*
import com.opencapture.opencine.media.MonitorTransfer
import com.opencapture.opencine.vocabulary.fromColorMode
import com.opencapture.opencine.appkit.*
import kotlinx.coroutines.CancellationException
import com.opencapture.opencine.dji.DjiAndroidMediaAssets
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import com.opencapture.opencine.vocabulary.MediaHTTP
import com.opencapture.opencine.vocabulary.MediaFile
import com.opencapture.opencine.vocabulary.MediaCacheGrade
import com.opencapture.opencine.cameracontrols.MediaOperatorCopy
import com.opencapture.opencine.cameracontrols.MonitorMediaThumbnailSource

class MediaLibraryController(
    context: Context,
    private val session: DjiCameraSession,
    private val mediaService: (() -> CameraMediaService?) = { session.services.get<CameraMediaService>() },
    cacheOwner: MediaCache? = null,
    /**
     * Where this connection reaches the camera: its own access point, or where it answered on the
     * network a Wi-Fi or Hotspot setup moved it onto. Every file request goes there.
     */
    private val fileRoute: () -> MediaRoute = {
        session.stationHost?.takeIf { session.connectionSetup.movesCamera }?.let { MediaRoute(it) } ?: MediaRoute.CAMERA_SOFT_AP
    },
    private val fileStatus: suspend (String) -> Int = MediaTransfer::status,
) : MonitorMediaThumbnailSource {
    private val appContext = context.applicationContext
    private val cache = cacheOwner ?: MediaCache(
            filesDir = appContext.noBackupFilesDir,
            prefs = appContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE),
        )
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    /** Canonical namespace captured for this actual gallery; a different camera creates a new owner. */
    val cameraId = cameraKey(session, cache).also { if (it == session.connectedCamera?.id) cache.rememberCameraId(it) }
    private var sourceOwner: CameraMediaService? = null
    private val codec = PocketMediaLibraryCodec(
        source = { sourceOwner as? DJIMediaCatalogRecordSource },
        sourceOwnsFavorites = { isNanoBody },
        color = { cache.readShotColor(it.path, cameraId) })
    private val sharedCache = MonitorMediaCache(
        cache.directory(cameraId), codec,
        MonitorMediaOriginalEligibility.ExactSize, "index.json", listOf("index.json", "color.json"),
        persistEmptyCatalog = false)
    val library = MonitorMediaLibraryModel(sharedCache, PocketMediaFavoritesStore(cache, cameraId),
        scope = scope, cacheScanning = MonitorMediaCacheScanning.BACKGROUND,
        initialCatalog = MediaCatalog(),
        initialRecords = cache.loadCatalog(cameraId).map { codec.record(it, cachedShotColor(it)) },
        copy = pocketMediaLibraryCopy,
        catalogBase = MonitorMediaCatalogBase.FRESH_LISTING)
    private var galleryCover: DjiAndroidMediaGalleryCover? = null
    private val httpSource = DJIMediaHTTPSource { fileRoute() }
    /** Moves when the answer to "does this camera serve its files here" changes ([holdsFiles]). */
    private val fileAnswer = MutableStateFlow<DJIMediaRouteAnswer?>(null)
    private var released = false
    val downloadProgress: Map<String, Double> get() = library.state.value.hostProgress.mapKeys { it.key.rawValue }
    /** The running download's speed for [file], from the library's one rate source (OpenCine). */
    fun downloadRate(file: MediaFile): MediaTransferRate? = library.transferRates.rate(DjiAndroidMediaAssets.asset(file).id)

    val files: List<MediaFile> get() = library.state.value.records.map(::file)
    val fetchInProgress: Boolean get() = library.state.value.acquiringSource || library.state.value.fetching ||
        (library.state.value.browsing && sourceOwner != null && library.binding == null)
    val listedCount: Int get() = library.state.value.records.size
    /** Host operation notes share the gallery's note line (PAB-M-14/15). */
    var note: String?
        get() = library.state.value.note
        set(value) { library.showNote(value) }
    val isLive: Boolean get() = session.phaseFlow.value == ConnectionPhase.LIVE
    private val browsing: Boolean get() = library.state.value.browsing

    /** The camera was asked on this connection and does not serve its files here. */
    val filesHeld: StateFlow<DJIMediaRouteAnswer?> get() = fileAnswer
    val holdsFiles: Boolean
        get() = sameConnection(session.mediaConnectionIdentity, askedConnection) &&
            httpSource.answer.let { it is DJIMediaRouteAnswer.Refused || it == DJIMediaRouteAnswer.NoAnswer }
    /** A file request can go to the camera now, as far as this connection knows. */
    val canReachFiles: Boolean get() = isLive && !holdsFiles
    /** What the operator reads when a clip that is only on the camera cannot play here. */
    val heldFilesReason: String? get() = MediaLibraryCopy.FILES_HELD_CLIP.takeIf { isLive && holdsFiles }

    /** Share needs the original's bytes, Save too: while the camera holds its files, only an original on this phone shares. */
    fun galleryAccess(file: MediaFile): MonitorMediaGalleryAccess =
        if (isLive && holdsFiles) MonitorMediaGalleryAccess(download = false, share = isDownloaded(file)) else MonitorMediaGalleryAccess()

    /**
     * Whether the camera serves [file]'s bytes. Its own Wi-Fi answers at once; on another network the
     * first caller asks it once (3 s, headers only) and later callers read the answer. A camera that
     * is recording is not asked; the page asks again when it stops.
     */
    suspend fun servesFiles(file: MediaFile? = null): Boolean = withContext(Dispatchers.Main.immediate) {
        val connection = session.mediaConnectionIdentity
        if (!sameConnection(connection, askedConnection)) { httpSource.reset(); fileAnswer.value = null; visibilityChanged() }
        askedConnection = connection
        if (!canReachFiles) return@withContext false
        if (httpSource.answer == DJIMediaRouteAnswer.Served) return@withContext true
        if (session.status.value.isRecording) return@withContext false
        val state = library.state.value
        val listed = library.binding != null && !fetchInProgress
        val started = System.nanoTime()
        val answer = httpSource.askWhetherServed(filesToAsk(file, state.records.map { it.payload }, listed), listed, usesSingleSdStorage,
            ifCurrent = { !released && sameConnection(session.mediaConnectionIdentity, connection) }) { fileStatus(it.url) }
        val kept = httpSource.answer
        if (kept != null && kept != fileAnswer.value) {
            fileAnswer.value = kept
            visibilityChanged()
            val label = when (kept) {
                DJIMediaRouteAnswer.Served -> "served"
                is DJIMediaRouteAnswer.Refused -> "refused http=${kept.status}"
                DJIMediaRouteAnswer.NoAnswer -> "no-answer"
            }
            DiagnosticCenter.log("info", "media", "camera-files",
                "camera files on ${session.connectionSetup.name.lowercase()} $label in ${(System.nanoTime() - started) / 1_000_000} ms")
        }
        answer == DJIMediaRouteAnswer.Served && canReachFiles
    }
    private var askedConnection: DjiAndroidMediaIdentity? = session.mediaConnectionIdentity
    private fun sameConnection(a: DjiAndroidMediaIdentity?, b: DjiAndroidMediaIdentity?): Boolean =
        if (a == null || b == null) a === b else a.sameConnection(b)

    /** The clip the caller wants, then the newest, middle and oldest listed ones. */
    private fun filesToAsk(first: MediaFile?, records: List<MediaFile>, listed: Boolean): List<MediaFile> {
        val files = listOfNotNull(first).toMutableList()
        if ((listed || files.isEmpty()) && records.isNotEmpty()) files += listOf(records.first(), records[records.size / 2], records.last())
        return files.distinctBy { it.path }
    }

    fun file(record: MonitorMediaRecord<MediaFile>): MediaFile = record.payload.copy(isStarred = record.favorite)
    fun record(file: MediaFile): MonitorMediaRecord<MediaFile>? = library.record(DjiAndroidMediaAssets.asset(file).id)

    fun beginBrowse() {
        if (released) return
        MediaTransfer.bindSocket = session::bindFileSocket
        library.close()
        galleryCover?.close()
        galleryCover = session.claimMediaGalleryCover()
        sourceOwner = null
        visibilityChanged()
        if (!isLive) { library.bind(null); library.begin(); return }
        val captured = session.mediaConnectionIdentity
        val camera = session.connectedCamera?.id
        library.begin(acquiring = {
            val current = session.mediaConnectionIdentity
            val same = if (captured == null) current == null else current?.sameConnection(captured) == true
            if (released || !same || session.connectedCamera?.id != camera) null
            else mediaService().also { sourceOwner = it }
        }, unavailableNote = MediaOperatorCopy.NOT_CONNECTED)
    }
    fun endBrowse() {
        library.close()
        galleryCover?.close(); galleryCover = null
    }
    fun release() {
        if (released) return
        released = true
        endBrowse()
        scope.launch(start = CoroutineStart.UNDISPATCHED) {
            try { withContext(NonCancellable) { library.dispose() } }
            finally { scope.coroutineContext[Job]?.cancel() }
        }
    }
    /** Connected, every clip; while the camera is away or keeps its files here, only what plays from this phone. */
    fun visibilityChanged() {
        library.visibility(MonitorMediaLibraryVisibility.gallery(sourceAvailable = isLive, holdsFiles = holdsFiles))
    }
    fun refresh() {
        if (released) return
        // Offline, the shared empty state names the link, the cache or the filters (ZIB-413).
        if (!isLive) { visibilityChanged(); return }
        if (!browsing || library.binding == null || mediaService() !== sourceOwner) { beginBrowse(); return }
        if (fetchInProgress) return
        library.refresh()
    }

    override fun isDownloaded(file: MediaFile): Boolean = cache.isDownloaded(file, cameraId)

    fun isAvailableOffline(file: MediaFile): Boolean = cache.isAvailableOffline(file, cameraId)

    override fun localFile(file: MediaFile): File? = cache.existingFile(cache.fileCache(cameraId, file))

    fun cacheGrade(file: MediaFile): MediaCacheGrade = cache.cacheGrade(file, cameraId)

    fun cachedShotColor(file: MediaFile): Int = cache.shotColor(file.path, cameraId, appContext)

    /** Shot color for Auto LUT. Never the LRF/XRF sidecar (Rec.709 even on D-Log2). */
    suspend fun fetchShotColor(file: MediaFile): Int {
        val capture = withContext(Dispatchers.Main.immediate) {
            operation(file)?.let { operation ->
                Triple(operation, localFile(file), cache.shotColor(file.path, cameraId, appContext))
            }
        } ?: return -1
        val (operation, original, cached) = capture
        if (original != null) {
            val mode = ClipColorProfile.shotColorFromFile(original, file.path)
            if (mode >= 0) {
                withContext(Dispatchers.Main.immediate) {
                    if (operation.isCurrent()) rememberColor(file, mode, operation)
                }
                return withContext(Dispatchers.Main.immediate) { if (operation.isCurrent()) mode else -1 }
            }
        }
        if (cached >= 0) return cached
        val storage = withContext(Dispatchers.Main.immediate) {
            if (servesFiles(file) && operation.isCurrent()) resolvedStorage(file) else null
        } ?: return -1
        return try {
            val range = QuickTimeKeys.tailRange(file.sizeBytes)
            val cap = QuickTimeKeys.TAIL_BYTES * 3
            val (data, winner) = withContext(Dispatchers.Main.immediate) {
                httpSource.read(file.path, storage, operation::isCurrent) { resource ->
                    MediaTransfer.range(resource.url, range, cap)
                }
            }
            val mode = ClipColorProfile.colorModeFromMp4(data)
            withContext(Dispatchers.Main.immediate) {
                if (!operation.isCurrent()) return@withContext -1
                rememberStorage(winner, file.path)
                if (mode >= 0) rememberColor(file, mode, operation)
                mode
            }
        } catch (_: Exception) { -1 }
    }

    override fun thumbnailFile(file: MediaFile): File? = cache.existingFile(cache.thumbnailFile(cameraId, file))

    fun localPlaybackFile(file: MediaFile): File? = cache.localPlaybackFile(file, cameraId)

    fun isFavorite(file: MediaFile): Boolean = record(file)?.favorite ?: file.isStarred

    fun toggleFavorite(file: MediaFile) {
        val current = record(file) ?: return
        val token = library.actionToken
        val source = session.mediaConnectionIdentity
        val on = !current.favorite
        val keys = cache.loadFavorites(cameraId).let { if (on) it + file.path else it - file.path }
        // Original path-based action authority updates both real-storage rows with that path.
        val changed = library.state.value.records.filter { it.payload.path == file.path }.map {
            it.copy(payload = it.payload.copy(isStarred = on), favorite = on, sourceFavorite = on)
        }
        library.applyLocalRecords(MonitorMediaCatalogCapture(resetLibrary = false, upserts = changed, sourceFavoriteKeys = keys), token)
        if (!isLive || !browsing) return
        val owner = sourceOwner as? DjiAndroidMediaService ?: return
        val binding = library.binding ?: return
        scope.launch {
            if (released || !library.isCurrent(token) || record(file)?.asset?.id != current.asset.id || !isLive || source == null || session.mediaConnectionIdentity != source) return@launch
            try { owner.submitFavorite(current.asset.id, on, binding) }
            catch (_: MediaServiceException) { /* The local favorite remains available offline. */ }
        }
    }

    fun canDelete(file: MediaFile): Boolean = isLive && browsing && file.isDeletable

    suspend fun delete(file: MediaFile): MediaAssetID? {
        if (!file.isDeletable) {
            note = MediaOperatorCopy.NOT_DELETABLE
            return null
        }
        if (!browsing || !isLive) {
            note = MediaOperatorCopy.NOT_CONNECTED
            return null
        }
        val token = library.actionToken
        val captured = record(file) ?: return null
        val source = session.mediaConnectionIdentity ?: return null
        val operation = operation(file) ?: return null
        val owner = sourceOwner as? DjiAndroidMediaService ?: return null
        val binding = library.binding ?: return null
        var attempted = false
        var submission: DjiAndroidMediaMutationSubmission? = null
        return try { deletePocketCapturedContent(captured.asset.id,
            admitted = { operation.isCurrent() && session.mediaConnectionIdentity == source && isLive &&
                record(file)?.asset?.id == captured.asset.id &&
                (!attempted || submission?.let(owner::isCurrent) == true) },
            send = { attempted = true; submission = owner.submitDeletion(captured.asset.id, binding) },
            remove = { dropFile(file, token); library.record(captured.asset.id) == null }) }
        catch (_: MediaServiceException) { note = MediaOperatorCopy.NOT_CONNECTED; null }
    }

    override suspend fun ensureThumbnail(file: MediaFile): Unit = withContext(Dispatchers.Main.immediate) {
        if (!canReachFiles || thumbnailFile(file) != null || !servesFiles(file)) return@withContext
        val operation = operation(file) ?: return@withContext
        val path = MediaHTTP.thumbnailPath(file)
        val storage = resolvedStorage(file)
        try {
            library.ensureHostThumbnail(operation.authority, relative(cache.thumbnailFile(cameraId, file))) {
                httpSource.read(path, storage, operation::isCurrent) { MediaTransfer.bytes(it.url) }.first
            }
        } catch (_: Exception) {
            if (operation.isCurrent() && note == null) note = MediaOperatorCopy.THUMB_FAILED
        }
    }

    /** The gallery's camera thumbnail fallback while the camera is live. */
    override suspend fun cameraThumbnailBytes(file: MediaFile): ByteArray? = if (isLive) thumbnailBytes(file) else null

    /** A retained native thumbnail fallback has the same captured content/source admission. */
    suspend fun thumbnailBytes(file: MediaFile): ByteArray? = withContext(Dispatchers.Main.immediate) {
        if (!servesFiles(file)) return@withContext null
        val operation = operation(file) ?: return@withContext null
        val url = httpSource.url(file.storage, file.thumbPath)
        try { library.readHostThumbnail(operation.authority) {
            operation.requireCurrent()
            val bytes = MediaTransfer.bytes(url)
            operation.requireCurrent()
            bytes
        } } catch (error: Exception) {
            if (error is CancellationException) throw error
            null
        }
    }

    suspend fun download(file: MediaFile) = withContext(Dispatchers.Main.immediate) {
        val operation = operation(file) ?: return@withContext
        if (isDownloaded(file)) { library.completeHostTransfer(operation.authority, MediaRepresentationRole.ORIGINAL); return@withContext }
        if (!servesFiles(file)) {
            if (operation.isCurrent()) note = heldFilesReason ?: MediaOperatorCopy.CLIP_NOT_CACHED
            return@withContext
        }
        try {
            val destination = library.cacheHostFile(operation.authority, MonitorMediaLibraryIOPurpose.DOWNLOAD,
                relative(cache.fileCache(cameraId, file)), transferPlan(file, MediaHTTP.deliveryPath(file), operation))
                ?: return@withContext
            val mode = withContext(Dispatchers.IO) { ClipColorProfile.shotColorFromFile(destination, file.path) }
            if (!operation.isCurrent()) return@withContext
            if (mode >= 0) rememberColor(file, mode, operation)
            library.completeHostTransfer(operation.authority, MediaRepresentationRole.ORIGINAL)
        } catch (error: Exception) {
            if (error is CancellationException) throw error
            library.clearHostProgress(operation.authority)
            if (operation.isCurrent()) note = MediaOperatorCopy.DOWNLOAD_FAILED
        }
    }

    /** The original source proxy order remains an integration value. The library owns each
     * bounded stream/fresh writer and completion; offline originals retain their old priority. */
    suspend fun cacheForPlayback(file: MediaFile): File? = withContext(Dispatchers.Main.immediate) {
        val operation = operation(file) ?: return@withContext null
        cache.localProxyFile(file, cameraId)?.let { return@withContext it }
        val served = servesFiles(file)
        if (served) {
            for (path in MediaHTTP.proxyPaths(file)) {
                if (!operation.isCurrent()) return@withContext null
                val destination = cache.playbackCache(cameraId, file, path)
                cache.existingFile(destination)?.let { return@withContext it }
                try {
                    val location = library.cacheHostFile(operation.authority, MonitorMediaLibraryIOPurpose.PLAYBACK,
                        relative(destination), transferPlan(file, path, operation)) ?: continue
                    library.completeHostTransfer(operation.authority, MediaRepresentationRole.PROXY)
                    return@withContext location
                } catch (_: Exception) { if (!operation.isCurrent()) return@withContext null }
            }
        }
        if (!operation.isCurrent()) return@withContext null
        cache.existingFile(cache.fileCache(cameraId, file))?.let { return@withContext it }
        if (!served) return@withContext null
        try {
            val location = library.cacheHostFile(operation.authority, MonitorMediaLibraryIOPurpose.PLAYBACK,
                relative(cache.playbackCache(cameraId, file, file.path)), transferPlan(file, file.path, operation))
                ?: return@withContext null
            library.completeHostTransfer(operation.authority, MediaRepresentationRole.ORIGINAL)
            location
        } catch (_: Exception) { null }
    }

    /** Capture on Main before suspension; nil source never grants an unrelated future camera. */
    private fun operation(file: MediaFile): PocketMediaOperation? {
        val captured = record(file) ?: return null
        val token = library.actionToken
        val source = session.mediaConnectionIdentity
        val authority = library.captureIO(MonitorMediaLibraryIOKey(file.path), captured.asset.id) {
            val currentSource = session.mediaConnectionIdentity
            !released && library.isCurrent(token) && library.record(captured.asset.id) != null &&
                if (source == null) currentSource == null else currentSource?.sameConnection(source) == true
        }
        return PocketMediaOperation(library, authority)
    }

    /** Pure captured authority: StateFlow and directory generation are safe on native threads. */
    fun playbackAdmission(record: MonitorMediaRecord<MediaFile>): MonitorPlaybackAdmission =
        capturePocketPlaybackAdmission(library, cache.directory(cameraId), record)

    /** Source order is the original Pocket recipe; a cached original never outranks a live proxy. */
    fun playbackCandidates(record: MonitorMediaRecord<MediaFile>): List<MonitorPlaybackCandidate> {
        val file = record.payload
        if (this.record(file)?.asset?.id != record.asset.id) return emptyList()
        val operation = operation(file) ?: return emptyList()
        // A camera that does not serve its files here is not asked again: the player says why at once.
        return pocketPlaybackCandidates(file, live = canReachFiles,
            cached = { path -> cache.existingFile(cache.playbackCache(cameraId, file, path)) },
            download = { path, role ->
                MonitorPlaybackCandidate.HostDownload(
                    relative(cache.playbackCache(cameraId, file, path)), MediaHTTP.playbackMIMEType(path),
                    path, role, MonitorPlaybackAdmission(operation::isCurrent),
                    didCommit = {
                        if (operation.isCurrent()) library.completeHostTransfer(operation.authority, role)
                    },
                    transfer = { sink -> transferPlaybackFile(file, path, operation, sink) })
            })
    }

    suspend fun resolvePlaybackLook(record: MonitorMediaRecord<MediaFile>): MonitorPlaybackLook<PocketPlaybackLook>? {
        val admission = playbackAdmission(record)
        val mode = withContext(Dispatchers.IO) { fetchShotColor(record.payload) }
        if (!admission.isCurrent()) return null
        return MonitorPlaybackLook(mode.takeIf { it >= 0 }?.let { MonitorTransfer.fromColorMode(it) },
            PocketPlaybackLook(mode))
    }

    private suspend fun transferPlaybackFile(file: MediaFile, path: String,
        operation: PocketMediaOperation, sink: MediaByteSink): MediaTransferReceipt =
        withContext(Dispatchers.Main.immediate) {
            operation.requireCurrent()
            if (!servesFiles(file)) throw DJIMediaHTTPError.Timeout
            library.transferHostFile(operation.authority, sink, transferPlan(file, path, operation), appContext.cacheDir)
        }

    private fun transferPlan(file: MediaFile, path: String, operation: PocketMediaOperation): MediaTransferPlan =
        httpSource.transferPlan(file, path, usesSingleSdStorage) { resource, expected, sink ->
            operation.requireCurrent()
            val receipt = MediaTransfer.stream(resource.url, expected, sink)
            operation.requireCurrent()
            receipt
        }

    private fun rememberColor(file: MediaFile, mode: Int, operation: PocketMediaOperation) {
        if (mode < 0 || !operation.isCurrent()) return
        cache.rememberShotColor(file.path, mode, cameraId, operation.generation)
        if (operation.isCurrent()) applyPocketMediaColor(library, codec, file, mode, library.actionToken)
    }

    private fun relative(file: File): String = file.relativeTo(cache.directory(cameraId).root).invariantSeparatorsPath

    private fun dropFile(file: MediaFile, token: MonitorMediaLibraryActionToken) {
        if (record(file) == null) return
        val removed = library.state.value.records.filter { it.payload.path == file.path }.map { it.asset.id }.toSet()
        library.applyLocalRemoval(removed, token)
    }

    private fun resolvedStorage(file: MediaFile): Int = httpSource.resolvedStorage(file, usesSingleSdStorage)

    private fun rememberStorage(storage: Int, path: String) { httpSource.rememberStorage(storage, path) }

    private val usesSingleSdStorage: Boolean
        get() = (sourceOwner as? DjiAndroidMediaService)?.sourcePolicy?.singleSDStorage == true

    private val isNanoBody: Boolean
        get() = (sourceOwner as? DjiAndroidMediaService)?.sourcePolicy?.sourceOwnsFavorites == true

    companion object {
        private const val PREFS = "openpocketcine.media"

        /** The camera whose gallery shows: the connected one, else the last one connected. */
        fun cameraKey(session: DjiCameraSession, cache: MediaCache): String =
            session.connectedCamera?.id?.takeIf { it.isNotEmpty() } ?: cache.lastCameraId() ?: "unknown"
    }
}

/**
 * The gallery's copy: a failed entry names playback (PIB-083) and the camera's own open gallery
 * is named instead of an empty card (PAB-M-14).
 */
internal val pocketMediaLibraryCopy = MonitorMediaLibraryCopy(openFailed = MediaOperatorCopy.PLAYBACK_FAILED,
    listFailed = MediaOperatorCopy.LIST_FAILED, downloadFailed = MediaOperatorCopy.DOWNLOAD_FAILED,
    listing = MediaOperatorCopy.LISTING, empty = MediaOperatorCopy.NO_CLIPS,
    sourceHeld = MediaOperatorCopy.BROWSING_ON_CAMERA)
