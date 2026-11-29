# TelemetryCleaner Helper

通过 adb 免 Root 卸载安卓手机运营商注册 / 遥测类预装组件的辅助脚本。卸载清单与
[Eynnzerr/TelemetryCleaner](https://github.com/Eynnzerr/TelemetryCleaner) 内置清单一致；
`pm uninstall` 卸载不动时，调用 TelemetryCleaner APK 里的
`com.eynnzerr.telemetrycleaner.shell.PackageUninstaller` 作为兜底。

**本仓库只包含辅助脚本与文档，不附带 APK。** 兜底 APK 来自上游项目
（[Releases](https://github.com/Eynnzerr/TelemetryCleaner/releases)），运行时自动下载，
其版权与许可（MIT）归上游作者所有。

## 环境要求

- bash、adb、python3、curl
- 手机用数据线连接电脑，开启并授权 USB 调试
- macOS 安装 adb：`brew install android-platform-tools`

## 用法

```bash
./uninstall.sh            # 处理所有已授权的设备
./uninstall.sh <序列号>    # 只处理指定设备
```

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
  先读取该包已安装的 versionCode，再按上游 v1.6 的三参约定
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
com.xiaomi.registration
com.miui.dmregservice
com.vivo.devicereg
com.huawei.android.UEInfoCheck
com.huawei.android.AutoRegSms
com.huawei.regservice
com.hihonor.android.UEInfoCheck
com.hihonor.android.AutoRegSms
com.hihonor.regservice
com.meizu.regservice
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