from fastapi import FastAPI

from .version import get_version


app = FastAPI(title="SDLC Workshop Todo API")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/version")
def version() -> dict[str, str]:
    return get_version()
