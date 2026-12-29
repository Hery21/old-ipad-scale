//! The engine the app talks to: a C interface around one Tailscale node. The interface is `scale.h`.

use std::{
    ffi::{CStr, CString, c_char},
    sync::Mutex,
};

mod node;
mod proxy;
mod selftest;
mod vectors;

static NODE: Mutex<Option<node::Running>> = Mutex::new(None);

fn node() -> std::sync::MutexGuard<'static, Option<node::Running>> {
    NODE.lock().unwrap_or_else(|e| e.into_inner())
}

/// A panic must never cross into Objective-C.
fn guarded<T>(fallback: T, f: impl FnOnce() -> T) -> T {
    std::panic::catch_unwind(std::panic::AssertUnwindSafe(f)).unwrap_or(fallback)
}

fn give(text: String) -> *mut c_char {
    CString::new(text.replace('\0', "")).unwrap_or_default().into_raw()
}

/// # Safety
/// `settings` must be a NUL-terminated string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn scale_start(settings: *const c_char) -> bool {
    let settings = unsafe { CStr::from_ptr(settings) }.to_bytes();
    guarded(false, || {
        let Ok(settings) = serde_json::from_slice(settings) else {
            return false;
        };
        let mut node = node();
        *node = None; // stops the old one first: it holds the proxy's port
        *node = node::Running::start(settings).ok();
        node.is_some()
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn scale_stop() {
    guarded((), || *node() = None);
}

#[unsafe(no_mangle)]
pub extern "C" fn scale_status() -> *mut c_char {
    give(guarded(String::new(), || match &*node() {
        Some(running) => running.status().to_string(),
        None => node::Status::default().json().to_string(),
    }))
}

#[unsafe(no_mangle)]
pub extern "C" fn scale_selftest() -> *mut c_char {
    give(guarded("FAIL the self-test itself broke\n".into(), selftest::report))
}

/// Only the cryptography, without threads or files, so that `emulate.py` can run it on a PC.
/// One bit for each failed check.
#[unsafe(no_mangle)]
pub extern "C" fn scale_selftest_crypto() -> u32 {
    let results = selftest::CRYPTO.iter().enumerate();
    results.fold(0, |failed, (i, (_, check))| failed | u32::from(!check()) << i)
}

/// # Safety
/// `text` must come from one of the functions above, and be freed once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn scale_free(text: *mut c_char) {
    if !text.is_null() {
        drop(unsafe { CString::from_raw(text) });
    }
}

/// `log` is called from any thread, with one line at a time.
#[unsafe(no_mangle)]
pub extern "C" fn scale_set_log(log: extern "C" fn(*const c_char)) {
    struct Lines(extern "C" fn(*const c_char));
    impl std::io::Write for Lines {
        fn write(&mut self, bytes: &[u8]) -> std::io::Result<usize> {
            let line = String::from_utf8_lossy(bytes).trim_end().replace('\0', "");
            (self.0)(CString::new(line).unwrap_or_default().as_ptr());
            Ok(bytes.len())
        }
        fn flush(&mut self) -> std::io::Result<()> {
            Ok(())
        }
    }
    // Otherwise a panic says so only on stderr, which iOS throws away.
    std::panic::set_hook(Box::new(|panic| tracing::error!("panic: {panic}")));
    let _ = tracing_subscriber::fmt()
        .with_max_level(tracing_subscriber::filter::LevelFilter::WARN)
        .with_ansi(false)
        .without_time()
        .with_writer(move || Lines(log))
        .try_init();
}
