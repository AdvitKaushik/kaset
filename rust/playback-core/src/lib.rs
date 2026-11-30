pub mod lrc;

use std::panic::{AssertUnwindSafe, catch_unwind};
use std::ptr;

#[repr(C)]
pub struct PlaybackBuffer {
    pub data: *mut u8,
    pub len: usize,
}

impl PlaybackBuffer {
    fn empty() -> Self {
        Self {
            data: ptr::null_mut(),
            len: 0,
        }
    }

    fn from_bytes(bytes: Vec<u8>) -> Self {
        if bytes.is_empty() {
            return Self::empty();
        }
        let boxed = bytes.into_boxed_slice();
        let len = boxed.len();
        let data = Box::into_raw(boxed).cast::<u8>();
        Self { data, len }
    }
}

fn input_bytes<'a>(input: *const u8, len: usize) -> &'a [u8] {
    if input.is_null() || len == 0 {
        return &[];
    }
    unsafe { std::slice::from_raw_parts(input, len) }
}

#[unsafe(no_mangle)]
pub extern "C" fn playback_lrc_parse(input: *const u8, len: usize) -> PlaybackBuffer {
    let bytes = input_bytes(input, len);
    catch_unwind(AssertUnwindSafe(|| {
        let Ok(text) = std::str::from_utf8(bytes) else {
            return PlaybackBuffer::empty();
        };
        match lrc::parse(text) {
            Some(lines) => PlaybackBuffer::from_bytes(lrc::encode(&lines)),
            None => PlaybackBuffer::empty(),
        }
    }))
    .unwrap_or_else(|_| PlaybackBuffer::empty())
}

#[unsafe(no_mangle)]
pub extern "C" fn playback_buffer_free(buffer: PlaybackBuffer) {
    if buffer.data.is_null() {
        return;
    }
    let slice = ptr::slice_from_raw_parts_mut(buffer.data, buffer.len);
    drop(unsafe { Box::from_raw(slice) });
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ffi_round_trip_returns_and_frees_a_buffer() {
        let input = b"[00:01.00]Hello";
        let buffer = playback_lrc_parse(input.as_ptr(), input.len());
        assert!(!buffer.data.is_null());
        assert!(buffer.len > 0);
        playback_buffer_free(buffer);
    }

    #[test]
    fn ffi_returns_an_empty_buffer_for_no_lyrics() {
        let input = b"[ar:Artist]";
        let buffer = playback_lrc_parse(input.as_ptr(), input.len());
        assert!(buffer.data.is_null());
        assert_eq!(buffer.len, 0);
        playback_buffer_free(buffer);
    }

    #[test]
    fn ffi_accepts_null_and_invalid_input() {
        let empty = playback_lrc_parse(ptr::null(), 0);
        assert!(empty.data.is_null());
        let invalid = [0xff_u8, 0xfe, 0xfd];
        let buffer = playback_lrc_parse(invalid.as_ptr(), invalid.len());
        assert!(buffer.data.is_null());
    }
}
