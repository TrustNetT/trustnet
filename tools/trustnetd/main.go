package main

import (
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"os"
	"os/signal"
	"strings"
	"syscall"
)

type statusResponse struct {
	Operational bool   `json:"operational"`
	Network     string `json:"network"`
	Height      int64  `json:"height"`
	NodeID      string `json:"node_id"`
	Mode        string `json:"mode"`
}

func status(w http.ResponseWriter, r *http.Request) {
	resp := statusResponse{
		Operational: true,
		Network: "trustnet-core-1",
		Height: 1,
		NodeID: "trustnet-validator-1",
		Mode: "development",
	}
	accept := r.Header.Get("Accept")
	if strings.Contains(accept, "text/html") {
		w.Header().Set("Content-Type", "text/html")
		fmt.Fprintf(w, `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>TrustNet RPC Status</title><style>
:root{--coral:#fd8378;--gold:#fdcc4c;--cyan:#2098ba;--ink:#111827;--muted:#6b7280;--canvas:#f7f5f2;--line:#e5e7eb}
*{box-sizing:border-box}body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;background:radial-gradient(circle at 12%% 18%%,rgba(253,131,120,.18),transparent 24rem),radial-gradient(circle at 88%% 82%%,rgba(32,152,186,.16),transparent 26rem),var(--canvas);color:var(--ink);min-height:100vh;display:flex;align-items:center;justify-content:center;padding:24px}.card{width:min(760px,100%%);background:white;border:1px solid var(--line);border-top:6px solid var(--cyan);border-radius:18px;padding:38px;box-shadow:0 24px 60px rgba(17,24,39,.12)}h1{margin:0 0 8px;font-size:38px}.subtitle{color:var(--muted);margin:0 0 24px}.badge{display:inline-block;background:#eaf7fa;color:#187f9c;border-radius:999px;padding:8px 14px;font-weight:700}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;margin-top:24px}.item{border:1px solid var(--line);border-left:4px solid var(--coral);border-radius:10px;padding:16px;background:#f9fafb}.label{color:var(--muted);font-size:12px;text-transform:uppercase}.value{display:block;margin-top:5px;font-weight:700;overflow-wrap:anywhere}@media(max-width:600px){.grid{grid-template-columns:1fr}.card{padding:24px}h1{font-size:30px}}
</style></head><body><main class="card"><h1>TrustNet RPC Endpoint</h1><p class="subtitle">Tendermint RPC status for blockchain queries</p><span class="badge">Operational</span><div class="grid"><div class="item"><span class="label">Network</span><span class="value">%s</span></div><div class="item"><span class="label">Height</span><span class="value">%d</span></div><div class="item"><span class="label">Node ID</span><span class="value">%s</span></div><div class="item"><span class="label">Mode</span><span class="value">%s</span></div></div></main></body></html>`, resp.Network, resp.Height, resp.NodeID, resp.Mode)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(resp)
}

func rest(w http.ResponseWriter, r *http.Request) {
	accept := r.Header.Get("Accept")
	if strings.Contains(accept, "text/html") {
		w.Header().Set("Content-Type", "text/html")
		fmt.Fprint(w, `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>TrustNet REST API</title><style>
:root{--coral:#fd8378;--gold:#fdcc4c;--cyan:#2098ba;--ink:#111827;--muted:#6b7280;--canvas:#f7f5f2;--line:#e5e7eb}
*{box-sizing:border-box}body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;background:radial-gradient(circle at 12%% 18%%,rgba(253,131,120,.18),transparent 24rem),radial-gradient(circle at 88%% 82%%,rgba(32,152,186,.16),transparent 26rem),var(--canvas);color:var(--ink);min-height:100vh;display:flex;align-items:center;justify-content:center;padding:24px}.card{width:min(760px,100%%);background:white;border:1px solid var(--line);border-top:6px solid var(--cyan);border-radius:18px;padding:38px;box-shadow:0 24px 60px rgba(17,24,39,.12)}h1{margin:0 0 8px;font-size:38px}.subtitle{color:var(--muted);margin:0 0 24px}.badge{display:inline-block;background:#eaf7fa;color:#187f9c;border-radius:999px;padding:8px 14px;font-weight:700}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;margin-top:24px}.item{border:1px solid var(--line);border-left:4px solid var(--coral);border-radius:10px;padding:16px;background:#f9fafb}.label{color:var(--muted);font-size:12px;text-transform:uppercase}.value{display:block;margin-top:5px;font-weight:700}@media(max-width:600px){.grid{grid-template-columns:1fr}.card{padding:24px}h1{font-size:30px}}
</style></head><body><main class="card"><h1>TrustNet REST API</h1><p class="subtitle">Cosmos REST API Endpoint</p><span class="badge">Operational</span><div class="grid"><div class="item"><span class="label">Network</span><span class="value">trustnet-core-1</span></div><div class="item"><span class="label">Height</span><span class="value">1</span></div><div class="item"><span class="label">Node ID</span><span class="value">trustnet-validator-1</span></div><div class="item"><span class="label">Mode</span><span class="value">development</span></div></div></main></body></html>`)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(statusResponse{
		Operational: true,
		Network: "trustnet-core-1",
		Height: 1,
		NodeID: "trustnet-validator-1",
		Mode: "development",
	})
}

func startServer(address string, handler http.Handler) error {
	listener, err := net.Listen("tcp", address)
	if err != nil {
		return err
	}
	server := &http.Server{Handler: handler}
	go server.Serve(listener)
	return nil
}

func main() {
	rpcMux := http.NewServeMux()
	rpcMux.HandleFunc("/", status)
	rpcMux.HandleFunc("/status", status)
	rpcMux.HandleFunc("/health", status)
	if err := startServer("0.0.0.0:26657", rpcMux); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	restMux := http.NewServeMux()
	restMux.HandleFunc("/", rest)
	if err := startServer("0.0.0.0:1317", restMux); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	sig := make(chan os.Signal, 1)
	signal.Notify(sig, syscall.SIGINT, syscall.SIGTERM)
	<-sig
}
