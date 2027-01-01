"""Serve the built game on a stable, loopback-only browser save origin."""
import argparse
import errno
from http.client import HTTPConnection, HTTPException
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import sys
import subprocess
import webbrowser
from urllib.parse import urlsplit


WEB = Path(__file__).resolve().parent.parent / "web"
HOST = "127.0.0.1"
MARKER = "X-Capes-And-Catacombs"


class GameFiles(SimpleHTTPRequestHandler):
    extensions_map = dict(SimpleHTTPRequestHandler.extensions_map,
                          **{".wasm": "application/wasm", ".pck": "application/octet-stream",
                             ".js": "text/javascript"})

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(WEB), **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        self.send_header(MARKER, "1")
        self.send_header("X-Content-Type-Options", "nosniff")
        super().end_headers()

    def send_head(self):
        if self.headers.get("Host") not in (f"{HOST}:{self.server.server_port}",
                                             f"localhost:{self.server.server_port}"):
            self.send_error(403)
            return None
        name = urlsplit(self.path).path[1:] or "index.html"
        if ("/" in name or "%" in name or not name.startswith("index.")
                or (WEB / name).is_symlink() or not (WEB / name).is_file()):
            self.send_error(404)
            return None
        del self.headers["If-Modified-Since"]
        self.path = "/" + name
        return super().send_head()

    def log_request(self, *args):
        pass


def already_running(port):
    connection = HTTPConnection(HOST, port, timeout=1)
    try:
        connection.request("HEAD", "/")
        response = connection.getresponse()
        return response.status == 200 and response.getheader(MARKER) == "1"
    except (OSError, HTTPException):
        return False
    finally:
        connection.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--no-browser", action="store_true", help="Print the URL without opening it")
    parser.add_argument("--port", type=int, default=8731, help="Different ports have separate saves")
    options = parser.parse_args()
    if not 1 <= options.port <= 65535:
        parser.error("Choose a port from 1 to 65535.")
    if not (WEB / "index.html").is_file():
        sys.exit("Run ./tools/export.sh first.")
    url = f"http://{HOST}:{options.port}/"
    try:
        server = ThreadingHTTPServer((HOST, options.port), GameFiles)
    except OSError as exc:
        if exc.errno != errno.EADDRINUSE:
            raise
        if not already_running(options.port):
            sys.exit(f"Another app is using port {options.port}. Close it and launch again to use your usual saves.")
        server = None

    print(f"Capes & Catacombs   {url}", flush=True)
    if not options.no_browser:
        # Hand the local URL to Launch Services without browser scripting permissions.
        launched = (subprocess.call(["/usr/bin/open", url]) == 0
                    if sys.platform == "darwin" else webbrowser.open(url))
        if not launched:
            print("Open the address above in your browser.")
    if server is None:
        print("The dungeon is already open.")
        return
    with server:
        print("Leave this window open while playing. Press Control-C here to stop.", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            print("\nUntil the next adventure!")


if __name__ == "__main__":
    main()
