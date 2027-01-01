#[cfg(feature = "ssr")]
#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    use app::app::{App, shell};
    use axum::Router;
    use leptos::config::get_configuration;
    use leptos_axum::{LeptosRoutes, generate_route_list};

    let options = get_configuration(None)?.leptos_options;
    let address = options.site_addr;
    let shell_options = options.clone();
    let router = Router::new()
        .leptos_routes(&options, generate_route_list(App), move || {
            shell(shell_options.clone())
        })
        .fallback(leptos_axum::file_and_error_handler(shell))
        .with_state(options);
    axum::serve(tokio::net::TcpListener::bind(address).await?, router).await?;
    Ok(())
}

/// The browser starts with hydrate() of lib.rs
#[cfg(not(feature = "ssr"))]
fn main() {}
