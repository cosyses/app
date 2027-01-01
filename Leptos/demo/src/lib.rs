pub mod app;
#[cfg(feature = "ssr")]
pub mod notes;

/// Takes over the page rendered on the server, called in the browser
#[cfg(feature = "hydrate")]
#[wasm_bindgen::prelude::wasm_bindgen]
pub fn hydrate() {
    console_error_panic_hook::set_once();
    leptos::mount::hydrate_body(app::App);
}
