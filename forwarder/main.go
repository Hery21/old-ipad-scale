// MoleForward lets Remote Desktop on a PC without Tailscale reach the computers in your tailnet. It joins the tailnet
// by itself, inside this one program: no installer, no driver, no administrator. See README.md.
package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"io/fs"
	"log"
	"net"
	"os"
	"path/filepath"
	"strings"

	"tailscale.com/envknob"
	"tailscale.com/ipn/ipnstate"
	"tailscale.com/tsnet"
)

func main() {
	log.SetFlags(log.Ltime)
	if err := run(); err != nil {
		fmt.Printf("\n%v\n\nPress Enter to close.\n", err)
		fmt.Scanln() // or the window is gone before it was read
		os.Exit(1)
	}
}

func run() error {
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	settings, err := os.UserConfigDir()
	if err != nil {
		return err
	}
	name, _ := os.Hostname()
	list := flag.String("list", filepath.Join(filepath.Dir(exe), "MoleForward.txt"), "the list of ports and computers")
	dir := flag.String("dir", filepath.Join(settings, "MoleForward"), "where this PC's key is kept")
	server := flag.String("server", "", "your own Headscale, such as https://headscale.example.com")
	verbose := flag.Bool("v", false, "show what Tailscale does")
	flag.Parse()

	envknob.SetNoLogsNoSupport() // send no logs to Tailscale
	if err := os.MkdirAll(*dir, 0o700); err != nil {
		return err
	}
	s := &tsnet.Server{Dir: *dir, Hostname: name + "-forward", ControlURL: *server, UserLogf: showLink()}
	if *verbose {
		s.Logf = log.Printf
	}
	defer s.Close()
	fmt.Println("Joining your tailnet...")
	status, err := s.Up(context.Background())
	if err != nil {
		return fmt.Errorf("cannot join the tailnet: %w", err)
	}
	forwards, err := load(*list, status)
	if err != nil {
		return err
	}

	failed := make(chan error)
	fmt.Print("\nReady. Keep this window open, and type one of these into Remote Desktop:\n\n")
	for _, f := range forwards {
		address := fmt.Sprintf("127.0.0.1:%d", f.port) // only this PC can use it
		l, err := net.Listen("tcp", address)
		if err != nil {
			return fmt.Errorf("port %d is taken; is MoleForward open already? Or change it in %s (%w)", f.port, *list, err)
		}
		fmt.Printf("  %s  ->  %s\n", address, f.target)
		go func() { failed <- serve(l, f.target, s.Dial) }()
	}
	fmt.Printf("\nTo change the list, edit %s and start again.\n\n", *list)
	return <-failed
}

// load reads the list, and writes it first when there is none.
func load(path string, status *ipnstate.Status) ([]forward, error) {
	text, err := os.ReadFile(path)
	if errors.Is(err, fs.ErrNotExist) {
		var peers []*ipnstate.PeerStatus
		for _, p := range status.Peer {
			peers = append(peers, p)
		}
		text = []byte(suggest(peers))
		err = os.WriteFile(path, text, 0o600)
	}
	if err != nil {
		return nil, err
	}
	forwards, err := parse(string(text))
	if err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	return forwards, nil
}

// showLink prints the sign-in link once; tsnet repeats it every few seconds.
func showLink() func(string, ...any) {
	last := ""
	return func(format string, args ...any) {
		if _, link, ok := strings.Cut(fmt.Sprintf(format, args...), "go to: "); ok && link != last {
			last = link
			fmt.Printf("\nOpen this link to sign in:\n\n  %s\n\n", link)
		}
	}
}
