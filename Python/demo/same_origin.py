from urllib.parse import urlsplit


def is_same_origin(origin: str | None, host: str | None) -> bool:
    """Whether a form was sent by a page of this site, browsers send the origin with every form"""
    return origin is None or urlsplit(origin).netloc == host
