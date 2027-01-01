#[cfg(feature = "ssr")]
mod server {
    use std::{env, error::Error, sync::Arc};

    use app::{
        app::{App, shell},
        notes::Notes,
    };
    use axum::Router;
    use leptos::{
        config::{LeptosOptions, get_configuration},
        context::provide_context,
    };
    use leptos_axum::{LeptosRoutes, generate_route_list};

    pub fn router(options: LeptosOptions, notes: Notes) -> Router {
        let notes = Arc::new(notes);
        let shell_options = options.clone();
        Router::new()
            .leptos_routes_with_context(
                &options,
                generate_route_list(App),
                move || provide_context(notes.clone()),
                move || shell(shell_options.clone()),
            )
            .fallback(leptos_axum::file_and_error_handler(shell))
            .with_state(options)
    }

    pub async fn run() -> Result<(), Box<dyn Error>> {
        let options = get_configuration(None)?.leptos_options;
        let address = options.site_addr;
        let notes = Notes::open(env::var("DATABASE_URL").ok()).await?;
        axum::serve(tokio::net::TcpListener::bind(address).await?, router(options, notes)).await?;
        Ok(())
    }
}

#[cfg(feature = "ssr")]
#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    server::run().await
}

/// The browser starts with hydrate() of lib.rs
#[cfg(not(feature = "ssr"))]
fn main() {}

#[cfg(all(test, feature = "ssr"))]
mod tests {
    use app::notes::Notes;
    use axum::{
        Router,
        body::{Body, to_bytes},
        http::{Request, StatusCode, header},
    };
    use leptos::config::LeptosOptions;
    use tower::ServiceExt;

    fn router() -> Router {
        super::server::router(LeptosOptions::builder().output_name("app").build(), Notes::in_memory())
    }

    async fn post(router: &Router, body: &'static str, origin: &str) -> StatusCode {
        let request = Request::post("/api/notes")
            .header(header::HOST, "example.com")
            .header(header::ORIGIN, origin)
            .header(header::CONTENT_TYPE, "application/x-www-form-urlencoded")
            .body(Body::from(body))
            .unwrap();
        router.clone().oneshot(request).await.unwrap().status()
    }

    #[tokio::test]
    async fn adds_a_note() {
        let router = router();
        assert_eq!(post(&router, "text=First+%3Cnote%3E", "http://example.com").await, StatusCode::OK);
        let response = router.oneshot(Request::get("/").body(Body::empty()).unwrap()).await.unwrap();
        let page = to_bytes(response.into_body(), usize::MAX).await.unwrap();
        assert!(String::from_utf8_lossy(&page).contains("First &lt;note&gt;"));
    }

    #[tokio::test]
    async fn refuses_an_empty_note() {
        assert_eq!(post(&router(), "text=+", "http://example.com").await, StatusCode::UNPROCESSABLE_ENTITY);
    }

    #[tokio::test]
    async fn refuses_other_sites() {
        assert_eq!(post(&router(), "text=Note", "http://evil.example").await, StatusCode::FORBIDDEN);
    }
}
