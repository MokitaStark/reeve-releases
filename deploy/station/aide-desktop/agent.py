#!/usr/bin/env python3
"""Reeve Per-Aide 专属隔离云电脑桌面画面采集与 X11 操控代理。"""

import base64
import hashlib
import hmac
import json
import os
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

DISPLAY = os.environ.get("DISPLAY", ":99")
WIDTH = int(os.environ.get("DISPLAY_WIDTH", "1280") or "1280")
HEIGHT = int(os.environ.get("DISPLAY_HEIGHT", "720") or "720")
def _load_desktop_secret():
    secret_file = (os.environ.get("REEVE_DESKTOP_SECRET_FILE") or "").strip()
    candidates = [secret_file] if secret_file else []
    candidates.append("/pty/.agent.secret")
    for path in candidates:
        try:
            if path and os.path.isfile(path):
                with open(path, "r", encoding="utf-8") as fh:
                    val = fh.read().strip()
                    if val:
                        return val
        except OSError:
            continue
    return os.environ.get("REEVE_DESKTOP_SECRET", "").strip()


SECRET = _load_desktop_secret()
PORT = int(os.environ.get("REEVE_DESKTOP_PORT", "18799") or "18799")

CAPTURE_LOCK = threading.Lock()
INPUT_LOCK = threading.Lock()
MJPEG_SEM = threading.BoundedSemaphore(2)


def _parse_int(raw, default, lo, hi):
    try:
        val = int((raw or "").strip())
    except (ValueError, TypeError, AttributeError):
        return default
    return max(lo, min(hi, val))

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


def _capture_raw(fmt="jpeg", quality=78):
    target_fmt = (fmt or "png").strip().lower()
    if target_fmt not in ("png", "jpeg", "jpg"):
        target_fmt = "png"
    q = max(30, min(95, int(quality or 78)))
    with CAPTURE_LOCK:
        if target_fmt in ("jpeg", "jpg"):
            proc = subprocess.run(
                ["scrot", "-o", "-q", str(q), "/tmp/frame.jpg"],
                env=xdo_env(),
                capture_output=True,
                text=True,
                timeout=6,
            )
            if proc.returncode == 0:
                with open("/tmp/frame.jpg", "rb") as f:
                    return "jpeg", f.read()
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
            return "png", f.read()


def capture_frame(fmt="png", quality=78, since_hash=""):
    actual_fmt, raw_bytes = _capture_raw(fmt=fmt, quality=quality)
    frame_hash = hashlib.sha1(raw_bytes).hexdigest()[:16]
    with CAPTURE_LOCK:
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
    unchanged = bool(since_hash and since_hash.strip() == frame_hash)
    return {
        "ok": True,
        "format": actual_fmt,
        "frameHash": frame_hash,
        "unchanged": unchanged,
        "width": WIDTH,
        "height": HEIGHT,
        "imageBase64": "" if unchanged else base64.b64encode(raw_bytes).decode("ascii"),
        "activeWindow": active_window,
        "activeUrl": active_url,
    }


def apply_input(payload):
    kind = (payload.get("kind") or "").strip().lower()
    x = int(payload.get("x") or 0)
    y = int(payload.get("y") or 0)
    from_x = int(payload.get("fromX") or 0)
    from_y = int(payload.get("fromY") or 0)
    to_x = int(payload.get("toX") or 0)
    to_y = int(payload.get("toY") or 0)
    button = (payload.get("button") or "left").strip().lower()
    click_count = max(1, min(3, int(payload.get("clickCount") or 1)))
    text = payload.get("text") or ""
    key = payload.get("key") or ""
    delta_x = int(payload.get("deltaX") or 0)
    delta_y = int(payload.get("deltaY") or 0)

    btn_map = {"left": "1", "middle": "2", "right": "3"}
    xdo_btn = btn_map.get(button, "1")

    with INPUT_LOCK:
        if kind == "move":
            res = run_xdo(["mousemove", str(x), str(y)])
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or "xdotool mousemove failed")
            return f"已移动指针至 ({x}, {y})"
        if kind == "click":
            args = ["mousemove", str(x), str(y), "click"]
            if click_count > 1:
                args.extend(["--repeat", str(click_count), "--delay", "50"])
            args.append(xdo_btn)
            res = run_xdo(args)
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or "xdotool click failed")
            return f"已点击 ({x}, {y}) [{button} x{click_count}]"
        if kind == "drag":
            res = run_xdo(["mousemove", str(from_x), str(from_y), "mousedown", "1", "mousemove", "--sync", str(to_x), str(to_y), "mouseup", "1"])
            if res.returncode != 0:
                raise RuntimeError(res.stderr.strip() or "xdotool drag failed")
            return f"已从 ({from_x}, {from_y}) 拖拽到 ({to_x}, {to_y})"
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
            if abs(delta_x) > abs(delta_y) and delta_x != 0:
                btn = "7" if delta_x >= 0 else "6"
                repeat = max(1, min(8, abs(delta_x) // 100 or 2))
            else:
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
            return False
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
        parsed = urlsplit(self.path)
        path = parsed.path
        qs = parse_qs(parsed.query or "")
        if path == "/health":
            self._send_json(200, {"ok": True, "display": DISPLAY, "width": WIDTH, "height": HEIGHT})
            return
        if not self._authorized():
            self._send_json(401, {"ok": False, "error": "unauthorized"})
            return
        if path == "/frame":
            try:
                fmt = (qs.get("format") or ["png"])[0]
                quality = _parse_int((qs.get("quality") or ["78"])[0], 78, 30, 95)
                since_hash = (qs.get("sinceHash") or [""])[0]
                self._send_json(200, capture_frame(fmt=fmt, quality=quality, since_hash=since_hash))
            except Exception as exc:
                self._send_json(500, {"ok": False, "error": str(exc)})
            return
        if path == "/stream.mjpeg":
            if not MJPEG_SEM.acquire(blocking=False):
                self._send_json(429, {"ok": False, "error": "too many mjpeg streams"})
                return
            fps = _parse_int((qs.get("fps") or ["4"])[0], 4, 1, 6)
            quality = _parse_int((qs.get("quality") or ["72"])[0], 72, 30, 95)
            interval = 1.0 / float(fps)
            try:
                self.send_response(200)
                self.send_header("Content-Type", "multipart/x-mixed-replace; boundary=frame")
                self.send_header("Cache-Control", "no-store")
                self.end_headers()
                while True:
                    _, raw_bytes = _capture_raw(fmt="jpeg", quality=quality)
                    header = (
                        b"--frame\r\n"
                        b"Content-Type: image/jpeg\r\n"
                        + f"Content-Length: {len(raw_bytes)}\r\n\r\n".encode("ascii")
                    )
                    self.wfile.write(header)
                    self.wfile.write(raw_bytes)
                    self.wfile.write(b"\r\n")
                    self.wfile.flush()
                    time.sleep(interval)
            except (BrokenPipeError, ConnectionResetError):
                return
            except Exception:
                return
            finally:
                MJPEG_SEM.release()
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
    if not SECRET:
        print(
            "WARNING: REEVE_DESKTOP_SECRET is empty; aide-desktop agent is running fail-closed and rejecting unauthenticated requests.",
            file=sys.stderr,
            flush=True,
        )
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    server.serve_forever()
