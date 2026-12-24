package com.zqang.huangli.model

import com.nlf.calendar.EightChar
import com.nlf.calendar.util.LunarUtil

/** 河图 [numbers]. */
enum class Element(val zh: String, val en: String, val numbers: List<Int>, val colorZh: String, val colorEn: String) {
    Wood("木", "Wood", listOf(3, 8), "青绿", "Green"),
    Fire("火", "Fire", listOf(2, 7), "朱红", "Red"),
    Earth("土", "Earth", listOf(5, 10), "土黄", "Ochre"),
    Metal("金", "Metal", listOf(4, 9), "素白", "White"),
    Water("水", "Water", listOf(1, 6), "墨黑", "Black");

    /** 相生: wood feeds fire, fire makes earth, and so on. */
    val feeds get() = entries[(ordinal + 1) % 5]
    val fedBy get() = entries[(ordinal + 4) % 5]
    /** 相克: wood breaks earth, earth dams water, and so on. */
    val controls get() = entries[(ordinal + 2) % 5]

    companion object {
        fun ofStem(stem: String) = entries["甲乙丙丁戊己庚辛壬癸".indexOf(stem).coerceAtLeast(0) / 2]
        fun ofBranch(branch: String) = listOf(Water, Earth, Wood, Wood, Earth, Fire, Fire, Earth, Metal, Metal, Earth, Water)[Zodiac.branches.indexOf(branch).coerceAtLeast(0)]
    }
}

/** How today's branch meets yours. */
enum class Relation(val zh: String, val en: String, val points: Int) {
    SixHarmony("六合", "Six Harmony", 10) { override val advice get() = t("有人愿意帮忙，约见和求助都顺。", "People are ready to help. Ask, meet and agree today.") },
    ThreeHarmony("三合", "Three Harmony", 8) { override val advice get() = t("与人同行更快，适合合作。", "You move faster with others. Work as a team.") },
    Same("同支", "Same sign", 2) { override val advice get() = t("自我感觉强，先听完别人再开口。", "You feel sure of yourself. Hear others out first.") },
    Clash("相冲", "Clash", -14) { override val advice get() = t("变动多，出门留足时间，大事改天。", "Plans may move. Leave early, and save big decisions for later.") },
    Harm("相害", "Harm", -8) { override val advice get() = t("容易误会，重要的事写下来。", "Mix-ups are likely. Put important things in writing.") },
    Punish("相刑", "Friction", -6) { override val advice get() = t("小摩擦多，话说七分就好。", "Small friction is likely. Leave some things unsaid.") },
    None("平和", "Neutral", 0) { override val advice get() = t("无冲无合，照自己的步调走。", "No clash and no boost. Keep your own pace.") };

    abstract val advice: String

    companion object {
        fun of(a: Int, b: Int): Relation {
            val pairSum = (a + b) % 12
            val gap = (a - b + 12) % 12
            val punishments = setOf(setOf(0, 3), setOf(2, 5), setOf(5, 8), setOf(2, 8), setOf(1, 10), setOf(10, 7), setOf(1, 7))
            return when {
                gap == 6 -> Clash
                pairSum == 1 -> SixHarmony
                gap == 4 || gap == 8 -> ThreeHarmony
                a == b -> Same
                pairSum == 7 -> Harm
                setOf(a, b) in punishments -> Punish
                else -> None
            }
        }
    }
}

/** A reading made only from the birth chart and the day's 干支. The same input always gives the same result. */
class Fortune(birth: Birth, day: Day) {
    enum class Area(val zh: String, val en: String) { Work("事业", "Work"), Money("财运", "Money"), Love("感情", "Love"), Health("健康", "Health") }
    enum class Grade(private val zh: String, private val en: String) {
        Care("慎", "Care"), Even("平", "Fair"), Good("吉", "Good"), Great("大吉", "Great");
        val seal get() = t(zh, en)
        companion object {
            fun of(score: Int) = if (score >= 80) Great else if (score >= 68) Good else if (score >= 54) Even else Care
        }
    }

    val god: String
    val relation: Relation
    val overall: Int
    val scores: Map<Area, Int>
    val helpful: Element
    val helpers: List<Int>
    val bestHours: List<Almanac.Hour>

    val verdict get() = Grade.of(overall)
    fun grade(area: Area) = Grade.of(scores.getValue(area))

    init {
        val chart = birth.chart
        val almanac = Almanac.of(day)
        val stem = almanac.lunar.dayGan
        val branch = almanac.lunar.dayZhi
        val dayBranch = Zodiac.branches.indexOf(branch)
        val mine = birth.zodiacIndex

        god = LunarUtil.SHI_SHEN[chart.dayGan + stem] ?: "比肩"
        relation = Relation.of(dayBranch, mine)
        val (isStrong, helps) = balance(chart, birth.hour != null)
        helpful = helps

        // A day whose elements feed what the chart lacks is a better day.
        val me = Element.ofStem(chart.dayGan)
        val wanted = if (isStrong) setOf(me.feeds, me.controls, me.fedBy.fedBy) else setOf(me, me.fedBy)
        val support = listOf(Element.ofStem(stem), Element.ofBranch(branch)).sumOf { (if (it in wanted) 5 else -3).toInt() }

        val spouse = Zodiac.branches.indexOf(chart.dayZhi)
        val base = 62 + relation.points + support + (if (almanac.isYellowDay) 3 else -2)
        val delta = points[god] ?: listOf(0, 0, 0, 0)
        scores = Area.entries.associateWith { area ->
            var score = base + delta[area.ordinal]
            if (area == Area.Love) {
                score += Relation.of(dayBranch, spouse).points / 2
                // 财星 stands for a man's partner, 官星 for a woman's.
                if (god in (if (birth.isMale) listOf("正财", "偏财") else listOf("正官", "七杀"))) score += 7
            }
            score.coerceIn(30, 98)
        }
        overall = scores.values.sum() / scores.size

        helpers = (0..11).filter { Relation.of(dayBranch, it) in listOf(Relation.SixHarmony, Relation.ThreeHarmony) }
        bestHours = almanac.hours.filter { it.isLucky && Relation.of(it.index, mine).points >= 0 }
    }

    val godEnglish get() = readings[god]?.en.orEmpty()
    val headline get() = readings[god]?.headline.orEmpty()
    fun advice(area: Area) = readings[god]?.advice?.get(area.ordinal).orEmpty()

    private class Reading(val en: String, val headline: String, val advice: List<String>)

    companion object {
        /**
         * ponytail: counts supporting characters, with the month branch as three. A full 用神 reading also weighs
         * hidden stems, season and combinations; replace this function when the app needs that.
         */
        fun balance(c: EightChar, knowsHour: Boolean): Pair<Boolean, Element> {
            val me = Element.ofStem(c.dayGan)
            val count = IntArray(5)
            for (stem in listOf(c.yearGan, c.monthGan, c.dayGan) + (if (knowsHour) listOf(c.timeGan) else emptyList())) count[Element.ofStem(stem).ordinal] += 1
            for (branch in listOf(c.yearZhi, c.dayZhi) + (if (knowsHour) listOf(c.timeZhi) else emptyList())) count[Element.ofBranch(branch).ordinal] += 1
            count[Element.ofBranch(c.monthZhi).ordinal] += 3 // the birth month weighs most
            val strong = (count[me.ordinal] + count[me.fedBy.ordinal]) * 2 > count.sum()
            val options = if (strong) listOf(me.feeds, me.controls, me.fedBy.fedBy) else listOf(me.fedBy, me)
            return strong to options.minBy { count[it.ordinal] }
        }

        /** Points for work, money, love and health on each 十神 day. */
        private val points = mapOf(
            "比肩" to listOf(1, -4, 0, 5), "劫财" to listOf(-4, -11, -6, 0), "食神" to listOf(6, 6, 6, 9), "伤官" to listOf(-7, 5, -6, -2),
            "偏财" to listOf(4, 13, 3, 0), "正财" to listOf(6, 11, 4, 1), "七杀" to listOf(3, -5, -3, -9), "正官" to listOf(13, 4, 3, 0),
            "偏印" to listOf(2, -5, -5, -4), "正印" to listOf(11, 0, 2, 7),
        )

        /** Made again for each reading, because the language of the phone can change. */
        private val readings get() = mapOf(
            "比肩" to Reading("Peer", t("今天靠自己，也靠同辈。", "A day for you and your equals."), listOf(
                t("和同事分工，各做各的强项。", "Split the work. Each person takes what they do best."),
                t("各付各的，不替人垫钱。", "Pay your own share. Do not cover for others."),
                t("像朋友一样相处最舒服。", "Be friends first. That is what works today."),
                t("体力好，适合运动。", "Your energy is good. Move your body."))),
            "劫财" to Reading("Rival", t("看紧钱包，话留三分。", "Hold on to your wallet and your temper."), listOf(
                t("功劳先说清楚，免得争。", "Agree on who gets credit before you start."),
                t("不借钱，不冲动下单。", "Do not lend. Do not buy on impulse."),
                t("别拿对方和别人比。", "Do not compare your partner with anyone."),
                t("应酬少喝一杯。", "At dinner, stop one drink early."))),
            "食神" to Reading("Ease", t("好好吃饭，好好做事。", "Eat well and work well."), listOf(
                t("想法多，写下来，做成一件。", "You have many ideas. Write them down and finish one."),
                t("手艺能换钱，可以报价。", "Your skill has a price. Quote it."),
                t("一起吃顿饭，比说道理有用。", "A shared meal does more than a long talk."),
                t("胃口好，七分饱。", "Your appetite is strong. Stop before you are full."))),
            "伤官" to Reading("Edge", t("才气在线，嘴下留情。", "Your talent is sharp. So is your tongue."), listOf(
                t("别当众顶撞，私下说。", "Do not correct people in public. Speak in private."),
                t("靠创意赚钱，合同要看细。", "Creative work can pay. Read the contract closely."),
                t("赢了道理，会输了心情。", "You may win the point and lose the evening."),
                t("脑子停不下来，早点关手机。", "Your mind runs late. Put the phone away early."))),
            "偏财" to Reading("Windfall", t("机会在外面，出去走走。", "The chance is outside. Go and meet it."), listOf(
                t("适合见客户、谈生意。", "Good for clients and deals."),
                t("有意外进账，见好就收。", "Extra money may come. Take it and stop there."),
                t("大方一点，别分心。", "Be generous, and keep your eyes on one person."),
                t("跑动多，记得喝水。", "You will be on your feet. Drink water."))),
            "正财" to Reading("Income", t("踏实做，钱会来。", "Steady work brings steady money."), listOf(
                t("把手上的事做完再开新的。", "Finish what is open before you start more."),
                t("适合对账、收款、谈薪水。", "Good for accounts, invoices and pay talks."),
                t("用行动表示，比说好听。", "Show it with a deed, not a speech."),
                t("按时吃饭，按时睡。", "Eat on time. Sleep on time."))),
            "七杀" to Reading("Pressure", t("压力是真的，一次扛一件。", "The pressure is real. Carry one thing at a time."), listOf(
                t("先做最难的，做完就轻松。", "Do the hardest task first. The rest gets lighter."),
                t("别在着急时做决定。", "Make no money decision in a hurry."),
                t("把累说出来，别闷着。", "Say that you are tired. Do not hide it."),
                t("肩颈紧，开车慢一点。", "Loosen your neck and shoulders. Drive slowly."))),
            "正官" to Reading("Order", t("按规矩来，今天最顺。", "Today favours people who follow the rules."), listOf(
                t("适合见上司、交文件、面试。", "Good for your manager, paperwork and interviews."),
                t("该缴的先缴，心里踏实。", "Pay what is due. You will feel lighter."),
                t("说到做到，对方会记得。", "Keep your word. It will be remembered."),
                t("坐久了，站起来走走。", "You sit too long. Stand up and walk."))),
            "偏印" to Reading("Insight", t("适合独处，想清楚一件事。", "Spend time alone and think one thing through."), listOf(
                t("研究、学习、写东西都好。", "Good for research, study and writing."),
                t("看不懂的投资先放着。", "Leave any investment that you do not understand."),
                t("别猜，直接问。", "Do not guess. Ask."),
                t("思虑多，睡前散步。", "Your mind is busy. Walk before bed."))),
            "正印" to Reading("Support", t("有人撑着你，放心往前。", "Someone has your back. Go ahead."), listOf(
                t("请教前辈，一句话省三天。", "Ask someone senior. One answer saves three days."),
                t("钱花在学习上，不亏。", "Money spent on learning comes back."),
                t("给家里打个电话。", "Call your family."),
                t("适合休息和调养。", "Rest and recover."))),
        )
    }
}
