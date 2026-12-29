//! Keeps one node connected: join, wait for sign-in, watch, and start over when something breaks.

use std::{
    net::IpAddr,
    panic::AssertUnwindSafe,
    path::PathBuf,
    sync::{Arc, Mutex, MutexGuard},
    time::Duration,
};

use futures_util::FutureExt;
use serde_json::{Value, json};
use tailscale::{AuthState, Config, Device, Error, NodeStatus};
use tokio::time::{sleep, timeout};

use crate::proxy;

/// No answer from the engine in this time means it is stuck; make a new one.
const PATIENCE: Duration = Duration::from_secs(30);
const LONGEST_PAUSE: Duration = Duration::from_secs(60);

#[derive(serde::Deserialize)]
pub struct Settings {
    key_file: PathBuf,
    control_url: String,
    hostname: String,
    /// Used until the first successful sign-in, then forgotten.
    auth_key: Option<String>,
    proxy_port: u16,
    #[serde(default)]
    bridges: Vec<proxy::Bridge>,
}

#[derive(Default, Clone, Copy, PartialEq)]
pub enum State {
    #[default]
    Stopped,
    Connecting,
    NeedsLogin,
    Running,
    /// Trying again would not help: the user must change something.
    Failed,
}

#[derive(Clone)]
pub struct Peer {
    pub name: String,
    pub short_name: String,
    pub address: IpAddr,
    pub online: bool,
    /// When an offline one was last there, in seconds since 1970, if the server says so.
    pub last_seen: Option<i64>,
}

#[derive(Default)]
pub struct Status {
    state: State,
    message: String,
    login_url: String,
    address: String,
    name: String,
    pub peers: Vec<Peer>,
}

impl Status {
    pub fn json(&self) -> Value {
        let state = match self.state {
            State::Stopped => "stopped",
            State::Connecting => "connecting",
            State::NeedsLogin => "needs_login",
            State::Running => "running",
            State::Failed => "failed",
        };
        let peers: Vec<_> = (self.peers.iter())
            .map(|p| json!({"name": p.short_name, "full_name": p.name, "address": p.address, "online": p.online,
                              "last_seen": p.last_seen}))
            .collect();
        json!({"state": state, "message": self.message, "login_url": self.login_url,
               "address": self.address, "name": self.name, "peers": peers})
    }
}

/// What the watcher and the proxy share.
#[derive(Default)]
pub struct Shared {
    status: Mutex<Status>,
    device: Mutex<Option<Device>>,
}

impl Shared {
    pub fn status(&self) -> MutexGuard<'_, Status> {
        self.status.lock().unwrap_or_else(|e| e.into_inner())
    }

    pub fn device(&self) -> Option<Device> {
        self.device.lock().unwrap_or_else(|e| e.into_inner()).clone()
    }

    fn set_device(&self, device: Option<Device>) {
        *self.device.lock().unwrap_or_else(|e| e.into_inner()) = device;
    }

    fn set(&self, state: State, message: impl ToString) {
        let mut status = self.status();
        status.state = state;
        status.message = message.to_string();
        status.login_url.clear();
    }
}

pub struct Running {
    runtime: Option<tokio::runtime::Runtime>,
    shared: Arc<Shared>,
}

impl Running {
    pub fn start(mut settings: Settings) -> std::io::Result<Self> {
        let runtime = tokio::runtime::Builder::new_multi_thread()
            .worker_threads(2)
            .enable_all()
            .build()?;
        let shared = Arc::new(Shared::default());
        shared.set(State::Connecting, "");
        runtime.spawn(proxy::serve(settings.proxy_port, shared.clone()));
        for bridge in std::mem::take(&mut settings.bridges) {
            runtime.spawn(proxy::serve_bridge(bridge, shared.clone()));
        }
        runtime.spawn(keep_connected(settings, shared.clone()));
        Ok(Self { runtime: Some(runtime), shared })
    }

    pub fn status(&self) -> Value {
        self.shared.status().json()
    }
}

impl Drop for Running {
    fn drop(&mut self) {
        self.shared.set_device(None);
        if let Some(runtime) = self.runtime.take() {
            // Long enough for tasks to end and give back the proxy's port, short enough for a button.
            runtime.shutdown_timeout(Duration::from_secs(1));
        }
    }
}

/// Why a connection ended.
enum End {
    /// Worth another try. True if it had been up.
    Lost(String, bool),
    Fatal(String),
}

async fn keep_connected(mut settings: Settings, shared: Arc<Shared>) {
    let mut pause = Duration::from_secs(1);
    loop {
        let attempt = AssertUnwindSafe(connect(&mut settings, &shared)).catch_unwind();
        let end = attempt.await.unwrap_or_else(|_| End::Lost("Mole broke; the log says where".into(), false));
        if let Some(device) = shared.device() {
            shared.set_device(None);
            device.force_shutdown(Some(Duration::from_secs(3))).await;
        }
        shared.status().peers.clear();
        match end {
            End::Fatal(why) => return shared.set(State::Failed, why),
            End::Lost(why, was_up) => {
                tracing::warn!("connection lost: {why}");
                shared.set(State::Connecting, why);
                if was_up {
                    pause = Duration::from_secs(1);
                }
            }
        }
        sleep(pause).await;
        pause = (pause * 2).min(LONGEST_PAUSE);
    }
}

async fn connect(settings: &mut Settings, shared: &Shared) -> End {
    let mut config = match timeout(PATIENCE, Config::default_with_key_file(&settings.key_file)).await {
        Ok(Ok(config)) => config,
        Ok(Err(e)) => return End::Fatal(e.to_string()),
        Err(_) => return End::Lost("the key file does not answer".into(), false),
    };
    tracing::warn!("keys are ready, calling the server");
    config.control_server_url = match settings.control_url.parse() {
        Ok(url) => url,
        Err(e) => return End::Fatal(format!("server address: {e}")),
    };
    config.requested_hostname = Some(settings.hostname.clone());

    let mut was_up = false;
    match timeout(PATIENCE, Device::new(&config, settings.auth_key.clone())).await {
        Ok(Ok(device)) => shared.set_device(Some(device)),
        Ok(Err(e)) => return End::Lost(e.to_string(), was_up),
        Err(_) => return End::Lost("the server does not answer".into(), was_up),
    }
    let Some(device) = shared.device() else {
        return End::Fatal("stopped".into());
    };
    loop {
        match timeout(PATIENCE, look(&device, settings, shared)).await {
            Ok(Ok(up)) => was_up |= up,
            Ok(Err(Error::AuthKeyRejected)) => return End::Fatal("the server refused the auth key".into()),
            // What the engine says is "actor missing", which helps nobody.
            Ok(Err(Error::Internal(_))) => return End::Lost("lost the connection to the server".into(), was_up),
            Ok(Err(e)) => return End::Lost(e.to_string(), was_up),
            Err(_) => return End::Lost("the server does not answer".into(), was_up),
        }
        sleep(Duration::from_secs(2)).await;
    }
}

/// One look at the node, into the status. True if it is up.
async fn look(device: &Device, settings: &mut Settings, shared: &Shared) -> Result<bool, Error> {
    if let AuthState::NotAuthorized(url) = device.is_authorized().await? {
        shared.set(State::NeedsLogin, "");
        shared.status().login_url = url.to_string();
        return Ok(false);
    }
    settings.auth_key = None;
    let me = device.self_node().await?;
    let before = shared.status().peers.clone();
    let mut peers: Vec<_> = (device.peers().await?.iter())
        .map(|node| Peer {
            name: node.fqdn(false).to_lowercase(),
            short_name: node.hostname.to_lowercase(),
            address: node.tailnet_address.ipv4.addr().into(),
            online: node.status == NodeStatus::Online,
            last_seen: match node.status {
                NodeStatus::Offline(seen) => last_seen(
                    seen.control.map(|time| time.as_second()),
                    seen.estimated.as_second(),
                    before.iter().find(|p| p.name == node.fqdn(false).to_lowercase()),
                ),
                _ => None,
            },
        })
        .collect();
    peers.sort_by(|a, b| (!a.online, &a.name).cmp(&(!b.online, &b.name)));

    shared.set(State::Running, "");
    let mut status = shared.status();
    status.address = me.tailnet_address.ipv4.addr().to_string();
    status.name = me.hostname.clone();
    status.peers = peers;
    Ok(true)
}

/// When an offline peer was last there. Short updates from the server lack the time. Then `noticed` is right, but only if
/// we saw the peer leave; for one that was offline all along it is just when we heard of it.
fn last_seen(told: Option<i64>, noticed: i64, before: Option<&Peer>) -> Option<i64> {
    told.or_else(|| before.and_then(|p| if p.online { Some(noticed) } else { p.last_seen }))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn never_invents_when_a_peer_was_seen() {
        let peer = |online, last_seen| Peer {
            name: "a".into(),
            short_name: "a".into(),
            address: "100.64.0.1".parse().unwrap(),
            online,
            last_seen,
        };
        assert_eq!(last_seen(Some(5), 9, None), Some(5));
        assert_eq!(last_seen(Some(5), 9, Some(&peer(true, None))), Some(5));
        assert_eq!(last_seen(None, 9, Some(&peer(true, None))), Some(9));
        assert_eq!(last_seen(None, 20, Some(&peer(false, Some(9)))), Some(9));
        assert_eq!(last_seen(None, 9, Some(&peer(false, None))), None);
        assert_eq!(last_seen(None, 9, None), None);
    }
}
