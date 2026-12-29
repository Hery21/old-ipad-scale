"""echo.py serve <port> | check <port>: sends 4 MB while reading it back | closed <port>: expects an immediate end"""
import os
import socket
import sys
import threading

mode, port = sys.argv[1], int(sys.argv[2])


def echo(connection):
    with connection:
        while data := connection.recv(65536):
            connection.sendall(data)


if mode == "serve":
    server = socket.create_server(("127.0.0.1", port))
    while True:
        threading.Thread(target=echo, args=(server.accept()[0],), daemon=True).start()

with socket.create_connection(("127.0.0.1", port), timeout=20) as s:
    if mode == "closed":
        sys.exit(s.recv(1) != b"")
    sent = os.urandom(4_000_000)
    threading.Thread(target=lambda: (s.sendall(sent), s.shutdown(socket.SHUT_WR)), daemon=True).start()
    received = bytearray()
    while data := s.recv(65536):
        received += data
    sys.exit(received != sent)
