import pynecone as pc

config = pc.Config(
    app_name="app",
    # npm instead of an old version of Bun, which it would download
    disable_bun=True,
    telemetry_enabled=False,
)
