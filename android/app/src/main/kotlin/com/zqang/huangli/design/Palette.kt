package com.zqang.huangli.design

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color

/** The colours of DESIGN.md, section 4. The iPhone app has the same values in its colour sets. */
@Immutable
data class Palette(
    val board: Color, val boardDeep: Color, val cinnabar: Color, val inkBlack: Color,
    val inkBlue: Color, val inkEarth: Color, val inkGreen: Color, val inkRed: Color,
    val inkSoft: Color, val paper: Color, val paperBack: Color, val redPaper: Color,
    val rule: Color, val sealRed: Color, val sealText: Color, val stain: Color,
    val straw: Color, val talisman: Color, val wood: Color, val woodDeep: Color,
)

private val light = Palette(
    board = Color(0xFF3C5074), boardDeep = Color(0xFF121B2E), cinnabar = Color(0xFF8E1F0F), inkBlack = Color(0xFF1E1815),
    inkBlue = Color(0xFF28466C), inkEarth = Color(0xFF74500F), inkGreen = Color(0xFF2C5A44), inkRed = Color(0xFF9A2414),
    inkSoft = Color(0xFF5E4F40), paper = Color(0xFFF1E8D4), paperBack = Color(0xFFE8DBC0), redPaper = Color(0xFF9C261E),
    rule = Color(0xFFB0543F), sealRed = Color(0xFF9E2716), sealText = Color(0xFFF4EBD8), stain = Color(0xFF7A5A30),
    straw = Color(0xFFEFE2C4), talisman = Color(0xFFF1DFB4), wood = Color(0xFF54302A), woodDeep = Color(0xFF1E0F0D),
)

/** Matte gold ink on indigo paper. */
private val dark = Palette(
    board = Color(0xFF1C2740), boardDeep = Color(0xFF070B14), cinnabar = Color(0xFFE4CC96), inkBlack = Color(0xFFE4CC96),
    inkBlue = Color(0xFF9DBBE0), inkEarth = Color(0xFFDDAE62), inkGreen = Color(0xFF8CC4A0), inkRed = Color(0xFFEC8464),
    inkSoft = Color(0xFFB09C70), paper = Color(0xFF161D2D), paperBack = Color(0xFF20293C), redPaper = Color(0xFF5E1B18),
    rule = Color(0xFF7E6C42), sealRed = Color(0xFFA8321C), sealText = Color(0xFFF3EAD8), stain = Color(0xFF000000),
    straw = Color(0xFFE0C88F), talisman = Color(0xFF381514), wood = Color(0xFF3E2320), woodDeep = Color(0xFF120908),
)

val LocalPalette = staticCompositionLocalOf { light }

/** The colour of the text here, as print on this paper. */
val LocalInk = androidx.compose.runtime.compositionLocalOf { Color.Unspecified }

val ink: Palette @Composable get() = LocalPalette.current

@Composable fun systemPalette() = if (isSystemInDarkTheme()) dark else light
