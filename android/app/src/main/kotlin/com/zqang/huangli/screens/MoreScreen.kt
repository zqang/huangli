package com.zqang.huangli.screens

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import com.zqang.huangli.design.BelowRail
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.clearAndSetSemanticsLabel
import com.zqang.huangli.design.falls
import com.zqang.huangli.design.frame
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.isLargeType
import com.zqang.huangli.design.liesOnBoard
import com.zqang.huangli.design.wood
import com.zqang.huangli.design.worn
import com.zqang.huangli.model.*

/** [x] and [y] say where the drawer is in the cabinet, because its page grows from there. */
enum class Tool(val x: Float, val y: Float) { PickDay(0.5f, 0.3f), Terms(0.27f, 0.6f), Birthday(0.73f, 0.6f), Blocks(0.5f, 0.88f) }

/** 百宝箱: a cabinet of 紫檀 with one drawer for each tool, and a paper label on each drawer. */
@Composable
fun MoreScreen(today: Day, store: Store, tool: Tool?, onTool: (Tool?) -> Unit, open: (Day) -> Unit) = AnimatedContent(
    tool,
    transitionSpec = {
        val place = (targetState ?: initialState)?.let { TransformOrigin(it.x, it.y) } ?: TransformOrigin.Center
        if (targetState != null) (scaleIn(tween(360), 0.3f, place) + fadeIn(tween(200))) togetherWith fadeOut(tween(200))
        else fadeIn(tween(260)) togetherWith (scaleOut(tween(300), 0.3f, place) + fadeOut(tween(240, 60)))
    },
) { shown ->
    val back = { onTool(null) }
    when (shown) {
        null -> Cabinet(today) { onTool(it) }
        Tool.PickDay -> PickDayScreen(today, store, open, back)
        Tool.Terms -> TermsScreen(today, open, back)
        Tool.Birthday -> ConvertScreen(today, store, open, back)
        Tool.Blocks -> BlocksScreen(back)
    }
}

@Composable
private fun Cabinet(today: Day, open: (Tool) -> Unit) = Board("百宝箱", "More") {
    Column(BelowRail.fillMaxWidth().liesOnBoard().wood(ink.woodDeep, Color.Black).padding(9.dp), Arrangement.spacedBy(3.dp)) {
        val pickDay: @Composable (Modifier, Boolean) -> Unit = { m, fills -> Drawer(m, "择吉日", "Lucky days", t("嫁娶、搬家、开业、出行", "For a wedding, a move, an opening or a trip"), fills) { open(Tool.PickDay) } }
        val terms: @Composable (Modifier, Boolean) -> Unit = { m, fills -> Drawer(m, "节气", "Terms and festivals", Almanac.of(today).nextTerm, fills) { open(Tool.Terms) } }
        val birthday: @Composable (Modifier, Boolean) -> Unit = { m, fills -> Drawer(m, "农历生日", "Lunar birthday", t("每年的公历日期", "A lunar date in each solar year"), fills) { open(Tool.Birthday) } }
        val blocks: @Composable (Modifier, Boolean) -> Unit = { m, fills -> Drawer(m, "掷筊", "Moon blocks", t("想好一件事，再掷", "Ask one question, then throw"), fills) { open(Tool.Blocks) } }
        pickDay(Modifier.fillMaxWidth(), false)
        TwoDrawers(terms, birthday)
        blocks(Modifier.fillMaxWidth(), false)
    }
}

/** Two drawers side by side with one height. With very large text they stand one above the other. */
@Composable
private fun TwoDrawers(a: @Composable (Modifier, Boolean) -> Unit, b: @Composable (Modifier, Boolean) -> Unit) {
    if (isLargeType) { a(Modifier.fillMaxWidth(), false); b(Modifier.fillMaxWidth(), false) }
    else Row(Modifier.fillMaxWidth().height(IntrinsicSize.Max), Arrangement.spacedBy(3.dp)) { val m = Modifier.weight(1f).fillMaxHeight(); a(m, true); b(m, true) }
}

/** The front of a drawer with a handle below its label. A press pulls the drawer out and lifts the ring. */
@Composable
private fun Drawer(modifier: Modifier, zh: String, en: String, detail: String, fills: Boolean, open: () -> Unit) = Press(open, modifier.clearAndSetSemanticsLabel("${t(zh, en)}, $detail", open)) { isPressed ->
    val pulled by animateFloatAsState(if (isPressed) 1f else 0f, spring(0.7f, 600f))
    val line = ink.inkBlack
    Column(
        Modifier.zIndex(pulled).graphicsLayer { scaleX = 1 + 0.03f * pulled; scaleY = scaleX }.falls(RectangleShape, 0.5f, 3.dp, 1.dp).wood(ink.wood, ink.woodDeep).drawBehind {
            // The edges of the board catch the light above and lose it below.
            val w = 0.8.dp.toPx()
            drawRect(Brush.verticalGradient(listOf(Color.White.copy(alpha = 0.16f), Color.White.copy(alpha = 0.03f), Color.Black.copy(alpha = 0.5f))), Offset(w / 2, w / 2), Size(size.width - w, size.height - w), style = Stroke(w))
        }.fillMaxWidth().then(if (fills) Modifier.fillMaxHeight() else Modifier).padding(start = 16.dp, end = 16.dp, top = 18.dp, bottom = 13.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Column(
            (if (fills) Modifier.weight(1f) else Modifier).fillMaxWidth().falls(RectangleShape, 0.5f, 4.dp, 1.dp).background(ink.paper).drawBehind { frame(line, 0.6.dp, 4.dp) }.worn().padding(horizontal = 10.dp, vertical = 11.dp),
            Arrangement.Center, Alignment.CenterHorizontally,
        ) {
            Song(t(zh, en), if (isChinese) 28 else 21, if (isChinese) Face.Brush else Face.Black, color = line, align = TextAlign.Center)
            Note(detail, Modifier.padding(top = 2.dp), align = TextAlign.Center)
        }
        Handle(pulled)
    }
}

private val copper = listOf(Color(0xFFD4C9B0), Color(0xFF807561))
private val bevel = listOf(Color.White.copy(alpha = 0.4f), Color.Transparent, Color.Black.copy(alpha = 0.5f))

/** A ring on a plate in the shape of a crab-apple flower (海棠), in 白铜, the pale copper of fine cabinets. */
@Composable
private fun Handle(lifted: Float) = Canvas(Modifier.padding(top = 10.dp).size(32.dp, 43.dp)) {
    val dp = density
    val metal = Brush.linearGradient(copper, Offset.Zero, Offset(32 * dp, 40 * dp)); val edge = Brush.verticalGradient(bevel)
    val plate = crabApple(32 * dp)
    for (i in 1..3) translate(0f, (0.8f * i + 0.4f) * dp) { drawPath(plate, Color.Black.copy(alpha = 0.2f)) }
    drawPath(plate, metal); drawPath(plate, edge, style = Stroke(0.75f * dp))
    scale(0.78f, Offset(16 * dp, 16 * dp)) { drawPath(plate, Color.Black.copy(alpha = 0.28f), style = Stroke(0.95f * dp)) }
    // The ring hangs from its pin. A pull lifts it, so it looks flatter.
    scale(1f, 1 - 0.5f * lifted, Offset(16 * dp, 14 * dp)) {
        val middle = Offset(16 * dp, 28.5f * dp)
        for (i in 1..3) drawCircle(Color.Black.copy(alpha = 0.2f), 13.2f * dp, middle + Offset(0f, i * dp), style = Stroke(2.6f * dp))
        drawCircle(metal, 13.2f * dp, middle, style = Stroke(2.6f * dp))
        drawCircle(edge, 14.1f * dp, middle, style = Stroke(0.75f * dp))
        drawCircle(Color.Black.copy(alpha = 0.4f), 11.9f * dp, middle, style = Stroke(0.75f * dp))
    }
    drawCircle(Color.Black.copy(alpha = 0.4f), 4.4f * dp, Offset(16 * dp, 16 * dp))
    drawCircle(metal, 4 * dp, Offset(16 * dp, 15 * dp))
}

private fun crabApple(side: Float): Path {
    val petal = side * 0.29f; val m = side / 2
    var p = Path().apply { addRect(Rect(Offset(m, m), petal)) }
    for ((dx, dy) in listOf(0 to -1, 1 to 0, 0 to 1, -1 to 0)) {
        val leaf = Path().apply { addOval(Rect(Offset(m + dx * (m - petal), m + dy * (m - petal)), petal)) }
        p = Path.combine(PathOperation.Union, p, leaf)
    }
    return p
}
