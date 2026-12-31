import http.client
import json
import sqlite3
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from orders import Handler, ThreadingHTTPServer


class OrdersTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.server.db = temp.name + "/orders.db"
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)
        self.order = dict(request_id="a"*32, items={"1": 2}, total=45000)

    def send(self, order):
        client = http.client.HTTPConnection(*self.server.server_address, timeout=5)
        try:
            client.request("POST", "/orders", json.dumps(order), {"Content-Type": "application/json"})
            r = client.getresponse()
            return r.status, json.loads(r.read())
        finally:
            client.close()

    def test_concurrent_retries(self):
        with ThreadPoolExecutor(4) as pool:
            results = list(pool.map(self.send, [self.order]*4))
        self.assertEqual(sorted(r[0] for r in results), [200, 200, 200, 201])
        self.assertEqual(len({r[1]["receipt"] for r in results}), 1)
        self.assertEqual(self.send(dict(self.order, items={"1": 1}, total=30000))[0], 409)
        with sqlite3.connect(self.server.db) as db:
            self.assertEqual(db.execute("SELECT count(*) FROM orders").fetchone()[0], 1)
        db.close()

    def test_input(self):
        for items in ({}, {"9": 1}, {"1": False}, {"1": 0}, {"1": 100}, {"1": -1}):
            self.assertEqual(self.send(dict(self.order, items=items))[0], 400)
        self.assertEqual(self.send(dict(self.order, total=1))[0], 409)
        self.assertEqual(self.send(dict(self.order, phone="000"))[0], 400)
