package com.zqang.huangli.design

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import com.zqang.huangli.model.isChinese
import com.zqang.huangli.model.t
import androidx.compose.runtime.staticCompositionLocalOf
import kotlin.math.roundToInt

/** The words of a place: in red ink on a paper slip, or in pale ink on the silk. */
@Composable
fun SlipWords(zh: String, en: String, color: Color = ink.inkBlack) =
    Column(Modifier.padding(top = if (isChinese) 3.dp else 16.dp).widthIn(min = 34.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        if (isChinese) zh.forEach { Glyph(it, 19f, Face.Brush, color, pitch = 1.16f) }
        else Song(en, 16, color = color, printed = true, lines = 1)
    }

/** A strip of paper. The slip that goes back is cut to a point. */
class SlipShape(private val pointsBack: Boolean = false) : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density) = Outline.Generic(Path().apply {
        val d = density.density; val cut = 1.5f * d
        if (pointsBack) { moveTo(12 * d, size.height); lineTo(0f, size.height * 0.42f); lineTo(12 * d, 0f) }
        else { moveTo(0f, size.height); lineTo(0f, cut); lineTo(cut, 0f) }
        lineTo(size.width - cut, 0f); lineTo(size.width, cut); lineTo(size.width, size.height); close()
    })
}

@Composable
fun Modifier.slipFace(shape: Shape) = falls(shape, 0.4f, 7.dp, 1.dp).background(ink.paper, shape).worn(shape)

/** A slip on the upper rail. [spoken] is for TalkBack, when the word on the slip is not enough. */
@Composable
fun SlipButton(zh: String, en: String, pointsBack: Boolean = false, spoken: String = t(zh, en), onClick: () -> Unit) =
    Press(onClick, Modifier.clearAndSetSemanticsLabel(spoken, onClick)) { isPressed ->
        val up by animateDpAsState(if (isPressed) (-3).dp else 0.dp)
        Box(
            Modifier.offset { androidx.compose.ui.unit.IntOffset(0, up.roundToPx()) }.slipFace(SlipShape(pointsBack))
                .heightIn(min = 54.dp).widthIn(min = 46.dp).padding(start = if (pointsBack) 18.dp else 11.dp, end = 11.dp),
            Alignment.TopCenter,
        ) { SlipWords(zh, en) }
    }

/** One label and one action, in place of the words inside. */
fun Modifier.clearAndSetSemanticsLabel(label: String, action: () -> Unit) = clearAndSetSemantics {
    contentDescription = label
    role = androidx.compose.ui.semantics.Role.Button
    onClick { action(); true }
}
private var androidx.compose.ui.semantics.SemanticsPropertyReceiver.role: androidx.compose.ui.semantics.Role
    get() = error("write only")
    set(value) = set(androidx.compose.ui.semantics.SemanticsProperties.Role, value)
private fun androidx.compose.ui.semantics.SemanticsPropertyReceiver.onClick(action: () -> Boolean) =
    set(androidx.compose.ui.semantics.SemanticsActions.OnClick, androidx.compose.ui.semantics.AccessibilityAction(null, action))

/** A slip that comes up from behind the thread when it is useful. */
@Composable
fun RowScope.RisingSlip(isUp: Boolean, content: @Composable () -> Unit) = AnimatedVisibility(
    isUp, enter = slideInVertically(spring(0.7f, Spring.StiffnessMediumLow)) { it }, exit = slideOutVertically { it },
) { content() }

/** Opens the settings from any main screen. */
val LocalShowSettings = staticCompositionLocalOf { {} }

/** The top of every screen: its name on the title label of the book (题签), its slips, and the thread that holds the leaves. */
@Composable
fun Header(zh: String, en: String, back: (@Composable () -> Unit)? = null, slips: @Composable RowScope.() -> Unit = {}) = Box(Modifier.fillMaxWidth().statusBarsPadding()) {
    MaxType(1.5f) {
        Row(
            // A slip comes up from behind the thread, so nothing shows below it.
            Modifier.fillMaxWidth().padding(bottom = 14.dp).clipToBounds().padding(horizontal = 20.dp).padding(top = 8.dp).heightIn(min = 62.dp),
            Arrangement.spacedBy(8.dp), Alignment.Bottom,
        ) {
            back?.invoke()
            val frame = ink.inkBlack
            Box(Modifier.weight(1f)) { Column(
                Modifier.padding(bottom = 11.dp).falls(RectangleShape, 0.4f, 7.dp, 2.dp).background(ink.paper)
                    .drawBehind { frame(frame, 1.dp, 3.dp); frame(frame, 0.5.dp, 5.4.dp) }.worn()
                    .heightIn(min = 50.dp).padding(horizontal = 14.dp, vertical = if (isChinese) 9.dp else 5.dp)
                    .clearAndSetSemantics { contentDescription = t(zh, en); heading() },
                horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center,
            ) {
                Song(t(zh, en), if (isChinese) 25 else 19, if (isChinese) Face.Brush else Face.Black, color = frame, align = TextAlign.Center, lines = if (isChinese) 1 else 2, shrinks = 0.6f)
            } }
            slips()
            if (back == null) SlipButton("设置", "Settings", onClick = LocalShowSettings.current)
        }
    }
    Stitching(Modifier.align(Alignment.BottomCenter))
}

/** 线装: the edge of the cover, sewn with a double silk thread. The leaves come out from under it. */
@Composable
fun Stitching(modifier: Modifier = Modifier, height: Dp = 18.dp) {
    val thread = lerp(ink.straw, ink.stain, 0.12f)
    Canvas(modifier.fillMaxWidth().height(height).falls(RectangleShape, 0.5f, 5.dp, 2.dp).silk(ink.boardDeep, lerp(ink.boardDeep, Color.Black, 0.35f)).clearAndSetSemantics {}) {
        val y = size.height * 0.66f; val inset = 16.dp.toPx()
        val count = (size.width / 74.dp.toPx()).roundToInt().coerceAtLeast(2)
        val step = (size.width - inset * 2) / count
        val seam = Path().apply {
            for (i in 0..count) {
                val x = inset + i * step
                // Around the edge of the book at each hole, and along the seam from hole to hole.
                moveTo(x, -1.dp.toPx()); lineTo(x, y)
                if (i < count) lineTo(x + step, y)
            }
        }
        translate(0.5.dp.toPx(), 1.5.dp.toPx()) { drawPath(seam, Color.Black.copy(alpha = 0.45f), style = Stroke(2.6.dp.toPx())) }
        for (side in listOf(-0.9f, 0.9f)) translate(side.dp.toPx(), side.dp.toPx()) { drawPath(seam, thread, style = Stroke(1.dp.toPx(), cap = StrokeCap.Round)) }
    }
}

/** Leaves of paper on the silk of the cover. Every screen except the tear-off page uses it. */
@Composable
fun Board(
    zh: String, en: String, back: (@Composable () -> Unit)? = null, scroll: ScrollState = rememberScrollState(),
    slips: @Composable RowScope.() -> Unit = {}, foot: @Composable () -> Unit = {}, content: @Composable ColumnScope.() -> Unit,
) = Column(Modifier.fillMaxSize()) {
    Box(Modifier.weight(1f)) {
        HeaderAbove(header = { Header(zh, en, back, slips) }) {
            Column(Modifier.fillMaxSize().clipToBounds().verticalScroll(scroll).padding(horizontal = 16.dp).padding(top = 2.dp, bottom = 16.dp), Arrangement.spacedBy(18.dp), content = content)
        }
    }
    foot()
}

/** Puts [content] below the header, but 12 dp under its edge: the first sheet comes out from under the thread. */
@Composable
private fun HeaderAbove(header: @Composable () -> Unit, content: @Composable () -> Unit) =
    androidx.compose.ui.layout.Layout({ Box { content() }; Box { header() } }, Modifier.fillMaxSize()) { (body, head), limits ->
        val top = head.measure(limits.copy(minHeight = 0))
        val y = top.height - 12.dp.roundToPx()
        val rest = body.measure(limits.copy(minHeight = 0, maxHeight = (limits.maxHeight - y).coerceAtLeast(0)))
        layout(limits.maxWidth, limits.maxHeight) { rest.place(0, y); top.place(0, 0) }
    }

/** A leaf of an old book, with its printed border. The upper margin is the larger one, as printers made it. */
@Composable
fun Sheet(gap: Dp = 14.dp, paper: Color = ink.paper, rule: Color = ink.rule, color: Color = ink.inkBlack, modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) = Column(
    modifier.fillMaxWidth().liesOnBoard(TornSheet).paper(paper, TornSheet).worn(TornSheet).drawBehind {
        val l = 11.dp.toPx(); val t = 25.dp.toPx(); val b = 14.dp.toPx()
        drawContext.canvas.save(); drawContext.canvas.translate(l, t)
        val inner = Size(size.width - l * 2, size.height - t - b)
        for ((w, i) in listOf(1.5.dp to 0.dp, 0.5.dp to 3.6.dp)) {
            val o = i.toPx() + w.toPx() / 2
            drawRect(rule, Offset(o, o), Size(inner.width - o * 2, inner.height - o * 2), style = Stroke(w.toPx()))
        }
        drawContext.canvas.restore()
    }.padding(start = 28.dp, end = 28.dp, top = 46.dp, bottom = 36.dp),
    Arrangement.spacedBy(gap),
) { Inked(color) { content() } }

/** Something that does not come out from under the thread starts below it. */
val BelowRail = Modifier.padding(top = 28.dp)

/** A narrow first column with its content beside it. With very large text the two stack, so no word breaks in the narrow column. */
@Composable
fun ColumnRow(name: String, width: Dp, size: Int = 16, face: Face = Face.Regular, color: Color = Color.Unspecified, content: @Composable () -> Unit) {
    val group = Modifier.semantics(mergeDescendants = true) {}
    if (isLargeType) Column(group, Arrangement.spacedBy(2.dp)) { Song(name, size, face, color = color); content() }
    else Row(group.fillMaxWidth(), Arrangement.spacedBy(12.dp)) {
        Song(name, size, face, Modifier.widthIn(min = width, max = width).alignByBaseline(), color)
        Box(Modifier.weight(1f).alignByBaseline()) { content() }
    }
}
