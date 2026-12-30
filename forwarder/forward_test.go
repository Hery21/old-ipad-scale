package main

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net"
	"slices"
	"testing"
	"time"

	"tailscale.com/ipn/ipnstate"
)

func TestParse(t *testing.T) {
	got, err := parse("\ufeff# mine\r\n3390 win10\r\n\r\n3391 ubuntu:22 # ssh\r\n")
	if want := []forward{{3390, "win10:3389"}, {3391, "ubuntu:22"}}; err != nil || !slices.Equal(got, want) {
		t.Fatalf("got %v, %v", got, err)
	}
	for _, bad := range []string{"", "# only this", "3390", "0 pc", "70000 pc", "x pc", "3390 pc:", "3390 pc:x", "3390 :22", "3390 a b", "3390 a\n3390 b"} {
		if got, err := parse(bad); err == nil {
			t.Errorf("%q gave %v", bad, got)
		}
	}
}

func TestSuggest(t *testing.T) {
	text := suggest([]*ipnstate.PeerStatus{
		{DNSName: "win10.example.ts.net.", OS: "windows"},
		{DNSName: "ipad.example.ts.net.", OS: "iOS"},
		{DNSName: "ubuntu.example.ts.net.", OS: "linux"},
	})
	got, err := parse(text)
	want := []forward{{3390, "ubuntu.example.ts.net:3389"}, {3391, "win10.example.ts.net:3389"}}
	if err != nil || !slices.Equal(got, want) {
		t.Fatalf("got %v, %v", got, err)
	}
	if _, err := parse(suggest(nil)); err == nil {
		t.Fatal("no computers must be an error")
	}
}

func listen(t *testing.T) net.Listener {
	t.Helper()
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { l.Close() })
	return l
}

// The other side answers only after it saw our end, so this fails if the end is not passed on.
func TestServePassesEverythingAndTheEnd(t *testing.T) {
	remote, local := listen(t), listen(t)
	go func() {
		c, err := remote.Accept()
		if err != nil {
			return
		}
		defer c.Close()
		all, _ := io.ReadAll(c)
		c.Write(all)
	}()
	go serve(local, "pc:3389", func(ctx context.Context, network, address string) (net.Conn, error) {
		if address != "pc:3389" {
			return nil, errors.New("wrong target " + address)
		}
		return net.Dial(network, remote.Addr().String())
	})
	c, err := net.Dial("tcp", local.Addr().String())
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	c.SetDeadline(time.Now().Add(10 * time.Second))
	sent := bytes.Repeat([]byte("0123456789abcdef"), 1<<16)
	go func() { c.Write(sent); c.(*net.TCPConn).CloseWrite() }()
	if got, err := io.ReadAll(c); err != nil || !bytes.Equal(got, sent) {
		t.Fatalf("%d of %d bytes came back: %v", len(got), len(sent), err)
	}
}

func TestServeHangsUpWhenThereIsNoAnswer(t *testing.T) {
	local := listen(t)
	go serve(local, "pc:3389", func(context.Context, string, string) (net.Conn, error) { return nil, errors.New("no") })
	for range 2 { // and it keeps listening
		c, err := net.Dial("tcp", local.Addr().String())
		if err != nil {
			t.Fatal(err)
		}
		c.SetDeadline(time.Now().Add(10 * time.Second))
		if _, err := c.Read(make([]byte, 1)); err == nil || errors.Is(err, context.DeadlineExceeded) {
			t.Fatalf("got %v", err)
		}
		c.Close()
	}
}
