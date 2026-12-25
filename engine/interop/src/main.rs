//! interop <settings as JSON>: run the engine through its C interface, and print its status whenever it changes.
use std::{
    ffi::{CStr, CString, c_char},
    time::Duration,
};

extern "C" fn log(line: *const c_char) {
    eprintln!("{}", unsafe { CStr::from_ptr(line) }.to_string_lossy());
}

fn main() {
    scale_engine::scale_set_log(log);
    let settings = CString::new(std::env::args().nth(1).expect("settings")).unwrap();
    assert!(unsafe { scale_engine::scale_start(settings.as_ptr()) });
    let mut last = String::new();
    loop {
        let text = scale_engine::scale_status();
        let status = unsafe { CStr::from_ptr(text) }.to_string_lossy().into_owned();
        unsafe { scale_engine::scale_free(text) };
        if status != last {
            println!("{status}");
            last = status;
        }
        std::thread::sleep(Duration::from_millis(100));
    }
}
