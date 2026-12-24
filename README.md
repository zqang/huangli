# 老黄历 Huangli

A Chinese almanac for Android and iPhone, in the style of an old hand-sewn book. In 简体中文 or English.

![Day, month, fortune, more](DesignPictures/main.jpg)

- **Day**: tear-off calendar with the lunar date, what the day is good and bad for, lucky hours and directions.
- **Month**: festivals, the 24 solar terms, and public holidays of Malaysia, Singapore and China.
- **Fortune** (今日运势): a reading for each day from your birth chart (八字).
- **More**: lucky days for a wedding or a move, lunar birthdays, solar terms and moon blocks.

The app has no account, no advertisements and no server. The Android app asks for no permission. Your birth date stays
on your phone. See the [privacy policy](PRIVACY.md).

## Install on Android

You need Android 8 or later.

1. On the phone, open the [latest release](https://github.com/zqang/huangli/releases/latest) and download the `.apk` file.
2. Open the file. If Android asks, allow your browser to install apps.
3. Tap Install.

New versions install over the old one and keep your settings. Every release has the same signing certificate, SHA-256
`1d2e51df08563e9a6f78be2d1446b16144f970543348ffb1d49ffc5ebccbea64`.

## Build

- **Android**: `cd android && ./gradlew :app:assembleDebug` (JDK 17 or later, Android SDK 36). Tests: `./gradlew :app:testDebugUnitTest`.
- **iPhone**: open `Huangli.xcodeproj` in Xcode and choose your own team. `project.yml` makes the project with `xcodegen`.

[DESIGN.md](DESIGN.md) explains the design and how to keep the two apps the same.

## Thanks

Calendar data: [lunar-java](https://github.com/6tail/lunar-java) and [LunarSwift](https://github.com/6tail/lunar-swift) by 6tail (MIT).
Android fonts are made from Noto Serif SC, LXGW WenKai and Libre Baskerville (SIL Open Font License 1.1, in
`android/app/src/main/assets/licenses`).

The almanac and the fortune are tradition. They do not replace medical, legal or financial advice.
