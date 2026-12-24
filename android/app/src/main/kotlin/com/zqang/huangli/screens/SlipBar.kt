package com.zqang.huangli.screens

import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import com.zqang.huangli.design.Press
import com.zqang.huangli.design.SlipShape
import com.zqang.huangli.design.SlipWords
import com.zqang.huangli.design.Stitching
import com.zqang.huangli.design.ink
import com.zqang.huangli.design.slipFace
import com.zqang.huangli.design.tick
import com.zqang.huangli.model.*

enum class Screen(val zh: String, val en: String) { Today("日历", "Day"), Month("月历", "Month"), Fortune("运势", "Fortune"), More("百宝", "More") }

private val Slip = SlipShape()

/** The four parts of the book, written on the silk. A paper slip comes up behind the name of the open one. A tap on that one goes back to its first page. */
@Composable
fun SlipBar(screen: Screen, onSelect: (Screen) -> Unit) = Column(
    // The pages go behind the edge of the cover. The tear-off leaf ends above it.
    Modifier.navigationBarsPadding().drawWithContent { drawContent(); if (screen != Screen.Today) drawRect(Color.Black.copy(alpha = 0.5f), size = Size(size.width, 1.dp.toPx())) }
) {
    val view = LocalView.current
    Row(Modifier.fillMaxWidth().height(58.dp).clipToBounds().padding(horizontal = 24.dp), Arrangement.spacedBy(8.dp)) {
        for (s in Screen.entries) {
            val isUp = s == screen
            Press({ if (!isUp) view.tick(); onSelect(s) }, Modifier.weight(1f).fillMaxHeight().semantics(mergeDescendants = true) { selected = isUp; contentDescription = t(s.zh, s.en) }, role = Role.Tab) { isPressed ->
                val face by animateDpAsState(if (isUp) 3.dp else 66.dp, spring(0.8f, 380f))
                val lift by animateDpAsState(if (isPressed) (-3).dp else 0.dp)
                Box(Modifier.offset { IntOffset(0, face.roundToPx()) }.fillMaxWidth().height(62.dp).slipFace(Slip))
                Box(Modifier.offset { IntOffset(0, 3.dp.roundToPx() + lift.roundToPx()) }.fillMaxWidth(), Alignment.TopCenter) { SlipWords(s.zh, s.en, if (isUp) ink.inkRed else ink.straw) }
            }
        }
    }
    Stitching(Modifier.padding(bottom = 4.dp), 12.dp)
}
