from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = f'{self.client_address[0]}\n'.encode()
        self.send_response(200)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)


servers = [ThreadingHTTPServer(('0.0.0.0', port), Handler) for port in (8080, 8443)]
Thread(target=servers[1].serve_forever, daemon=True).start()
servers[0].serve_forever()
