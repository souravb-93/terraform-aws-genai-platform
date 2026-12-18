"""A small FastAPI service that answers questions with an Amazon Bedrock model.

It exists to give the infrastructure something real to run: a health check for the load balancer,
and one endpoint that calls Bedrock with the task role's credentials (no keys anywhere).
"""

from __future__ import annotations

import logging
import os
from typing import Any, Protocol

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field


class Bedrock(Protocol):
    def converse(self, **kwargs: Any) -> dict[str, Any]: ...


class Question(BaseModel):
    question: str = Field(min_length=1, max_length=4000)


class Answer(BaseModel):
    answer: str
    model: str
    input_tokens: int
    output_tokens: int


def create_app(client: Bedrock | None = None, model_id: str | None = None) -> FastAPI:
    app = FastAPI(title="genai-platform example service", docs_url=None, redoc_url=None)
    model = model_id or os.environ.get("BEDROCK_MODEL_ID", "")
    holder: dict[str, Bedrock] = {}

    def bedrock() -> Bedrock:
        if "client" not in holder:  # created on first use so the service starts without AWS
            import boto3

            holder["client"] = client or boto3.client("bedrock-runtime")
        return holder["client"]

    @app.get("/health")
    def health() -> dict[str, str]:
        return {"status": "ok"}

    @app.post("/v1/ask", response_model=Answer)
    def ask(body: Question) -> Answer:
        if not model:
            raise HTTPException(503, "no model is configured")
        try:
            reply = bedrock().converse(
                modelId=model,
                system=[{"text": "Answer briefly and factually."}],
                messages=[{"role": "user", "content": [{"text": body.question}]}],
                inferenceConfig={"maxTokens": 512, "temperature": 0.2},
            )
        except Exception as exc:  # the caller gets no AWS detail; the log has it
            logging.getLogger(__name__).exception("bedrock call failed")
            raise HTTPException(502, "the model call failed") from exc
        parts = reply["output"]["message"]["content"]
        usage = reply.get("usage", {})
        return Answer(
            answer="".join(p.get("text", "") for p in parts),
            model=model,
            input_tokens=int(usage.get("inputTokens", 0)),
            output_tokens=int(usage.get("outputTokens", 0)),
        )

    return app


app = create_app()
