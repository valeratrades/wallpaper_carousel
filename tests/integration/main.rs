//! Entry point to all integration tests, following https://matklad.github.io/2021/02/27/delete-cargo-integration-tests.html

use std::{path::PathBuf, process::Command};

/// 3×4 solid grey
const PHOTO_HEX: &str = "89504e470d0a1a0a0000000d4948445200000003000000040802000000c44f12500000000e4944415478da6368800106bc2c006837120100958b970000000049454e44ae426082";
/// Number of pages `examples/vision.typ` renders for the given overlay payload.
fn render_pages(name: &str, overlay: serde_json::Value) -> usize {
	let root = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
	let stem = std::env::temp_dir().join(format!("wallpaper_carousel_{name}"));
	for n in 1..=9 {
		let _ = std::fs::remove_file(format!("{}{n}.png", stem.display()));
	}

	let out = Command::new("typst")
		.args(["compile", "--format", "png", "--root", "/", "--ppi", "72", "--input"])
		.arg(format!("overlay={overlay}"))
		.arg(root.join("examples/vision.typ"))
		.arg(format!("{}{{n}}.png", stem.display()))
		.output()
		.expect("typst on PATH");
	assert!(out.status.success(), "{}", String::from_utf8_lossy(&out.stderr));

	(1..=9).take_while(|n| PathBuf::from(format!("{}{n}.png", stem.display())).exists()).count()
}

fn payload(stats: serde_json::Value) -> serde_json::Value {
	serde_json::json!({
		"today": "2026-10-09",
		"quote": "good intentions don't work\nmechanisms do.",
		"author": "Jeff Bezos",
		"stats": stats,
		"width": 1920,
		"height": 1080,
		"inset": { "top": 15, "bottom": 15, "left": 110, "right": 110 },
	})
}

/// The payload shape is the contract between `main.rs` and `overlay.typ`; a field renamed on either side breaks here.
#[test]
fn vision_fits_one_page() {
	let blurb = "Sergei Kolesnikov co-founded Technonicol in 1992 with Igor Rybakov, building a global manufacturing company producing roofing, waterproofing, \
		and thermal insulation materials. Operating 72 factories across Europe and Asia, Kolesnikov owns 50% of the enterprise.";
	let mut overlay = payload(serde_json::json!(["balance\n$1,234.56", "3428 billionaires"]));
	overlay["spotlight"] = serde_json::json!({ "blurb": blurb, "photo": PHOTO_HEX });
	overlay["stale"] = serde_json::json!([
		"Forbes list from 2026-12-07: curl failed: curl: (28) Operation timed out after 15000 milliseconds with 0 bytes received",
		"spotlight from 2026-11-18: OpenAI `gpt-5.6-luna`: ask_llm::api::quota, Claude `claude-sonnet-5-5`: ask_llm::cli::exit, Ollama `qwen3.5:4b`: ask_llm::api::other",
	]);
	assert_eq!(render_pages("fits", overlay), 1);
}

#[test]
fn overflowing_overlay_spills_to_a_second_page() {
	assert!(render_pages("overflow", payload(serde_json::json!(vec!["a ".repeat(400); 4]))) > 1);
}
