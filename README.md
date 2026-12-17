# 朝夕工时

> 把每一天的认真，记成看得见的时光。

一款本地优先的 Android 月度工时记录小工具，使用 Flutter 构建。上班时点一下开始，下班后点一下结束；月览页用热力日历和三项关键指标，把一个月的工作节奏看得清清楚楚；配色可以跟随系统壁纸，也可以在设置里换成自己喜欢的颜色。

[![Android CI](https://github.com/Talyra42/zhaoxi-worklog/actions/workflows/android.yml/badge.svg)](https://github.com/Talyra42/zhaoxi-worklog/actions/workflows/android.yml)
[![Latest release](https://img.shields.io/github/v/release/Talyra42/zhaoxi-worklog?label=release)](https://github.com/Talyra42/zhaoxi-worklog/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-1D4B3D.svg)](LICENSE)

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
- **外观设置**：设置页里可分别选择明暗模式（跟随系统 / 浅色 / 深色）和主题颜色（跟随系统 / 松绿 / 海蓝 / 靛紫 / 玫红 / 琥珀），选择会被记住。
- **系统动态取色**：Android 12+ 的「跟随系统」会读取系统壁纸强调色，整套界面随之变化；旧系统或读取失败时回退到松绿。
- **完整的自动配色**：强调色会联动计时卡片、按钮、选中状态、图标和热力色阶；生成配色时逐个校验文字对比度。
- **数据迁移**：设置页支持把全部工时导出为 JSON 备份文件，并在新设备上导入恢复；导出、导入都走 Android 系统文件选择器，不需要存储权限。
- **简洁的透明悬浮导航**：底部导航外层没有底色，三个标签是悬浮的毛玻璃胶囊；页面内容从导航后方穿过，滚到底部时也不会被遮挡。
- **克制的界面**：没有“仅本机保存”徽标、空月份引导、统计脚注等多余文案，只保留记录、查看和设置需要的内容。
- **完全离线**：不申请网络权限，无账号、无统计 SDK、无云同步；工时数据只写入应用私有存储，并显式关闭 Android 云备份与设备迁移。

## 界面截图

截图来自 Android 模拟器上的 release 构建，展示的是用于验收的演示数据；**交付 APK 不包含演示数据，首次打开为空记录**。示例中的「跟随系统」配色来自模拟器的系统壁纸强调色。

### 跟随系统配色 · 浅色

| 计时中 | 月览 · 热力图 | 设置 |
| --- | --- | --- |
| ![浅色计时](docs/screenshots/timer-active-light.png) | ![浅色月览](docs/screenshots/month-overview-light.png) | ![浅色设置](docs/screenshots/settings-light.png) |

更多浅色界面：[当日明细](docs/screenshots/day-detail-light.png) · [编辑记录](docs/screenshots/edit-session-light.png) · [首次打开](docs/screenshots/timer-empty-light.png) · [空月份](docs/screenshots/month-empty-light.png)

### 跟随系统配色 · 深色

| 计时中 | 月览 · 热力图 | 设置 |
| --- | --- | --- |
| ![深色计时](docs/screenshots/timer-active-dark.png) | ![深色月览](docs/screenshots/month-overview-dark.png) | ![深色设置](docs/screenshots/settings-dark.png) |

更多深色界面：[当日明细](docs/screenshots/day-detail-dark.png) · [编辑记录](docs/screenshots/edit-session-dark.png) · [首次打开](docs/screenshots/timer-empty-dark.png) · [空月份](docs/screenshots/month-empty-dark.png)

### 预设颜色

| 海蓝 · 浅色设置页 | 玫红 · 深色设置页 |
| --- | --- |
| ![海蓝浅色设置](docs/screenshots/settings-ocean-light.png) | ![玫红深色设置](docs/screenshots/settings-rose-dark.png) |

## 直接安装（仅 arm64）

在 [GitHub Releases](https://github.com/Talyra42/zhaoxi-worklog/releases/latest) 下载最新 arm64 APK：

- [zhaoxi-worklog-v1.2.0-arm64.apk](https://github.com/Talyra42/zhaoxi-worklog/releases/download/v1.2.0/zhaoxi-worklog-v1.2.0-arm64.apk)
- [SHA256SUMS.txt](https://github.com/Talyra42/zhaoxi-worklog/releases/download/v1.2.0/SHA256SUMS.txt)

发布包由 GitHub Actions 从 `v1.2.0` 标签构建并自动生成校验文件；本仓库不提交二进制 APK。

| 项目 | 值 |
| --- | --- |
| 应用名称 | 朝夕工时 |
| 版本 | 1.2.0（versionCode 2003，arm64 split） |
| 包名 | `com.zhaoxi.worklog` |
| 系统要求 | Android 7.0 及以上（minSdk 24，targetSdk 36）；仅 arm64-v8a 设备 |
| 处理器架构 | **仅 arm64-v8a**（APK 内只有该 ABI 的 `.so`） |
| APK 大小 | 18,817,454 字节（约 17.9 MB） |
| SHA-256 | `75d934fc3e83dd7014e5142670348caa7c92074738ccbaf3d7049429d2554fa8`（与 Release 的 `SHA256SUMS.txt` 一致） |

相比全量包（50.7 MB），仅 arm64 的 APK 体积减少了约 65%。x86_64 模拟器无法安装此包，模拟器调试可运行 `flutter run -d emulator-5554` 让 Flutter 自动构建对应的测试包。

安装或从旧版升级：

1. 把 APK 传到 Android 手机，在文件管理器中点开并按提示允许安装未知来源应用；覆盖安装即可保留原有记录和外观设置。
2. 或连接开启 USB 调试的 arm64 手机后执行：

   ```powershell
   adb install -r zhaoxi-worklog-v1.2.0-arm64.apk
   ```

> **签名说明**：此 APK 使用本地调试证书签名（v2 签名校验通过），适合个人侧载；它不是应用商店发布签名。若要上架或跨机器长期维护，请生成自己的发布密钥并用同一密钥签发后续版本。卸载应用或清除应用数据会删除应用内记录（请先在设置页导出备份）。

## 使用说明

### 1. 计时与补记

- 打开 App 后点 **开始计时**，界面每秒刷新本次时长；点击 **结束并保存** 后生成记录。
- 同一个时刻只允许一段计时。开始后可以退出、锁屏或强制结束应用，计时依据保存的绝对时间恢复。
- 计时中也可以点「补记」补上之前的时段；如果当天已有其他记录或计时，表单会自动选择不冲突的默认时间，也可自由调整。
- 在今天列表点任意已完成记录，或在日详情点编辑图标，可修改开始 / 结束日期和时间，也可删除。

### 2. 外观设置

- 底部 **设置** → **外观**：
  - **主题**：跟随系统（默认）、浅色、深色。
  - **主题颜色**：跟随系统（Android 12+ 读取壁纸强调色；不可用时回退松绿）、松绿、海蓝、靛紫、玫红、琥珀。
- 页面右上角的月亮 / 太阳按钮仍可快速切换明暗；所有选择立即生效并保存在本机，重启后保留。
- 配色引擎会把强调色扩展到计时卡片、选中胶囊、图标、按钮和热力色阶，并逐项校正文字对比度。

### 3. 月览与统计口径

- 点月份标题可任选 2000 年 1 月以来的月份；左右箭头逐月切换；浏览历史月份时可点「回到本月」。
- **本月总工时**：所选月份内所有记录的总时长，包含当前正在进行的计时。
- **办公天数**：所选月份里有实际工时（大于 0）的自然日数量；没有记录或只有零时长记录的日子不计入。
- **日均工时**：本月总工时 ÷ 办公天数，即按“有记录的工作日”求平均，不含空白日。界面上保留 1 位小数；若有记录但不足 0.05 小时，会显示 `<0.1`。
- **较上月**：只在已结束的月份、且上月有记录时显示。当前月尚未结束，因此不做“半个月对比上月整月”的展示。
- **热力图颜色**：无记录为空白底色；其余按当日总时长分为 5 档：小于 2.5 小时、2.5–5 小时、5–7.5 小时、7.5–9 小时、9 小时及以上。浅色模式越深、深色模式越亮表示工时越长。每格显示日期和当天小时数。
- 点按任意已到来的日期可查看详情并补记；未来日期不可点按、不可补记。

### 4. 跨日记录

- 统计时，记录在**本地时间零点**处切分：例如 12 月 16 日 22:00 到 12 月 17 日 06:30，会分别计为 16 日 2 小时、17 日 6 小时 30 分；若跨月则分别计入两个月。
- 日详情展示的是当天的切片与时长；点编辑会打开原始完整记录。正在进行的计时在跨过的两天都会标为进行中，昨天只统计到零点，今天实时累加。
- 补记和编辑会拒绝：结束不晚于开始、结束晚于当前时间、与已有记录重叠、与正在进行的计时重叠。

### 5. 导出与导入数据

- **导出**：设置 → 数据 → 导出数据。系统会打开“保存到…”界面，默认文件名为 `zhaoxi-worklog-YYYYMMDD-HHmm.json`，可存到 Downloads 或用户选择的位置。
  - 备份包含所有已完成记录；如果导出时有一段计时正在进行，它会以**导出时刻**为结束时间被冻结进备份（本机计时继续运行，不被打断）。
  - 导出成功后提示导出的段数；用户取消保存不会提示成功。
- **导入**：设置 → 数据 → 导入数据。选择朝夕工时的 JSON 备份后，会先显示备份时间、记录段数和总时长，确认「导入并替换」后才会写入。
  - 导入会**替换**当前设备上的全部记录以及正在进行的计时，不会与现有记录合并；写入失败会回滚，不破坏原数据。
  - 非 JSON、非朝夕备份、版本不支持、记录标识重复、字段损坏的文件会被拒绝并提示原因。
  - 单文件上限 5 MB、最多 50,000 段记录。备份只包含工时数据，不包含外观偏好。

备份文件格式（v1）：

```json
{
  "format": "zhaoxi-worklog-backup",
  "version": 1,
  "exportedAt": "2026-12-17T13:23:55.656560Z",
  "sessions": [
    { "id": "记录标识", "start": 1797510180000, "end": 1797513780000 }
  ]
}
```

## 数据与隐私

| 方面 | 实现 |
| --- | --- |
| 工时存储 | 应用私有 `SharedPreferences`（Android 端由 DataStore 后端实现），键 `zhaoxi_worklog_snapshot_v1`，带版本号的 JSON，时间为 Unix 毫秒 |
| 外观存储 | 同一私有存储，键 `zhaoxi_theme_mode_v1`、`zhaoxi_color_style_v1` |
| 网络 | release 清单**没有网络权限**，未引入任何网络 / 统计 / 广告 SDK；系统壁纸取色、文件选择都通过本机 MethodChannel / Android 系统界面完成 |
| 系统备份 | `android:allowBackup="false"`、`android:fullBackupContent="false"`，`data_extraction_rules.xml` 同时排除云备份与设备迁移 |
| 明文流量 | `android:usesCleartextTraffic="false"` |
| 写入可靠性 | 开始、停止、补记、修改、删除、导入后立即落盘；写入失败会回滚内存状态并提示 |
| 损坏数据 | 读取到损坏数据时停在错误页，不自动清空或覆盖原数据，可重试读取 |

**请注意**：应用内数据只在本机，不参与系统自动备份。卸载 / 清除应用数据或更换手机前，请先在设置页导出备份，再在新设备导入。备份文件本身不受应用管理，由用户自行保管；如果把它存到网盘，那是由系统文件选择器和你选择的服务完成的。

## 项目仓库与发布流程

- GitHub 仓库：[Talyra42/zhaoxi-worklog](https://github.com/Talyra42/zhaoxi-worklog)（public）
- 默认分支：`main`；当前发布标签：`v1.2.0`
- 变更记录：[CHANGELOG.md](CHANGELOG.md)
- v1.2.0 发布说明：[docs/releases/v1.2.0.md](docs/releases/v1.2.0.md)
- 许可证：[MIT](LICENSE)（应用代码）；字体许可见下方

提交历史按里程碑整理：`chore` 基线（v1.1.0）、`feat` 功能实现、`docs` 文档 / 截图整理、`ci` 发布流程修复。完整历史见 [Commits](https://github.com/Talyra42/zhaoxi-worklog/commits/main)。

`.gitignore` 排除了 `build/`、`dist/`、`.dart_tool/`、`android/local.properties`、签名文件（`*.jks` / `*.keystore` / `key.properties`）与环境变量文件；`.gitattributes` 统一源码行尾为 LF、图片 / 字体为二进制。**不要提交签名证书和密码。**

[.github/workflows/android.yml](.github/workflows/android.yml)：

- push 到 `main` 或提交 PR：在 Ubuntu 上运行 `flutter analyze` 与全部测试；
- 推送 `v*` 标签或手动触发 workflow：额外构建 `--split-per-abi --target-platform android-arm64` 的 arm64 APK 与 `SHA256SUMS.txt`，上传为构建产物；标签构建会通过内置 `GITHUB_TOKEN` 创建 GitHub Release 并附上 APK 和校验文件。

发布新版本：

1. 更新 `pubspec.yaml` 的版本号、`CHANGELOG.md` 和 README 中的版本信息；
2. 提交到 `main`：`git commit -am "release: vX.Y.Z"`；
3. 创建并推送标签：`git tag -a vX.Y.Z -m "朝夕工时 vX.Y.Z"`，`git push origin main vX.Y.Z`；
4. 在 GitHub Actions 与 Releases 中确认测试、arm64 构建和附件都成功。

正常的开发推送只需 `git push origin main`。CI 中的 Flutter / Android SDK 版本与本机保持一致；如果 GitHub 托管 runner 的 SDK 源后续变化，按 CI 日志调整即可。

## 开发

环境要求：Flutter 3.47.2（Dart 3.13.2）、Android SDK（compileSdk / targetSdk 36）、NDK 28.2.13676358、JDK 17 及以上。

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64
```

arm64 产物位于 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`，本地发布副本会复制到被 `.gitignore` 忽略的 `dist/`。需要给 x86_64 模拟器做本地验收时，可临时构建测试包：

```powershell
flutter build apk --release --target-platform android-x64
```

测试与常用检查：

```powershell
flutter test --reporter expanded        # 88 项测试：统计、持久化、配色、主题、备份、设置页与窄屏
python tool/generate_icons.py           # 重新生成图标（需要 Python + Pillow）
```

### 代码结构

```text
lib/
├── main.dart                          # 生产入口：初始化本地存储、外观偏好、系统强调色
├── app.dart                           # MaterialApp、动态明暗主题、系统栏、加载/错误页
├── models/work_session.dart           # WorkSession / ActiveSession / 数据快照
├── data/
│   ├── work_log_codec.dart            # 本地数据的版本化 JSON 与校验
│   ├── work_log_store.dart            # 工时存储接口 + SharedPreferences 实现
│   ├── theme_preference_store.dart    # 外观偏好存储接口 + SharedPreferences 实现
│   ├── backup_codec.dart              # 备份 JSON v1 的编解码、校验与文件名
│   ├── backup_file_gateway.dart       # 系统文件选择器通道（导出 / 导入）
│   └── system_accent_service.dart     # Android 12+ 系统壁纸强调色通道
├── logic/
│   ├── work_log_controller.dart       # 计时、补记、编辑、导入替换、落盘回滚
│   ├── work_stats.dart                # 自然日拆分、月度统计、补记默认时段建议
│   └── app_theme_controller.dart      # 明暗模式 + 强调色选择、偏好持久化、种子色解析
├── theme/
│   ├── app_theme.dart                 # AppColors（ThemeExtension）、fromSeed 配色引擎、组件主题
│   └── app_color_options.dart         # 跟随系统与 5 个预设色
├── screens/
│   ├── home_shell.dart                # 透明悬浮底部导航（计时 / 月览 / 设置）、生命周期
│   ├── timer_page.dart                # 计时页与今日记录
│   ├── month_page.dart                # 月度概览、月份导航
│   └── settings_page.dart             # 外观设置、颜色选择、数据导出与导入
├── widgets/
│   ├── brand_mark.dart                # 品牌符号、主题切换按钮、光晕背景
│   ├── month_heatmap_card.dart        # 自然月热力日历
│   ├── day_detail_sheet.dart          # 某日明细面板
│   ├── session_editor_sheet.dart      # 补记 / 编辑记录面板
│   ├── time_picker_sheet.dart         # 24 小时滚轮时间选择器
│   └── month_picker_sheet.dart        # 年份 / 月份选择面板
└── utils/formatters.dart              # 中文日期、时长与统计数字格式化
```

`android/app/src/main/kotlin/com/zhaoxi/worklog/MainActivity.kt` 实现了两个本机 MethodChannel：`com.zhaoxi.worklog/system_color` 读取系统强调色，`com.zhaoxi.worklog/files` 通过 Storage Access Framework 写入 / 读取用户选择的备份文件。

### 测试与验证

- `flutter analyze`：0 个问题。
- `flutter test`：88 项全部通过，覆盖：
  - 单日多段、跨午夜、跨月、跨年、长记录、零时长与闰年二月；
  - 总工时、办公天数、日均工时、进行中计时实时统计、热力等级阈值；
  - 开始 / 停止、进程重启恢复、写入失败回滚、补记 / 编辑 / 删除、重叠与未来时间校验、损坏数据保护；
  - 主题默认跟随系统、明暗切换、强调色切换与偏好持久化、非法偏好回退；
  - 动态配色引擎在全部预设色、常见系统壁纸色和随机色相下的文字 / 按钮 / 热力格对比度；
  - 备份编解码容错、正在进行的计时期末冻结、导入替换 / 回滚 / 取消 / 损坏文件、设置页完整操作流程；
  - 计时页、月览、月份选择、日详情、补记编辑、时间滚轮、透明导航、空月份与 320dp 窄屏布局。
- 在 Android 模拟器（API 37、1080×2400）用 x86_64 测试构建实际走查：系统壁纸强调色生效、海蓝 / 玫红 / 深色切换与重启保留、系统文件选择器导出 JSON、清空数据后导入恢复、月览同步更新。
- 本地 arm64 包与 GitHub Release 附件均用 `aapt2` / `apksigner` 核对：v1.2.0、versionCode 2003、**只包含 arm64-v8a 的四个 `.so`**、无网络权限、备份关闭、v2 签名有效；Release 附件的 SHA-256 与 `SHA256SUMS.txt` 一致。

## 已知边界与后续可选项

- 交付包只支持 arm64-v8a；Android 模拟器（x86_64）需使用测试构建，不能用该 APK 安装。
- 系统壁纸取色需要 Android 12+；旧系统选择「跟随系统」颜色时会回退松绿。
- 当前界面仅中文、24 小时制，记录按手机当前本地时区展示并按自然日拆分。
- APK 使用本地调试证书签名，上架前需替换为正式发布密钥。
- 导入为整体替换而非合并；备份不包含外观偏好；无自动备份、云同步、Widget 或通知提醒。
- 当前强调色支持「跟随系统」加 5 个预设色，暂不支持任意自定义取色盘；配色引擎已可按任意种子色生成，如需可继续加自定义选色。
- 若经常一天记录很多段或多年使用，可后续把快照存储迁移到 SQLite，并保留现有 JSON 解码器作为迁移入口。

## 第三方资源

- UI 数字与西文字体使用 [Outfit](https://github.com/Outfitio/Outfit-Fonts)，SIL Open Font License 1.1，许可全文见 [assets/fonts/OFL.txt](assets/fonts/OFL.txt)。
- 图标、启动图和品牌符号均为本项目生成，脚本见 [tool/generate_icons.py](tool/generate_icons.py)。
- 中文回退到 Android 系统字体（Noto Sans CJK / 厂商系统字体），未打包额外中文字体。
- 动态取色直接使用 Android 12+ 的 `system_accent1_500` 系统资源，不依赖第三方取色库。
