package com.zqang.huangli.design

import com.zqang.huangli.model.isChinese
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.dropShadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.ImageShader
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.ShaderBrush
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.shadow.Shadow
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import com.zqang.huangli.R
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

// Silk, wood, seal paste and the moon blocks. The iPhone draws them with Metal shaders for each frame. Android has such shaders
// only from version 13, so here the same formulas paint each material once, into a bitmap. The light is at the upper left.

private fun fract(x: Float) = x - floor(x)
private fun smooth(a: Float, b: Float, x: Float): Float { val t = ((x - a) / (b - a)).coerceIn(0f, 1f); return t * t * (3 - 2 * t) }
private fun mix(a: Float, b: Float, t: Float) = a + (b - a) * t

private fun hash(px: Float, py: Float): Float {
    var x = fract(px * 0.1031f); var y = fract(py * 0.1031f); var z = x
    val d = x * (y + 33.33f) + y * (z + 33.33f) + z * (x + 33.33f)
    x += d; y += d; z += d
    return fract((x + y) * z)
}

/** Value noise. It repeats after [wrapX] and [wrapY] whole steps, so that a tile has no seam. */
private fun noise(x: Float, y: Float, wrapX: Int = 0, wrapY: Int = 0): Float {
    val ix = floor(x); val iy = floor(y)
    var fx = x - ix; var fy = y - iy
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    val x1 = if (wrapX > 0) (ix + 1) % wrapX else ix + 1; val y1 = if (wrapY > 0) (iy + 1) % wrapY else iy + 1
    return mix(mix(hash(ix, iy), hash(x1, iy), fx), mix(hash(ix, y1), hash(x1, y1), fx), fy)
}

/** Paints [size] pixels. [color] gets the position in dp. */
private inline fun paint(size: IntSize, scaleX: Float, scaleY: Float, color: (Float, Float) -> Int): ImageBitmap {
    val pixels = IntArray(size.width * size.height)
    var i = 0
    for (y in 0 until size.height) for (x in 0 until size.width) pixels[i++] = color((x + 0.5f) * scaleX, (y + 0.5f) * scaleY)
    return Bitmap.createBitmap(pixels, size.width, size.height, Bitmap.Config.ARGB_8888).asImageBitmap()
}

/** 256 steps between two colours: faster than a mix for each pixel. */
private fun ramp(from: Color, to: Color) = IntArray(256) { lerp(from, to, it / 255f).toArgb() }

// 磁青绫

private const val SILK_W = 184f // four lozenges
private const val SILK_H = 192f // three lozenges

/** The woven figure: a net of double lozenges with a small flower in each one (菱花). 1 is on the figure. */
private fun figure(x: Float, y: Float): Float {
    val qx = x / 46f; val qy = y / 64f
    val u = fract(qx + qy) - 0.5f; val v = fract(qx - qy) - 0.5f
    val line = (0.5f - max(abs(u), abs(v))) / hypot(1 / 46f, 1 / 64f)
    val net = max(1 - smooth(0.7f, 1.2f, line), smooth(2.9f, 3.3f, line) * (1 - smooth(3.8f, 4.2f, line)))
    val cx = (u + v) * 0.5f * 46f; val cy = (u - v) * 0.5f * 64f
    val r = hypot(cx, cy)
    if (r > 8f) return net
    val petal = 7.4f * (0.42f + 0.58f * abs(cos(2 * atan2(cy, cx))))
    return max(net, (1 - smooth(petal - 0.5f, petal + 0.3f, r)) * smooth(1.3f, 1.9f, r))
}

/** One tile of the weave, as a value from 0 (deep thread) to 255 (light thread). The colour comes later, because the app has silk in several colours. */
private var weave: Triple<Float, IntSize, ByteArray>? = null
private fun weave(density: Float): Pair<IntSize, ByteArray> {
    weave?.let { if (it.first == density) return it.second to it.third }
    val size = IntSize((SILK_W * density).roundToInt(), (SILK_H * density).roundToInt())
    val sx = SILK_W / size.width; val sy = SILK_H / size.height
    val values = ByteArray(size.width * size.height)
    var i = 0
    for (py in 0 until size.height) for (px in 0 until size.width) {
        val x = (px + 0.5f) * sx; val y = (py + 0.5f) * sy
        val f = figure(x, y)
        val warp = noise(x * 294 / SILK_W, y * 6 / SILK_H, 294, 6) * 0.6f + noise(x * 9 / SILK_W, y * 307 / SILK_H, 9, 307) * 0.4f
        // The figure and the ground have one colour: only the direction of the threads differs.
        val twill = 0.5f + 0.5f * sin((if (f > 0.5f) x - y else x + y) * 2.4f)
        val v = 0.32f + (warp - 0.5f) * 0.16f + (twill - 0.5f) * 0.07f + f * 0.15f
        values[i++] = (v.coerceIn(0f, 1f) * 255).toInt().toByte()
    }
    weave = Triple(density, size, values)
    return size to values
}

private val silks = HashMap<Triple<Color, Color, Float>, ShaderBrush>()
private fun silkBrush(color: Color, deep: Color, density: Float) = silks.getOrPut(Triple(color, deep, density)) {
    val (size, values) = weave(density)
    val colors = ramp(deep, color)
    val image = Bitmap.createBitmap(IntArray(values.size) { colors[values[it].toInt() and 255] }, size.width, size.height, Bitmap.Config.ARGB_8888).asImageBitmap()
    ShaderBrush(ImageShader(image, TileMode.Repeated, TileMode.Repeated))
}

/** Damask silk on the cover of a fine book. The app has one piece behind everything, so no seam shows. */
@Composable
fun Modifier.silk(color: Color = ink.board, deep: Color = ink.boardDeep): Modifier = drawBehind { drawRect(silkBrush(color, deep, density)) }

// 紫檀

private val woods = HashMap<Pair<Size, Color>, ImageBitmap>()

/** Nearly black wood with a very fine and long grain, rubbed smooth. */
fun Modifier.wood(color: Color, deep: Color) = drawWithCache {
    val image = woods.getOrPut(size to color) {
        if (woods.size > 16) woods.clear()
        val colors = ramp(deep, color)
        // Half the pixels along the grain: nothing there is finer.
        paint(IntSize(ceil(size.width / 2).toInt().coerceAtLeast(1), size.height.toInt().coerceAtLeast(1)), 2 / density, 1 / density) { x, y ->
            val w = y + noise(x / 190, y / 60) * 14
            val grain = noise(x / 150, w / 5) * 0.40f + noise(x / 60, w / 1.3f) * 0.35f + noise(x / 26, w / 0.6f) * 0.25f
            colors[((0.16f + grain * 0.72f + (noise(x / 160 + 7, y / 70 + 7) - 0.5f) * 0.30f).coerceIn(0f, 1f) * 255).toInt()]
        }
    }
    onDrawBehind { drawImage(image, dstSize = IntSize(ceil(size.width).toInt(), ceil(size.height).toInt())) }
}

// 印泥

private val pastes = HashMap<Pair<Int, Color>, ImageBitmap>()

/** Cinnabar paste under a stone seal: thin in places, and it misses the hollows of the paper. */
private fun Modifier.sealPaste(color: Color) = drawWithCache {
    val side = size.width.roundToInt().coerceAtLeast(1)
    val image = pastes.getOrPut(side to color) {
        paint(IntSize(side, side), 1 / density, 1 / density) { x, y ->
            val thin = 0.92f + 0.08f * smooth(0.25f, 0.65f, noise(x / 11 + 13, y / 11 + 13))
            val miss = smooth(0.80f, 0.92f, noise(x / 1.1f, y / 1.1f)) * smooth(0.55f, 0.85f, noise(x / 13, y / 13))
            color.copy(alpha = color.alpha * thin * (1 - 0.7f * miss)).toArgb()
        }
    }
    onDrawBehind { drawImage(image) }
}

/** A name seal, cut so that the characters stay paper-coloured. An English seal has one short word. */
@Composable
fun Seal(text: String, size: Float = 46f, color: Color = ink.sealRed, paper: Color = ink.sealText, modifier: Modifier = Modifier) = Box(
    modifier.size(size.dp).clip(RoundedCornerShape((size * 0.12f).dp)).sealPaste(color).drawBehind {
        val inset = this.size.width * 0.06f + 0.5.dp.toPx()
        drawRoundRect(paper, Offset(inset, inset), Size(this.size.width - inset * 2, this.size.height - inset * 2), androidx.compose.ui.geometry.CornerRadius(this.size.width * 0.07f), Stroke(1.dp.toPx()))
    }.wrapContentSize(unbounded = true),
    Alignment.Center,
) { Song(text, size * if (text.length == 1) 0.58f else if (isChinese) 0.40f else 0.29f, Face.Black, color = paper, printed = true, lines = 1) }

// 筊杯

/** Where a horizontal line at [y] crosses one of the two edges of the moon block. [bulge] and [lead] are the control points in `Crescent`. */
private fun crescentEdge(y: Float, bulge: Float, lead: Float): Float {
    var s = y
    repeat(5) {
        val t = 1 - s
        val at = 3 * t * t * s * lead + 3 * t * s * s * (1 - lead) + s * s * s
        val slope = 3 * t * t * lead + 6 * t * s * (1 - 2 * lead) + 3 * s * s * lead
        s = (s - (at - y) / max(slope, 0.12f)).coerceIn(0f, 1f)
    }
    return 0.92f * (1 - 3 * s * (1 - s)) + bulge * 3 * s * (1 - s)
}

/** One side of a moon block, cut from bamboo root: a flat side with bare grain, or a round side in matte red paint. [mirror] is -1 for the right one, so the lamp stays in its place. */
fun moonBlock(size: IntSize, density: Float, flat: Boolean, mirror: Float): ImageBitmap {
    val n = hypot(hypot(0.45f, 0.60f), 0.75f)
    val lx = -0.45f * mirror / n; val ly = -0.60f / n; val lz = 0.75f / n
    val w = size.width / density; val h = size.height / density
    return paint(size, 1 / density, 1 / density) { x, y ->
        val v = (y / h).coerceIn(0f, 1f)
        val outer = crescentEdge(v, -0.32f, 0.06f); val inner = crescentEdge(v, 0.55f, 0.28f)
        val across = ((x / w - outer) / max(inner - outer, 0.001f)).coerceIn(0f, 1f) * 2 - 1
        val along = v * 2 - 1
        if (flat) {
            val grain = noise(across * 9 + 9 + noise(x / 40, y / 40) * 2, y / 34) * 0.6f + noise(across * 26 + 26, y / 12) * 0.4f
            val light = 0.94f + 0.10f * (across * lx + along * ly)
            val rim = smooth(5f, 3.6f, (1 - abs(across)) * (inner - outer) * w * 0.5f).let { if (it.isNaN()) 0f else it }
            val paint = 0.9f + 0.7f * max(0f, across * lx + along * ly)
            rgb(mix(mix(0.56f, 0.75f, grain) * light, 0.42f * paint, rim), mix(mix(0.37f, 0.55f, grain) * light, 0.07f * paint, rim), mix(mix(0.19f, 0.32f, grain) * light, 0.05f * paint, rim))
        } else {
            val bow = across * 0.96f; val nz = kotlin.math.sqrt(1 - bow * bow); val ny = -along * 0.55f
            val diffuse = max(0f, (bow * lx + ny * ly + nz * lz) / hypot(hypot(bow, ny), nz))
            val worn = smooth(0.55f, 0.85f, noise(x / 9, y / 26)) * (0.35f + 0.65f * across * across)
            // Matte paint: the light only makes the form, and nothing reflects.
            rgb(0.23f + 0.38f * diffuse + 0.10f * worn * diffuse, 0.035f + 0.10f * diffuse + 0.08f * worn * diffuse, 0.03f + 0.07f * diffuse + 0.04f * worn * diffuse)
        }
    }
}

private fun rgb(r: Float, g: Float, b: Float) = Color(r.coerceIn(0f, 1f), g.coerceIn(0f, 1f), b.coerceIn(0f, 1f)).toArgb()

// 开化纸

/** Fine paper, below the print. Its two sides are a little darker, where the light of the room falls off. */
@Composable
fun Modifier.paper(color: Color = ink.paper, shape: Shape = RectangleShape): Modifier {
    val stain = ink.stain.copy(alpha = 0.13f); val clear = stain.copy(alpha = 0f)
    return background(color, shape).background(Brush.horizontalGradient(0f to stain, 0.09f to clear, 0.91f to clear, 1f to stain), shape)
}

private var grain: Pair<Boolean, ShaderBrush>? = null

/** The paper itself, on top of the print: the lines of its mould, a few fibres, and small places without ink. The iPhone app's `Tools/make-paper.swift` draws the tile. */
@Composable
fun Modifier.worn(shape: Shape = RectangleShape): Modifier {
    val context = LocalContext.current
    val isDark = LocalConfiguration.current.isNightModeActive()
    val brush = remember(isDark) {
        grain?.takeIf { it.first == isDark }?.second ?: run {
            val tile = BitmapFactory.decodeResource(context.resources, R.drawable.paper_grain, BitmapFactory.Options().apply { inScaled = false }).asImageBitmap()
            val scale = context.resources.displayMetrics.density * 402 / tile.width
            ShaderBrush(ImageShader(tile, TileMode.Repeated, TileMode.Repeated).apply { setLocalMatrix(android.graphics.Matrix().apply { setScale(scale, scale) }) }).also { grain = isDark to it }
        }
    }
    return drawWithContent { drawContent(); drawOutline(shape.createOutline(size, layoutDirection, this), brush) }
}

private fun android.content.res.Configuration.isNightModeActive() =
    uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK == android.content.res.Configuration.UI_MODE_NIGHT_YES

/** A shadow with the measures of the design: [radius] is the blur, [y] is how far it falls. */
fun Modifier.falls(shape: Shape, alpha: Float, radius: Dp, y: Dp) = dropShadow(shape, Shadow(radius = radius, color = Color.Black, offset = DpOffset(0.dp, y), alpha = alpha))

/** Paper lies on the silk: a sharp shadow where they touch, and a soft one from the room. */
fun Modifier.liesOnBoard(shape: Shape = RectangleShape) = falls(shape, 0.32f, 26.dp, 10.dp).falls(shape, 0.35f, 2.dp, 0.5.dp)

/** A sheet torn off along its top edge. */
object TornSheet : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density) = Outline.Generic(Path().apply {
        val dp = density.density
        moveTo(0f, size.height)
        var x = 0f; var i = 0
        while (x < size.width) {
            val bite = (abs(sin(i * 12.9898) * 43758.5453) % 1).toFloat()
            lineTo(x, bite * 2.4f * dp)
            x += (4 + bite * 3) * dp; i++
        }
        lineTo(size.width, 2 * dp); lineTo(size.width, size.height); close()
    })
}

// Rules

/** A rectangle with its line inside [inset]. */
fun DrawScope.frame(color: Color, width: Dp, inset: Dp = 0.dp) {
    val w = width.toPx(); val i = inset.toPx() + w / 2
    drawRect(color, Offset(i, i), Size(size.width - i * 2, size.height - i * 2), style = Stroke(w))
}

/** 版框: the border of a page in a block-printed book, thick outside and thin inside. */
fun Modifier.pageFrame(color: Color) = drawBehind { frame(color, 1.5.dp); frame(color, 0.5.dp, 3.6.dp) }
/** From the outer edge of the thick line to the inner edge of the thin one. */
val FrameWidth = 4.1.dp

/** 文武线: the thick and the thin rule between two parts of a page. */
@Composable
fun PrintRule(modifier: Modifier = Modifier, color: Color = ink.rule) = Box(modifier.fillMaxWidth().height(3.6.dp).drawBehind {
    drawRect(color, size = Size(size.width, 1.3.dp.toPx()))
    drawRect(color, Offset(0f, 3.1.dp.toPx()), Size(size.width, 0.5.dp.toPx()))
})

/** 界行: the thin line between two columns or two rows. */
@Composable
fun ThinRule(modifier: Modifier = Modifier, upright: Boolean = false, alpha: Float = 1f) =
    Box((if (upright) modifier.width(0.6.dp).fillMaxHeight() else modifier.fillMaxWidth().height(0.6.dp)).background(ink.rule.copy(alpha = alpha)))
