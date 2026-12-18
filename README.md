# TelemetryCleaner Helper

通过 adb 免 Root 卸载安卓手机运营商注册 / 遥测类预装组件的辅助脚本。卸载清单与
[Eynnzerr/TelemetryCleaner](https://github.com/Eynnzerr/TelemetryCleaner) 内置清单一致；
`pm uninstall` 卸载不动时，调用 TelemetryCleaner APK 里的
`com.eynnzerr.telemetrycleaner.shell.PackageUninstaller` 作为兜底。

**本仓库只包含辅助脚本与文档，不附带 APK。** 兜底 APK 来自上游项目
（[Releases](https://github.com/Eynnzerr/TelemetryCleaner/releases)），运行时自动下载，
其版权与许可（MIT）归上游作者所有。

## 使用前准备

- 一台电脑，已安装 `bash`、`adb`、`python3` 和 `curl`。macOS 可用
  `brew install android-platform-tools` 安装 adb。
- 一根支持数据传输的 USB 数据线。
- 手机已在开发者选项中开启「USB 调试」，连接电脑后在手机弹窗中允许调试。
- 首次运行时能访问 GitHub，以便脚本自动下载兜底 APK。无法访问时，可从
  [上游 Releases](https://github.com/Eynnzerr/TelemetryCleaner/releases) 手动下载 APK，
  按 `TelemetryCleaner-v1.7.apk` 命名后与脚本放在同一目录。

## 下载与操作（4 步）

1. **下载并解压整个项目**：打开
   [项目页面](https://github.com/gaochenx-web/telemetry-cleaner-helper)，点击
   **Code → Download ZIP**，或直接下载
   [main 分支 ZIP](https://github.com/gaochenx-web/telemetry-cleaner-helper/archive/refs/heads/main.zip)。
   解压后得到的 `uninstall.sh` 和 `version.txt` 就是运行所需的两个仓库文件，
   请保持它们在同一目录。**不需要单独下载 APK**，脚本会自动处理。

   如果选择分别下载文件，也必须同时下载 `uninstall.sh` 和 `version.txt`，
   并放进同一个文件夹。

2. **确认依赖已安装**：macOS 未安装 adb 时执行：

   ```bash
   brew install android-platform-tools
   ```

3. **连接手机**：用数据线连接电脑，在手机上允许 USB 调试。可执行
   `adb devices` 检查，设备状态应显示为 `device`；若显示 `unauthorized`，
   请在手机上确认授权弹窗。

4. **运行脚本**：在终端进入解压后的目录，然后执行：

   ```bash
   cd telemetry-cleaner-helper-main
   chmod +x uninstall.sh
   ./uninstall.sh
   ```

   默认处理所有已授权连接的设备。只处理其中一台时，把 `adb devices` 显示的
   序列号作为参数：

   ```bash
   ./uninstall.sh <序列号>
   ```

首次运行会自动下载兜底 APK 到脚本所在目录，之后可直接复用。脚本按固定清单
卸载，执行前请先阅读下面的「注意事项」。

## 与上游 App 操作方式的对比

上游 TelemetryCleaner 是手机端 App：安装 App、启动并授权 Shizuku（或 Root、可选
Dhizuku 增强），再在界面里扫描、卸载、恢复。本仓库把同一份清单与兜底能力放到
电脑端脚本里执行，操作方式上的差异：

| 对比项 | 上游 App | 本仓库脚本 |
| --- | --- | --- |
| 手机端安装 | TelemetryCleaner、Shizuku（可选 Dhizuku） | 不装任何应用，仅授权 USB 调试 |
| 服务维护 | Shizuku 需启动，重启后需重新启动 | 无，数据线连上即用 |
| 操作方式 | 手机屏幕逐台操作 | 电脑一条命令，批量处理所有已授权设备 |
| 用户空间 | 界面手动选择 | 自动遍历全部用户 |
| 卸载兜底 | Shizuku Binder / app_process，可选 Dhizuku / Root | `pm uninstall` + 上游同源 app_process 兜底类；有 Root 自动改用 Root |
| 恢复 | 界面一键恢复 | 手动 `cmd package install-existing` |

这种方式的好处：

- **手机端零安装、零残留**：不用装 App 和 Shizuku；兜底 APK 只临时 push 到
  `/data/local/tmp`，用完即删。
- **没有启动与维护成本**：不用无线调试启动 Shizuku、也不用重启后重启动；
  USB 调试授权一次长期有效。
- **批量、幂等**：一次处理多台设备、全部用户；没装跳过、重跑跳过，
  适合刷机后复查或帮别人操作。
- **透明可审计**：开源 bash，清单和每条 adb 命令一目了然，执行前可审查，
  输出便于留存反馈。

局限、适合用原版的情形：

- 本方式需要电脑和数据线；原版启动 Shizuku 后可完全在手机上完成。
- 没有图形界面：不能查看组件权限、不能逐项勾选，脚本按清单全量卸载。
- vivo `com.vivo.devicereg` 等受系统保护的组件会拦截 shell 身份，兜底与纯 Shizuku
  同级，可能仍被卸不掉。已 Root 设备脚本会自动走 Root 通道处理；未 Root 设备可考虑
  原版 App 的 Dhizuku 增强（仅主空间，vivo 路径待社区验证）。
- OPPO Find X9 Ultra（PMA110）实测：`com.oplus.olc` 会被
  `OplusForbidUninstallAppManager` 以 customize protect app 拦截，普通 `pm uninstall`
  与 v1.7 `app_process` 兜底均无法删除；脚本会报告失败，手机端临时 APK 正常清理。
- 本脚本当前未集成 Dhizuku。上游在 PGEM10 上通过 Dhizuku Device Owner 通道实现了
  主空间（用户 0）免 Root 卸载和恢复，但需要安装并激活 Dhizuku、在上游 App 中启用
  Dhizuku 增强；系统分身等其他用户仍需 Root，停用或隐藏仍会被拦截。详见
  [OLC 保护分析](https://github.com/Eynnzerr/TelemetryCleaner/blob/main/docs/reports/oplus-olc-protection.md)。
  将该通道接入本脚本需要另行开发手机端辅助 APK，本仓库当前未提供；Find X9 Ultra 的
  Dhizuku 路径尚未实测。

## 行为说明

- 每台设备先探测一次 Root（`su -c id`，最多等 20 秒）。可用则本次全部卸载改走
  `su -c 'pm uninstall --user <uid>'`（UID 0），覆盖系统分身等全部用户，也能处理
  vivo `com.vivo.devicereg` 这类拦截 shell 身份的组件；首次探测可能需要在手机上
  允许 shell 的 Root 授权。没有 Root 或拒绝授权时，行为与原来完全一致。
- 遍历设备上的所有 Android 用户（含主用户以外的用户），只卸载清单内的包；
  没装的跳过，重复执行也是跳过。
- 是否已安装按 `dumpsys package <包名>` 的按用户 `installed=` 状态判断，而不是
  `pm list packages`：部分 ROM（实测 ColorOS 17 / Android 17）会把
  `com.coloros.regservice` 等运营商组件从 `pm list packages` 里隐藏，用它会漏卸并误报「完成」。
- 按用户卸载（`pm uninstall --user <uid>`），系统分区里的安装包保留。想装回来时：

  ```bash
  adb shell cmd package install-existing <包名>
  ```

- 命令行卸载失败时，把兜底 APK push 到 `/data/local/tmp/telemetry-cleaner-helper.apk`，
  先读取该包已安装的 versionCode，再按上游 v1.7 的三参约定
  （`<package> <userId> <versionCode>`）用 `app_process` 运行兜底类，结束后删除该临时文件；
  读不到 versionCode 时跳过兜底并计入失败，避免误删。
- 兜底 APK 优先使用本目录下的 `TelemetryCleaner-<版本>.apk`（版本记录在 `version.txt`）；
  否则查询上游最新 Release 并下载。下载失败、或新版本不含兜底类时，继续用本地兜底程序。
  也可以手动把 APK 放到脚本同目录离线使用。

## 卸载清单

```
com.mobiletools.systemhelper
com.oppo.ctautoregist
com.coloros.regservice
com.oplus.olc
com.xiaomi.registration
com.miui.dmregservice
com.xiaomi.security.onetrack
com.miui.misightservice
com.miui.analytics
com.vivo.devicereg
com.huawei.android.UEInfoCheck
com.huawei.android.AutoRegSms
com.huawei.regservice
com.hihonor.android.UEInfoCheck
com.hihonor.android.AutoRegSms
com.hihonor.regservice
com.meizu.regservice
com.motorola.regservice
cn.nubia.register
```

## 注意事项

- 只用于自己的、已授权 USB 调试的设备；未经他人允许不要操作他人设备。
- 卸载运营商注册组件可能影响部分功能（运营商自注册、通话录音等），已知反馈见下，并非全部。
- 有用户反馈 `com.vivo.devicereg` 卸载后通话录音失效，脚本会提示但仍继续卸载。
- 与上游保持一致：不要往清单里加入 `com.qualcomm.qti.services.systemhelper`。
- 卸载运营商注册组件可能影响相关运营商功能，操作前请自行评估风险。

## 文件

| 文件 | 说明 |
| --- | --- |
| `uninstall.sh` | 辅助卸载脚本 |
| `version.txt` | 本地兜底 APK 的版本记录 |

## 许可

本仓库的脚本与文档采用 [MIT License](LICENSE)。
TelemetryCleaner APK 由上游项目以其自身许可（MIT）提供，本仓库不再分发。