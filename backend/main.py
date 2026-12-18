from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routes.accounts import router as accounts_router
from routes.account_types import router as account_types_router
from routes.transactions import router as transactions_router
from routes.transfers import router as transfers_router
from routes.categories import router as categories_router
from routes.people import router as people_router
from routes.debt_interactions import router as debt_interactions_router
from routes.goals import router as goals_router
from routes.forecast import router as forecast_router
from routes.recurring_transactions import router as recurring_transactions_router
from routes.auth import router as auth_router
from services.auth import require_authenticated_user

app = FastAPI()


app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5173",
        "http://127.0.0.1:5173",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
        "https://savers-stop-tau.vercel.app",
    ],
    allow_origin_regex=r"^http://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


app.include_router(auth_router)

for router in (
    accounts_router,
    account_types_router,
    transactions_router,
    transfers_router,
    categories_router,
    people_router,
    debt_interactions_router,
    goals_router,
    forecast_router,
    recurring_transactions_router,
):
    app.include_router(
        router,
        dependencies=[Depends(require_authenticated_user)],
    )


@app.get("/")
def root():
    return {"message": "SaversStop API is running"}
