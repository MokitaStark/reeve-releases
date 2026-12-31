#!/bin/sh
set -eu

export DISPLAY=":99"
W="${DISPLAY_WIDTH:-1280}"
H="${DISPLAY_HEIGHT:-720}"
ROLE_NAME="${REEVE_AIDE_ROLE_NAME:-Aide}"
ROLE_ID="${REEVE_AIDE_ROLE_ID:-default}"

mkdir -p /workspace /profile /pty
rm -f /tmp/.X99-lock

Xvfb :99 -screen 0 "${W}x${H}x24" -nolisten tcp -ac >/tmp/xvfb.log 2>&1 &
i=0
while [ ! -S /tmp/.X11-unix/X99 ] && [ "$i" -lt 50 ]; do
    i=$((i + 1))
    sleep 0.1
done

openbox >/tmp/openbox.log 2>&1 &
sleep 0.3

cat > /tmp/aide-welcome.html <<EOF
<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8" />
<title>Reeve Aide Desktop - ${ROLE_NAME}</title>
<style>
  body { margin:0; font-family: "WenQuanYi Zen Hei", "Noto Sans CJK SC", "DejaVu Sans", sans-serif; background: linear-gradient(135deg, #0f172a 0%, #1e293b 100%); color: #f8fafc; height: 100vh; display: flex; align-items: center; justify-content: center; }
  .card { background: rgba(15, 23, 42, 0.82); border: 1px solid rgba(148, 163, 184, 0.25); border-radius: 16px; padding: 36px 44px; max-width: 680px; box-shadow: 0 24px 60px rgba(0,0,0,0.45); }
  .badge { display: inline-block; padding: 4px 12px; border-radius: 999px; background: rgba(34, 197, 94, 0.16); color: #4ade80; font-size: 13px; border: 1px solid rgba(74, 222, 128, 0.35); margin-bottom: 14px; }
  h1 { margin: 0 0 10px 0; font-size: 26px; font-weight: 600; }
  p { margin: 8px 0; color: #cbd5e1; font-size: 15px; line-height: 1.65; }
  code { background: rgba(148, 163, 184, 0.15); padding: 2px 7px; border-radius: 6px; font-size: 13px; color: #93c5fd; }
</style>
</head>
<body>
  <div class="card">
    <div class="badge">Per-Aide 专属隔离云电脑已就绪</div>
    <h1>${ROLE_NAME}（${ROLE_ID}）</h1>
    <p>独立容器环境已通过 Reeve Station 拉起，与同主机其他 Aide 实例物理隔离：</p>
    <p>• 独立工作目录：<code>/workspace</code></p>
    <p>• 独立浏览器会话与 Cookie：<code>/profile</code></p>
    <p>• 虚拟显示器：<code>${W} × ${H}</code>（支持实时截屏与键鼠/触控操控）</p>
  </div>
</body>
</html>
EOF

printf '%s\n' "file:///tmp/aide-welcome.html" > /tmp/aide-active-url.txt

chromium \
    --remote-debugging-port=9222 \
    --remote-debugging-address=127.0.0.1 \
    --no-sandbox \
    --disable-dev-shm-usage \
    --no-first-run \
    --no-default-browser-check \
    --disable-gpu \
    --user-data-dir=/profile \
    --window-position=0,0 \
    --window-size="${W},${H}" \
    "file:///tmp/aide-welcome.html" >/tmp/chromium.log 2>&1 &

exec python3 /usr/local/bin/aide_agent.py
