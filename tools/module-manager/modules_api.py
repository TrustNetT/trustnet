#!/usr/bin/env python3
import json, os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HOST="127.0.0.1"
PORT=8090
STATE_FILE="/var/lib/trustnet/modules/state.json"
CATALOG=[
 {"id":"identity","name":"Identity","publisher":"TrustNet","version":"1.0.0","description":"Pair TrustNetID, verify a government document, and register the node user.","status":"available","health":"Not installed"},
 {"id":"transactions","name":"Transactions","publisher":"TrustNet","version":"1.0.0","description":"Browse, filter, and inspect blockchain transactions.","status":"available","health":"Not installed"},
 {"id":"keys","name":"Keys","publisher":"TrustNet","version":"1.0.0","description":"Generate, view, back up, and manage TrustNet keys.","status":"available","health":"Not installed"},
]

def read_state():
    saved={}
    if os.path.exists(STATE_FILE):
        with open(STATE_FILE,"r",encoding="utf-8") as f: saved=json.load(f)
    out=[]
    for item in CATALOG:
        m=item.copy(); s=saved.get(m["id"],{})
        m["status"]=s.get("status","available"); m["health"]=s.get("health","Not installed"); out.append(m)
    return out

def write_state(modules):
    os.makedirs(os.path.dirname(STATE_FILE),exist_ok=True)
    state={m["id"]:{"status":m["status"],"health":m["health"]} for m in modules}
    with open(STATE_FILE,"w",encoding="utf-8") as f: json.dump(state,f,indent=2)

class Handler(BaseHTTPRequestHandler):
    def send_json(self,status,payload):
        body=json.dumps(payload).encode()
        self.send_response(status); self.send_header("Content-Type","application/json"); self.send_header("Content-Length",str(len(body))); self.send_header("Cache-Control","no-store"); self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        if self.path=="/api/v1/modules": self.send_json(200,{"modules":read_state()})
        elif self.path=="/api/v1/modules/catalog": self.send_json(200,{"modules":CATALOG})
        else: self.send_json(404,{"error":"Not found"})
    def do_POST(self):
        p=[x for x in self.path.split("/") if x]
        if len(p)!=5 or p[:3]!=["api","v1","modules"]: self.send_json(404,{"error":"Not found"}); return
        module_id=p[3]; action=p[4]; modules=read_state(); m=next((x for x in modules if x["id"]==module_id),None)
        if m is None: self.send_json(404,{"error":"Unknown module"}); return
        status=m["status"]; transitions={"install":{"available":("installed","Installed")},"activate":{"installed":("active","Healthy"),"inactive":("active","Healthy")},"deactivate":{"active":("inactive","Deactivated")},"uninstall":{"installed":("available","Not installed"),"inactive":("available","Not installed"),"active":("available","Not installed")}}
        if action not in transitions or status not in transitions[action]: self.send_json(409,{"error":f"Cannot {action} module in {status} state"}); return
        m["status"],m["health"]=transitions[action][status]; write_state(modules); self.send_json(200,{"module":m})
    def log_message(self,*args): return

if __name__=="__main__":
    os.makedirs(os.path.dirname(STATE_FILE),exist_ok=True)
    ThreadingHTTPServer((HOST,PORT),Handler).serve_forever()
