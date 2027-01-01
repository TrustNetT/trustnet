#!/usr/bin/env python3
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HOST="127.0.0.1"
PORT=8054

COMPONENTS=[
 {"id":"trustnet-node-local","type":"node","endpoint":"https://trustnet.local","state":"online","reputation":100,"source":"local"},
 {"id":"trustnet-registry-local","type":"registry","endpoint":"https://reg.trustnet.local","state":"online","reputation":100,"source":"local"}
]

MODULES=[
 {"id":"trustnet.identity","name":"Identity","publisher":"TrustNet","version":"1.0.0","status":"official","description":"Government-verified identity registration"},
 {"id":"trustnet.transactions","name":"Transactions","publisher":"TrustNet","version":"1.0.0","status":"available","description":"Transaction browsing and verification"},
 {"id":"trustnet.keys","name":"Keys","publisher":"TrustNet","version":"1.0.0","status":"available","description":"Public-key and identity key management"}
]

class Handler(BaseHTTPRequestHandler):
    def send_json(self,status,payload):
        body=json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type","application/json")
        self.send_header("Cache-Control","no-store")
        self.send_header("Content-Length",str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def do_GET(self):
        if self.path=="/api/v1/registry/health":
            self.send_json(200,{"operational":True,"registry":"trustnet-registry-local"})
        elif self.path=="/api/v1/registry/components":
            self.send_json(200,{"components":COMPONENTS})
        elif self.path=="/api/v1/modules/catalog":
            self.send_json(200,{"modules":MODULES})
        else:
            self.send_json(404,{"error":"Not found"})
    def log_message(self,*args):
        return

if __name__=="__main__":
    ThreadingHTTPServer((HOST,PORT),Handler).serve_forever()
