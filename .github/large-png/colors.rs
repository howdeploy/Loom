use loom_media::*;
use png::{BitDepth::*, ColorType::*, Compression, Encoder};

fn main() {
    let mut count = 0;
    for (color, depth, packed, basis) in [
        (Grayscale, One, vec![255], 8),
        (Grayscale, Two, vec![0xaa], 4),
        (Grayscale, Four, vec![0x77], 2),
        (Grayscale, Eight, vec![91], 1),
        (Grayscale, Sixteen, vec![91,91], 1),
        (GrayscaleAlpha, Eight, vec![91,148], 1),
        (GrayscaleAlpha, Sixteen, vec![91,91,148,148], 1),
        (Rgb, Eight, vec![80,100,200], 1),
        (Rgb, Sixteen, vec![80,80,100,100,200,200], 1),
        (Rgba, Eight, vec![80,100,200,125], 1),
        (Rgba, Sixteen, vec![80,80,100,100,200,200,125,125], 1),
        (Indexed, One, vec![255], 8),
        (Indexed, Two, vec![0x55], 4),
        (Indexed, Four, vec![0x11], 2),
        (Indexed, Eight, vec![1], 1),
    ] {
        let decode = |width: u32| {
            let mut bytes = Vec::new();
            let mut encoder = Encoder::new(&mut bytes, width, 3);
            encoder.set_color(color);
            encoder.set_depth(depth);
            encoder.set_compression(Compression::NoCompression);
            if color == Indexed {
                encoder.set_palette(vec![1,2,3,65,128,239]);
                encoder.set_trns(vec![0,192]);
            }
            encoder.write_header().unwrap().write_image_data(&packed.repeat(width as usize / basis * 3)).unwrap();
            let id = loom_media_open_bytes(bytes.as_slice().into());
            assert_ne!(id, 0, "{color:?} {depth:?} width {width}");
            loom_media_take_still(id, 8192).unwrap()
        };
        let (w, h, small) = decode(16);
        assert_eq!((w,h), (16,3));
        let (w, h, large) = decode(8208);
        assert_eq!((w,h), (4104,2));
        assert_eq!(large.len(), 4104 * 2 * 4);
        assert!(large.chunks_exact(4).all(|p| p == &small[..4]), "{color:?} {depth:?}: {:?} vs {:?}", &large[..4], &small[..4]);
        println!("{color:?}, {depth:?}: {:?} matches the regular-sized decoder", &small[..4]);
        count += 1;
    }
    assert_eq!(count, 15);
}
