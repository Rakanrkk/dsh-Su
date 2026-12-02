package io.github.ccch1mneyyy.dsh_app.phone.background

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class RootMainDriverTest {
    @Test fun imagePointMapsIntoTheRealDisplay() {
        assertEquals(100 to 200, rootImagePoint(10, 20, 100, 200, 1000, 2000))
    }

    @Test fun imagePointOutsideTheScreenshotIsRefused() {
        assertNull(rootImagePoint(100, 0, 100, 200, 1000, 2000))
        assertNull(rootImagePoint(0, 0, 0, 200, 1000, 2000))
    }
}
