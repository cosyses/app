use std::env;

use poem::{Route, Server, get, handler, listener::TcpListener};

#[handler]
fn index() -> &'static str {
    "Poem"
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let port: u16 = env::var("PORT").unwrap_or("8080".into()).parse()?;
    let app = Route::new().at("/", get(index));
    Server::new(TcpListener::bind(("0.0.0.0", port)))
        .run(app)
        .await?;
    Ok(())
}
