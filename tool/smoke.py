"""Drives the release APK on an Android device or emulator through adb.

    python3 tool/smoke.py build/app/outputs/flutter-apk/app-x86_64-release.apk

Finds controls by their accessibility label, so it also proves that the app is
usable with a screen reader. Screenshots go to smoke/.
"""
import os, re, subprocess, sys, time

PKG = 'com.drimad.deemadraw'
os.makedirs('smoke', exist_ok=True)

def adb(*a, out=False, check=True):
    r = subprocess.run(['adb', *a], capture_output=True, check=check)
    return r.stdout if out else r.stdout.decode(errors='replace')

def shot(n):
    open(f'smoke/{n}.png', 'wb').write(adb('exec-out', 'screencap', '-p', out=True))
    print('shot', n, flush=True)

def nodes():
    adb('shell', 'uiautomator', 'dump', '/sdcard/ui.xml', check=False)
    x = adb('shell', 'cat', '/sdcard/ui.xml', check=False)
    return [((m[1] + ' ' + m[2]).strip(), [int(v) for v in re.findall(r'\d+', m[3])]) for m in re.finditer(r'text="([^"]*)"[^>]*?content-desc="([^"]*)"[^>]*?bounds="([^"]*)"', x)]

def find(label, tries=12):
    for _ in range(tries):
        hit = [(t, b) for t, b in nodes() if label in t and b[2] > b[0]]
        if hit:
            return min(hit, key=lambda h: (h[1][2] - h[1][0]) * (h[1][3] - h[1][1]))[1]
        time.sleep(2)
    shot('missing'); print('visible:', [t for t, _ in nodes()])
    raise SystemExit(f'not found: {label}')

def tap(label, wait=2):
    b = find(label)
    adb('shell', 'input', 'tap', str((b[0] + b[2]) // 2), str((b[1] + b[3]) // 2)); time.sleep(wait)

def alive():
    log = adb('logcat', '-d', '-s', 'AndroidRuntime:E', 'flutter:E')
    assert PKG in adb('shell', 'pidof', PKG, check=False) or adb('shell', 'pidof', PKG, check=False).strip(), log[-3000:]
    assert 'FATAL EXCEPTION' not in log, log[-3000:]

adb('install', '-r', '-g', sys.argv[1]); adb('logcat', '-c')
adb('shell', 'am', 'start', '-W', '-n', f'{PKG}/.MainActivity'); time.sleep(8)
find('شنو نرسم اليوم'); shot('1_home')
tap('تحدي اليوم'); shot('2_detail')
tap('أرسمها على الورق', 6)
if any('Got it' in t for t, _ in nodes()): tap('Got it')  # Android's one-time full-screen tip
find('أكملت الرسمة'); shot('3_camera')
tap('اكتشاف الورقة', 7); shot('4_paper')
adb('shell', 'input', 'keyevent', 'KEYCODE_HOME'); time.sleep(3)
adb('shell', 'am', 'start', '-n', f'{PKG}/.MainActivity'); time.sleep(5)
find('إخفاء الرسمة'); shot('5_resumed')
if any('هذه زوايا ورقتي' in t for t, _ in nodes()): tap('هذه زوايا ورقتي')
tap('أكملت الرسمة', 6); shot('6_photo')
tap('احفظها في ألبومي', 4); shot('7_reward')
alive()
adb('shell', 'am', 'force-stop', PKG)
adb('shell', 'am', 'start', '-W', '-n', f'{PKG}/.MainActivity'); time.sleep(8)
tap('إنجازاتي', 3); shot('8_album')
alive()
adb('shell', 'pm', 'revoke', PKG, 'android.permission.CAMERA'); time.sleep(1)
adb('shell', 'am', 'start', '-W', '-n', f'{PKG}/.MainActivity'); time.sleep(8)
tap('تحدي اليوم'); tap('أرسمها على الورق', 8); shot('9_permission')
for _ in range(10):  # refuse the system prompt, by any of its wordings
    no = [t for t, _ in nodes() if t.strip() in ("Don\u2019t allow", "Don't allow", 'Deny', "Don&apos;t allow")]
    if no: tap(no[0].strip(), 3); break
    time.sleep(2)
find('نحتاج إلى إذن الكاميرا'); shot('10_refused')
tap('ارسم فوق شاشة مضيئة', 3); find('أكملت الرسمة'); shot('11_light')
alive()
print('SMOKE OK')
