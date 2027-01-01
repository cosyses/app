use std::env;

use salvo::prelude::*;

#[handler]
async fn index() -> &'static str {
    "Salvo"
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let port: u16 = env::var("PORT").unwrap_or("8080".into()).parse()?;
    let acceptor = TcpListener::new(("0.0.0.0", port)).try_bind().await?;
    Server::new(acceptor)
        .try_serve(Router::new().get(index))
        .await?;
    Ok(())
}
