import reflex as rx

# https://reflex.dev/docs/getting-started/configuration/
config = rx.Config(
    app_name="app",
    plugins=[rx.plugins.SitemapPlugin(), rx.plugins.RadixThemesPlugin()],
)
