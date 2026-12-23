set -x
mkdir -p shots
PKG=example.chengchuan.chengchuan.mobile.cn
BT=$(ls -d $ANDROID_HOME/build-tools/* | sort -V | tail -1)
keytool -genkeypair -keystore /tmp/t.jks -storepass android -keypass android -alias t -keyalg RSA -validity 2 -dname CN=test
$BT/apksigner sign --ks /tmp/t.jks --ks-pass pass:android --out /tmp/a.apk dl/app-cn-release-unsigned.apk
$BT/aapt dump badging /tmp/a.apk | head -20
adb install /tmp/a.apk
snap() { sleep ${2:-4}; adb exec-out screencap -p > shots/$1.png; adb shell uiautomator dump /sdcard/u.xml >/dev/null; adb pull /sdcard/u.xml shots/$1.xml >/dev/null; grep -o 'text="[^"]\+"' shots/$1.xml | head -60; }
tap() { python3 - "$1" "$2" <<'PY'
import re,sys,subprocess
x=open(sys.argv[1]).read()
for m in re.finditer(r'(?:text|content-desc)="([^"]*)"[^>]*?bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',x):
    if re.fullmatch(sys.argv[2],m.group(1)):
        a,b,c,d=map(int,m.groups()[1:]); subprocess.run(['adb','shell','input','tap',str((a+c)//2),str((b+d)//2)]); break
PY
}
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
snap 1-first 20
for i in 2 3 4 5; do
  tap shots/$((i-1))-*.xml '同意.*|知道了|跳过.*|以后.*|暂不.*|开始使用|进入|允许|While using the app|Allow|Agree.*|Continue.*'
  snap $i-next 5
done
for t in '我的|设置|Me|Settings' '关于.*|About.*'; do tap "$(ls -t shots/*.xml | head -1)" "$t"; snap tab-$(echo "$t" | md5sum | cut -c1-4) 4; done
adb shell cmd uimode night yes; adb shell am force-stop $PKG; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; snap 6-dark 15
adb shell cmd locale set-app-locales $PKG --locales en-US; adb shell am force-stop $PKG; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; snap 7-english 15
adb shell cmd uimode night no; adb shell cmd locale set-app-locales $PKG --locales zh-CN; adb shell am force-stop $PKG; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; snap 8-chinese 15
adb shell input keyevent 3; sleep 3; adb shell input swipe 540 2000 540 200 300; snap 9-drawer 5
true
