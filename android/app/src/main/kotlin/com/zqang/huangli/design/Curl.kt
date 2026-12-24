package com.zqang.huangli.design

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.unit.dp
import kotlin.math.PI
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.min

/**
 * Rolls a page around a cylinder, from its bottom-right corner toward the finger. [pull] is the vector from that corner to the finger, in pixels.
 * In the drawing, x runs from the corner along the pull. The page is flat where x >= `flat`, it climbs the cylinder between `edge` and `flat`,
 * and past the top it comes back over itself as a flap. There is no page where x < `edge`.
 */
@Composable
fun Modifier.curl(paper: Color, pull: () -> Offset): Modifier {
    val page = rememberGraphicsLayer()
    // The back of the page leans toward the lamp: dark paper needs that light to show, white paper has no room for more.
    val lift = 0.20f * (1 - paper.luminance())
    return drawWithContent {
        val v = pull()
        val far = hypot(v.x, v.y)
        if (far < 1f) { drawContent(); return@drawWithContent }
        val w = size.width; val h = size.height
        page.record { this@drawWithContent.drawContent() }

        val turn = Math.toDegrees(atan2(v.y, v.x).toDouble()).toFloat()
        val radius = min(30.dp.toPx(), far / PI.toFloat())
        val flat = (far + PI.toFloat() * radius) / 2
        val edge = flat - radius
        val huge = w + h + far
        withTransform({ translate(w, h); rotate(turn, Offset.Zero) }) {
            // The page has left this place: it still throws a shadow on the page below.
            withTransform({ clipRect(-huge, -huge, edge, huge); rotate(-turn, Offset.Zero); translate(-w, -h); clipRect(0f, 0f, w, h) }) {
                val from = at(edge, v, far, w, h); val to = at(edge - radius * 1.6f, v, far, w, h)
                drawRect(Brush.linearGradient(0f to Color.Black.copy(alpha = 0.28f), 0.5f to Color.Black.copy(alpha = 0.07f), 1f to Color.Transparent, start = from, end = to))
            }
            clipRect(edge, -huge, huge, huge) {
                withTransform({ rotate(-turn, Offset.Zero); translate(-w, -h) }) { drawLayer(page) }
                // The flap is the same page in a mirror.
                withTransform({ translate(far, 0f); scale(-1f, 1f, Offset.Zero); rotate(-turn, Offset.Zero); translate(-w, -h) }) {
                    // Its shadow stays on the paper below it: the page, not the silk.
                    for (i in 1..4) drawRect(Color.Black.copy(alpha = 0.045f), style = Stroke(i * 5.dp.toPx()))
                    drawRect(paper)
                    clipRect(0f, 0f, w, h) {
                        page.alpha = 0.10f; drawLayer(page); page.alpha = 1f
                        drawRect(Color.White.copy(alpha = lift))
                        val span = flat + radius * 2 - edge
                        drawRect(Brush.linearGradient(
                            0f to Color.Black.copy(alpha = 0.32f), 0.12f to Color.Black.copy(alpha = 0.21f), radius / span to Color.Black.copy(alpha = 0.10f), 1f to Color.Transparent,
                            start = at(far - edge, v, far, w, h), end = at(far - edge - span, v, far, w, h),
                        ))
                    }
                }
            }
        }
    }.graphicsLayer() // the page is recorded once, and each frame draws that record again
}

/** The place on the page at distance [x] from its corner, along the pull. */
private fun at(x: Float, v: Offset, far: Float, w: Float, h: Float) = Offset(w + v.x / far * x, h + v.y / far * x)
