//! interop <key file> <control url> <peer ip:port>, auth key in TS_AUTH_KEY.
//! Joins the tailnet and fetches / over HTTP from a peer. Exit code 0 only if the page came back.
use std::{error::Error, time::Duration};
use tailscale::{Config, Device};
use tokio::io::{AsyncReadExt, AsyncWriteExt};

async fn fetch(device: &Device, peer: &str) -> Result<String, Box<dyn Error>> {
    let mut stream = device.tcp_connect(peer.parse()?).await?;
    stream.write_all(b"GET / HTTP/1.0\r\n\r\n").await?;
    let mut page = vec![0; 1024];
    let n = stream.read(&mut page).await?;
    Ok(String::from_utf8_lossy(&page[..n]).into_owned())
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    tracing_subscriber::fmt().with_env_filter(tracing_subscriber::EnvFilter::from_default_env()).init();
    let args: Vec<String> = std::env::args().collect();
    let mut config = Config::default_with_key_file(&args[1]).await?;
    config.control_server_url = args[2].parse()?;
    config.requested_hostname = Some("engine-under-test".into());
    let device = Device::new(&config, std::env::var("TS_AUTH_KEY").ok()).await?;
    println!("address {}", device.ipv4_addr().await?);
    for _ in 0..8 {
        match tokio::time::timeout(Duration::from_secs(5), fetch(&device, &args[3])).await {
            Ok(Ok(page)) if page.contains("200 OK") => {
                println!("{page}");
                return Ok(());
            }
            other => println!("not yet: {other:?}"),
        }
        tokio::time::sleep(Duration::from_secs(1)).await;
    }
    Err("the peer never answered".into())
}
