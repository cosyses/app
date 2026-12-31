use std::env;

use axum::{Router, routing::get};
use tokio::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let port: u16 = env::var("PORT").unwrap_or("8080".into()).parse()?;
    let app = Router::new().route("/", get(async || "Axum"));
    axum::serve(TcpListener::bind(("0.0.0.0", port)).await?, app).await?;
    Ok(())
}
