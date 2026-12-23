# Frameworks

The 101 technologies listed on [fewe.dev](https://www.fewe.dev/en/technologies) and their state in Cosyses. The goal for each one is a routine that creates (or takes over) a project, installs its dependencies, builds it and runs it as a service, shown by a running demo application.

- Target: Ubuntu 24.04 and 26.04, 22.04 only if a framework needs it. The `releases` file of each routine lists where it is tested.
- `[x]` routine exists and is tested with a running demo application, `[ ]` open.
- Variants of one framework become an option of its routine instead of an application of their own.

## Foundations

- [x] Runtimes on Ubuntu 22.04, 24.04 and 26.04: PHP 8.5, Java 25, Node.js 24.13 and 26.13, Bun 1.5, Python 3.14, .NET 10.0 and 11.0, Go 1.27, Ruby 4.0, Rust 1.100, Erlang 29.2, Elixir 1.20
- [x] `Cosyses/create-project.sh`: creates a project with the command of its framework, or takes over an existing one (PHP: `Composer/create-project.sh`)
- [x] `Cosyses/service.sh`: runs the application as a service, in containers and with systemd
- [ ] Android SDK (for the mobile frameworks)

## Commonly used

- PHP: [x] Laravel, [x] Symfony
- JavaScript / TypeScript: [x] Next.js, [x] React, [x] Vue.js, [x] Angular, [x] Angular SSR (`Angular --ssr yes`), [x] Nuxt, [x] Express, [x] NestJS
- Python: [x] Django, [x] FastAPI, [x] Flask
- Java, Kotlin: [x] Spring Boot
- .NET: [x] ASP.NET Core, [x] ASP.NET Core MVC, [x] Razor Pages, [x] Blazor, [x] Minimal APIs (`AspNetCore --template webapp|mvc|blazor|webapi`)
- Ruby: [x] Ruby on Rails
- Go: [x] Gin

## Second most used

- PHP: [ ] API Platform, [ ] CakePHP, [ ] CodeIgniter, [ ] Slim, [ ] Yii
- Java: [ ] Quarkus, [ ] Micronaut, [ ] Jakarta EE (WildFly, Payara, Open Liberty), [ ] Spring Framework
- Kotlin: [ ] Ktor, [ ] Micronaut / Quarkus with Kotlin
- JavaScript / TypeScript: [ ] Svelte, [ ] SvelteKit, [ ] Astro, [ ] Fastify, [ ] Hono, [ ] React Router / Remix, [ ] VitePress / Docusaurus
- Python: [ ] Streamlit, [ ] Gradio, [ ] Dash
- Go: [ ] Echo, [ ] Fiber, [ ] Chi
- Ruby: [ ] Sinatra
- Rust: [ ] Axum, [ ] Actix Web
- Elixir: [ ] Phoenix, [ ] Phoenix LiveView

## Further server and browser frameworks

- PHP: [ ] Hyperf, [ ] Mezzio
- Java: [ ] Dropwizard, [ ] Grails, [ ] Helidon, [ ] JHipster, [ ] Javalin, [ ] Vert.x
- Kotlin: [ ] http4k
- JavaScript / TypeScript: [ ] AdonisJS, [ ] Alpine.js, [ ] Eleventy, [ ] Elysia, [ ] Koa, [ ] Lit, [ ] Preact, [ ] Qwik, [ ] SolidJS, [ ] Stimulus, [ ] TanStack Start
- Python: [ ] aiohttp, [ ] Falcon, [ ] Litestar, [ ] NiceGUI, [ ] Reflex, [ ] Sanic, [ ] Starlette, [ ] Tornado
- .NET: [ ] .NET Aspire, [ ] Carter, [ ] FastEndpoints, [ ] gRPC for .NET, [ ] Orleans
- Go: [ ] go-zero / Kratos, [ ] Goa, [ ] Huma
- Ruby: [ ] Grape, [ ] Hanami, [ ] Roda
- Rust: [ ] Dioxus, [ ] Leptos, [ ] Loco, [ ] Poem / Salvo, [ ] Rocket, [ ] Yew
- Elixir: [ ] Ash Framework

## Desktop and mobile

Tested by building the application. Mobile applications are built for Android only, iOS builds need macOS.

- JavaScript / TypeScript: [ ] Electron, [ ] Capacitor / Ionic, [ ] React Native / Expo
- Rust: [ ] Tauri
- Kotlin: [ ] Jetpack Compose
