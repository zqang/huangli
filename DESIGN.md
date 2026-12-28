# 老黄历 Huangli: design document

Status: the owner approved these screens on 2026-12-24 (version 0.1.0). The code is the source of every value here.
When a value changes in the code, change it here too.

| English | Dark mode | Chinese |
| --- | --- | --- |
| ![Day, month, fortune, more](DesignPictures/main.jpg) | ![The same screens in dark mode](DesignPictures/dark.jpg) | ![The same screens in Chinese](DesignPictures/chinese.jpg) |

## 1. What the app is

An almanac (黄历) for the iPhone (`Huangli`, SwiftUI) and for Android (`android`, Kotlin and Compose). Both show the same
screens. Names in this document are from the iPhone code; the Android code uses the same names where it can. It answers four questions:

1. What day is it in the lunar calendar, and what is the day good or bad for? (日历 Day)
2. Which days this month are festivals, solar terms or public holidays? (月历 Month)
3. How is today for me? (运势 Fortune)
4. Which tool do I need: a lucky date, a solar term, a lunar birthday, a yes or no? (百宝 More)

It is for Chinese families in Malaysia, Singapore and China, and for people who know the customs but read English
better. It works with no account and no server. The app sends the birth date nowhere.

## 2. The idea

**The app is one fine old book, not a set of app screens.** The model is a palace edition (内府善本): a hand-sewn book
with a blue silk cover, ivory paper, thin red lines and good calligraphy. It is the family almanac, but in
its best copy.

Premium comes from restraint: clean paper, fine lines, empty space and correct typesetting. It does not come from
shine.

| Do | Do not |
| --- | --- |
| Matte materials: silk, paper, ink, dark wood, pale copper | Lacquer, brushed or shiny gold, glass, a light that follows the phone |
| Two inks on the page: black, and red for Sundays, holidays and luck | Colour as decoration |
| Thin rules and wide margins | Heavy bars, boxes in boxes, cards with round corners |
| Give each control an object from this world | Standard switches, wheels, tab bars and grouped lists |
| One large thing on each page | Several things of the same weight |
| Clean paper with a few fibres | Brown spots, dirty edges, a "vintage" filter |

Two earlier styles were left behind. The owner rejected lacquer and gold. The worn, yellowed almanac was "better",
and this version is that one with better materials. Do not go back to either.

## 3. Materials

| Material | What it is for | In the code |
| --- | --- | --- |
| **Blue silk** (磁青绫) | Behind everything. A woven net of double lozenges with a small flower in each, in one colour: only the light finds the pattern. | `Silk`, shader `silk` |
| **Ivory paper** (开化纸) | Every page, slip and label. Lines of the mould, thin fibres, and tiny places without ink. | `paper()` under the print, `worn()` on top of it |
| **Double thread** (线装) | The upper and lower edge of every screen. Pages come out from under it. | `Stitching` |
| **Red silk** (红绫) | Cards with rollers (birth card, date, year, lunar date), and the way to the birth chart. | `RedPaperFace`, `redCard()` |
| **Yellow letter paper** | The fortune only, printed in vermilion. | `sheet(.talisman, rule: .cinnabar)` |
| **Dark rosewood** (紫檀) and **pale copper** (白铜) | The cabinet of tools only. | `Rosewood`, `Handle` |
| **Bare bamboo root** and **matte red paint** | The moon blocks only. Real blocks have shiny lacquer, but these have none. | shader `moonBlock` |
| **Seal paste** (印泥) | Verdicts and "on". | `Seal`, shader `sealPaste` |

Light and shadow: the light comes from above. Paper on silk has two shadows, a sharp one where they touch and a soft
one from the room (`liesOnBoard()`). Nothing glows.

**Dark mode is a different book, not the same one with the light off.** It is matte gold ink on indigo paper
(泥金磁青), as in old sutra manuscripts. The gold is a flat ink colour. It has no gradient and no reflection. The fortune
is then gold ink on dark red paper.

## 4. Colour

These are colour sets in `Huangli/Assets.xcassets`. Three things have fixed colours in their own code: the copper
handles, the moon blocks, and the dot that shows the lucky colour.

| Name | Light | Dark | Use |
| --- | --- | --- | --- |
| Board | 3C5074 | 1C2740 | Silk, light threads |
| BoardDeep | 121B2E | 070B14 | Silk, deep threads; the band under the thread |
| Launch | 222F48 | 0F1525 | Start screen: the mean colour of the silk, so the start does not flash |
| Paper | F1E8D4 | 161D2D | Pages, slips, labels |
| PaperBack | E8DBC0 | 20293C | Back of a leaf, edges of the pad |
| Stain | 7A5A30 | 000000 | Darker sides of a sheet, the curve of a roller |
| InkBlack | 1E1815 | E4CC96 | Main text |
| InkSoft | 5E4F40 | B09C70 | Notes, unlucky hours, metal |
| InkRed | 9A2414 | EC8464 | Sundays, holidays, lucky hours, links ("Open"), clash, summer, fire |
| InkGreen | 2C5A44 | 8CC4A0 | Spring, wood, Three Harmony |
| InkBlue | 28466C | 9DBBE0 | Winter, water, Six Harmony |
| InkEarth | 74500F | DDAE62 | Autumn, earth |
| Rule | B0543F | 7E6C42 | Borders and lines on paper |
| SealRed | 9E2716 | A8321C | Seals, the 宜 block, the hour of now when it is lucky |
| SealText | F4EBD8 | F3EAD8 | Characters cut out of a seal |
| RedPaper | 9C261E | 5E1B18 | Red silk |
| Straw | EFE2C4 | E0C88F | Text on silk, the thread |
| Talisman | F1DFB4 | 381514 | Paper of the fortune |
| Cinnabar | 8E1F0F | E4CC96 | Ink of the fortune |
| Wood | 54302A | 3E2320 | Cabinet, light grain |
| WoodDeep | 1E0F0D | 120908 | Cabinet, deep grain |

**Contrast.** Every pair of text and paper is 5.4:1 or more in both modes. The lowest is InkSoft on PaperBack in dark
mode (5.4). Keep new pairs at 4.5:1 or more. One exception is on purpose: in "Lucky days", dates that do not fit are
paler than this, and VoiceOver skips them.

Green, blue and ochre inks appear only where they carry a meaning: seasons, elements and zodiac relations. Red and black
carry the rest.

## 5. Type

| Role | Typeface | Where |
| --- | --- | --- |
| `.brush` | 楷体 `STKaitiSC-Bold` | Names of places, the large lunar day, main buttons |
| `.regular`, `.bold`, `.black` | 宋体 `STSongti-SC` | All other Chinese |
| Latin letters | Baskerville, Baskerville SemiBold | Every Latin letter; 宋体 has poor ones |
| `Font.numeral` | Baskerville SemiBold | Dates and numbers |

- On Android, `Tools/make-android-fonts.py` makes the four fonts from Noto Serif SC, LXGW WenKai and Libre Baskerville.
- On the iPhone these are Apple's own system fonts. iOS downloads the Chinese ones on first use. The silk covers the page until they
  are ready, for one second at most. With no network, the first start shows Apple's plain Chinese face.
- `song(size, weight)` grows with the user's text size. **Use it by default.**
- `Font.printed(size, weight)` has a fixed size. Use it only for ornaments that cannot grow: the large lunar day, slips,
  seals, the wheels.
- Main sizes: lunar day up to 36 % of the page width, month number 72, day number 46, page titles 22 to 32, body 17,
  notes 15, small print on the leaf 14 or 15, holiday letters in the month 12.5.
- Vertical Chinese uses `Vertical`: one character above the other, and columns from right to left.

## 6. Page geometry

Measures are in points.

- **Header**: title label (题签) on the left, slips on the right, then the thread. The last slip of every main screen is
  Settings. A page that is not a main screen has
  a slip with a pointed left edge, which goes back.
- **Sheet** (`sheet()`): side padding 28, top 46, bottom 36. The upper margin is the larger one, as printers made it.
  The top edge is torn.
- **Page border** (版框, `PageFrame`): 1.5 outside, 0.5 inside, 3.6 between their outer edges.
- **Rule between parts** (文武线, `PrintRule`): 1.3 and 0.5. **Rule between columns or rows** (界行, `ThinRule`): 0.6.
- **Space between sheets**: 18. **Space from the edge of the screen**: 16.
- **Lower edge**: four names on the silk, and a paper slip behind the open one, 58 high. Then the thread.
- Portrait only, iPhone only.

## 7. Controls

One rule for each control, so that the user learns it once:

| The user wants to | Object | Code |
| --- | --- | --- |
| Pick a number | A paper **roller** behind a window | `Roller`, `DateRollers` |
| Pick a word or a date | A **brush circle** drawn around it | `Choice`, `BrushCircle` |
| Turn something on | A **seal** stamped in a dashed box | `StampToggle` |
| Go to a place | A paper **slip** under the thread | `SlipButton`, `SlipBar` |
| Open a tool | A **drawer** with a ring | `DrawerFace` |
| Do the one main action | A **block** of solid ink with the words cut out | `LabelButton` |
| Change the day | **Tear** the leaf off | `LeafStack` |

A page has one `LabelButton` at most. Every target is 44 high or more. The names on the terms wheel are only
38 wide, so the table below the wheel has the same entries.

## 8. Screens

### Day (日历)
A pad of leaves. The page, from top to bottom: solar date with the festival, holiday or days to the next solar term;
the large lunar day between the month (right) and the 干支 of year, month and day (left); 宜 and 忌; the twelve
two-hour periods with 吉 or 凶, and the current one cut into a block; clash, bad direction, God of Joy and God of
Wealth.

- Sundays and holidays have red numbers.
- In Chinese, 宜 is on the right and the terms run in vertical columns. In English, "Good for" is on the left.
  When terms do not fit, the page says how many are on the back.
- The English page has the number of the lunar day with its month above; the year, month and day by element and animal
  ("Fire Horse") below it; and the lucky hours as times in place of the table.
- Pull up to tear the leaf, pull down to put yesterday back, tap to turn it over. A corner is always a little lifted to
  show that the page can be torn.
- The back has every fact in text that follows the user's text size.
- The pad gets thinner as the year goes by.
- "Today" appears only when the page is another day.

### Month (月历)
Sunday first. Each day has the solar number, then a festival, a solar term or the lunar day, then a red letter for each
place with a holiday (M, S, C). A black W is a Chinese make-up work day (调休). Today has the double border. The list
below has the festivals, terms and holidays in date order. Four, five or six weeks fill the same height, so that a
swipe does not move the list.

### Fortune (运势)
First visit: the birth card (庚帖) with rollers. The four pillars below the rollers change as they turn. After that: a
yellow sheet with one verdict, four areas (work, money, love, health), a seal for each, and the reason. Then the red card
to the birth chart, and the zodiac plate (罗盘) with the signs that join or clash today. The birth chart has the
pillars, the five elements and the ten-year cycles.

### More (百宝箱)
A medicine cabinet. Each drawer is a tool and opens into its page.

| Tool | Page |
| --- | --- |
| Lucky days (择吉日) | Choose one of 13 activities. The next six months show a circle on each day that fits, and two circles when it is also a 黄道 day. Days that clash with the user's sign are left out. The chosen day lies on a slip over the pages. |
| Terms and festivals (节气) | The year as a wheel: summer at the top, winter at the bottom, one ink for each season. A table below has the same facts. |
| Lunar birthday (农历生日) | One lunar date, the next time it comes, and small leaves for the years after. |
| Moon blocks (掷筊) | Two blocks to throw: yes, ask again, or no. |

### Settings (设置)
The Settings slip at the top of every main screen opens it, and the slip that goes back has the name of that screen.
Language is first, then the places whose holidays you want, then About and the licences.

## 9. Movement, touch and sound

Movement always shows what a hand did to an object. Two things move on their own: the seals
of a new fortune, and the circles of a new search for lucky days.

| Moment | Movement | Touch | Sound |
| --- | --- | --- | --- |
| Tear a leaf | Page curl follows the finger. It tears at 42 % of the page height, then falls in 0.42 s | Heavy | `tear` |
| Turn a leaf | Spring, 0.6 s | Light tick | |
| Open the fortune | Five seals, one after another, 0.17 s apart, once only | Heavy each | `stamp` |
| Throw the blocks | They fly, turn and land in 0.8 s; the shadow stays on the paper | Medium, then heavy | `blocks` |
| Turn a roller | The numbers curve away at the top and at the bottom | Light tick for each number | |
| Circle a word | The brush draws it in 0.38 s | Light tick | |
| Stamp a choice | Spring, 0.24 s | Heavy on, light off | `stamp` |
| Change the screen | The paper slip comes up behind the name, 0.36 s | Light tick | |
| Open a tool | The drawer grows into its page | | |

Sounds obey the silent switch and do not stop music.

With **Reduce Motion**, a new day fades in, seals are already there, circles are already drawn and the blocks do not fly.
The leaf still follows the finger.

## 10. Words

- 简体中文 and English, and **one language at a time**: the English app shows no Chinese character, and a test checks it.
  Only the language choice shows each language in its own name. The app follows the phone until the user chooses.
- `t("中文", "English")` holds both side by side. `say(term)` gives an almanac term, and `sayPillar("丙午")` is "Fire Horse".
- 吉神宜趋 and 凶煞宜忌 show in Chinese only, because these star names have no usual English form.
- Short, plain sentences. A button says what it does: "Open this day", "Throw", "See today's fortune".
- The fortune gives advice that a person can use today ("Pay your own share"). It never threatens and never promises.
- The app says that the almanac and the fortune are tradition, and do not replace medical, legal or financial advice.

## 11. Access

- Text sizes: running text follows the text size up to the largest setting. Rows change to columns when the text is very
  large.
- Some parts stop sooner, because they would break: the front of a leaf at xxxLarge (xLarge on a short screen), the month
  grid and rollers at xxLarge, and the header, the pillars and the slip of the chosen day at the first accessibility size.
- **Large print.** With an accessibility text size the front of a leaf shows fewer facts in very large text: the date, the
  lunar day, the festival or solar term, and the first terms of 宜 and 忌. The page says how many more terms the back has.
  A short screen shows one note, and the smallest screens always use large print. Android starts it at font scale 1.55.
- The back has every fact of the front, also the festivals and holidays, up to the largest text size.
- A day with no 宜 or no 忌 says 无 ("Nothing").
- Some parts have a fixed size, and the same facts are near them in text that grows: the zodiac plate and the terms wheel
  (see the list below each). The four names at the lower edge show large when a finger holds them.
- VoiceOver: a leaf reads as one element. Swipe up or down changes the day, and a double tap turns it. Rollers are
  adjustable. Stamps are switches. Materials and ornaments are silent.
- Colour is never the only sign: holidays have a letter, lucky hours have 吉 or their times, relations have names.
- The smallest screen (375 × 647 usable) shows at least two terms in each list.

## 12. Facts behind the design

- Lunar dates, 宜忌, 干支 and China's holidays come from **LunarSwift 1.2.0**. The app covers 1901 to 2099.
- Holidays of Malaysia (federal only) and Singapore come from the official lists and are typed in by hand.
- The year name changes at 春节 on the calendar, but at 立春 in the birth chart. This is the custom, not an error.
- The fortune comes only from the birth chart and the day's 干支. The same day always gives the same result.
- Clock times of solar terms are UTC+8. Birth time is clock time, not true solar time.

## 13. Rules for the code

- **No shader and no picture inside the leaf that curls.** The curl draws the leaf again for each frame, and this made
  the tear drop to 7 frames per second. The texture (`worn()`) lies still on top of the pad.
- Print goes between the layers: `paper()` below, `worn()` above. Then solid ink shows the paper too.
- A roller changes its value only while a finger rolls it. The page can move it too, and that must not count.
- LunarSwift must stay on the main actor.
- Each `Silk` starts its pattern at its own corner. Put it behind the full screen, or a seam shows.

**To add a tool:** add a case to `Tool`, a drawer in `MoreScreen`, and a page made of `Board` with one or more
`sheet()`. If the page has rollers, put them in a `redCard()` at the top. Words and stamps can be on
paper. Use the controls in section 7 and make no
new one, unless none of them fits.

## 14. Upkeep

| When | What |
| --- | --- |
| The official 2028 holiday lists come out (the 2027 lists came in June 2026 for Singapore and in August 2026 for Malaysia) | Add them to `Holidays.swift` and `Holidays.kt`, change `years` in both, change the note "for 2027 only" in both month screens, make the golden files again, and run the tests |
| A word, a rule or a fact changes in `Huangli/Model` | Change it in `android/…/model` too. Then make the golden files again: `Tools/golden` writes what the iPhone app says, and the Android test compares it line by line |
| A new Chinese character is in the Android app | Run `uv run Tools/make-android-fonts.py FOLDER` |
| China publishes its next holidays | Set the new LunarSwift version in `project.yml` and run `xcodegen`; set the new `cn.6tail:lunar` version in `android/app/build.gradle.kts` |
| The paper, the icon or a sound changes | Run `swift Tools/make-paper.swift`, `swift Tools/make-icon.swift` or `python3 Tools/make-sounds.py` |
| The silk changes | Measure its mean colour again and put it in `Launch` |
| A file or a colour set is new | Run `xcodegen` |

## 15. Still open

Not checked yet:

- A real Android phone. The Android app was checked in one emulator with Android 12 only.
- A real iPhone: speed, touch feedback, and colours on its screen.
- VoiceOver and the three sounds, by a person's ear.
- Reduce Motion after the last change of style.
- Every tool page in dark mode. The four main screens, the birth card and the moon blocks were checked.

Still like a typical app:

- The four names at the lower edge are a tab bar in other clothes.
- Settings is a plain page.

## 16. Decisions

| Date | Decision | By |
| --- | --- | --- |
| 2026-12-24 | LunarSwift for the almanac data; 简体中文 and English; holidays for Malaysia, Singapore and China mainland | Owner |
| 2026-12-24 | Replace the standard form, tab bar, list, switches and long lists with objects | Owner ("Fix all") |
| 2026-12-24 | No lacquer and no shiny gold: "make it old traditional style" | Owner |
| 2026-12-24 | Keep the old style, but premium: "Feel like better but can make it premium ?" | Owner |
| 2026-12-24 | Matte moon blocks, so that nothing in the app has a lacquer shine | Owner |
| 2026-12-24 | Palace edition: silk, ivory paper, thin lines; dark mode in matte gold ink on indigo | Design, approved by the owner |
| 2026-12-24 | Show one language at a time, with a switch, and put Settings at the top of the main screens | Owner |
| 2026-12-24 | An Android app with the same screens, published on GitHub | Owner |
