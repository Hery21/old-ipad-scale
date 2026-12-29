//! Checks what could go wrong on this iPad and nowhere else: ring's assembly, which nobody else runs on 32-bit Apple
//! devices, and the parts of Rust's standard library that iOS 9 may not carry.

use std::{
    cell::Cell,
    fmt::Write,
    sync::{Arc, Condvar, Mutex, mpsc},
    time::{Duration, Instant, SystemTime},
};

use blake2::{Blake2s256, Digest};
use ring::{
    aead::{self, Aad, LessSafeKey, Nonce, UnboundKey},
    agreement, digest,
    rand::SystemRandom,
    signature::{self, UnparsedPublicKey},
};

use tailscale::{Config, Device, keys::PersistState};

use crate::vectors as v;

type Check = (&'static str, fn() -> bool);

pub const CRYPTO: &[Check] = &[
    ("ChaCha20-Poly1305", || aead(&aead::CHACHA20_POLY1305, v::CHACHA20_POLY1305)),
    ("AES-128-GCM", || aead(&aead::AES_128_GCM, v::AES_128_GCM)),
    ("AES-256-GCM", || aead(&aead::AES_256_GCM, v::AES_256_GCM)),
    ("SHA-256", || sha(&digest::SHA256, v::SHA256)),
    ("SHA-384", || sha(&digest::SHA384, v::SHA384)),
    ("SHA-512", || sha(&digest::SHA512, v::SHA512)),
    ("X25519", x25519),
    ("ECDSA P-256", || verify(&signature::ECDSA_P256_SHA256_ASN1, v::P256_KEY, v::P256_SIGNATURE)),
    ("ECDSA P-384", || verify(&signature::ECDSA_P384_SHA384_ASN1, v::P384_KEY, v::P384_SIGNATURE)),
    ("RSA", || verify(&signature::RSA_PKCS1_2048_8192_SHA256, v::RSA_KEY, v::RSA_SIGNATURE)),
];

const SYSTEM: &[Check] = &[
    ("clocks", clocks),
    ("threads", threads),
    ("panic recovery", || std::panic::catch_unwind(|| panic!("on purpose, by the self-test")).is_err()),
    ("async runtime", async_runtime),
    ("log from a thread", || in_time(|| tracing::warn!("self-test: this line comes from another thread"))),
    ("condition variables", || in_time(condition_variables)),
    ("helper threads", || in_time(helper_threads)),
    ("random numbers", || in_time(|| assert_ne!(PersistState::default().node_key.as_bytes(), &[0; 32]))),
    ("timers", || in_time(|| wait(async { tokio::time::sleep(Duration::from_millis(20)).await }))),
    ("file work", || in_time(|| wait(async { tokio::fs::read_dir(std::env::temp_dir()).await.map(drop).unwrap() }))),
    ("key file", || in_time(key_file)),
    ("engine start", || in_time(engine_start)),
];

/// False if it panics, or hangs for longer than anything here should take on an iPad 3.
fn in_time(check: impl FnOnce() + Send + 'static) -> bool {
    let (done, waiting) = mpsc::channel();
    std::thread::spawn(move || {
        check();
        let _ = done.send(());
    });
    waiting.recv_timeout(Duration::from_secs(20)).is_ok()
}

/// Runs it the way node.rs does: as a task on a worker, not on the thread that waits.
fn wait<T: Send + 'static>(work: impl Future<Output = T> + Send + 'static) -> T {
    let runtime = tokio::runtime::Builder::new_multi_thread().worker_threads(2).enable_all().build().unwrap();
    let task = runtime.spawn(work);
    let result = runtime.block_on(task).unwrap();
    runtime.shutdown_timeout(Duration::from_secs(1));
    result
}

/// Another thread wakes a sleeping one: with and without a time limit, which nobody should reach.
fn condition_variables() {
    #[cfg(target_os = "ios")]
    for timed in [false, true] {
        unsafe extern "C" {
            fn scale_probe_system_cond(timed: bool) -> i32;
        }
        // Only to know. 0 would mean that cond.c is not needed.
        tracing::warn!("self-test: iOS's own condition variable, timed {timed}: {}", unsafe { scale_probe_system_cond(timed) });
    }
    let shared = Arc::new((Mutex::new(0), Condvar::new()));
    let other = shared.clone();
    let thread = std::thread::spawn(move || {
        let (turn, bell) = &*other;
        for mine in [1, 3, 5] {
            let mut turn = bell.wait_while(turn.lock().unwrap(), |turn| *turn != mine).unwrap();
            *turn += 1;
            bell.notify_all();
        }
    });
    let (turn, bell) = &*shared;
    for mine in [0, 2, 4] {
        let limit = Duration::from_secs(5);
        let (mut turn, late) = bell.wait_timeout_while(turn.lock().unwrap(), limit, |turn| *turn != mine).unwrap();
        assert!(!late.timed_out());
        *turn += 1;
        bell.notify_one();
    }
    thread.join().unwrap();
}

/// tokio gives file work to threads that sleep in between. Slow means that they are not woken but wait for their limit.
fn helper_threads() {
    let start = Instant::now();
    wait(async {
        for _ in 0..5 {
            tokio::task::spawn_blocking(|| ()).await.unwrap();
            tokio::time::sleep(Duration::from_millis(5)).await;
        }
    });
    assert!(start.elapsed() < Duration::from_millis(900), "{:?}", start.elapsed());
}

/// Made and read back: the same keys both times.
fn key_file() {
    let path = std::env::temp_dir().join("selftest").join("key.json");
    let _ = std::fs::remove_file(&path);
    let load = || {
        let path = path.clone();
        wait(async move { Config::default_with_key_file(path).await.unwrap() })
    };
    let (made, read) = (load(), load());
    assert_eq!(made.key_state.node_key.as_bytes(), read.key_state.node_key.as_bytes());
    let _ = std::fs::remove_file(&path);
}

/// All of the engine, up to the first call to a server that is not there.
fn engine_start() {
    wait(async {
        let config = Config { control_server_url: "https://127.0.0.1:1".parse().unwrap(), ..Config::default() };
        let start = tokio::time::timeout(Duration::from_secs(5), Device::new(&config, None)).await;
        if let Ok(Ok(device)) = start {
            device.force_shutdown(Some(Duration::from_secs(1))).await;
        } else {
            tracing::warn!("self-test: without a server, starting ends with {:?}", start.map(|r| r.map(drop)));
        }
    });
}

/// One line per check: `ok   12 ms  name` or `FAIL  12 ms  name`.
pub fn report() -> String {
    let mut text = String::new();
    for (name, check) in SYSTEM.iter().chain(CRYPTO) {
        // Before it runs: if it takes the whole app down, this is the last line of the log.
        tracing::warn!("self-test: {name}");
        let start = Instant::now();
        let ok = std::panic::catch_unwind(check).unwrap_or(false);
        let result = if ok { "ok  " } else { "FAIL" };
        let _ = writeln!(text, "{result} {:4} ms  {name}", start.elapsed().as_millis());
    }
    text
}

/// The same bytes as `pattern` in vectors.py.
fn pattern(seed: usize, length: usize) -> Vec<u8> {
    let mut x = (seed as u32).wrapping_mul(2654435761).wrapping_add(1);
    let next = |_| {
        x = x.wrapping_mul(1103515245).wrapping_add(12345);
        (x >> 16) as u8
    };
    (0..length).map(next).collect()
}

fn lengths() -> impl Iterator<Item = usize> {
    (0..=300).chain([511, 512, 513, 1280, 1420, 4096, 16000])
}

fn aead(algorithm: &'static aead::Algorithm, expected: &[u8]) -> bool {
    let mut seen = Blake2s256::new();
    for n in lengths() {
        let Ok(key) = UnboundKey::new(algorithm, &pattern(n, algorithm.key_len())) else {
            return false;
        };
        let key = LessSafeKey::new(key);
        let nonce = || Nonce::try_assume_unique_for_key(&pattern(n + 1, 12)).unwrap();
        let aad = pattern(n + 3, n % 33);
        let plain = pattern(n + 2, n);

        let mut data = plain.clone();
        if key.seal_in_place_append_tag(nonce(), Aad::from(&aad), &mut data).is_err() {
            return false;
        }
        seen.update(&data);

        let mut damaged = data.clone();
        damaged[n / 2] ^= 1;
        if key.open_in_place(nonce(), Aad::from(&aad), &mut damaged).is_ok() {
            return false;
        }
        if key.open_in_place(nonce(), Aad::from(&aad), &mut data).ok() != Some(&mut plain.clone()[..]) {
            return false;
        }
    }
    seen.finalize()[..] == *expected
}

fn sha(algorithm: &'static digest::Algorithm, expected: &[u8]) -> bool {
    let mut seen = Blake2s256::new();
    for n in lengths() {
        seen.update(digest::digest(algorithm, &pattern(n, n)));
    }
    seen.finalize()[..] == *expected
}

/// ring (for TLS) and dalek (for WireGuard and control) must agree, and dalek must match RFC 7748, section 5.2.
fn x25519() -> bool {
    let mut nine = [0; 32];
    nine[0] = 9;
    if x25519_dalek::x25519(nine, nine) != *v::X25519 {
        return false;
    }
    let secret: [u8; 32] = pattern(1, 32).try_into().unwrap();
    let Ok(ours) = agreement::EphemeralPrivateKey::generate(&agreement::X25519, &SystemRandom::new()) else {
        return false;
    };
    let Ok(public) = ours.compute_public_key() else {
        return false;
    };
    let theirs = agreement::UnparsedPublicKey::new(&agreement::X25519, x25519_dalek::x25519(secret, nine));
    let expected = x25519_dalek::x25519(secret, public.as_ref().try_into().unwrap());
    agreement::agree_ephemeral(ours, &theirs, |shared| shared == expected).unwrap_or(false)
}

fn verify(algorithm: &'static dyn signature::VerificationAlgorithm, key: &[u8], good: &[u8]) -> bool {
    let key = UnparsedPublicKey::new(algorithm, key);
    key.verify(v::MESSAGE, good).is_ok() && key.verify(b"another message", good).is_err()
}

fn clocks() -> bool {
    let start = Instant::now();
    std::thread::sleep(Duration::from_millis(30));
    let passed = start.elapsed();
    // Certificates are refused if the iPad's date is far off. 1.7e9 is November 2023.
    let now = SystemTime::now().duration_since(SystemTime::UNIX_EPOCH);
    passed >= Duration::from_millis(30)
        && passed < Duration::from_secs(2)
        && now.is_ok_and(|now| now.as_secs() > 1_700_000_000)
}

fn threads() -> bool {
    thread_local!(static MINE: Cell<u32> = const { Cell::new(1) });
    MINE.set(2);
    let (tx, rx) = mpsc::channel();
    let thread = std::thread::spawn(move || tx.send(MINE.get()));
    rx.recv_timeout(Duration::from_secs(5)) == Ok(1) && thread.join().is_ok() && MINE.get() == 2
}

fn async_runtime() -> bool {
    let Ok(runtime) = tokio::runtime::Builder::new_multi_thread().worker_threads(2).enable_all().build() else {
        return false;
    };
    let echo = async {
        use tokio::io::{AsyncReadExt, AsyncWriteExt};
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await?;
        let address = listener.local_addr()?;
        let server = tokio::spawn(async move { listener.accept().await?.0.write_all(b"hello").await });
        let mut text = String::new();
        tokio::net::TcpStream::connect(address).await?.read_to_string(&mut text).await?;
        server.await??;
        std::io::Result::Ok(text == "hello")
    };
    let limited = async { tokio::time::timeout(Duration::from_secs(5), echo).await };
    matches!(runtime.block_on(limited), Ok(Ok(true)))
}

#[cfg(test)]
mod tests {
    #[test]
    fn everything_passes_here() {
        let report = super::report();
        assert!(!report.contains("FAIL"), "{report}");
    }

    #[test]
    fn a_wrong_result_is_noticed() {
        assert!(!super::sha(&ring::digest::SHA256, crate::vectors::SHA512));
        assert!(!super::aead(&ring::aead::AES_128_GCM, crate::vectors::AES_256_GCM));
    }
}
