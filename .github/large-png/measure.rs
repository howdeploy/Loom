use loom_media::*;

fn main() {
    let bytes = std::fs::read(std::env::args_os().nth(1).unwrap()).unwrap();
    let start = std::time::Instant::now();
    let id = loom_media_open_bytes(bytes.as_slice().into());
    assert_ne!(id, 0);
    let (width, height) = (loom_media_width(id), loom_media_height(id));
    println!("{}x{}, output {} bytes, decoded in {:?}", width, height, width * height * 4, start.elapsed());
    loom_media_close(id);
}
