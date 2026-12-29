//! An HTTP proxy on 127.0.0.1. Names and addresses of the tailnet go through the node, all else goes out directly.
//! It also serves `/proxy.pac`, so that Safari can be told to use it for the tailnet only.

use std::{
    io::{Error, ErrorKind, Result},
    net::{IpAddr, Ipv4Addr, SocketAddr},
    sync::Arc,
    time::Duration,
};

use tokio::{
    io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt, copy_bidirectional},
    net::{TcpListener, TcpStream},
    time::{sleep, timeout},
};

use crate::node::{Peer, Shared};

const LONGEST_HEAD: usize = 32 * 1024;
const CONNECT_TIMEOUT: Duration = Duration::from_secs(20);

trait Stream: AsyncRead + AsyncWrite + Unpin + Send {}
impl<T: AsyncRead + AsyncWrite + Unpin + Send> Stream for T {}

/// A port on this device that leads to one port of a peer, for apps that know nothing of the tailnet.
#[derive(serde::Deserialize)]
pub struct Bridge {
    port: u16,
    host: String,
    to: u16,
}

pub async fn serve(port: u16, shared: Arc<Shared>) {
    let listener = listen(port).await;
    loop {
        let client = accept(&listener).await;
        let shared = shared.clone();
        tokio::spawn(async move { drop(handle(client, port, &shared).await) });
    }
}

pub async fn serve_bridge(bridge: Bridge, shared: Arc<Shared>) {
    let listener = listen(bridge.port).await;
    let bridge = Arc::new(bridge);
    loop {
        let client = accept(&listener).await;
        let (bridge, shared) = (bridge.clone(), shared.clone());
        tokio::spawn(async move {
            if let Err(e) = cross(client, &bridge, &shared).await {
                tracing::warn!("bridge to {}:{}: {e}", bridge.host, bridge.to);
            }
        });
    }
}

async fn cross(mut client: TcpStream, bridge: &Bridge, shared: &Shared) -> Result<()> {
    client.set_nodelay(true)?; // taps and key strokes are small
    // Never by any other way than the tailnet: the name could mean something else outside.
    let Some(address) = tailnet_address(&bridge.host, &shared.status().peers) else {
        return Err(Error::new(ErrorKind::NotConnected, "not in the tailnet now"));
    };
    let mut peer = timeout(CONNECT_TIMEOUT, dial(address, bridge.to, shared)).await??;
    copy_bidirectional(&mut client, &mut peer).await?;
    Ok(())
}

async fn listen(port: u16) -> TcpListener {
    loop {
        match TcpListener::bind((Ipv4Addr::LOCALHOST, port)).await {
            Ok(listener) => return listener,
            Err(e) => tracing::error!("port {port}: {e}"),
        }
        sleep(Duration::from_secs(2)).await;
    }
}

async fn accept(listener: &TcpListener) -> TcpStream {
    loop {
        match listener.accept().await {
            Ok((client, _)) => return client,
            Err(e) => tracing::warn!("accept: {e}"),
        }
        sleep(Duration::from_millis(200)).await;
    }
}

async fn handle(mut client: TcpStream, port: u16, shared: &Shared) -> Result<()> {
    let (head, rest) = read_head(&mut client).await?;
    let request = match parse(&head) {
        Some(request) => request,
        None => return answer(&mut client, "400 Bad Request", "text/plain", "Not a proxy request.\n").await,
    };
    let (host, target_port, forward) = match request {
        Request::Pac => {
            let pac = pac(&shared.status().peers, port);
            return answer(&mut client, "200 OK", "application/x-ns-proxy-autoconfig", &pac).await;
        }
        Request::Tunnel { host, port } => (host, port, None),
        Request::Forward { host, port, head } => (host, port, Some(head)),
    };
    let mut server = match timeout(CONNECT_TIMEOUT, connect(&host, target_port, shared)).await {
        Ok(Ok(server)) => server,
        Ok(Err(e)) => return answer(&mut client, "502 Bad Gateway", "text/plain", &format!("{host}: {e}\n")).await,
        Err(_) => {
            return answer(&mut client, "504 Gateway Timeout", "text/plain", &format!("{host} does not answer.\n")).await;
        }
    };
    match forward {
        Some(head) => server.write_all(head.as_bytes()).await?,
        None => client.write_all(b"HTTP/1.1 200 Connection established\r\n\r\n").await?,
    }
    server.write_all(&rest).await?;
    server.flush().await?;
    copy_bidirectional(&mut client, &mut server).await?;
    Ok(())
}

async fn connect(host: &str, port: u16, shared: &Shared) -> Result<Box<dyn Stream>> {
    let Some(address) = tailnet_address(host, &shared.status().peers) else {
        return Ok(Box::new(TcpStream::connect((host, port)).await?));
    };
    Ok(Box::new(dial(address, port, shared).await?))
}

async fn dial(address: IpAddr, port: u16, shared: &Shared) -> Result<impl Stream + use<>> {
    let device = shared.device().ok_or(Error::new(ErrorKind::NotConnected, "not connected to the tailnet"))?;
    device.tcp_connect(SocketAddr::new(address, port)).await.map_err(Error::other)
}

/// Where `host` is in the tailnet, or nothing if it is not there.
fn tailnet_address(host: &str, peers: &[Peer]) -> Option<IpAddr> {
    if let Ok(address) = host.parse() {
        return match address {
            IpAddr::V4(v4) if v4.octets()[0] == 100 && v4.octets()[1] & 0xc0 == 64 => Some(address),
            IpAddr::V6(v6) if v6.segments()[..3] == [0xfd7a, 0x115c, 0xa1e0] => Some(address),
            _ => None,
        };
    }
    let host = host.trim_end_matches('.').to_ascii_lowercase();
    let peer = peers.iter().find(|p| p.name == host || p.short_name == host)?;
    Some(peer.address)
}

fn pac(peers: &[Peer], port: u16) -> String {
    let names = peers.iter().flat_map(|p| [&p.name, &p.short_name]);
    let names: serde_json::Map<_, _> = names.map(|name| (name.clone(), true.into())).collect();
    format!(
        r#"function FindProxyForURL(url, host) {{
    var names = {};
    host = host.toLowerCase();
    if (names[host] === true || /^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d+\.\d+$/.test(host))
        return "PROXY 127.0.0.1:{port}";
    return "DIRECT";
}}
"#,
        serde_json::Value::Object(names)
    )
}

#[derive(Debug, PartialEq)]
enum Request {
    Pac,
    Tunnel { host: String, port: u16 },
    Forward { host: String, port: u16, head: String },
}

/// Reads up to the empty line. Also returns what came after it.
async fn read_head(client: &mut TcpStream) -> Result<(String, Vec<u8>)> {
    let mut data = Vec::new();
    loop {
        if client.read_buf(&mut data).await? == 0 {
            return Err(ErrorKind::UnexpectedEof.into());
        }
        if let Some(end) = data.windows(4).position(|w| w == b"\r\n\r\n") {
            let rest = data.split_off(end + 4);
            let head = String::from_utf8(data).map_err(|_| Error::from(ErrorKind::InvalidData))?;
            return Ok((head, rest));
        }
        if data.len() > LONGEST_HEAD {
            return Err(ErrorKind::InvalidData.into());
        }
    }
}

fn parse(head: &str) -> Option<Request> {
    let (first, headers) = head.split_once("\r\n")?;
    let mut words = first.split(' ');
    let (method, target, version) = (words.next()?, words.next()?, words.next()?);
    if method == "CONNECT" {
        let (host, port) = host_and_port(target, None)?;
        return Some(Request::Tunnel { host, port });
    }
    if method == "GET" && target == "/proxy.pac" {
        return Some(Request::Pac);
    }
    let rest = target.get(..7).filter(|s| s.eq_ignore_ascii_case("http://")).map(|_| &target[7..])?;
    let split = rest.find(['/', '?']).unwrap_or(rest.len());
    let (authority, path) = rest.split_at(split);
    let slash = if path.starts_with('/') { "" } else { "/" };
    let (host, port) = host_and_port(authority, Some(80))?;

    // One request per connection: the next one may be for another host.
    let mut head = format!("{method} {slash}{path} {version}\r\n");
    let mut upgrade = false;
    for line in headers.split("\r\n").filter(|line| !line.is_empty()) {
        let name = line.split(':').next()?.to_ascii_lowercase();
        upgrade |= name == "upgrade";
        if !matches!(name.as_str(), "connection" | "proxy-connection" | "proxy-authorization" | "keep-alive") {
            head += line;
            head += "\r\n";
        }
    }
    head += if upgrade { "Connection: Upgrade\r\n\r\n" } else { "Connection: close\r\n\r\n" };
    Some(Request::Forward { host, port, head })
}

fn host_and_port(authority: &str, default: Option<u16>) -> Option<(String, u16)> {
    let authority = authority.rsplit('@').next()?;
    let (host, port) = match authority.strip_prefix('[') {
        Some(v6) => {
            let (host, rest) = v6.split_once(']')?;
            (host, rest.strip_prefix(':'))
        }
        None => match authority.split_once(':') {
            Some((host, port)) => (host, Some(port)),
            None => (authority, None),
        },
    };
    let port = match port {
        Some(port) => port.parse().ok()?,
        None => default?,
    };
    (!host.is_empty()).then(|| (host.to_owned(), port))
}

async fn answer(client: &mut TcpStream, status: &str, kind: &str, body: &str) -> Result<()> {
    let head = format!(
        "HTTP/1.1 {status}\r\nContent-Type: {kind}\r\nContent-Length: {}\r\nConnection: close\r\n\r\n",
        body.len()
    );
    client.write_all(head.as_bytes()).await?;
    client.write_all(body.as_bytes()).await?;
    client.shutdown().await
}

#[cfg(test)]
mod tests {
    use super::*;

    fn peers() -> Vec<Peer> {
        vec![Peer {
            name: "nas.tail.test".into(),
            short_name: "nas".into(),
            address: "100.64.0.7".parse().unwrap(),
            online: true,
            last_seen: None,
        }]
    }

    #[test]
    fn finds_tailnet_hosts() {
        let nas = "100.64.0.7".parse().ok();
        for host in ["nas", "NAS", "nas.tail.test", "nas.tail.test."] {
            assert_eq!(tailnet_address(host, &peers()), nas, "{host}");
        }
        assert_eq!(tailnet_address("100.127.255.1", &[]), "100.127.255.1".parse().ok());
        assert_eq!(tailnet_address("fd7a:115c:a1e0::5", &[]), "fd7a:115c:a1e0::5".parse().ok());
        for host in ["example.com", "100.128.0.1", "100.63.0.1", "192.168.1.1", "::1", "nas.example.com"] {
            assert_eq!(tailnet_address(host, &peers()), None, "{host}");
        }
    }

    #[test]
    fn rewrites_plain_requests() {
        let head = "GET http://nas:8080/a?b HTTP/1.1\r\nHost: nas:8080\r\nProxy-Connection: keep-alive\r\n\
                    Connection: keep-alive\r\nCookie: a=b\r\n\r\n";
        let expected = Request::Forward {
            host: "nas".into(),
            port: 8080,
            head: "GET /a?b HTTP/1.1\r\nHost: nas:8080\r\nCookie: a=b\r\nConnection: close\r\n\r\n".into(),
        };
        assert_eq!(parse(head), Some(expected));
        let Some(Request::Forward { port, head, .. }) = parse("GET http://nas?q HTTP/1.1\r\nUpgrade: websocket\r\n\r\n")
        else {
            panic!()
        };
        assert_eq!(port, 80);
        assert_eq!(head, "GET /?q HTTP/1.1\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n\r\n");
    }

    #[test]
    fn understands_tunnels_and_refuses_nonsense() {
        let tunnel = |host: &str, port| Some(Request::Tunnel { host: host.into(), port });
        assert_eq!(parse("CONNECT nas:443 HTTP/1.1\r\n\r\n"), tunnel("nas", 443));
        assert_eq!(parse("CONNECT [fd7a::1]:443 HTTP/1.1\r\n\r\n"), tunnel("fd7a::1", 443));
        assert_eq!(parse("GET /proxy.pac HTTP/1.1\r\nHost: x\r\n\r\n"), Some(Request::Pac));
        for bad in ["CONNECT nas HTTP/1.1", "GET / HTTP/1.1", "GET http:// HTTP/1.1", "GET", "GET ftpé://x HTTP/1.1"] {
            assert_eq!(parse(&format!("{bad}\r\n\r\n")), None, "{bad}");
        }
    }

    #[test]
    fn pac_names_peers() {
        let pac = pac(&peers(), 8055);
        assert!(pac.contains(r#""nas":true"#) && pac.contains(r#""nas.tail.test":true"#));
        assert!(pac.contains("PROXY 127.0.0.1:8055"));
    }
}
