# 朝夕工时

> 把每一天的认真，记成看得见的时光。

一款本地优先的 Android 月度工时记录小工具，使用 Flutter 构建。上班时点一下开始，下班后点一下结束；月览页用热力日历和三项关键指标，把一个月的工作节奏看得清清楚楚。

<p>
  <img src="assets/icon/app_icon.png" width="104" alt="朝夕工时应用图标" />
</p>

## 功能

- **一键计时**：随时开始、随时结束并自动保存；关闭或强制结束应用后，再次打开仍按真实开始时间继续计时。
- **一天多段**：同一天可以记录任意多段工时，午休、临时离开无需手动扣减。
- **跨日与跨月**：跨午夜的记录按本地自然日拆分，分别计入对应日期和月份；正在进行的计时也会实时计入当前统计。
- **月度概览**：本月总工时、办公天数、日均工时（按办公天数计算）、每日热力日历。
- **日期明细**：点按热力日历中的任意日期，查看当天每段记录、合计与补记入口；可编辑、删除记录。
- **补记与纠错**：用 24 小时滚轮选择起止时间；支持跨日、拒绝未来时间和重叠时间；补记默认时间会自动避开已有记录和正在进行的计时。
- **月份浏览**：左右切换月份，或点月份标题打开年份 / 月份选择器；已结束的月份可与上月做整月对比，当前月不与上月整月比较，以免误导。
- **浅色 / 深色模式**：首次启动跟随系统；点右上角的月亮 / 太阳按钮即可切换，并记住你的选择。两套主题分别调校了卡片、弹层、日期 / 时间选择器、热力图和系统栏的配色。
- **简洁的透明悬浮导航**：底部导航外层没有底色，两个标签是悬浮的毛玻璃胶囊；页面内容从导航后方穿过，滚到底部时也不会被遮挡。
- **克制的界面**：没有“仅本机保存”徽标、空月份引导、统计脚注等多余文案，只保留记录和查看工时需要的内容。
- **完全离线**：不申请网络权限，无账号、无统计 SDK、无云同步；数据只写入应用私有存储，并显式关闭 Android 云备份与设备迁移。

## 界面截图

截图来自 Android 模拟器上的 release 构建，展示的是用于验收的演示数据；**交付 APK 不包含演示数据，首次打开为空记录**。

### 浅色模式

| 计时中 | 月览 · 热力图 | 当日明细 |
| --- | --- | --- |
| ![浅色计时](docs/screenshots/timer-active-light.png) | ![浅色月览](docs/screenshots/month-overview-light.png) | ![浅色当日明细](docs/screenshots/day-detail-light.png) |

更多浅色界面：[首次打开](docs/screenshots/timer-empty-light.png) · [空月份](docs/screenshots/month-empty-light.png) · [编辑记录](docs/screenshots/edit-session-light.png) · [时间滚轮](docs/screenshots/time-picker-light.png) · [月份选择](docs/screenshots/month-picker-light.png)

### 深色模式

| 计时中 | 月览 · 热力图 | 当日明细 |
| --- | --- | --- |
| ![深色计时](docs/screenshots/timer-active-dark.png) | ![深色月览](docs/screenshots/month-overview-dark.png) | ![深色当日明细](docs/screenshots/day-detail-dark.png) |

更多深色界面：[首次打开](docs/screenshots/timer-empty-dark.png) · [空月份](docs/screenshots/month-empty-dark.png) · [编辑记录](docs/screenshots/edit-session-dark.png) · [时间滚轮](docs/screenshots/time-picker-dark.png) · [月份选择](docs/screenshots/month-picker-dark.png)

## 直接安装

已构建好的安装包位于 [dist/zhaoxi-worklog-v1.1.0.apk](dist/zhaoxi-worklog-v1.1.0.apk)。

| 项目 | 值 |
| --- | --- |
| 应用名称 | 朝夕工时 |
| 版本 | 1.1.0（versionCode 2） |
| 包名 | `com.zhaoxi.worklog` |
| 系统要求 | Android 7.0 及以上（minSdk 24，targetSdk 36） |
| 处理器架构 | arm64-v8a、armeabi-v7a、x86_64（通用 APK） |
| APK 大小 | 53,167,384 字节（约 50.7 MB） |
| SHA-256 | `4D725C810E36D89060ACED9BD54C377683F2230AA68D1A48F10818FE255CA13A` |

校验文件：[dist/SHA256SUMS.txt](dist/SHA256SUMS.txt)。

安装或从 v1.0.0 升级：

1. 把 APK 传到 Android 手机，在文件管理器中点开并按提示允许安装未知来源应用；覆盖安装即可保留原有的工时记录。
2. 或连接开启 USB 调试的手机后执行：

   ```powershell
   adb install -r dist/zhaoxi-worklog-v1.1.0.apk
   ```

> **签名说明**：v1.1.0 与 v1.0.0 使用同一本地调试证书签名（v2 签名校验通过），可以直接覆盖升级；它不是应用商店发布签名。若要上架或跨机器长期维护，请生成自己的发布密钥并用同一密钥签发后续版本。卸载应用或清除应用数据会删除全部本地记录。

## 使用与统计口径

### 1. 主题切换

- 首次安装、尚未手动切换过主题时，应用跟随系统的浅色 / 深色设置，启动画面也随系统日夜模式切换底色。
- 页面右上角的圆形按钮：显示月亮时可切到深色，显示太阳时可切回浅色。切换立即生效，并保存到本机（`zhaoxi_theme_mode_v1`），下次启动仍然使用你的选择。

### 2. 记录一段工时

- 打开 App 后点 **开始计时**，界面每秒刷新本次时长；点击 **结束并保存** 后生成记录。
- 同一个时刻只允许一段计时。开始后可以退出、锁屏或强制结束应用，计时依据保存的绝对时间恢复，不会因为应用在后台而暂停。
- 计时中也可以点「补记」补上之前的时段；如果当天已有其他记录或计时，表单会自动选择不冲突的默认时间，也可自由调整。

### 3. 月览与热力图

- 点月份标题可任选 2000 年 1 月以来的月份；左右箭头逐月切换；浏览历史月份时可点「回到本月」。
- **本月总工时**：所选月份内所有记录的总时长，包含当前正在进行的计时。
- **办公天数**：所选月份里有实际工时（大于 0）的自然日数量；没有记录或只有零时长记录的日子不计入。
- **日均工时**：本月总工时 ÷ 办公天数，即按“有记录的工作日”求平均，不含空白日。界面上保留 1 位小数；若有记录但不足 0.05 小时，会显示 `<0.1`，不会显示成 0.0。
- **较上月**：只在已结束的月份、且上月有记录时显示。当前月尚未结束，因此不做“半个月对比上月整月”的展示。
- **热力图颜色**：无记录为空白底色；其余按当日总时长分为 5 档：小于 2.5 小时、2.5–5 小时、5–7.5 小时、7.5–9 小时、9 小时及以上。浅色模式颜色越深表示工时越长，深色模式则越亮表示工时越长。每格同时显示日期和当天小时数。
- 点按任意已到来的日期可查看详情并补记；未来日期不可点按、不可补记。统计包含进行中的计时，因此当天日期格会实时刷新。

### 4. 跨日记录

- 统计时，记录在**本地时间零点**处切分：例如 12 月 16 日 22:00 到 12 月 17 日 06:30，会分别计为 16 日 2 小时、17 日 6 小时 30 分；若跨月则分别计入两个月。
- 日详情展示的是当天的切片与时长；点编辑会打开原始完整记录，可修改起止时间。正在进行的计时在跨过的两天都会标为进行中，昨天只统计到零点，今天实时累加。
- 补记和编辑会拒绝：结束不晚于开始、结束晚于当前时间、与已有记录重叠、与正在进行的计时重叠。

### 5. 编辑与删除

- 在今天列表点任意已完成记录，或在日详情点编辑图标，可修改开始 / 结束日期和时间，也可删除。
- 删除前会二次确认；删除后，月览统计与热力图立即同步更新。

## 数据与隐私

| 方面 | 实现 |
| --- | --- |
| 存储位置 | 应用私有 `SharedPreferences`（Android 端由 DataStore 存储后端实现）；工时快照键 `zhaoxi_worklog_snapshot_v1`，主题键 `zhaoxi_theme_mode_v1` |
| 数据格式 | 带版本号的 JSON 快照：`schema`、`sessions`、`active`；时间以 Unix 毫秒保存 |
| 网络 | release 清单**没有网络权限**，未引入任何网络 / 统计 / 广告 SDK |
| 系统备份 | `android:allowBackup="false"`、`android:fullBackupContent="false"`，`data_extraction_rules.xml` 同时排除云备份与设备迁移 |
| 明文流量 | `android:usesCleartextTraffic="false"` |
| 写入可靠性 | 每次开始、停止、补记、修改、删除后立即落盘；写入失败会回滚内存状态并提示，避免出现“界面有、磁盘没有” |
| 损坏数据 | 读取到损坏数据时停在错误页，不自动清空或覆盖原数据，可重试读取 |

**请注意**：因为数据只在本机且不参与系统备份，**卸载应用、清除应用数据或更换手机都会导致记录丢失**；当前版本没有导出 / 导入功能。如果之后需要，可以优先补上本地文件导出与导入。

## 开发

环境要求：Flutter 3.47.2（Dart 3.13.2）、Android SDK（compileSdk / targetSdk 36）、NDK 28.2.13676358、JDK 17 及以上。

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

产物位于 `build/app/outputs/flutter-apk/app-release.apk`，本项目交付副本位于 `dist/zhaoxi-worklog-v1.1.0.apk`。

常用检查：

```powershell
flutter test --reporter expanded        # 64 项测试：统计、持久化、主题、组件与窄屏
python tool/generate_icons.py           # 重新生成图标（需要 Python + Pillow）
```

### 代码结构

```text
lib/
├── main.dart                          # 生产入口：初始化本地存储、主题偏好和系统栏
├── app.dart                           # MaterialApp、明暗主题、系统栏样式、加载/错误页
├── models/work_session.dart           # WorkSession / ActiveSession / 数据快照
├── data/
│   ├── work_log_codec.dart            # 版本化 JSON 编解码与损坏数据校验
│   ├── work_log_store.dart            # 工时持久化接口 + SharedPreferences 实现
│   └── theme_preference_store.dart    # 主题偏好存储接口 + SharedPreferences 实现
├── logic/
│   ├── work_log_controller.dart       # 计时、补记、修改、删除、落盘回滚、刷新定时器
│   ├── work_stats.dart                # 自然日拆分、月度统计、补记默认时段建议
│   └── app_theme_controller.dart      # 跟随系统 / 浅色 / 深色模式切换与持久化
├── theme/app_theme.dart               # 浅色、深色调色板（ThemeExtension）与全部组件主题
├── screens/
│   ├── home_shell.dart                # 透明悬浮底部导航、生命周期监听
│   ├── timer_page.dart                # 计时页与今日记录
│   └── month_page.dart                # 月度概览、月份导航
├── widgets/
│   ├── brand_mark.dart                # 品牌符号、品牌栏（含主题切换按钮）、光晕背景
│   ├── month_heatmap_card.dart        # 自然月热力日历（浅 / 深两套热度色）
│   ├── day_detail_sheet.dart          # 某日明细面板
│   ├── session_editor_sheet.dart      # 补记 / 编辑记录面板
│   ├── time_picker_sheet.dart         # 自绘 24 小时滚轮时间选择器
│   └── month_picker_sheet.dart        # 年份 / 月份选择面板
└── utils/formatters.dart              # 中文日期、时长与统计数字格式化
```

### 测试与验证

- `flutter analyze`：0 个问题。
- `flutter test`：64 项全部通过，覆盖：
  - 单日多段、跨午夜、跨月、跨年、长记录、零时长与闰年二月；
  - 总工时、办公天数、日均工时、进行中计时实时统计、热力等级阈值；
  - 开始 / 停止、进程重启恢复、写入失败回滚、补记 / 编辑 / 删除、重叠与未来时间校验、损坏数据保护；
  - 主题默认跟随系统、手动切换浅色 / 深色、主题偏好持久化与读写失败容错；
  - 计时页、月览、月份选择、日详情、补记编辑、自绘时间滚轮、透明导航、已移除的提示文案检查、空月份零值和 320dp 窄屏布局。
- 在 Android 模拟器（API 37、1080×2400）对最终的 release APK 做了走查：冷启动、开始 / 结束计时、强制停止进程后恢复计时、深色 / 浅色即时切换、强制结束进程后保留主题选择、随系统深色模式启动；并用单独的演示内存数据包检查了浅 / 深两套月览、日详情、编辑表单、日期 / 时间选择与月份选择界面。
- 已用 `aapt2` / `apksigner` 核对：v1.1.0、versionCode 2、无网络权限、备份关闭、v2 签名有效、包含 arm64-v8a / armeabi-v7a / x86_64 三种 ABI。

## 已知边界与后续可选项

- 当前界面仅提供中文和 24 小时制，记录按手机当前本地时区展示和按自然日拆分。
- 主题首次启动跟随系统；手动切换后会记住手动选择，不再随系统明暗变化。
- APK 使用本地调试证书签名，上架前需替换为正式发布密钥。
- 无导出、导入、云同步、Widget 或通知提醒；卸载会丢失数据。
- 若经常一天记录很多段或多年使用，可后续把快照存储迁移到 SQLite，并保持现有 JSON 解码器作为升级迁移入口。

## 第三方资源

- UI 数字与西文字体使用 [Outfit](https://github.com/Outfitio/Outfit-Fonts)，SIL Open Font License 1.1，许可全文见 [assets/fonts/OFL.txt](assets/fonts/OFL.txt)。
- 图标、启动图和品牌符号均为本项目生成，脚本见 [tool/generate_icons.py](tool/generate_icons.py)。
- 中文回退到 Android 系统字体（Noto Sans CJK / 厂商系统字体），未打包额外中文字体。
