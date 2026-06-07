from fastapi import FastAPI


app = FastAPI(title="SDLC Workshop Todo API")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
