package main

import (
	"bufio"
	"context"
	"fmt"
	"io"
	"log"
	"net"
	"slices"
	"strconv"
	"strings"
	"time"

	"tailscale.com/ipn/ipnstate"
)

const (
	firstPort   = 3390 // 3389 is this PC's own Remote Desktop
	desktopPort = "3389"
)

// A forward leads from a port on this PC to a computer in the tailnet.
type forward struct {
	port   int
	target string // host:port
}

// parse reads one forward per line, "3390 name" or "3390 name:22". # starts a comment.
func parse(text string) ([]forward, error) {
	var all []forward
	used := map[int]bool{}
	scanner := bufio.NewScanner(strings.NewReader(strings.TrimPrefix(text, "\ufeff"))) // Notepad may add a BOM
	for n := 1; scanner.Scan(); n++ {
		line, _, _ := strings.Cut(scanner.Text(), "#")
		fields := strings.Fields(line)
		if len(fields) == 0 {
			continue
		}
		if len(fields) != 2 {
			return nil, fmt.Errorf("line %d: write a port and a computer, such as: 3390 my-pc", n)
		}
		port, ok := parsePort(fields[0])
		if !ok {
			return nil, fmt.Errorf("line %d: %q is not a port", n, fields[0])
		}
		if used[port] {
			return nil, fmt.Errorf("line %d: port %d is used twice", n, port)
		}
		used[port] = true
		target := fields[1]
		if !strings.Contains(target, ":") {
			target = net.JoinHostPort(target, desktopPort)
		}
		host, remote, err := net.SplitHostPort(target)
		if _, ok := parsePort(remote); err != nil || host == "" || !ok {
			return nil, fmt.Errorf("line %d: %q is not a computer", n, fields[1])
		}
		all = append(all, forward{port, target})
	}
	if err := scanner.Err(); err != nil {
		return nil, err
	}
	if len(all) == 0 {
		return nil, fmt.Errorf("no computer in it")
	}
	return all, nil
}

func parsePort(s string) (int, bool) {
	port, err := strconv.Atoi(s)
	return port, err == nil && port > 0 && port < 65536
}

// suggest writes the first list: every Windows and Linux computer in the tailnet, by name.
func suggest(peers []*ipnstate.PeerStatus) string {
	var names []string
	for _, p := range peers {
		if p.DNSName != "" && (p.OS == "windows" || p.OS == "linux") {
			names = append(names, strings.TrimSuffix(p.DNSName, "."))
		}
	}
	slices.Sort(names)
	text := "# Port on this PC, then the computer. Remote Desktop unless you add another port, such as my-pc:22\r\n"
	for i, name := range names {
		text += fmt.Sprintf("%d %s\r\n", firstPort+i, name)
	}
	return text
}

type dialer func(ctx context.Context, network, address string) (net.Conn, error)

// serve passes every connection to l on to target, until l closes.
func serve(l net.Listener, target string, dial dialer) error {
	for {
		c, err := l.Accept()
		if err != nil {
			return err
		}
		go func() {
			defer c.Close()
			ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
			defer cancel()
			remote, err := dial(ctx, "tcp", target)
			if err != nil {
				log.Printf("%s does not answer. Is it on, with Remote Desktop turned on? (%v)", target, err)
				return
			}
			defer remote.Close()
			log.Printf("connected to %s", target)
			join(c, remote)
			log.Printf("disconnected from %s", target)
		}()
	}
}

// join copies both ways. The end of one direction is passed on, so the other can still finish.
func join(a, b net.Conn) {
	done := make(chan struct{}, 2)
	pass := func(to, from net.Conn) {
		_, err := io.Copy(to, from)
		half, ok := to.(interface{ CloseWrite() error })
		if err != nil || !ok || half.CloseWrite() != nil {
			a.Close()
			b.Close()
		}
		done <- struct{}{}
	}
	go pass(a, b)
	go pass(b, a)
	<-done
	<-done
}
