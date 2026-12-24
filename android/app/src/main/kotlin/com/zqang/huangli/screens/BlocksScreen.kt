package com.zqang.huangli.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.keyframes
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.dropShadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageShader
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.ShaderBrush
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.LabelButton
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.Sound
import com.zqang.huangli.design.moonBlock
import com.zqang.huangli.design.reducesMotion
import com.zqang.huangli.design.thud
import com.zqang.huangli.design.tick
import com.zqang.huangli.model.*
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.random.Random

/** 掷筊: two crescent blocks, each with a flat side and a round side. */
@Composable
fun BlocksScreen(back: () -> Unit) {
    val angles = remember { listOf(Animatable(0f), Animatable(180f)) }
    val height = remember { Animatable(0f) }
    val spread = remember { Animatable(0f) }
    var flats by remember { mutableStateOf<Int?>(null) }
    var isFlying by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val view = LocalView.current
    val reduce = reducesMotion(LocalContext.current)

    fun toss() {
        if (isFlying) return
        val flat = List(2) { Random.nextBoolean() }
        isFlying = true
        view.tick()
        scope.launch {
            coroutineScope {
                for (i in 0..1) launch {
                    val turns = if (reduce) 0 else Random.nextInt(3, 6) * 360
                    val target = floor(angles[i].value / 360) * 360 + turns + (if (flat[i]) 0 else 180) + 360
                    angles[i].animateTo(target, tween(850, easing = CubicBezierEasing(0.2f, 0.6f, 0.5f, 1f)))
                    angles[i].snapTo(target % 360)
                }
                launch { height.animateTo(0f, keyframes { durationMillis = 1040; 190f at 400 using CubicBezierEasing(0.5f, 0f, 0.9f, 0.6f); 0f at 800 using CubicBezierEasing(0.1f, 0.5f, 0.5f, 1f); 20f at 910; 0f at 1040 }) }
                launch { spread.animateTo(0f, keyframes { durationMillis = 1100; 18f at 500; 0f at 1100 }) }
                launch { delay(if (reduce) 0 else 800); Sound.blocks(); view.thud() } // when the blocks touch the table
            }
            flats = flat.count { it }
            isFlying = false
        }
    }

    val (name, meaning) = when (flats) {
        null -> t("心里想好一件事", "Think of one question") to t("说出姓名和要问的事，然后掷。", "The answer is yes or no. Say your name, ask, then throw.")
        1 -> t("圣杯", "Yes") to t("一平一凸。所问可行。", "One flat, one round. The answer is yes.")
        2 -> t("笑杯", "Ask again") to t("两平面朝上。问得不清楚，想好再问。", "Both flat sides up. The question is not clear.")
        else -> t("阴杯", "No") to t("两凸面朝上。所问不宜。", "Both round sides up. The answer is no.")
    }

    Board("掷筊", "Moon blocks", { BackTo(Screen.More, back) }) {
        Sheet(24.dp) {
            Row(Modifier.fillMaxWidth().padding(top = 150.dp).clearAndSetSemantics {}, Arrangement.spacedBy(34.dp, Alignment.CenterHorizontally)) {
                for (i in 0..1) MoonBlock({ angles[i].value }, { height.value }, { spread.value * if (i == 0) -1 else 1 }, i == 1)
            }
            val seen by animateFloatAsState(if (isFlying) 0f else 1f, tween(200))
            Column(Modifier.fillMaxWidth().heightIn(min = 100.dp).graphicsLayer { alpha = seen }.semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite }, Arrangement.spacedBy(6.dp), Alignment.CenterHorizontally) {
                Song(name, 29, Face.Brush, align = TextAlign.Center)
                Song(meaning, 17, Face.Regular, align = TextAlign.Center)
            }
            LabelButton(t("掷", "Throw"), !isFlying, ::toss)
        }
    }
}

/** Shows the flat side near 0° and the round side near 180°. */
@Composable
private fun MoonBlock(degrees: () -> Float, height: () -> Float, side: () -> Float, isMirrored: Boolean) {
    val density = LocalDensity.current.density
    val shape = remember(isMirrored) { Crescent(isMirrored) }
    val faces = remember(density, isMirrored) {
        val size = IntSize((96 * density).toInt(), (178 * density).toInt())
        listOf(true, false).map { flat -> ShaderBrush(ImageShader(moonBlock(size, density, flat, if (isMirrored) -1f else 1f))) }
    }
    Box(Modifier.size(96.dp, 178.dp)) {
        // The shadow stays on the paper, and it gets softer when the block is higher.
        Box(Modifier.fillMaxSize().graphicsLayer { scaleY = abs(cos(degrees() * PI.toFloat() / 180)).coerceAtLeast(0.08f); translationX = side() * density }.dropShadow(shape) {
            val h = height()
            radius = (10 + h / 5) * density; offset = Offset(3 * density, 7 * density); color = Color.Black; alpha = 0.42f - h / 700
        })
        Canvas(Modifier.fillMaxSize().graphicsLayer {
            translationY = -height() * density; translationX = side() * density; rotationZ = side() * 1.4f; rotationX = degrees(); cameraDistance = 14f
        }) {
            val outline = shape.createOutline(size, layoutDirection, this)
            val face = faces[if (cos(degrees() * PI.toFloat() / 180) >= 0) 0 else 1]
            // The picture is for the left block. The right one is its mirror.
            if (isMirrored) drawContext.canvas.run { save(); translate(size.width, 0f); scale(-1f, 1f); drawOutline(Left.createOutline(size, layoutDirection, this@Canvas), face); restore() }
            else drawOutline(outline, face)
        }
    }
}

private val Left = Crescent(false)

private class Crescent(private val isMirrored: Boolean) : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density): Outline {
        val w = size.width; val h = size.height
        fun x(f: Float) = if (isMirrored) w - w * f else w * f
        return Outline.Generic(Path().apply {
            moveTo(x(0.92f), 0f)
            cubicTo(x(-0.32f), h * 0.06f, x(-0.32f), h * 0.94f, x(0.92f), h)
            cubicTo(x(0.55f), h * 0.72f, x(0.55f), h * 0.28f, x(0.92f), 0f)
            close()
        })
    }
}
