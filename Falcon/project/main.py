import falcon


class Index:
    def on_get(self, req: falcon.Request, resp: falcon.Response) -> None:
        resp.media = {"falcon": falcon.__version__}


app = falcon.App()
app.add_route("/", Index())
