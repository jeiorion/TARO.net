// Panel de TARO.net: una página web, servida desde el mismo teléfono, para ver cómo van los servidores (memoria,
// jugadores, salas) y encenderlos o apagarlos desde el navegador.
//
//	taro-panel -addr :8000
//
// Ver el estado no pide nada; encender, apagar y ver los registros piden el PIN de ~/.taro/panel-pin (se crea solo
// la primera vez). Los servidores se encienden con los mismos scripts de ~/iniciar*.sh y se apagan con los mismos
// atajos de ~/.shortcuts que usan los comandos encender y apagar.
package main

import (
	"bufio"
	"bytes"
	"context"
	"crypto/rand"
	"crypto/subtle"
	_ "embed"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log"
	"math/big"
	"net"
	"net/http"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"
)

//go:embed index.html
var paginaHTML []byte

//go:embed nombres-ds.tsv
var correccionesDS string

var home = os.Getenv("HOME")

type servidor struct {
	ID      string
	Nombre  string
	Detalle string
	Puertos string
	patron  *regexp.Regexp // proceso del servidor (el mismo patrón que usan pgrep -f y los atajos)
	extra   *regexp.Regexp // otros procesos que cuentan para su memoria (en WFC: su base de datos y su proceso backend)
	binario string         // si existe, está instalado
	inicio  string         // script de arranque en la carpeta de inicio
	atajo   string         // atajo de apagado en ~/.shortcuts
}

var servidores = []*servidor{
	{ID: "wfc", Nombre: "Juegos de DS", Detalle: "WFC · melonDS N", Puertos: "8080, 29900…",
		patron: regexp.MustCompile(`^\./wwfc`), extra: regexp.MustCompile(`(^|/)postgres( |:|$)|wfc-server/wwfc `),
		binario: "wfc-server/wwfc", inicio: "iniciar.sh", atajo: "Apagar servidor WFC"},
	{ID: "ppsspp", Nombre: "Juegos de PSP", Detalle: "PPSSPP · ad hoc con relay", Puertos: "27312, 27313",
		patron:  regexp.MustCompile(`^\./aemu_postoffice`),
		binario: "aemu_postoffice/server_cpp/aemu_postoffice", inicio: "iniciar-ppsspp.sh", atajo: "Apagar servidor PPSSPP"},
	{ID: "mh", Nombre: "Monster Hunter", Detalle: "MHGU · MHXX · MH4U para Android", Puertos: "39510",
		patron:  regexp.MustCompile(`mhgurecomp-hubserver -addr`),
		binario: "mhgu-hubserver/mhgurecomp-hubserver", inicio: "iniciar-mh.sh", atajo: "Apagar servidor MH"},
}

func buscarServidor(id string) *servidor {
	for _, s := range servidores {
		if s.ID == id {
			return s
		}
	}
	return nil
}

// ---- procesos (Termux puede leer /proc de sus propios procesos)

type proceso struct {
	pid  int
	cmd  string
	rss  int64   // bytes, en RAM y en la memoria comprimida
	edad float64 // segundos desde que arrancó
}

var paginaBytes = int64(os.Getpagesize())

func leerProcesos() []proceso {
	entradas, err := os.ReadDir("/proc")
	if err != nil {
		return nil
	}
	arranque := segundosEncendido()
	var ps []proceso
	for _, e := range entradas {
		pid, err := strconv.Atoi(e.Name())
		if err != nil {
			continue
		}
		dir := "/proc/" + e.Name()
		b, err := os.ReadFile(dir + "/cmdline")
		if err != nil || len(b) == 0 {
			continue
		}
		p := proceso{pid: pid, cmd: strings.TrimSpace(string(bytes.ReplaceAll(b, []byte{0}, []byte{' '})))}
		p.rss = memoriaProceso(dir)
		if stat, err := os.ReadFile(dir + "/stat"); err == nil && arranque > 0 {
			// El nombre del proceso va entre paréntesis y puede tener espacios: se cuenta desde el último ')'
			s := string(stat)
			if i := strings.LastIndexByte(s, ')'); i > 0 {
				if f := strings.Fields(s[i+1:]); len(f) > 19 {
					ticks, _ := strconv.ParseFloat(f[19], 64) // campo 22: starttime, en ticks de 1/100 s
					p.edad = arranque - ticks/100
					if p.edad < 0 {
						p.edad = 0
					}
				}
			}
		}
		ps = append(ps, p)
	}
	return ps
}

// Android no deja leer /proc/uptime ni /proc/loadavg; la llamada sysinfo sí está permitida y da lo mismo
// memoriaProceso suma lo que el proceso tiene en RAM y lo que Android le pasó a la memoria comprimida (zram):
// con poca memoria libre, casi todo un servidor en reposo acaba ahí, y solo con la RAM parecería que no ocupa nada
func memoriaProceso(dir string) int64 {
	b, err := os.ReadFile(dir + "/status")
	if err != nil {
		if statm, err := os.ReadFile(dir + "/statm"); err == nil {
			if f := strings.Fields(string(statm)); len(f) > 1 {
				n, _ := strconv.ParseInt(f[1], 10, 64)
				return n * paginaBytes
			}
		}
		return 0
	}
	var total int64
	for _, linea := range strings.Split(string(b), "\n") {
		if strings.HasPrefix(linea, "VmRSS:") || strings.HasPrefix(linea, "VmSwap:") {
			if f := strings.Fields(linea); len(f) > 1 {
				kb, _ := strconv.ParseInt(f[1], 10, 64)
				total += kb * 1024
			}
		}
	}
	return total
}

func segundosEncendido() float64 {
	var si syscall.Sysinfo_t
	if syscall.Sysinfo(&si) == nil && si.Uptime > 0 {
		return float64(si.Uptime)
	}
	b, err := os.ReadFile("/proc/uptime")
	if err != nil {
		return 0
	}
	f := strings.Fields(string(b))
	if len(f) == 0 {
		return 0
	}
	v, _ := strconv.ParseFloat(f[0], 64)
	return v
}

// ---- sistema

type Sistema struct {
	MemTotal      int64    `json:"mem_total"`
	MemDisponible int64    `json:"mem_disponible"`
	Carga         *float64 `json:"carga,omitempty"` // carga media de 1 minuto
	Nucleos       int      `json:"nucleos"`
	Encendido     float64  `json:"encendido"` // segundos desde que arrancó el teléfono
	Bateria       *Bateria `json:"bateria,omitempty"`
	IPVPN         string   `json:"ip_vpn"`
	VPN           string   `json:"vpn"` // "ZeroTier" o "Tailscale"
	IPWifi        string   `json:"ip_wifi"`
	Puerto        string   `json:"puerto"`
}

type Bateria struct {
	Porcentaje  int     `json:"porcentaje"`
	Cargando    bool    `json:"cargando"`
	Temperatura float64 `json:"temperatura"`
}

func leerSistema() Sistema {
	s := Sistema{Encendido: segundosEncendido(), Nucleos: contarNucleos()}
	if f, err := os.Open("/proc/meminfo"); err == nil {
		sc := bufio.NewScanner(f)
		for sc.Scan() {
			campos := strings.Fields(sc.Text())
			if len(campos) < 2 {
				continue
			}
			kb, _ := strconv.ParseInt(campos[1], 10, 64)
			switch campos[0] {
			case "MemTotal:":
				s.MemTotal = kb * 1024
			case "MemAvailable:":
				s.MemDisponible = kb * 1024
			}
		}
		f.Close()
	}
	var si syscall.Sysinfo_t
	if syscall.Sysinfo(&si) == nil {
		v := float64(si.Loads[0]) / 65536 // en punto fijo: 1 << 16 es una carga de 1
		s.Carga = &v
		if s.MemTotal == 0 {
			unidad := int64(si.Unit)
			s.MemTotal = int64(si.Totalram) * unidad
			s.MemDisponible = int64(si.Freeram+si.Bufferram) * unidad
		}
	} else if b, err := os.ReadFile("/proc/loadavg"); err == nil {
		if f := strings.Fields(string(b)); len(f) > 0 {
			if v, err := strconv.ParseFloat(f[0], 64); err == nil {
				s.Carga = &v
			}
		}
	}
	return s
}

func contarNucleos() int {
	b, err := os.ReadFile("/sys/devices/system/cpu/present") // por ejemplo "0-7"
	if err == nil {
		t := strings.TrimSpace(string(b))
		if i := strings.LastIndexAny(t, "-,"); i >= 0 {
			if n, err := strconv.Atoi(t[i+1:]); err == nil {
				return n + 1
			}
		}
	}
	return 0
}

// La batería y las IP se leen con comandos externos (termux-battery-status, mis-ips): se guardan un rato en
// memoria y se refrescan aparte, para que la página nunca espere por ellos
type lento struct {
	mu       sync.Mutex
	bateria  *Bateria
	zt, wifi string
	sinAPI   time.Time // termux-battery-status falló (falta la app Termux:API): no reintentar hasta entonces
}

var datosLentos lento

func refrescarLentos() {
	for {
		zt, wifi := leerIPs()
		datosLentos.mu.Lock()
		datosLentos.zt, datosLentos.wifi = zt, wifi
		probarBateria := time.Now().After(datosLentos.sinAPI)
		datosLentos.mu.Unlock()

		if probarBateria {
			b, err := leerBateria()
			datosLentos.mu.Lock()
			datosLentos.bateria = b
			if err != nil {
				datosLentos.sinAPI = time.Now().Add(10 * time.Minute)
			}
			datosLentos.mu.Unlock()
		}
		time.Sleep(30 * time.Second)
	}
}

func leerIPs() (zt, wifi string) {
	// net.Interfaces no funciona en Android 11 o más nuevo (bloquea netlink); mis-ips usa getifaddrs
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	out, err := exec.CommandContext(ctx, "mis-ips").Output()
	if err != nil {
		return "", ""
	}
	for _, linea := range strings.Split(string(out), "\n") {
		f := strings.Fields(linea)
		if len(f) != 2 {
			continue
		}
		switch {
		case zt == "" && (strings.HasPrefix(f[0], "zt") || strings.HasPrefix(f[0], "tun")):
			zt = f[1]
		case wifi == "" && f[0] == "wlan0":
			wifi = f[1]
		}
	}
	return
}

// nombreVPN dice de qué VPN es una IP: Tailscale da direcciones de 100.64.0.0/10; cualquier otra es de ZeroTier
func nombreVPN(ip string) string {
	if p := net.ParseIP(ip).To4(); p != nil && p[0] == 100 && p[1]&0xC0 == 64 {
		return "Tailscale"
	}
	return "ZeroTier"
}

func leerBateria() (*Bateria, error) {
	if _, err := exec.LookPath("termux-battery-status"); err != nil {
		return nil, err
	}
	// Sin la app Termux:API instalada, el comando se queda esperando: de ahí el límite de tiempo
	ctx, cancel := context.WithTimeout(context.Background(), 8*time.Second)
	defer cancel()
	out, err := exec.CommandContext(ctx, "termux-battery-status").Output()
	if err != nil {
		return nil, err
	}
	var r struct {
		Percentage  int     `json:"percentage"`
		Status      string  `json:"status"`
		Plugged     string  `json:"plugged"`
		Temperature float64 `json:"temperature"`
	}
	if err := json.Unmarshal(out, &r); err != nil {
		return nil, err
	}
	return &Bateria{Porcentaje: r.Percentage, Cargando: r.Status == "CHARGING" || r.Status == "FULL",
		Temperatura: r.Temperature}, nil
}

// ---- lo que cuenta cada servidor de sí mismo

var clienteLocal = &http.Client{Timeout: 2 * time.Second}

func leerJSON(url string, v any) error {
	r, err := clienteLocal.Get(url)
	if err != nil {
		return err
	}
	defer r.Body.Close()
	if r.StatusCode != http.StatusOK {
		return fmt.Errorf("%s: %s", url, r.Status)
	}
	return json.NewDecoder(io.LimitReader(r.Body, 4<<20)).Decode(v)
}

type Sala struct {
	Nombre    string   `json:"nombre"`
	Juego     string   `json:"juego"`
	Jugadores []string `json:"jugadores"`
}

// Juego: cuántos jugadores hay conectados en cada juego, estén o no en una sala
type Juego struct {
	Nombre    string `json:"nombre"`
	Jugadores int    `json:"jugadores"`
}

type Servidor struct {
	ID         string  `json:"id"`
	Nombre     string  `json:"nombre"`
	Detalle    string  `json:"detalle"`
	Puertos    string  `json:"puertos"`
	Instalado  bool    `json:"instalado"`
	Encendido  bool    `json:"encendido"`
	Memoria    int64   `json:"memoria"`   // bytes, sumando sus procesos
	Tiempo     float64 `json:"tiempo"`    // segundos encendido
	Jugadores  *int    `json:"jugadores"` // nil: el servidor no lo dijo
	Salas      *int    `json:"salas"`
	Lista      []Sala  `json:"lista"`          // salas con sus jugadores, si el servidor las da
	Juegos     []Juego `json:"juegos"`         // qué se está jugando, con cuántos jugadores
	Nota       string  `json:"nota,omitempty"` // aviso corto
	Registro   bool    `json:"registro"`       // hay registro de cuando se encendió desde el panel
	Trabajando bool    `json:"trabajando"`     // encendiéndose o apagándose desde el panel
}

func entero(v int) *int { return &v }

func estadoWFC(s *Servidor) {
	// La API de WiiLink WFC atiende en el puerto HTTP cuando el nombre pedido no es de Nintendo
	var stats map[string]struct {
		Online int `json:"online"`
		Groups int `json:"groups"`
	}
	if err := leerJSON("http://127.0.0.1:8080/api/stats", &stats); err != nil {
		s.Nota = "Arrancando o sin respuesta"
		return
	}
	s.Jugadores = entero(stats["global"].Online)
	s.Salas = entero(stats["global"].Groups)
	for codigo, st := range stats {
		if codigo != "global" && st.Online > 0 {
			s.Juegos = append(s.Juegos, Juego{Nombre: nombreJuegoDS(codigo), Jugadores: st.Online})
		}
	}
	ordenarJuegos(s.Juegos)

	var crudo json.RawMessage
	if leerJSON("http://127.0.0.1:8080/api/groups", &crudo) != nil {
		return
	}
	var grupos []struct {
		ID      string `json:"id"`
		Game    string `json:"game"`
		Players map[string]struct {
			Name string `json:"name"`
		} `json:"players"`
	}
	// Sin salas responde el texto "[]" en vez de una lista
	if json.Unmarshal(crudo, &grupos) != nil {
		return
	}
	for _, g := range grupos {
		sala := Sala{Nombre: g.ID, Juego: nombreJuegoDS(g.Game)}
		for _, p := range g.Players {
			sala.Jugadores = append(sala.Jugadores, limpiar(p.Name))
		}
		sort.Strings(sala.Jugadores)
		s.Lista = append(s.Lista, sala)
	}
}

// Los juegos de DS se identifican con un código (gamename, por ejemplo "ffccechods"). Su nombre sale de la lista
// que trae el propio servidor WFC (game_list.tsv), sin las etiquetas de plataforma ni de región ("Picross (EU) (DS)"
// → "Picross"), y con las correcciones de nombres-ds.tsv, que manda sobre esa lista
var (
	nombresDS       map[string]string
	nombresDSCuando time.Time
	nombresDSMutex  sync.Mutex
	etiquetaDS      = regexp.MustCompile(`\s*\((?:[^)]*(?:DS|Wii|Automatch)[^)]*|US|EU|JP|KOR|KR|Other)\)|\s+Automatch`)
)

func nombreJuegoDS(codigo string) string {
	nombresDSMutex.Lock()
	defer nombresDSMutex.Unlock()
	if nombresDS == nil || time.Since(nombresDSCuando) > time.Hour {
		nombresDS = map[string]string{}
		nombresDSCuando = time.Now()
		if datos, err := os.ReadFile(filepath.Join(home, "wfc-server", "game_list.tsv")); err == nil {
			for _, linea := range strings.Split(string(datos), "\n") {
				campos := strings.Split(linea, "\t")
				if len(campos) < 2 || campos[1] == "" {
					continue
				}
				nombre := strings.Join(strings.Fields(etiquetaDS.ReplaceAllString(campos[0], "")), " ")
				if nombre != "" {
					nombresDS[campos[1]] = nombre
				}
			}
		}
		for _, linea := range strings.Split(correccionesDS, "\n") {
			if codigo, nombre, ok := strings.Cut(strings.TrimRight(linea, "\r"), "\t"); ok && !strings.HasPrefix(codigo, "#") {
				nombresDS[codigo] = strings.TrimSpace(nombre)
			}
		}
	}
	if n, ok := nombresDS[codigo]; ok {
		return n
	}
	return codigo
}

func ordenarJuegos(j []Juego) {
	sort.Slice(j, func(a, b int) bool {
		if j[a].Jugadores != j[b].Jugadores {
			return j[a].Jugadores > j[b].Jugadores
		}
		return j[a].Nombre < j[b].Nombre
	})
}

func estadoPPSSPP(s *Servidor) {
	var datos struct {
		Games []struct {
			Name   string `json:"name"`
			Groups []struct {
				Name  string `json:"name"`
				Users []struct {
					Name string `json:"name"`
				} `json:"users"`
			} `json:"groups"`
		} `json:"games"`
	}
	if err := leerJSON("http://127.0.0.1:8888/data.json", &datos); err != nil {
		s.Nota = "Arrancando o sin respuesta"
		return
	}
	jugadores, salas := 0, 0
	for _, g := range datos.Games {
		enJuego := 0
		for _, gr := range g.Groups {
			sala := Sala{Nombre: gr.Name, Juego: g.Name}
			for _, u := range gr.Users {
				sala.Jugadores = append(sala.Jugadores, limpiar(u.Name))
			}
			jugadores += len(gr.Users)
			enJuego += len(gr.Users)
			salas++
			s.Lista = append(s.Lista, sala)
		}
		if enJuego > 0 {
			s.Juegos = append(s.Juegos, Juego{Nombre: g.Name, Jugadores: enJuego})
		}
	}
	ordenarJuegos(s.Juegos)
	s.Jugadores, s.Salas = entero(jugadores), entero(salas)
}

func estadoMH(s *Servidor) {
	var st struct {
		Hubs    int `json:"hubs"`
		Players int `json:"players"`
	}
	if err := leerJSON("http://127.0.0.1:39511/status", &st); err != nil {
		s.Nota = "Sin datos de jugadores: reinstálalo con TARO.net para verlos"
		return
	}
	s.Jugadores, s.Salas = entero(st.Players), entero(st.Hubs)
}

// limpiar quita caracteres de control y acorta nombres que vienen de los jugadores
func limpiar(t string) string {
	t = strings.Map(func(r rune) rune {
		if r < 32 || r == 127 {
			return -1
		}
		return r
	}, t)
	if r := []rune(t); len(r) > 24 {
		t = string(r[:24]) + "…"
	}
	if strings.TrimSpace(t) == "" {
		t = "(sin nombre)"
	}
	return t
}

// ---- estado completo (guardado un par de segundos, por si hay varias páginas abiertas)

type Estado struct {
	Sistema    Sistema    `json:"sistema"`
	Servidores []Servidor `json:"servidores"`
	Hora       int64      `json:"hora"`
}

var (
	cacheMu     sync.Mutex
	cacheEstado []byte
	cacheHora   time.Time
	puerto      string
)

func calcularEstado() Estado {
	ps := leerProcesos()
	e := Estado{Sistema: leerSistema(), Hora: time.Now().Unix()}
	e.Sistema.Puerto = puerto
	datosLentos.mu.Lock()
	e.Sistema.Bateria = datosLentos.bateria
	e.Sistema.IPVPN, e.Sistema.IPWifi = datosLentos.zt, datosLentos.wifi
	if e.Sistema.IPVPN != "" {
		e.Sistema.VPN = nombreVPN(e.Sistema.IPVPN)
	}
	datosLentos.mu.Unlock()

	resultados := make([]Servidor, len(servidores))
	var wg sync.WaitGroup
	for i, sv := range servidores {
		r := Servidor{ID: sv.ID, Nombre: sv.Nombre, Detalle: sv.Detalle, Puertos: sv.Puertos, Lista: []Sala{}, Juegos: []Juego{}}
		_, err := os.Stat(filepath.Join(home, sv.binario))
		r.Instalado = err == nil
		for _, p := range ps {
			if sv.patron.MatchString(p.cmd) {
				r.Encendido = true
				r.Memoria += p.rss
				if p.edad > r.Tiempo {
					r.Tiempo = p.edad
				}
			}
		}
		if r.Encendido && sv.extra != nil {
			for _, p := range ps {
				if sv.extra.MatchString(p.cmd) {
					r.Memoria += p.rss
				}
			}
		}
		_, err = os.Stat(archivoRegistro(sv.ID))
		r.Registro = err == nil
		r.Trabajando = ocupado(sv.ID)
		resultados[i] = r
		if r.Encendido {
			wg.Add(1)
			go func(r *Servidor) {
				defer wg.Done()
				switch r.ID {
				case "wfc":
					estadoWFC(r)
				case "ppsspp":
					estadoPPSSPP(r)
				case "mh":
					estadoMH(r)
				}
			}(&resultados[i])
		}
	}
	wg.Wait()
	e.Servidores = resultados
	return e
}

func manejarEstado(w http.ResponseWriter, r *http.Request) {
	cacheMu.Lock()
	if cacheEstado == nil || time.Since(cacheHora) > 2*time.Second {
		cacheEstado, _ = json.Marshal(calcularEstado())
		cacheHora = time.Now()
	}
	b := cacheEstado
	cacheMu.Unlock()
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	w.Write(b)
}

func olvidarEstado() {
	cacheMu.Lock()
	cacheEstado = nil
	cacheMu.Unlock()
}

// ---- PIN

var (
	pin        string
	intentosMu sync.Mutex
	intentos   = map[string][]time.Time{} // fallos recientes por IP
)

const (
	maxFallos     = 5
	ventanaFallos = 10 * time.Minute
)

func cargarPIN(ruta string) (string, error) {
	if b, err := os.ReadFile(ruta); err == nil {
		if p := strings.TrimSpace(string(b)); p != "" {
			return p, nil
		}
	}
	n, err := rand.Int(rand.Reader, big.NewInt(1000000))
	if err != nil {
		return "", err
	}
	p := fmt.Sprintf("%06d", n.Int64())
	if err := os.MkdirAll(filepath.Dir(ruta), 0o700); err != nil {
		return "", err
	}
	return p, os.WriteFile(ruta, []byte(p+"\n"), 0o600)
}

func ipDe(r *http.Request) string {
	h, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		return r.RemoteAddr
	}
	return h
}

// pinValido comprueba el PIN y cuenta los fallos: tras 5 en 10 minutos, esa IP espera
func pinValido(r *http.Request, dado string) (ok bool, bloqueado bool) {
	ip := ipDe(r)
	intentosMu.Lock()
	defer intentosMu.Unlock()
	ahora := time.Now()
	var recientes []time.Time
	for _, t := range intentos[ip] {
		if ahora.Sub(t) < ventanaFallos {
			recientes = append(recientes, t)
		}
	}
	if len(recientes) >= maxFallos {
		intentos[ip] = recientes
		return false, true
	}
	if subtle.ConstantTimeCompare([]byte(dado), []byte(pin)) == 1 {
		delete(intentos, ip)
		return true, false
	}
	intentos[ip] = append(recientes, ahora)
	return false, false
}

type peticion struct {
	PIN      string `json:"pin"`
	Servidor string `json:"servidor"`
	Accion   string `json:"accion"`
}

func leerPeticion(w http.ResponseWriter, r *http.Request) (peticion, bool) {
	var p peticion
	if r.Method != http.MethodPost {
		w.Header().Set("Allow", "POST")
		http.Error(w, "solo POST", http.StatusMethodNotAllowed)
		return p, false
	}
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096)).Decode(&p); err != nil {
		responder(w, http.StatusBadRequest, "Petición no válida")
		return p, false
	}
	ok, bloqueado := pinValido(r, p.PIN)
	switch {
	case bloqueado:
		responder(w, http.StatusTooManyRequests, "Demasiados intentos. Espera 10 minutos.")
		return p, false
	case !ok:
		responder(w, http.StatusUnauthorized, "PIN incorrecto")
		return p, false
	}
	return p, true
}

func responder(w http.ResponseWriter, codigo int, mensaje string) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(codigo)
	json.NewEncoder(w).Encode(map[string]string{"mensaje": mensaje})
}

// ---- encender y apagar

var (
	ocupadoMu sync.Mutex
	ocupados  = map[string]bool{}
)

func ocupado(id string) bool {
	ocupadoMu.Lock()
	defer ocupadoMu.Unlock()
	return ocupados[id]
}

func marcar(id string, v bool) bool {
	ocupadoMu.Lock()
	defer ocupadoMu.Unlock()
	if v && ocupados[id] {
		return false
	}
	ocupados[id] = v
	return true
}

func archivoRegistro(id string) string { return filepath.Join(home, ".taro", id+".log") }

func encendido(sv *servidor) bool {
	for _, p := range leerProcesos() {
		if sv.patron.MatchString(p.cmd) {
			return true
		}
	}
	return false
}

func encender(sv *servidor) error {
	if encendido(sv) {
		return errors.New("Ya estaba encendido")
	}
	if err := os.MkdirAll(filepath.Join(home, ".taro"), 0o700); err != nil {
		return err
	}
	f, err := os.OpenFile(archivoRegistro(sv.ID), os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0o600)
	if err != nil {
		return err
	}
	cmd := exec.Command("bash", filepath.Join(home, sv.inicio))
	cmd.Dir = home
	cmd.Stdout, cmd.Stderr = f, f
	// En su propia sesión: sigue encendido aunque se cierre el panel o la ventana desde la que se abrió
	cmd.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
	if err := cmd.Start(); err != nil {
		f.Close()
		return err
	}
	termino := make(chan struct{})
	go func() { cmd.Wait(); f.Close(); close(termino) }()
	// Espera a verlo arrancar (WFC tarda unos segundos por la base de datos)
	for i := 0; i < 20; i++ {
		select {
		case <-termino: // el script terminó sin dejar el servidor encendido
			i = 20
		case <-time.After(500 * time.Millisecond):
		}
		if encendido(sv) {
			return nil
		}
	}
	if encendido(sv) {
		return nil
	}
	return errors.New("No arrancó: mira su registro")
}

func apagar(sv *servidor) error {
	ctx, cancel := context.WithTimeout(context.Background(), 90*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "bash", filepath.Join(home, ".shortcuts", sv.atajo))
	cmd.Env = append(os.Environ(), "SIN_PAUSA=1")
	cmd.Dir = home
	if out, err := cmd.CombinedOutput(); err != nil {
		log.Printf("apagar %s: %v: %s", sv.ID, err, out)
		return errors.New("No se pudo apagar")
	}
	if encendido(sv) {
		return errors.New("Sigue encendido")
	}
	return nil
}

func manejarEntrar(w http.ResponseWriter, r *http.Request) {
	if _, ok := leerPeticion(w, r); ok {
		responder(w, http.StatusOK, "PIN correcto")
	}
}

func manejarAccion(w http.ResponseWriter, r *http.Request) {
	p, ok := leerPeticion(w, r)
	if !ok {
		return
	}
	sv := buscarServidor(p.Servidor)
	if sv == nil || (p.Accion != "encender" && p.Accion != "apagar") {
		responder(w, http.StatusBadRequest, "Petición no válida")
		return
	}
	if _, err := os.Stat(filepath.Join(home, sv.binario)); err != nil {
		responder(w, http.StatusConflict, "Ese servidor no está instalado")
		return
	}
	if !marcar(sv.ID, true) {
		responder(w, http.StatusConflict, "Espera: ya se está encendiendo o apagando")
		return
	}
	olvidarEstado()
	var err error
	if p.Accion == "encender" {
		err = encender(sv)
	} else {
		err = apagar(sv)
	}
	marcar(sv.ID, false)
	olvidarEstado()
	if err != nil {
		responder(w, http.StatusInternalServerError, err.Error())
		return
	}
	if p.Accion == "encender" {
		responder(w, http.StatusOK, sv.Nombre+": encendido")
	} else {
		responder(w, http.StatusOK, sv.Nombre+": apagado")
	}
}

func manejarRegistro(w http.ResponseWriter, r *http.Request) {
	p, ok := leerPeticion(w, r)
	if !ok {
		return
	}
	sv := buscarServidor(p.Servidor)
	if sv == nil {
		responder(w, http.StatusBadRequest, "Petición no válida")
		return
	}
	b, err := os.ReadFile(archivoRegistro(sv.ID))
	if err != nil {
		responder(w, http.StatusNotFound, "Sin registro: solo hay de los servidores encendidos desde el panel")
		return
	}
	lineas := strings.Split(strings.TrimRight(string(b), "\n"), "\n")
	if len(lineas) > 60 {
		lineas = lineas[len(lineas)-60:]
	}
	// Quita los códigos de color de la terminal
	texto := regexp.MustCompile(`\x1b\[[0-9;]*[A-Za-z]`).ReplaceAllString(strings.Join(lineas, "\n"), "")
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]string{"registro": texto})
}

// ---- servidor web

func cabeceras(h http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("X-Frame-Options", "DENY")
		w.Header().Set("Referrer-Policy", "no-referrer")
		w.Header().Set("Content-Security-Policy",
			"default-src 'self'; style-src 'self' 'unsafe-inline'; script-src 'self' 'unsafe-inline'; img-src 'self' data:")
		h.ServeHTTP(w, r)
	})
}

func main() {
	addr := flag.String("addr", ":8000", "dirección y puerto de la página")
	rutaPIN := flag.String("pin-file", filepath.Join(home, ".taro", "panel-pin"), "archivo con el PIN")
	flag.Parse()

	var err error
	if pin, err = cargarPIN(*rutaPIN); err != nil {
		log.Fatalf("no se pudo leer ni crear el PIN (%s): %v", *rutaPIN, err)
	}
	if _, p, err := net.SplitHostPort(*addr); err == nil {
		puerto = p
	}
	// Arrancado en segundo plano (nohup ... &), bash le hace ignorar Ctrl+C (SIGINT), y esa marca pasaría a los
	// servidores que encienda: no se cerrarían ordenadamente (perderían lo que tuvieran sin guardar). Atenderlas aquí
	// basta para que los programas que lance las reciban con su comportamiento normal
	senales := make(chan os.Signal, 1)
	signal.Notify(senales, syscall.SIGINT, syscall.SIGTERM)
	go func() {
		s := <-senales
		log.Printf("Panel cerrado (%v)", s)
		os.Exit(0)
	}()
	go refrescarLentos()

	mux := http.NewServeMux()
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/" {
			http.NotFound(w, r)
			return
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		w.Header().Set("Cache-Control", "no-cache")
		w.Write(paginaHTML)
	})
	mux.HandleFunc("/api/estado", manejarEstado)
	mux.HandleFunc("/api/entrar", manejarEntrar)
	mux.HandleFunc("/api/accion", manejarAccion)
	mux.HandleFunc("/api/registro", manejarRegistro)

	srv := &http.Server{Addr: *addr, Handler: cabeceras(mux), ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout: 10 * time.Second, WriteTimeout: 120 * time.Second, IdleTimeout: 60 * time.Second}
	log.Printf("Panel de TARO.net en %s", *addr)
	log.Fatal(srv.ListenAndServe())
}
