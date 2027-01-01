use rocket::{get, launch, routes};

#[get("/")]
fn index() -> &'static str {
    "Rocket"
}

#[launch]
fn rocket() -> _ {
    rocket::build().mount("/", routes![index])
}
