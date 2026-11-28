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

## 行为说明

- 遍历设备上的所有 Android 用户（含主用户以外的用户），只卸载清单内的包；
  没装的跳过，重复执行也是跳过。
- 按用户卸载（`pm uninstall --user <uid>`），系统分区里的安装包保留。想装回来时：

  ```bash
  adb shell cmd package install-existing <包名>
  ```

- 命令行卸载失败时，把兜底 APK push 到 `/data/local/tmp/telemetry-cleaner-helper.apk`，
  用 `app_process` 运行兜底类完成卸载，结束后删除该临时文件。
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