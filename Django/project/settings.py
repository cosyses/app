

# Settings of this installation, from the environment or the file .env (NAME=value per line), written by Cosyses

import os

if (BASE_DIR / ".env").is_file():
    for line in (BASE_DIR / ".env").read_text().splitlines():
        name, separator, value = line.partition("=")
        if separator and not name.startswith("#"):
            os.environ.setdefault(name.strip(), value)

SECRET_KEY = os.environ["DJANGO_SECRET_KEY"]
DEBUG = os.environ.get("DJANGO_DEBUG") == "yes"

ALLOWED_HOSTS = [host for host in os.environ.get("DJANGO_ALLOWED_HOSTS", "").split(",") if host]
CSRF_TRUSTED_ORIGINS = [f"https://{host}" for host in ALLOWED_HOSTS]

# Static files are served by the application itself
STATIC_ROOT = BASE_DIR / "staticfiles"
MIDDLEWARE.insert(1, "whitenoise.middleware.WhiteNoiseMiddleware")

# SQLite (see above) without a database host
if os.environ.get("DJANGO_DATABASE_HOST"):
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.postgresql",
            "HOST": os.environ["DJANGO_DATABASE_HOST"],
            "PORT": os.environ.get("DJANGO_DATABASE_PORT", "5432"),
            "NAME": os.environ["DJANGO_DATABASE_NAME"],
            "USER": os.environ["DJANGO_DATABASE_USER"],
            "PASSWORD": os.environ["DJANGO_DATABASE_PASSWORD"],
        }
    }
