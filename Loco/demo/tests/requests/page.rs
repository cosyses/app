use app::app::App;
use loco_rs::testing::prelude::*;
use serial_test::serial;

/// Sends the form, returns its status and the start page after it
async fn add_note(text: &'static str, origin: &'static str) -> (u16, String) {
    let result = std::sync::Arc::new(std::sync::Mutex::new((0, String::new())));
    let output = result.clone();
    request::<App, _, _>(|request, _ctx| async move {
        let response = request
            .post("/notes")
            .add_header("host", "example.com")
            .add_header("origin", origin)
            .form(&[("text", text)])
            .await;
        let page = request.get("/").await.text();
        *output.lock().unwrap() = (response.status_code().as_u16(), page);
    })
    .await;
    let result = result.lock().unwrap().clone();
    result
}

#[tokio::test]
#[serial]
async fn adds_a_note() {
    let (status, page) = add_note("First <note>", "http://example.com").await;
    assert_eq!(status, 303);
    assert!(page.contains("First &lt;note&gt;"), "{page}");
}

#[tokio::test]
#[serial]
async fn refuses_an_empty_note() {
    let (status, page) = add_note(" ", "http://example.com").await;
    assert_eq!(status, 422);
    assert!(page.contains("No notes yet."), "{page}");
}

#[tokio::test]
#[serial]
async fn refuses_other_sites() {
    let (status, page) = add_note("Foreign", "http://evil.example").await;
    assert_eq!(status, 403);
    assert!(!page.contains("Foreign"), "{page}");
}
