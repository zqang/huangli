package com.zqang.huangli.design

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.interaction.DragInteraction
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.setProgress
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.Velocity
import androidx.compose.ui.unit.dp
import com.zqang.huangli.model.Day
import com.zqang.huangli.model.Month
import com.zqang.huangli.model.isChinese
import com.zqang.huangli.model.sayPillar
import com.zqang.huangli.model.t
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

// One rule for each control, so that the whole app reads as one almanac:
// a roller picks a number, a brush circle picks a word or a date, a stamp turns something on.

// Roller

private val Row = 46.dp
private val Window = 104.dp

/** The roll keeps what is left of a flick, so the page behind it stays where it is. */
private object KeepsScroll : NestedScrollConnection {
    override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource) = available
    override suspend fun onPostFling(consumed: Velocity, available: Velocity) = available
}

private fun DrawScope.windowFrame(color: Color) { frame(color, 1.2.dp); frame(color, 0.5.dp, 3.dp) }

/** Numbers on a paper roll behind a window, as on an old desk calendar. */
@Composable
fun Roller(name: String, values: IntRange, value: Int, onChange: (Int) -> Unit, modifier: Modifier = Modifier, size: Int = 29, face: Face = Face.Bold, text: (Int) -> String = { "$it" }) {
    val list = rememberLazyListState((value - values.first).coerceAtLeast(0))
    val view = LocalView.current
    val rowPx = with(LocalDensity.current) { Row.toPx() }
    val middle = { list.firstVisibleItemIndex + if (list.firstVisibleItemScrollOffset > rowPx / 2) 1 else 0 }
    val first by rememberUpdatedState(values.first)
    val change by rememberUpdatedState(onChange)
    val now by rememberUpdatedState(value)
    // A finger moves the roll, or the roll still runs from it. The page can move the roll too, and that must not change the value.
    var byHand by remember { mutableStateOf(false) }
    LaunchedEffect(list) { list.interactionSource.interactions.collect { if (it is DragInteraction.Start) byHand = true } }
    LaunchedEffect(list) {
        snapshotFlow { if (byHand && list.isScrollInProgress) middle() else null }.collect { i -> if (i != null && first + i != now) { view.tick(); change(first + i) } }
    }
    LaunchedEffect(value, values.first, list.isScrollInProgress) {
        if (!list.isScrollInProgress) { byHand = false; if (middle() != value - values.first) list.scrollToItem((value - values.first).coerceAtLeast(0)) }
    }
    val edge = ink.stain; val line = ink.inkBlack
    Box(
        modifier.height(Window).fillMaxWidth().paper().drawWithContent {
            drawContent()
            // The roll curves away from the window at the top and at the bottom.
            drawRect(Brush.verticalGradient(0f to edge.copy(alpha = 0.42f), 0.34f to edge.copy(alpha = 0f), 0.66f to edge.copy(alpha = 0f), 1f to edge.copy(alpha = 0.34f)))
            windowFrame(line)
        }.clearAndSetSemantics {
            contentDescription = name
            stateDescription = text(value)
            progressBarRangeInfo = ProgressBarRangeInfo(value.toFloat(), values.first.toFloat()..values.last.toFloat(), (values.last - values.first - 1).coerceAtLeast(0))
            setProgress { target ->
                val next = target.roundToInt().coerceIn(values)
                (next != value).also { if (it) onChange(next) }
            }
        }
    ) {
        LazyColumn(Modifier.fillMaxSize().clipToBounds().nestedScroll(KeepsScroll), list, PaddingValues(vertical = (Window - Row) / 2), flingBehavior = rememberSnapFlingBehavior(list), overscrollEffect = null) {
            items(values.last - values.first + 1) { i ->
                Box(
                    Modifier.fillMaxWidth().height(Row).graphicsLayer {
                        val away = (i - list.firstVisibleItemIndex) - list.firstVisibleItemScrollOffset / rowPx
                        rotationX = (away * -42).coerceIn(-80f, 80f)
                        cameraDistance = 12f
                        alpha = 1 - (abs(away) * 0.6f).coerceAtMost(0.65f)
                    }.padding(horizontal = 5.dp),
                    Alignment.Center,
                ) { Song(text(values.first + i), size, face, color = line, printed = true, shrinks = 0.5f, align = TextAlign.Center) }
            }
        }
    }
}

/** A roller with its name above it and its pillar of the birth chart below it. */
@Composable
fun RowScope.NamedRoller(name: String, values: IntRange, value: Int, onChange: (Int) -> Unit, weight: Float = 1f, under: String? = null, isShut: Boolean = false, text: (Int) -> String = { "$it" }) =
    Column(Modifier.weight(weight), Arrangement.spacedBy(6.dp), Alignment.CenterHorizontally) {
        MaxType(1.2f) { Song(name, 15, modifier = Modifier.clearAndSetSemantics {}, shrinks = 0.7f) }
        val shut by animateFloatAsState(if (isShut) 1f else 0f, tween(300))
        Box(Modifier.height(Window)) {
            Roller(name, values, value, onChange, if (isShut) Modifier.clearAndSetSemantics {} else Modifier, text = text)
            // A slip of the same red paper covers the window when the time is not known.
            val cover = lerp(ink.redPaper, Color.Black, 0.32f); val line = ink.inkBlack
            if (shut > 0f) Press({}, Modifier.fillMaxSize().graphicsLayer { scaleY = shut; transformOrigin = TransformOrigin(0.5f, 0f) }.background(cover).drawBehind { windowFrame(line) }.clearAndSetSemantics {}, align = Alignment.Center) {
                Song("?", 29, color = LocalInk.current.copy(alpha = 0.6f), printed = true)
            }
        }
        // Two characters, or the two words of "Fire Horse", one above the other.
        if (under != null) {
            if (isChinese) Vertical(under, 29f, Face.Black)
            else Column(Modifier.clearAndSetSemantics { contentDescription = sayPillar(under) }, horizontalAlignment = Alignment.CenterHorizontally) {
                for (word in sayPillar(under).split(" ")) Song(word, 15, Face.Black, shrinks = 0.7f)
            }
        }
    }

/** Year, month and day. The rollers only hold dates that exist inside the range. */
@Composable
fun RowScope.DateRollers(day: Day, onChange: (Day) -> Unit, first: Day = Day.first, last: Day = Day.last, under: List<String> = emptyList()) {
    // The day of the month that the user chose. It comes back after a roll past a shorter month.
    var wanted by remember { mutableStateOf<Int?>(null) }
    val y = day.year; val m = day.month; val d = day.day
    val months = (if (y == first.year) first.month else 1)..(if (y == last.year) last.month else 12)
    val days = (if (Month(day) == Month(first)) first.day else 1)..(if (Month(day) == Month(last)) last.day else Month(day).length)
    NamedRoller(t("年", "Year"), first.year..last.year, y, { onChange(Day.nearest(it, m, wanted ?: d, first, last)) }, 1.5f, under.getOrNull(0))
    NamedRoller(t("月", "Month"), months, m, { onChange(Day.nearest(y, it, wanted ?: d, first, last)) }, under = under.getOrNull(1))
    NamedRoller(t("日", "Day"), days, d, { wanted = it; onChange(Day.nearest(y, m, it, first, last)) }, under = under.getOrNull(2))
}

// Red card

/** 红绫: red silk with a thin border, for wedding cards and for 庚帖. */
@Composable
fun Modifier.redSilk(): Modifier {
    val line = ink.straw.copy(alpha = 0.75f)
    return silk(ink.redPaper, lerp(ink.redPaper, Color.Black, 0.34f)).drawBehind { frame(line, 1.5.dp, 10.dp); frame(line, 0.5.dp, 13.6.dp) }
}

@Composable
fun RedCard(gap: Dp = 12.dp, modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) =
    Column(modifier.fillMaxWidth().liesOnBoard().redSilk().padding(28.dp), Arrangement.spacedBy(gap)) { Inked(ink.straw) { content() } }

/** The one main action of a page: a block of solid ink with the words cut out of it. */
@Composable
fun LabelButton(text: String, enabled: Boolean = true, onClick: () -> Unit) = Press(onClick, Modifier.fillMaxWidth(), enabled) { isPressed ->
    val line = ink.paper.copy(alpha = 0.6f)
    Box(
        Modifier.graphicsLayer { translationY = if (isPressed) 1.5.dp.toPx() else 0f }
            .then(if (isPressed) Modifier else Modifier.falls(RectangleShape, 0.35f, 10.dp, 3.dp))
            .background(ink.inkBlack).drawBehind { frame(line, 0.6.dp, 4.dp) }.fillMaxWidth().heightIn(min = 54.dp).padding(horizontal = 12.dp),
        Alignment.Center,
    ) { Song(text, 21, if (isChinese) Face.Brush else Face.Black, color = ink.paper, align = TextAlign.Center) }
}

// Brush circle

/** A circle drawn by hand with a brush, as people mark a good date on the almanac. The stroke starts wet and ends dry. */
fun DrawScope.brushCircle(color: Color, drawn: Float = 1f, inset: Dp = 0.dp) {
    val steps = (64 * drawn).toInt()
    if (steps <= 1) return
    val w = size.width - inset.toPx() * 2; val h = size.height - inset.toPx() * 2
    val thick = (1.6f.dp.toPx() + min(w, h) * 0.03f)
    fun point(i: Int, side: Int): Offset {
        val t = i / 64f
        val angle = -2.3f + t * 2 * PI.toFloat() * 1.08f
        val drift = 0.90f + 0.09f * t + 0.02f * sin(angle * 2)
        val half = side * thick * (0.3f + 0.7f * sin(PI.toFloat() * (0.12f + t * 0.82f))) / 2
        return Offset(center.x + cos(angle) * (w / 2 * drift + half), center.y + sin(angle) * (h / 2 * drift + half))
    }
    drawPath(Path().apply {
        for (i in 0..steps) point(i, 1).let { if (i == 0) moveTo(it.x, it.y) else lineTo(it.x, it.y) }
        for (i in steps downTo 0) point(i, -1).let { lineTo(it.x, it.y) }
        close()
    }, color)
}

class Option<T>(val value: T, val zh: String, val en: String)

/** One of several printed words. The brush circle marks the choice. */
@Composable
fun <T> Choice(options: List<Option<T>>, selection: T, onSelect: (T) -> Unit, modifier: Modifier = Modifier, brush: Color = ink.inkRed, cell: Dp = if (isChinese) 76.dp else 92.dp) = BoxWithConstraints(modifier) {
    val view = LocalView.current
    val columns = ((maxWidth + 4.dp) / (cell * LocalDensity.current.fontScale + 4.dp)).toInt().coerceIn(1, options.size)
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        for (row in options.chunked(columns)) Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            for (option in row) {
                val isOn = option.value == selection
                val drawn by animateFloatAsState(if (isOn) 1f else 0f, if (isOn) tween(380) else tween(0))
                Press({ if (!isOn) { view.tick(); onSelect(option.value) } }, Modifier.weight(1f).semantics(mergeDescendants = true) { selected = isOn }, role = Role.RadioButton) {
                    Column(
                        Modifier.fillMaxWidth().heightIn(min = 54.dp).drawWithContent { drawContent(); brushCircle(brush, drawn) }.padding(horizontal = 8.dp, vertical = if (isLargeType) 18.dp else 2.dp),
                        Arrangement.Center, Alignment.CenterHorizontally,
                    ) {
                        Song(t(option.zh, option.en), if (isChinese) 19 else 16, if (isChinese) Face.Black else Face.Bold, align = TextAlign.Center)
                    }
                }
            }
            repeat(columns - row.size) { Spacer(Modifier.weight(1f)) }
        }
    }
}

// Stamp

/** A seal that comes down on the paper. */
@Composable
fun Stamped(isDown: Boolean, tilt: Float, modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    val down by animateFloatAsState(if (isDown) 1f else 0f, spring(0.82f, 700f))
    Box(modifier.graphicsLayer {
        val scale = 2.1f - 1.1f * down
        scaleX = scale; scaleY = scale; alpha = down.coerceIn(0f, 1f); rotationZ = tilt * (3 - 2 * down)
    }) { content() }
}

/** On is a stamp in the box. Off is the empty box. */
@Composable
fun StampToggle(text: String, mark: String, isOn: Boolean, onChange: (Boolean) -> Unit, color: Color = ink.sealRed, paper: Color = ink.sealText) {
    val view = LocalView.current
    Row(
        Modifier.fillMaxWidth().heightIn(min = 50.dp).toggleable(isOn, null, null, role = Role.Switch) { if (it) { view.thud(); Sound.stamp() } else view.tick(); onChange(it) },
        Arrangement.spacedBy(14.dp), Alignment.CenterVertically,
    ) {
        Song(text, 17, Face.Regular, Modifier.weight(1f))
        Box(Modifier.size(40.dp).drawBehind {
            if (!isOn) drawRoundRect(color.copy(alpha = 0.75f), Offset(0.6.dp.toPx(), 0.6.dp.toPx()), Size(size.width - 1.2.dp.toPx(), size.height - 1.2.dp.toPx()), CornerRadius(5.dp.toPx()),
                Stroke(1.2.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 3.dp.toPx()))))
        }.clearAndSetSemantics {}) { Stamped(isOn, -5f) { Seal(mark, 40f, color, paper) } }
    }
}

/** Paper that hangs swings from its upper edge under a finger. */
@Composable
fun HangingPress(onClick: () -> Unit, modifier: Modifier = Modifier, content: @Composable () -> Unit) = Press(onClick, modifier.semantics(mergeDescendants = true) {}) { isPressed ->
    val swing by animateFloatAsState(if (isPressed) 14f else 0f, spring(0.65f, 440f))
    Box(Modifier.graphicsLayer { rotationX = -swing; transformOrigin = TransformOrigin(0.5f, 0f); cameraDistance = 14f }) { content() }
}
