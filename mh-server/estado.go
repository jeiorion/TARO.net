// Añadido por TARO.net (no viene de gu-native): una página de estado en JSON para el panel de TARO.net.
// Solo da cuentas (hubs, jugadores, equipos conectados), nunca direcciones IP ni datos de los hubs.
package main

import (
	"encoding/json"
	"net/http"
	"time"
)

type Stats struct {
	Hubs    int            `json:"hubs"`     // salas abiertas
	Players int            `json:"players"`  // anfitriones más los jugadores que entraron a sus salas
	Devices int            `json:"devices"`  // direcciones IP con alguna conexión abierta
	Conns   int            `json:"conns"`    // conexiones abiertas (incluye las búsquedas de salas)
	ByProto map[uint16]int `json:"by_proto"` // salas por versión del protocolo (cada juego usa la suya)
	UptimeS int64          `json:"uptime_s"` // segundos desde que arrancó
}

func (s *Server) Stats() Stats {
	s.mu.Lock()
	defer s.mu.Unlock()
	st := Stats{Hubs: len(s.hubs), Conns: s.conns, ByProto: map[uint16]int{}}
	for _, h := range s.hubs {
		st.Players += 1 + h.joins
		st.ByProto[h.proto]++
	}
	for _, ip := range s.ips {
		if ip.conns > 0 {
			st.Devices++
		}
	}
	return st
}

// ServeStatus atiende GET /status en addr (pensado para 127.0.0.1: solo lo lee el panel en el mismo teléfono)
func (s *Server) ServeStatus(addr string, started time.Time) error {
	mux := http.NewServeMux()
	mux.HandleFunc("/status", func(w http.ResponseWriter, r *http.Request) {
		st := s.Stats()
		st.UptimeS = int64(time.Since(started).Seconds())
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(st)
	})
	srv := &http.Server{Addr: addr, Handler: mux, ReadTimeout: 5 * time.Second, WriteTimeout: 5 * time.Second}
	return srv.ListenAndServe()
}
