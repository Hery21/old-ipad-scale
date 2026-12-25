//! Link and first-run probe: join a tailnet and say which address we got. Not the app's API yet.
use std::ffi::{CStr, c_char};
use tailscale::{Config, Device};

/// Joins and returns the node's tailnet IPv4 as a number (100.64.0.2 = 0x64400002), or 0 on any failure.
/// Blocks until control answers.
///
/// # Safety
/// The three arguments must be NUL-terminated strings.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn scale_probe(
    key_file: *const c_char,
    auth_key: *const c_char,
    control_url: *const c_char,
) -> u32 {
    let text = |p: *const c_char| unsafe { CStr::from_ptr(p) }.to_string_lossy().into_owned();
    let (key_file, auth_key, control_url) = (text(key_file), text(auth_key), text(control_url));
    let Ok(runtime) = tokio::runtime::Runtime::new() else { return 0 };
    let address = runtime.block_on(async {
        let mut config = Config::default_with_key_file(key_file).await.ok()?;
        config.control_server_url = control_url.parse().ok()?;
        let device = Device::new(&config, Some(auth_key)).await.ok()?;
        device.ipv4_addr().await.ok()
    });
    address.map_or(0, u32::from)
}
