#!/usr/bin/env python3
"""Reeve Per-Aide 专属隔离云电脑桌面画面采集与 X11 操控代理。"""

import base64
import hmac
import json
import os
import subprocess
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

DISPLAY = os.environ.get("DISPLAY", ":99")
WIDTH = int(os.environ.get("DISPLAY_WIDTH", "1280") or "1280")
HEIGHT = int(os.environ.get("DISPLAY_HEIGHT", "720") or "720")
SECRET = os.environ.get("REEVE_DESKTOP_SECRET", "").strip()
PORT = int(os.environ.get("REEVE_DESKTOP_PORT", "18799") or "18799")

CAPTURE_LOCK = threading.Lock()
INPUT_LOCK = threading.Lock()

KEY_MAP = {
    "enter": "Return",
    "return": "Return",
    "esc": "Escape",
    "escape": "Escape",
    "tab": "Tab",
    "backspace": "BackSpace",
    "delete": "Delete",
    "space": "space",
    "up": "Up",
    "down": "Down",
    "left": "Left",
    "right": "Right",
    "home": "Home",
    "end": "End",
    "pageup": "Page_Up",
    "pagedown": "Page_Down",
}


def xdo_env():
    env = os.environ.copy()
    env["DISPLAY"] = DISPLAY
    return env


def run_xdo(args, timeout=5):
    return subprocess.run(
        ["xdotool", *args],
        env=xdo_env(),
        capture_output=True,
        text=True,
        timeout=timeout,
    )


def map_key(raw):
    text = (raw or "").strip()
    if not text:
        return ""
    lower = text.lower()
    if lower in KEY_MAP:
        return KEY_MAP[lower]
    parts = [p.strip() for p in text.split("+") if p.strip()]
    if len(parts) > 1:
        mapped = []
        for p in parts:
            pl = p.lower()
            if pl in ("ctrl", "control"):
                mapped.append("ctrl")
            elif pl in ("alt", "option"):
                mapped.append("alt")
            elif pl in ("shift",):
                mapped.append("shift")
            elif pl in ("cmd", "super", "meta"):
                mapped.append("super")
            else:
                mapped.append(KEY_MAP.get(pl, p))
        return "+".join(mapped)
    return text


def capture_frame():
    with CAPTURE_LOCK:
        proc = subprocess.run(
            ["scrot", "-o", "/tmp/frame.png"],
            env=xdo_env(),
            capture_output=True,
            text=True,
            timeout=6,
        )
        if proc.returncode != 0:
            raise RuntimeError(proc.stderr.strip() or f"scrot failed ({proc.returncode})")
        with open("/tmp/frame.png", "rb") as f:
            raw_png = f.read()
        win_proc = run_xdo(["getactivewindow", "getwindowname"], timeout=2)
        active_window = win_proc.stdout.strip() if win_proc.returncode == 0 else "Reeve Aide Desktop"
        if not active_window:
            active_window = "Reeve Aide Desktop"
        active_url = "about:aide"
        if os.path.exists("/tmp/aide-active-url.txt"):
            try:
                with open("/tmp/aide-active-url.txt", "r", encoding="utf-8") as uf:
                    val = uf.read().strip()
                    if val:
                        active_url = val
            except OSError:
                pass
        return {
            "ok": True,
            "format": "png",
            "width": WIDTH,
            "height": HEIGHT,
            "imageBase64": base64.b64encode(raw_png).decode("ascii"),
            "activeWindow": active_window,
            "activeUrl": active_url,
        }


def apply_input(payload):
    kind = (payload.get("kind") or "").strip().lower()
    x = int(payload.get("x") or 0)
    y = int(payload.get("y") or 0)
    text = payload.get("text") or ""
    key = payload.get("key") or ""
    delta_y = int(payload.get("deltaY") or 0)

    with INPUT_LOCK:
        if kind == "move":
            res = run_xdo(["mousemove", str(x), str(y)])
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or "xdotool mousemove failed")
            return f"已移动指针至 ({x}, {y})"
        if kind == "click":
            res = run_xdo(["mousemove", str(x), str(y), "click", "1"])
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or "xdotool click failed")
            return f"已点击 ({x}, {y})"
        if kind == "type":
            if not text:
                raise ValueError("输入文本不能为空")
            res = run_xdo(["type", "--clearmodifiers", "--delay", "12", "--", text], timeout=10)
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or "xdotool type failed")
            return f"已输入 {len(text)} 个字符"
        if kind == "key":
            mapped = map_key(key)
            if not mapped:
                raise ValueError("按键不能为空")
            res = run_xdo(["key", "--clearmodifiers", mapped])
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or f"xdotool key {mapped} failed")
            return f"已发送按键 {mapped}"
        if kind == "scroll":
            btn = "5" if delta_y >= 0 else "4"
            repeat = max(1, min(8, abs(delta_y) // 100 or 2))
            res = run_xdo(["mousemove", str(x), str(y), "click", "--repeat", str(repeat), btn])
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or "xdotool scroll failed")
            return f"已在 ({x}, {y}) 滚动"
        if kind == "open_url":
            url = text.strip()
            if not (url.startswith("http://") or url.startswith("https://")):
                raise ValueError("仅允许打开 http:// 或 https:// 网址")
            with open("/tmp/aide-active-url.txt", "w", encoding="utf-8") as uf:
                uf.write(url + "\n")
            subprocess.Popen(
                [
                    "chromium",
                    "--no-sandbox",
                    "--disable-dev-shm-usage",
                    "--no-first-run",
                    "--disable-gpu",
                    "--user-data-dir=/profile",
                    url,
                ],
                env=xdo_env(),
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            return f"已打开网页 {url}"
        raise ValueError(f"不支持的操控类型: {kind}")


class Handler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        return

    def _authorized(self):
        if not SECRET:
            return True
        got = (self.headers.get("X-Reeve-Desktop-Secret") or "").strip()
        return hmac.compare_digest(got, SECRET)

    def _send_json(self, code, obj):
        body = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/health":
            self._send_json(200, {"ok": True, "display": DISPLAY, "width": WIDTH, "height": HEIGHT})
            return
        if not self._authorized():
            self._send_json(401, {"ok": False, "error": "unauthorized"})
            return
        if self.path == "/frame":
            try:
                self._send_json(200, capture_frame())
            except Exception as exc:
                self._send_json(500, {"ok": False, "error": str(exc)})
            return
        self._send_json(404, {"ok": False, "error": "not found"})

    def do_POST(self):
        if not self._authorized():
            self._send_json(401, {"ok": False, "error": "unauthorized"})
            return
        if self.path != "/input":
            self._send_json(404, {"ok": False, "error": "not found"})
            return
        try:
            length = int(self.headers.get("Content-Length") or "0")
            raw = self.rfile.read(min(length, 1 << 20))
            payload = json.loads(raw.decode("utf-8") or "{}")
            detail = apply_input(payload)
            self._send_json(200, {"ok": True, "accepted": True, "detail": detail})
        except ValueError as exc:
            self._send_json(400, {"ok": False, "accepted": False, "error": str(exc)})
        except Exception as exc:
            self._send_json(500, {"ok": False, "accepted": False, "error": str(exc)})


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    server.serve_forever()
