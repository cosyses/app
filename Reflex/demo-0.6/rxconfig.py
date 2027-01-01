import os

import reflex as rx
from reflex.utils import prerequisites

if os.environ.get("REFLEX_USE_SYSTEM_BUN") == "true":
    # Otherwise Reflex 0.6 downloads an old Bun with its first start, although it uses the installed one
    prerequisites.install_bun = lambda: None

# https://reflex.dev/docs/getting-started/configuration/
config = rx.Config(
    app_name="app",
    # Only the pages of this application may connect
    cors_allowed_origins=[os.environ.get("DEPLOY_URL", "http://localhost:3000")],
)
