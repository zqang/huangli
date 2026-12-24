package com.zqang.huangli.screens

import androidx.compose.foundation.layout.heightIn
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Board
import com.zqang.huangli.design.Choice
import com.zqang.huangli.design.Face
import com.zqang.huangli.design.Option
import com.zqang.huangli.design.Note
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.Sheet
import com.zqang.huangli.design.Song
import com.zqang.huangli.design.StampToggle
import com.zqang.huangli.design.ink
import com.zqang.huangli.model.*

/** [from] is the screen below. The slip that goes back has its name. */
@Composable
fun SettingsScreen(store: Store, from: Screen, back: () -> Unit) = Board("设置", "Settings", { BackTo(from, back) }) {
    Sheet(10.dp) {
        Song(t("语言", "Language"), 22, Face.Brush)
        // Each language has its own name, so that everybody finds theirs.
        Choice(listOf(Option(true, "中文", "中文"), Option(false, "English", "English")), store.chinese, { store.chinese = it }, cell = 120.dp)
    }
    Sheet(10.dp) {
        Song(t("公共假期", "Public holidays"), 22, Face.Brush)
        for (region in Region.entries) StampToggle(region.label, region.mark, region in store.regions, { store.regions = if (it) store.regions + region else store.regions - region })
        Note(t("盖了章的地方，假期会用同一个红字标在月历上。", "The month view marks the holidays of each stamped place with the same red letter."))
        Note(t("马来西亚只列联邦假期，不含各州假期；补假适用于星期日休息的州属。", "Malaysia shows federal holidays, not state holidays. Replacement days are for states that rest on Sunday."))
    }
    Sheet(10.dp) {
        Song(t("关于", "About"), 22, Face.Brush)
        Song(t("运势按你的八字和当天干支推算，同一天的结果不会变。黄历和运势是传统文化，仅供参考，不能代替医疗、法律或理财意见。",
            "The fortune comes from your birth chart and the day's stem and branch, so one day always gives one result. The almanac and the fortune are tradition. They do not replace medical, legal or financial advice."), 17, Face.Regular)
        Song(t("历法数据来自开源项目 lunar-java。", "Calendar data comes from the open-source project lunar-java."), 17, Face.Regular)
        Song(t("字体由思源宋体（Noto Serif SC）、霞鹜文楷和 Libre Baskerville 改制，按 SIL 开放字体许可证 1.1 使用。",
            "The fonts are made from Noto Serif SC, LXGW WenKai and Libre Baskerville, under the SIL Open Font License 1.1."), 17, Face.Regular)
        val links = LocalUriHandler.current
        // A phone without a browser has nothing to open the page.
        Press({ runCatching { links.openUri("https://github.com/zqang/huangli/blob/main/PRIVACY.md") } }, Modifier.heightIn(min = 48.dp), align = Alignment.CenterStart) {
            Song(t("隐私政策", "Privacy policy"), 17, Face.Regular, underline = true, color = ink.inkRed)
        }
        Note(LICENSE)
    }
}

/** The MIT licence asks that this notice ships with the app. The font licences are in `assets/licenses`. */
private const val LICENSE = """lunar-java: MIT License. Copyright (c) 2018 6tail

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."""
