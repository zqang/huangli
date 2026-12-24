package com.zqang.huangli.screens

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.EaseOut
import androidx.compose.animation.core.tween
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.drawscope.inset
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.Choice
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.MaxType
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Option
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.StampToggle
import com.zqang.huangli.design.TornSheet
import com.zqang.huangli.design.brushCircle
import com.zqang.huangli.design.falls
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.paper
import com.zqang.huangli.design.reducesMotion
import com.zqang.huangli.design.tick
import com.zqang.huangli.design.worn
import com.zqang.huangli.model.*
import kotlinx.coroutines.yield

/** [terms] are the almanac's own words for the activity. */
enum class Activity(val zh: String, val en: String, vararg val terms: String) {
    Marry("嫁娶", "Marry", "嫁娶"), Engage("订婚", "Get engaged", "订盟", "纳采", "订婚"), Move("搬家", "Move house", "入宅", "移徙"), Open("开业", "Open shop", "开市"),
    Sign("签约", "Sign", "立券", "交易", "立券交易"), Build("装修", "Renovate", "动土", "修造", "起基动土"), Travel("出行", "Travel", "出行"), Bed("安床", "Set up a bed", "安床"),
    Pray("祈福", "Worship", "祭祀", "祈福"), School("入学", "Start school", "入学"), Hair("理发", "Cut hair", "理发"), Doctor("求医", "See a doctor", "求医", "治病", "求医疗病"), Burial("安葬", "Bury", "安葬"),
}

/** 择日: the next six months as almanac pages, with a red circle on each day that suits one activity. */
@Composable
fun PickDayScreen(today: Day, store: Store, open: (Day) -> Unit, back: () -> Unit) {
    var activity by rememberSaveable { mutableStateOf(Activity.Marry) }
    var freeDaysOnly by rememberSaveable { mutableStateOf(false) }
    var results by remember { mutableStateOf(emptyList<Day>()) }
    var chosen by remember { mutableStateOf<Day?>(null) }
    var isDone by remember { mutableStateOf(false) }
    val view = LocalView.current
    val lastDay = today + 182
    val mine = store.birth?.zodiacIndex

    // The lunar library must stay on the main thread, so the scan gives way to the screen every 10 days.
    LaunchedEffect(activity, freeDaysOnly, mine) {
        isDone = false
        val clash = mine?.let { Zodiac.branches[(it + 6) % 12] }
        val found = mutableListOf<Day>()
        for (n in 0..182) {
            if (n % 10 == 0) yield()
            val day = today + n
            if (freeDaysOnly && day.weekday != 0 && day.weekday != 6 && Holiday.on(day, store.regions).none { it.kind != Holiday.Kind.Work }) continue
            val a = Almanac.of(day)
            if (a.lunar.dayZhi != clash && activity.terms.any { it in a.yi } && activity.terms.none { it in a.ji }) found += day
        }
        results = found
        if (chosen !in found) chosen = found.firstOrNull()
        isDone = true
    }

    Board("择吉日", "Lucky days", { BackTo(Screen.More, back) }, foot = { chosen?.let { ChosenDay(it, today, store) { open(it) } } }) {
        Sheet(10.dp) {
            Song(t("要做什么？", "What do you plan to do?"), 24, Face.Brush)
            Choice(Activity.entries.map { Option(it, it.zh, it.en) }, activity, { activity = it })
            StampToggle(t("只看周末和公共假期", "Weekends and public holidays only"), t("休", "Yes"), freeDaysOnly, { freeDaysOnly = it })
            if (mine != null) Note(t("已避开冲${Zodiac.animals[mine]}的日子。", "Days that clash with your sign, the ${Zodiac.name(mine)}, are left out."))
        }
        Sheet(22.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Song(if (!isDone && results.isEmpty()) t("正在翻黄历", "Reading the almanac") else t("未来半年有${results.size}天", "${results.size} days in the next six months"), 24, Face.Brush)
                Note(if (isDone && results.isEmpty()) t("这半年没有合适的日子。换一件事，或关掉周末筛选。", "No day fits. Choose another activity, or turn off the weekend filter.")
                    else t("红圈是宜${activity.zh}的日子，双圈又是黄道吉日。", "A red circle marks a day that fits. Two circles mark a day that is also lucky by the Yellow Road."))
            }
            val lucky = results.toSet()
            for (index in Month(today).index..Month(lastDay).index) LuckyMonth(Month(index), today, lastDay, lucky, activity, chosen, store) { view.tick(); chosen = it }
        }
    }
}

/** The chosen day on a slip that lies on the pages. A tap turns the pad to it. */
@Composable
private fun ChosenDay(day: Day, today: Day, store: Store, open: () -> Unit) = Press(open, Modifier.padding(horizontal = 16.dp).falls(TornSheet, 0.4f, 14.dp, 0.dp).paper(ink.paper, TornSheet).worn(TornSheet).clipToBounds().semantics(mergeDescendants = true) {}) {
    AnimatedContent(day, transitionSpec = { slideInVertically(tween(280)) { it } togetherWith slideOutVertically(tween(280)) { -it } }) { shown ->
        val a = Almanac.of(shown); val away = shown - today; val clash = a.lunar.dayChongShengXiao
        MaxType(1.5f) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp), Arrangement.spacedBy(14.dp), Alignment.CenterVertically) {
                Song("${shown.day}", 42, modifier = Modifier.widthIn(min = 54.dp), color = inkOf(shown, store.regions), printed = true, lines = 1)
                Column(Modifier.weight(1f)) {
                    Song(shown.format("yyyy年M月 EEEE", "MMM yyyy, EEEE"), 17)
                    Song(t("${a.lunarDate} ${a.lunar.zhiXing}日 冲$clash", "${a.lunarDate}. Clash: ${say(clash)}"), 16, Face.Regular, color = ink.inkSoft)
                }
                Column(horizontalAlignment = Alignment.End) {
                    Song(if (away == 0) t("今天", "Today") else t("${away}天后", "in $away days"), 16, Face.Regular)
                    Song(t("翻到这天", "Open"), 16, Face.Black, color = ink.inkRed)
                }
            }
        }
    }
}

/** One month, Sunday first. Only the circled days are buttons. */
@Composable
private fun LuckyMonth(month: Month, first: Day, last: Day, lucky: Set<Day>, activity: Activity, chosen: Day?, store: Store, choose: (Day) -> Unit) = Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
    val from = maxOf(month.firstDay, first); val to = minOf(month.firstDay + (month.length - 1), last)
    Song(month.firstDay.monthAndYear, 18, Face.Black)
    Box(Modifier.clearAndSetSemantics {}) { WeekdayRow() }
    for (sunday in (from - from.weekday).jdn..to.jdn step 7) Row {
        for (i in 0..6) Box(Modifier.weight(1f).height(45.dp), Alignment.Center) {
            val day = Day(sunday + i)
            if (day < from || day > to) return@Box
            if (day in lucky) CircledDay(day, day == chosen, activity, store) { choose(day) }
            else Song("${day.day}", 17, modifier = Modifier.clearAndSetSemantics {}, color = ink.inkSoft.copy(alpha = 0.75f), printed = true, lines = 1)
        }
    }
}

@Composable
private fun CircledDay(day: Day, isChosen: Boolean, activity: Activity, store: Store, choose: () -> Unit) {
    val isYellow = Almanac.of(day).isYellowDay
    val reduce = reducesMotion(LocalContext.current)
    val drawn = remember(activity) { Animatable(if (reduce) 1f else 0f) }
    LaunchedEffect(activity) { drawn.animateTo(1f, tween(400, day.day * 12, EaseOut)) }
    val red = ink.inkRed; val seal = ink.sealRed
    val spoken = day.spoken + if (isYellow) t("，黄道吉日", ", Yellow Road lucky day") else ""
    Press(choose, Modifier.fillMaxWidth().height(45.dp).semantics(mergeDescendants = true) { contentDescription = spoken; selected = isChosen }.drawBehind {
        val side = (size.width - 45.dp.toPx()) / 2
        inset(side, 0f) {
            if (isChosen) drawCircle(seal, size.height / 2 - (if (isYellow) 7 else 5).dp.toPx())
            brushCircle(red, drawn.value)
            if (isYellow) rotate(70f) { brushCircle(red, drawn.value, 5.dp) }
        }
    }, align = Alignment.Center) { Song("${day.day}", 21, color = if (isChosen) ink.sealText else inkOf(day, store.regions), printed = true, lines = 1) }
}
