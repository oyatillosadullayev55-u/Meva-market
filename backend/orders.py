"""Local order service. Deploy behind a TLS proxy with request limits."""
import json
import os
import sqlite3
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PRICES = dict(zip("12345678", (15000, 22000, 25000, 45000, 18000, 30000, 28000, 55000)))
DELIVERY = 15000


def create_order(db, payload):
    if not isinstance(payload, dict) or set(payload) != {"request_id", "items", "total"}:
        raise ValueError
    request = payload["request_id"]
    if not isinstance(request, str) or len(request) != 32 or uuid.UUID(request).hex != request:
        raise ValueError
    items = payload["items"]
    if not isinstance(items, dict) or not items or not items.keys() <= PRICES.keys():
        raise ValueError
    if any(type(q) is not int or not 1 <= q <= 99 for q in items.values()):
        raise ValueError
    total = DELIVERY + sum(PRICES[k] * q for k, q in items.items())
    if type(payload["total"]) is not int or payload["total"] != total:
        return 409, {"error": "price_changed"}
    cart = json.dumps(items, sort_keys=True)
    conn = sqlite3.connect(db, timeout=5)
    try:
        with conn:
            conn.execute("""CREATE TABLE IF NOT EXISTS orders(
                request TEXT PRIMARY KEY, receipt TEXT UNIQUE NOT NULL,
                cart TEXT NOT NULL, total INTEGER NOT NULL,
                created TEXT DEFAULT CURRENT_TIMESTAMP)""")
            result = conn.execute(
                "INSERT INTO orders(request, receipt, cart, total) VALUES(?,?,?,?) ON CONFLICT(request) DO NOTHING",
                (request, uuid.uuid4().hex, cart, total))
            receipt, saved, amount = conn.execute(
                "SELECT receipt,cart,total FROM orders WHERE request=?", (request,)).fetchone()
            if (saved, amount) != (cart, total):
                return 409, {"error": "request_conflict"}
            return (201 if result.rowcount else 200), {"receipt": receipt, "total": total}
    finally:
        conn.close()


class Handler(BaseHTTPRequestHandler):
    def reply(self, status, data):
        body = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != "/orders":
            return self.reply(404, {"error": "not_found"})
        if self.headers.get_content_type() != "application/json":
            return self.reply(415, {"error": "json_required"})
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if not 0 < size <= 4096:
                return self.reply(413, {"error": "invalid_size"})
            self.connection.settimeout(5)
            payload = json.loads(self.rfile.read(size))
            response = create_order(self.server.db, payload)
        except (ValueError, RecursionError, TimeoutError):
            return self.reply(400, {"error": "invalid_request"})
        except sqlite3.Error:
            return self.reply(503, {"error": "storage_unavailable"})
        self.reply(*response)


if __name__ == "__main__":
    with ThreadingHTTPServer(("127.0.0.1", 8080), Handler) as server:
        server.db = os.getenv("ORDER_DB", "orders.sqlite3")
        server.serve_forever()
