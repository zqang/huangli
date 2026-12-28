package com.zqang.huangli.design

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.takeOrElse
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.isSpecified
import androidx.compose.ui.unit.sp
import com.zqang.huangli.R

/** Song for print, a brush hand for names. Each file also holds Latin letters. `Tools/make-android-fonts.py` makes them. */
enum class Face(file: Int) {
    Regular(R.font.song_regular), Bold(R.font.song_bold), Black(R.font.song_black), Brush(R.font.brush);
    val family = FontFamily(Font(file))
}

/**
 * All text of the app. It grows with the user's text size.
 * [printed] text does not: use it only where the page is set like print, and where the same facts are near in text that grows.
 * [shrinks] makes one line smaller until it fits.
 */
@Composable
fun Song(
    text: String, size: Number = 17, face: Face = Face.Bold, modifier: Modifier = Modifier, color: Color = Color.Unspecified,
    align: TextAlign = TextAlign.Unspecified, printed: Boolean = false, lines: Int = Int.MAX_VALUE, shrinks: Float = 1f, underline: Boolean = false,
) {
    val scaled = if (printed) with(LocalDensity.current) { size.toFloat().dp.toSp() } else size.toFloat().sp
    BasicText(
        text, modifier,
        style = TextStyle(
            color = color.takeOrElse { LocalInk.current }.takeOrElse { ink.inkBlack }, fontSize = scaled, fontFamily = face.family, textAlign = align,
            lineHeight = 1.28.em, lineHeightStyle = LineHeightStyle(LineHeightStyle.Alignment.Center, LineHeightStyle.Trim.None),
            platformStyle = PlatformTextStyle(includeFontPadding = false), textDecoration = if (underline) TextDecoration.Underline else null,
        ),
        maxLines = if (shrinks < 1f && lines == Int.MAX_VALUE) 1 else lines,
        softWrap = lines != 1 && (shrinks == 1f || lines != Int.MAX_VALUE),
        overflow = if (lines == 1) TextOverflow.Visible else TextOverflow.Clip,
        autoSize = if (shrinks < 1f) TextAutoSize.StepBased(scaled * shrinks, scaled, 0.25.sp) else null,
    )
}

/** Small print: notes and captions. */
@Composable
fun Note(text: String, modifier: Modifier = Modifier, color: Color = ink.inkSoft, align: TextAlign = TextAlign.Unspecified) =
    Song(text, 15, Face.Regular, modifier, color, align)

/** The text here grows to [max] times its size and no more, because the layout would break. */
@Composable
fun MaxType(max: Float, content: @Composable () -> Unit) {
    val d = LocalDensity.current
    CompositionLocalProvider(LocalDensity provides Density(d.density, d.fontScale.coerceAtMost(max)), content = content)
}

/** The text here has [scale] times its size, whatever the user's text size is. */
@Composable
fun SetType(scale: Float, content: @Composable () -> Unit) =
    CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density, scale), content = content)

/** For the parts of a page that grow with its text. */
val typeScale @Composable get() = LocalDensity.current.fontScale

/** Rows change to columns at this text size. */
val isLargeType @Composable get() = LocalDensity.current.fontScale >= 1.55f

@Composable
fun Inked(color: Color, content: @Composable () -> Unit) = CompositionLocalProvider(LocalInk provides color, content = content)

/** One character in a box of a fixed size, so that columns of characters keep their pitch. */
@Composable
fun Glyph(c: Char, size: Float, face: Face, color: Color = Color.Unspecified, pitch: Float = 1.1f) =
    Box(Modifier.size(size.dp, (size * pitch).dp).wrapContentSize(Alignment.Center, unbounded = true)) { Song("$c", size, face, color = color, printed = true, lines = 1) }

/** Characters from top to bottom, as in an old book. */
@Composable
fun Vertical(text: String, size: Float = 17f, face: Face = Face.Bold, modifier: Modifier = Modifier, color: Color = Color.Unspecified, pitch: Float = 1.1f) =
    Column(modifier.clearAndSetSemantics { contentDescription = text }) { text.forEach { Glyph(it, size, face, color, pitch) } }
