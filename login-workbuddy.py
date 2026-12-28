#!/usr/bin/env python3
"""给 Vibe Learning 登录一份独立的 WorkBuddy Code CLI 凭据（只支持 Mac）。

用法：
    python3 login-workbuddy.py

为什么用独立凭据（数据目录下的 codebuddy-auth.info）：
- codebuddy 每次启动都会立刻刷新一次令牌（AuthRefresh trigger=immediate）。
- 如果和终端里开着的 codebuddy、桌面 WorkBuddy 或其它同时启动的进程共用一份凭据，
  多个进程会拿同一个旧 refresh token 去刷新，服务端判为「令牌重用」直接吊销整个会话（报 401 / 请重新登录）。
- 登录完成后本脚本会等 TUI 打印「Successfully signed in.」，再让它正常退出并确认进程结束才退出。
"""
import fcntl
import glob
import json
import os
import pty
import re
import select
import shutil
import signal
import struct
import subprocess
import sys
import termios
import time

DATA = os.path.abspath(os.environ.get('VIBE_LEARNING_HOME') or os.path.join(os.path.expanduser('~'), '.vibe-learning'))
CRED = os.path.join(DATA, 'codebuddy-auth.info')
CFG = os.path.join(DATA, 'codebuddy-config')
WORK = os.path.join(DATA, '_login_work')
CB = (os.environ.get('VIBE_LEARNING_CODEBUDDY') or shutil.which('codebuddy')
      or (os.path.expanduser('~/.npm-global/bin/codebuddy') if os.path.exists(os.path.expanduser('~/.npm-global/bin/codebuddy')) else None))

if not CB or not os.path.exists(CB):
    print('✗ 找不到 codebuddy（WorkBuddy Code CLI）。先运行 npm install -g @tencent-ai/codebuddy-code 安装。', file=sys.stderr)
    sys.exit(1)

os.makedirs(DATA, exist_ok=True)
os.makedirs(CFG, exist_ok=True)
os.makedirs(WORK, exist_ok=True)
settings_path = os.path.join(CFG, 'settings.json')
settings = {}
if os.path.exists(settings_path):
    try:
        settings = json.load(open(settings_path))
    except Exception:
        settings = {}
settings['http.proxySupport'] = 'off'
with open(settings_path, 'w') as f:
    json.dump(settings, f, indent=2, ensure_ascii=False)
    f.write('\n')

keep = ('HOME', 'USER', 'LOGNAME', 'SHELL', 'PATH', 'TERM', 'TMPDIR', 'LANG', 'LC_CTYPE', 'LC_ALL')
env = {k: os.environ[k] for k in keep if os.environ.get(k)}
extra_bin = os.path.expanduser('~/.npm-global/bin') + ':/usr/local/bin'
env['PATH'] = extra_bin + (':' + env['PATH'] if env.get('PATH') else '')
env['TERM'] = 'xterm-256color'
env.setdefault('LANG', 'zh_CN.UTF-8')
env['CODEBUDDY_AUTH_FILE_PATH'] = CRED
env['CODEBUDDY_CONFIG_DIR'] = CFG

# 清掉旧凭据与残留临时文件，避免登录时新旧会话互相替换触发吊销
for p in [CRED] + glob.glob(CRED + '.*') + glob.glob(os.path.join(DATA, '.codebuddy-auth.info.*')):
    try:
        if os.path.isdir(p):
            os.rmdir(p)
        else:
            os.remove(p)
    except Exception:
        pass

pid, fd = pty.fork()
if pid == 0:
    os.chdir(WORK)
    os.execvpe(CB, [CB], env)

fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack('HHHH', 50, 200, 0, 0))

buf = b''
flags = set()
trust_at = time.time()
url_at = 0.0


def clean(b):
    s = b.decode('utf-8', 'ignore')
    s = re.sub(r'\x1b\[[0-9;?]*[a-zA-Z]', '', s)
    s = re.sub(r'\x1b\][^\x07\x1b]*(\x07|\x1b\\)?', '', s)
    s = re.sub(r'\x1b[()][A-Za-z0-9]', '', s)
    s = s.replace('\r', '\n')
    s = re.sub(r'[ \t]+', ' ', s)
    return re.sub(r'\n{3,}', '\n\n', s)


def send(s):
    try:
        os.write(fd, s.encode())
    except OSError:
        pass


def drain_once(timeout=0.3):
    global buf
    r, _, _ = select.select([fd], [], [], timeout)
    if r:
        try:
            d = os.read(fd, 65536)
            if d:
                buf += d
                return True
        except OSError:
            pass
    return False


def stop_tui():
    # /exit 正常退出不会调 /logout 吊销服务端会话；15 秒不退再用 SIGKILL 兜底（同样不触发登出回调）
    send('/exit\r')
    deadline = time.time() + 15
    while time.time() < deadline:
        drain_once(0.3)
        try:
            wp, _ = os.waitpid(pid, os.WNOHANG)
            if wp == pid:
                return True
        except OSError:
            return True
    try:
        os.killpg(pid, signal.SIGKILL)
    except OSError:
        try:
            os.kill(pid, signal.SIGKILL)
        except OSError:
            pass
    try:
        os.waitpid(pid, 0)
    except OSError:
        pass
    return False


print('请在浏览器里完成 WorkBuddy / 腾讯云 CodeBuddy 登录授权。', flush=True)
ok = False
fail_msg = ''
t0 = time.time()
while time.time() - t0 < 600:
    drain_once(0.5)
    text = clean(buf)
    tail = text[-3000:]

    if 'trust' not in flags and 'Do you trust the files' in tail:
        send('\r')
        flags.add('trust')
        trust_at = time.time()
        continue

    if 'method' not in flags and 'Select login method' in tail:
        send('\r')  # 默认第一项 Chinese Site
        flags.add('method')
        time.sleep(0.5)
        continue

    if 'login' not in flags and 'method' not in flags and 'Waiting for auth' not in tail and time.time() - trust_at > 6:
        send('/login\r')
        flags.add('login')

    urls = re.findall(r'https://(?:copilot\.tencent\.com|www\.codebuddy\.cn)/login\?[^\s\'"<>\x1b\x07]+', text)
    if urls and url_at == 0:
        url_at = time.time()
        print('登录链接（如浏览器没自动打开，请手动访问）：\n' + urls[-1], flush=True)
        try:
            subprocess.run(['open', urls[-1]], timeout=5)
        except Exception:
            pass

    if url_at and os.path.exists(CRED) and 'Successfully signed in.' in text[-6000:]:
        stop_tui()
        ok = os.path.exists(CRED)
        break

    if 'Failed to login' in text[-1200:]:
        fail_msg = text[-300:]
        break

if not ok:
    stop_tui()
    print('✗ 登录未完成' + (('：' + clean(fail_msg)) if fail_msg else '（超时或窗口关闭）'), file=sys.stderr)
    sys.exit(1)

try:
    os.chmod(CRED, 0o600)
except OSError:
    pass
try:
    os.close(fd)
except OSError:
    pass
print('✓ 已登录 Vibe Learning 专用 WorkBuddy 凭据，登录窗口已完全退出。现在可以打开 Vibe Learning 提问了。')
