#!/usr/bin/env python3
"""A git server for the L3 tests (slice 353h): the smart HTTP protocol of the REAL program git (`git http-backend`) on 127.0.0.1.

Usage: python3 -I githttp.py <repos dir> <state dir> [v0]

It listens on a free port and writes the port to `<state dir>/git.port`. A repository `<repos dir>/<host>/<path>` is at `http://127.0.0.1:<port>/<host>/<path>`.
Each request adds one line to `<state dir>/git.log`: `<METHOD> <path and query> <status>`, then ` authorization` when the request has that header.
`v0`: the server does not give the header `Git-Protocol` to git, so it speaks protocol version 0.

Special paths, for the failures (`<n>` is a status): `/<host>/status/<n>` and what is below it answers with that status. `/<host>/post/<n>/<rest>` is the repository `/<rest>`, but a POST gets that status. `/<host>/page` answers 200 with a web page. `/<host>/redirect/<rest>` answers 301 to `/<rest>`.
"""
import os
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

REPOS, STATE = (os.path.abspath(p) for p in sys.argv[1:3])
V0 = "v0" in sys.argv[3:]
BACKEND = os.path.join(subprocess.check_output(["git", "--exec-path"], text=True).strip(), "git-http-backend")
LOCK = threading.Lock()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def answer(self, status, headers, body):
        with LOCK, open(os.path.join(STATE, "git.log"), "a") as log:
            log.write(f"{self.command} {self.path} {status}{' authorization' if 'Authorization' in self.headers else ''}\n")
        self.send_response(status)
        for name, value in headers:
            self.send_header(name, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def serve(self):
        path, _, query = self.path.partition("?")
        if self.headers.get("Transfer-Encoding", "").lower() == "chunked":
            data = b""
            while True:
                size = int(self.rfile.readline().split(b";")[0], 16)
                data += self.rfile.read(size)
                self.rfile.readline()
                if size == 0:
                    break
        else:
            data = self.rfile.read(int(self.headers.get("Content-Length", "0")))
        parts = path.split("/")
        kind = parts[2] if len(parts) > 2 else ""
        if kind == "status":
            return self.answer(int(parts[3]), [("Content-Type", "text/html"), ("WWW-Authenticate", "Basic realm=x")], b"<html>no</html>")
        if kind == "post":
            if self.command == "POST":
                return self.answer(int(parts[3]), [("Content-Type", "text/html")], b"<html>no</html>")
            path = "/" + "/".join(parts[4:])
        if kind == "page":
            return self.answer(200, [("Content-Type", "text/html")], b"<!doctype html><title>Checking your browser</title>\n")
        if kind == "redirect":
            return self.answer(301, [("Location", "/" + "/".join(parts[3:]) + ("?" + query if query else ""))], b"")
        env = {
            "PATH": os.environ["PATH"], "GIT_PROJECT_ROOT": REPOS, "GIT_HTTP_EXPORT_ALL": "1", "PATH_INFO": path, "QUERY_STRING": query, "REQUEST_METHOD": self.command,
            "CONTENT_TYPE": self.headers.get("Content-Type", ""), "HTTP_CONTENT_ENCODING": self.headers.get("Content-Encoding", ""), "REMOTE_ADDR": "127.0.0.1",
            "GIT_CONFIG_NOSYSTEM": "1", "HOME": STATE,
        }
        if not V0:
            env["GIT_PROTOCOL"] = self.headers.get("Git-Protocol", "")
        out = subprocess.run([BACKEND], input=data, env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout
        head, _, body = out.partition(b"\r\n\r\n")
        headers = [tuple(line.split(": ", 1)) for line in head.decode().split("\r\n") if ": " in line]
        status = next((int(v.split()[0]) for k, v in headers if k == "Status"), 200)
        self.answer(status, [(k, v) for k, v in headers if k != "Status"], body)

    do_GET = do_POST = serve


server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
with open(os.path.join(STATE, "git.port.part"), "w") as f:
    f.write(str(server.server_address[1]))
os.rename(os.path.join(STATE, "git.port.part"), os.path.join(STATE, "git.port"))
server.serve_forever()
