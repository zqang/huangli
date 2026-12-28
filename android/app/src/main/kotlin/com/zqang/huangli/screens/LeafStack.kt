package com.zqang.huangli.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.EaseIn
import androidx.compose.animation.core.EaseOut
import androidx.compose.animation.core.VectorConverter
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.util.VelocityTracker
import androidx.compose.ui.input.pointer.util.addPointerInputChange
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Sound
import com.zqang.huangli.design.curl
import com.zqang.huangli.design.falls
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.liesOnBoard
import com.zqang.huangli.design.reducesMotion
import com.zqang.huangli.design.thud
import com.zqang.huangli.design.tick
import com.zqang.huangli.design.worn
import com.zqang.huangli.model.*
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/** The pad. Pull a leaf up to tear it off, pull down to put yesterday back, tap to turn the leaf over. */
@Composable
fun LeafStack(day: Day, store: Store, onDay: (Day) -> Unit, modifier: Modifier = Modifier) {
    val view = LocalView.current
    val dp = LocalDensity.current.density
    val reduce = reducesMotion(LocalContext.current)
    val scope = rememberCoroutineScope()
    /** The corner stays a little lifted, to show that the page can be torn. */
    val rest = remember(dp) { Offset(-40 * dp, -34 * dp) }

    val pull = remember { Animatable(rest, Offset.VectorConverter) }
    val slip = remember { Animatable(Offset.Zero, Offset.VectorConverter) }
    val spin = remember { Animatable(0f) }
    val comeback = remember { Animatable(0f) }
    var isComingBack by remember { mutableStateOf(false) }
    var rippedAt by remember { mutableStateOf<Offset?>(null) }
    var isTurned by remember { mutableStateOf(false) }
    var isBusy by remember { mutableStateOf(false) }
    val turn by androidx.compose.animation.core.animateFloatAsState(if (isTurned) 180f else 0f, spring(0.88f, 110f))
    var size by remember { mutableStateOf(androidx.compose.ui.unit.IntSize.Zero) }
    LaunchedEffect(day) { isTurned = false }
    // `day` changes while a gesture waits, so the gesture reads the newest one.
    val current by androidx.compose.runtime.rememberUpdatedState(day)

    fun ripDistance() = max(180 * dp, size.height * 0.42f)

    fun turnOver() { if (!isBusy) { view.tick(); isTurned = !isTurned } }

    suspend fun settle() { pull.animateTo(rest, spring(0.75f, 195f)) }

    /** The torn leaf drops off the wall, and the next one is on top. */
    suspend fun fall(speed: Offset) {
        isBusy = true
        if (!reduce) coroutineScope {
            val drop = tween<Offset>(420, easing = EaseIn)
            launch { slip.animateTo(slip.value + Offset((speed.x * 0.15f).coerceIn(-160 * dp, 160 * dp), size.height * 1.7f), drop) }
            launch { spin.animateTo(spin.value + if (speed.x < 0) -22 else 22, tween(420, easing = EaseIn)) }
        }
        onDay(current + 1)
        rippedAt = null
        slip.snapTo(Offset.Zero); spin.snapTo(0f); pull.snapTo(if (reduce) rest else Offset(-1f, -1f))
        isBusy = false
        settle()
    }

    /** Tears without a finger: for a quick flick and for TalkBack. */
    fun tearOff() {
        if (isBusy || current >= Day.last) return
        isBusy = true
        scope.launch {
            Sound.tear(); view.thud()
            if (!reduce) pull.animateTo(Offset(-size.width * 0.35f, -ripDistance()), tween(200, easing = EaseOut))
            rippedAt = Offset.Zero
            fall(Offset(-200 * dp, -200 * dp))
        }
    }

    fun finishComeback(commits: Boolean) {
        isBusy = true
        scope.launch {
            comeback.animateTo(if (commits) 1f else 0f, tween(if (reduce) 0 else if (commits) 500 else 250, easing = EaseOut))
            if (commits) onDay(current - 1)
            isComingBack = false
            isBusy = false
        }
    }

    fun putBack() {
        if (isBusy || current <= Day.first) return
        scope.launch { comeback.snapTo(0f); isComingBack = true; finishComeback(true) }
    }

    val drag = Modifier.pointerInput(isTurned) {
        if (isTurned) return@pointerInput
        var move = Offset.Zero
        var isLive = false
        val speed = VelocityTracker()
        fun end() {
            if (!isLive) return
            isLive = false
            val v = speed.calculateVelocity().let { Offset(it.x, it.y) }
            val aim = move + v * 0.25f
            if (isComingBack) finishComeback(comeback.value > 0.3f || aim.y > size.height * 0.5f)
            else if (rippedAt != null) scope.launch { fall(v) }
            else if (Offset(min(0f, aim.x), min(0f, aim.y)).getDistance() > ripDistance()) tearOff()
            else scope.launch { settle() }
        }
        detectDragGestures(
            onDragStart = { move = Offset.Zero; isLive = !isBusy; speed.resetTracking() }, onDragEnd = ::end, onDragCancel = ::end,
        ) { change, amount ->
            if (!isLive) return@detectDragGestures
            change.consume()
            speed.addPointerInputChange(change)
            move += amount
            val torn = rippedAt
            scope.launch {
                if (isComingBack || (torn == null && pull.value == rest && move.y > abs(move.x))) {
                    if (current > Day.first) { comeback.snapTo((move.y / (size.height * 0.6f)).coerceIn(0f, 1f)); isComingBack = true }
                } else if (torn != null) {
                    slip.snapTo(move - torn); spin.snapTo((move.x - torn.x) / 24 / dp)
                } else if (current < Day.last) {
                    pull.snapTo(Offset(min(-14 * dp, rest.x + move.x), min(-14 * dp, rest.y + move.y)))
                    if (pull.value.getDistance() > ripDistance()) { rippedAt = move; Sound.tear(); view.thud() }
                }
            }
        }
    }.pointerInput(isTurned) { if (!isTurned) detectTapGestures { turnOver() } }

    val back = ink.paperBack
    val spoken = spokenLeaf(day, store)
    Box(modifier.then(drag).onSizeChanged { size = it }.graphicsLayer()) {
        PadEdges(day)
        if (day < Day.last) Box(Modifier.clearAndSetSemantics {}) { LeafFront(day + 1, store) }
        if (rippedAt != null) Box(Modifier.fillMaxSize().worn())
        if (turn < 90) Box(
            Modifier.graphicsLayer {
                translationX = slip.value.x; translationY = slip.value.y; rotationZ = spin.value; transformOrigin = TransformOrigin(0.5f, 0f)
            }.graphicsLayer { rotationY = turn; cameraDistance = 16f }
                .then(if (rippedAt != null) Modifier.worn() else Modifier)
                .curl(back) { pull.value }
                .clearAndSetSemantics {
                    contentDescription = spoken
                    role = Role.Button
                    onClick(t("看背面", "Turn to the back")) { turnOver(); true }
                    customActions = listOf(CustomAccessibilityAction(t("下一天", "Next day")) { tearOff(); true }, CustomAccessibilityAction(t("前一天", "Previous day")) { putBack(); true })
                }
        ) { LeafFront(day, store) }
        else Box(Modifier.graphicsLayer { rotationY = turn - 180; cameraDistance = 16f }) { LeafBack(day, store, ::turnOver) }
        if (isComingBack) Box(Modifier.clearAndSetSemantics {}.curl(back) {
            // 0 is rolled up past the top of the pad, 1 is back in place.
            val away = Offset(-size.width * 0.5f, -size.height * 2.3f)
            away + (rest - away) * comeback.value
        }) { LeafFront(day - 1, store) }
        // The wear of the paper lies still on top of the pad, so the curl does not draw it again for each frame.
        // A torn leaf takes its own wear with it, and then this layer is under it.
        if (rippedAt == null) Box(Modifier.fillMaxSize().worn())
    }
}



/** The front of a leaf in one sentence, for TalkBack. The back has every fact. */
private fun spokenLeaf(day: Day, store: Store): String {
    val a = Almanac.of(day)
    return listOf(day.spoken, a.lunarDate, notesOf(a, store.regions).joinToString(), t("宜：", "Good for: ") + a.yi.joinToString(transform = ::say), t("忌：", "Avoid: ") + a.ji.joinToString(transform = ::say),
        if (isChinese) "吉时：" + a.hours.filter { it.isLucky }.joinToString { "${it.zhi} ${it.range}" } else "Lucky hours: ${a.luckyTimes}").joinToString(". ")
}

/** The edges of the leaves below. The pad gets thinner as the year goes by. */
@Composable
private fun PadEdges(day: Day) {
    val left = Day(day.year, 12, 31) - day
    val layers = ceil(left / 365.0 * 7).toInt().coerceAtLeast(1)
    Box(Modifier.fillMaxSize().liesOnBoard().background(ink.paperBack)) {
        for (i in layers - 1 downTo 0) Box(
            Modifier.fillMaxSize().offset(y = ((i + 1) * 2).dp).falls(RectangleShape, 0.22f, 1.dp, 0.5.dp).background(if (i % 2 == 0) ink.paperBack else ink.paper)
        )
    }
}
