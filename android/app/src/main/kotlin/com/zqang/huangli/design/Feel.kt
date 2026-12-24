package com.zqang.huangli.design

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
import android.view.HapticFeedbackConstants
import android.view.View
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import com.zqang.huangli.R

/** Short sounds of paper, wood and stone. They obey the silent mode and do not stop the user's music. */
object Sound {
    private val pool = SoundPool.Builder().setMaxStreams(4).setAudioAttributes(
        AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
    ).build()
    private var tear = 0; private var blocks = 0; private var stamp = 0

    fun load(context: Context) {
        if (tear != 0) return
        tear = pool.load(context, R.raw.tear, 1); blocks = pool.load(context, R.raw.blocks, 1); stamp = pool.load(context, R.raw.stamp, 1)
    }
    fun tear() = play(tear)
    fun blocks() = play(blocks)
    fun stamp() = play(stamp)
    private fun play(id: Int) { pool.play(id, 1f, 1f, 1, 0, 1f) }
}

/** A light tick: a number, a word, a page. */
fun View.tick() { performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK) }
/** A heavy one: paper tears, a seal comes down. */
fun View.thud() { performHapticFeedback(if (Build.VERSION.SDK_INT >= 30) HapticFeedbackConstants.CONFIRM else HapticFeedbackConstants.LONG_PRESS) }

/** Android turns all animations off when the user asks for it. Then nothing flies and nothing falls. */
fun reducesMotion(context: Context) = android.provider.Settings.Global.getFloat(context.contentResolver, android.provider.Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f

/** A thing that a finger can press. Paper has no ripple: [content] shows the press. */
@Composable
fun Press(
    onClick: () -> Unit, modifier: Modifier = Modifier, enabled: Boolean = true, label: String? = null, role: Role = Role.Button,
    align: Alignment = Alignment.TopStart, content: @Composable BoxScope.(isPressed: Boolean) -> Unit,
) {
    val source = remember { MutableInteractionSource() }
    val isPressed by source.collectIsPressedAsState()
    Box(modifier.clickable(source, null, enabled, label, role, onClick), align) { content(isPressed) }
}

