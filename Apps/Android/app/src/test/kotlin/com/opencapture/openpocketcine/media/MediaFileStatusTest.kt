package com.opencapture.openpocketcine.media

import java.net.InetAddress
import java.net.ServerSocket
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread
import kotlin.test.*
import kotlinx.coroutines.runBlocking

/** SIMULATED camera HTTP: what the one question "do you serve this file here" puts on the wire. */
class MediaFileStatusTest {
    private fun answering(status: String, block: (String, AtomicReference<String>) -> Unit) {
        ServerSocket(0, 1, InetAddress.getLoopbackAddress()).use { server ->
            val request = AtomicReference("")
            val worker = thread {
                server.accept().use { socket ->
                    val reader = socket.getInputStream().bufferedReader()
                    request.set(generateSequence { reader.readLine()?.takeIf(String::isNotEmpty) }.joinToString("\n"))
                    // A server that ignores the range: the body never ends, only the headers count.
                    socket.getOutputStream().apply {
                        write("HTTP/1.1 $status\r\nContent-Length: 4000000000\r\n\r\nX".toByteArray()); flush()
                    }
                    runCatching { reader.read() }
                }
            }
            block("http://127.0.0.1:${server.localPort}/v2?storage=0&path=DCIM/A.MP4", request)
            worker.join(10_000)
        }
    }

    @Test fun oneByteIsAskedForAndTheBodyIsNotRead() = answering("200 OK") { url, request ->
        assertEquals(200, runBlocking { MediaTransfer.status(url) })
        assertTrue("Range: bytes=0-0" in request.get(), request.get())
        assertTrue(request.get().startsWith("GET /v2?storage=0&path=DCIM/A.MP4"))
    }

    @Test fun aRefusalIsAnAnswer() = answering("503 Service Unavailable") { url, _ ->
        assertEquals(503, runBlocking { MediaTransfer.status(url) })
    }
}
