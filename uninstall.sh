#!/bin/bash
# 手机用数据线连上这台电脑，并在手机上允许 USB 调试后执行：
#   ./uninstall.sh
#   ./uninstall.sh <序列号>    只处理这一台
#
# 只卸载下面清单里的运营商注册 / 遥测组件。某个包没装就跳过，已经卸过再跑也是跳过。
# 系统分区里的安装包会保留。某个包想装回来时：
#   adb shell cmd package install-existing <包名>
#
# 已 Root（Magisk / KernelSU 等）的设备会自动改用 Root 卸载，覆盖全部用户；
# 首次探测时请在手机上允许 shell 的 Root 授权。

set -u

ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION_FILE="$ROOT/version.txt"
REMOTE_APK="/data/local/tmp/telemetry-cleaner-helper.apk"
HELPER_CLASS="com.eynnzerr.telemetrycleaner.shell.PackageUninstaller"
RELEASE_API="https://api.github.com/repos/Eynnzerr/TelemetryCleaner/releases/latest"

LOCAL_VERSION=""
if [[ -f "$VERSION_FILE" ]]; then
  LOCAL_VERSION="$(tr -d '[:space:]' < "$VERSION_FILE")"
fi
APK=""
if [[ -n "$LOCAL_VERSION" && -f "$ROOT/TelemetryCleaner-${LOCAL_VERSION}.apk" ]]; then
  APK="$ROOT/TelemetryCleaner-${LOCAL_VERSION}.apk"
else
  for candidate in "$ROOT"/TelemetryCleaner-v*.apk; do
    [[ -f "$candidate" ]] || continue
    APK="$candidate"
    LOCAL_VERSION="$(basename "$candidate" .apk)"
    LOCAL_VERSION="${LOCAL_VERSION#TelemetryCleaner-}"
    break
  done
fi

# 与 TelemetryCleaner 内置清单一致。不要加入 com.qualcomm.qti.services.systemhelper。
PACKAGES=(
  "com.mobiletools.systemhelper"
  "com.oppo.ctautoregist"
  "com.coloros.regservice"
  "com.oplus.olc"
  "com.xiaomi.registration"
  "com.miui.dmregservice"
  "com.xiaomi.security.onetrack"
  "com.miui.misightservice"
  "com.miui.analytics"
  "com.vivo.devicereg"
  "com.huawei.android.UEInfoCheck"
  "com.huawei.android.AutoRegSms"
  "com.huawei.regservice"
  "com.hihonor.android.UEInfoCheck"
  "com.hihonor.android.AutoRegSms"
  "com.hihonor.regservice"
  "com.meizu.regservice"
  "com.motorola.regservice"
  "cn.nubia.register"
)

apk_has_helper() {
  python3 - "$1" <<'PY'
import sys
import zipfile
needle = b"com/eynnzerr/telemetrycleaner/shell/PackageUninstaller"
try:
    archive = zipfile.ZipFile(sys.argv[1])
except Exception:
    sys.exit(1)
for name in archive.namelist():
    if name.endswith(".dex") and needle in archive.read(name):
        sys.exit(0)
sys.exit(1)
PY
}

update_apk() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "没有 python3，跳过更新检查。"
    return 0
  fi
  local meta
  if ! meta="$(curl -fsSL --max-time 20 --retry 2 -A "telemetry-cleaner-uninstall" "$RELEASE_API")"; then
    echo "连不上 GitHub，继续用本地兜底程序${LOCAL_VERSION:+（${LOCAL_VERSION}）}。"
    return 0
  fi
  local parsed tag url
  if ! parsed="$(printf '%s' "$meta" | python3 -c '
import json, sys
release = json.load(sys.stdin)
tag = release.get("tag_name") or ""
url = ""
for asset in release.get("assets") or []:
    if str(asset.get("name", "")).endswith(".apk"):
        url = asset.get("browser_download_url") or ""
        break
print(tag)
print(url)
')"; then
    echo "没有读到 GitHub 上的版本，继续用本地兜底程序。"
    return 0
  fi
  tag="$(printf '%s\n' "$parsed" | sed -n '1p')"
  url="$(printf '%s\n' "$parsed" | sed -n '2p')"
  if [[ -z "$tag" || -z "$url" ]]; then
    echo "没有读到 GitHub 上的版本，继续用本地兜底程序。"
    return 0
  fi
  if [[ -n "$APK" && -f "$APK" && "$tag" == "$LOCAL_VERSION" ]]; then
    echo "兜底程序已是最新：$tag"
    return 0
  fi
  echo "发现版本 ${tag}，正在更新兜底程序…"
  local partial="$ROOT/TelemetryCleaner-${tag}.apk.partial"
  local dest="$ROOT/TelemetryCleaner-${tag}.apk"
  if ! curl -fL --retry 3 --max-time 180 -A "telemetry-cleaner-uninstall" -o "$partial" "$url"; then
    rm -f "$partial"
    echo "下载失败，继续用本地兜底程序。"
    return 0
  fi
  if ! apk_has_helper "$partial"; then
    rm -f "$partial"
    echo "新版本里没有原来的卸载类，继续用本地兜底程序。"
    return 0
  fi
  mv -f "$partial" "$dest"
  local old
  for old in "$ROOT"/TelemetryCleaner-v*.apk; do
    [[ -f "$old" && "$old" != "$dest" ]] && rm -f "$old"
  done
  printf '%s\n' "$tag" > "$VERSION_FILE"
  APK="$dest"
  LOCAL_VERSION="$tag"
  echo "已更新到 $tag"
}

update_apk

if [[ -z "$APK" || ! -f "$APK" ]]; then
  echo "没有可用的兜底程序。需要能访问 GitHub，或把 APK 放在：$ROOT"
  exit 1
fi
if [[ ! -f "$VERSION_FILE" && -n "$LOCAL_VERSION" ]]; then
  printf '%s\n' "$LOCAL_VERSION" > "$VERSION_FILE"
fi
if ! command -v adb >/dev/null 2>&1; then
  echo "找不到 adb。先安装：brew install android-platform-tools"
  exit 1
fi

adb start-server >/dev/null

declare -a SERIALS=()
if [[ $# -ge 1 ]]; then
  SERIALS+=("$1")
else
  while IFS= read -r serial; do
    [[ -n "$serial" ]] && SERIALS+=("$serial")
  done < <(adb devices | awk 'NR>1 && $2=="device" {print $1}')
fi

if [[ ${#SERIALS[@]} -eq 0 ]]; then
  unauthorized="$(adb devices | awk 'NR>1 && $2=="unauthorized" {print $1}')"
  if [[ -n "$unauthorized" ]]; then
    echo "手机已连上，但还没允许 USB 调试。请在手机上点「允许」。"
  else
    echo "没有检测到已授权的手机。请用数据线连接，并打开 USB 调试。"
  fi
  exit 1
fi

failed=0

shell_out() {
  local serial="$1"
  shift
  adb -s "$serial" shell "$@" | tr -d '\r'
}

# 探测设备是否有可用 Root。su 授权弹窗无人处理时可能挂起，这里最多等 20 秒；
# 探测成功即代表 shell 已被持续授权，后续 su 调用不会再弹窗。
root_works() {
  local serial="$1"
  local tmp pid waited=0 out
  tmp="$(mktemp)" || return 1
  adb -s "$serial" shell "su -c id" >"$tmp" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null && (( waited < 20 )); do
    sleep 1
    waited=$((waited + 1))
  done
  if kill -0 "$pid" 2>/dev/null; then
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    rm -f "$tmp"
    return 1
  fi
  wait "$pid" 2>/dev/null
  out="$(tr -d '\r' < "$tmp")"
  rm -f "$tmp"
  [[ "$out" == *"uid=0"* ]]
}

# 用 dumpsys 的按用户 installed 状态判断，而不是 pm list packages：
# 部分 ROM（如 ColorOS 17）会把运营商组件从 pm list packages 里隐藏，
# 已安装的组件会被误判为没装而跳过，卸载后的复查也会失真。
is_installed() {
  local serial="$1" uid="$2" pkg="$3"
  local state
  state="$(shell_out "$serial" "dumpsys package $pkg" | sed -n "s/^ *User $uid: .*installed=\([a-z]*\).*/\1/p" | head -n 1)"
  [[ "$state" == "true" ]]
}

installed_version_code() {
  local serial="$1" pkg="$2"
  shell_out "$serial" "dumpsys package $pkg" | sed -n 's/.*versionCode=\([0-9][0-9]*\).*/\1/p' | head -n 1
}

helper_pushed=0

ensure_helper() {
  local serial="$1"
  if [[ "$helper_pushed" -eq 1 ]]; then
    return 0
  fi
  if ! adb -s "$serial" push "$APK" "$REMOTE_APK" >/dev/null; then
    echo "  无法把兜底程序传到手机"
    return 1
  fi
  helper_pushed=1
}

remove_helper() {
  local serial="$1"
  if [[ "$helper_pushed" -eq 1 ]]; then
    adb -s "$serial" shell "rm -f $REMOTE_APK" >/dev/null 2>&1 || true
    helper_pushed=0
  fi
}

for serial in "${SERIALS[@]}"; do
  market="$(shell_out "$serial" getprop ro.vendor.oplus.market.name)"
  if [[ -z "$market" ]]; then
    market="$(shell_out "$serial" getprop ro.product.marketname)"
  fi
  if [[ -z "$market" ]]; then
    market="$(shell_out "$serial" getprop ro.product.model)"
  fi
  echo "$market ($serial)"

  use_root=0
  if root_works "$serial"; then
    use_root=1
    echo "  检测到可用 Root，本次改用 Root 卸载（覆盖全部用户）"
  fi

  users="$(shell_out "$serial" pm list users | sed -n 's/.*UserInfo{\([0-9][0-9]*\):.*/\1/p')"
  if [[ -z "$users" ]]; then
    users="0"
  fi

  while IFS= read -r uid; do
    [[ -z "$uid" ]] && continue
    echo "  用户 $uid"
    for pkg in "${PACKAGES[@]}"; do
      if ! is_installed "$serial" "$uid" "$pkg"; then
        continue
      fi
      if [[ "$pkg" == "com.vivo.devicereg" ]]; then
        echo "  $pkg 有用户反馈卸载后通话录音失效，仍继续卸载"
      fi
      if [[ "$use_root" -eq 1 ]]; then
        result="$(shell_out "$serial" "su -c 'pm uninstall --user $uid $pkg'")"
      else
        result="$(shell_out "$serial" "pm uninstall --user $uid $pkg")"
      fi
      if [[ "$result" == "Success" ]] && ! is_installed "$serial" "$uid" "$pkg"; then
        echo "  $pkg 已卸载"
        continue
      fi
      echo "  $pkg 命令卸载未成功（${result}），改用兜底程序"
      if ! ensure_helper "$serial"; then
        failed=1
        continue
      fi
      vc="$(installed_version_code "$serial" "$pkg")"
      if [[ -z "$vc" ]]; then
        echo "  $pkg 读不到 versionCode，跳过兜底"
        failed=1
        continue
      fi
      helper="$(shell_out "$serial" "CLASSPATH=$REMOTE_APK /system/bin/app_process /system/bin $HELPER_CLASS $pkg $uid $vc")"
      echo "  $helper"
      sleep 1
      if is_installed "$serial" "$uid" "$pkg"; then
        echo "  $pkg 仍在"
        failed=1
      else
        echo "  $pkg 已卸载"
      fi
    done
  done <<< "$users"

  remove_helper "$serial"
  echo
done

if [[ "$failed" -ne 0 ]]; then
  echo "有组件没有卸掉。把上面的输出留着。"
  exit 1
fi
echo "完成。清单里还装着的组件都已卸掉；没出现的包是这台手机上本来就没有。"
