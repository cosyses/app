# Settings of the demo application in tauri.conf.json: the page may only load its own files and call the commands in Rust,
# with the development server also the connection that reloads changed files
.app.windows[0].title = "Tauri demo"
| .app.withGlobalTauri = false
| .app.security.csp = "default-src 'self'; style-src 'self' 'unsafe-inline'; connect-src ipc: http://ipc.localhost"
| .app.security.devCsp = "default-src 'self'; style-src 'self' 'unsafe-inline'; connect-src 'self' ipc: http://ipc.localhost ws://localhost:1420"
