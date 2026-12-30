from fastapi import FastAPI, APIRouter

app = FastAPI(
    title="Pati Cooking API",
    docs_url="/api/docs",
    openapi_url="/api/openapi.json",
    redoc_url="/api/redoc",
)

router = APIRouter(prefix="/api")


@router.get("/health")
def health():
    return {"status": "ok"}


app.include_router(router)