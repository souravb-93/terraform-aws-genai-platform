from fastapi.testclient import TestClient

from app.main import create_app


class FakeBedrock:
    def __init__(self, fail: bool = False) -> None:
        self.fail, self.requests = fail, []

    def converse(self, **kwargs):
        self.requests.append(kwargs)
        if self.fail:
            raise RuntimeError(
                "AccessDeniedException: arn:aws:iam::123456789012:role/secret-detail"
            )
        return {
            "output": {"message": {"content": [{"text": "Paris"}]}},
            "usage": {"inputTokens": 9, "outputTokens": 2},
        }


def test_health() -> None:
    assert TestClient(create_app(FakeBedrock(), "m")).get("/health").json() == {"status": "ok"}


def test_ask_calls_the_model_and_returns_usage() -> None:
    fake = FakeBedrock()
    client = TestClient(create_app(fake, "amazon.nova-pro-v1:0"))
    response = client.post("/v1/ask", json={"question": "Capital of France?"})
    assert response.json() == {
        "answer": "Paris",
        "model": "amazon.nova-pro-v1:0",
        "input_tokens": 9,
        "output_tokens": 2,
    }
    assert fake.requests[0]["modelId"] == "amazon.nova-pro-v1:0"


def test_errors_do_not_leak_aws_details() -> None:
    client = TestClient(create_app(FakeBedrock(fail=True), "m"))
    response = client.post("/v1/ask", json={"question": "hi"})
    assert response.status_code == 502 and "arn:" not in response.text


def test_bad_input_and_missing_model() -> None:
    client = TestClient(create_app(FakeBedrock(), "m"))
    assert client.post("/v1/ask", json={"question": ""}).status_code == 422
    assert client.post("/v1/ask", json={"question": "x" * 5000}).status_code == 422
    assert (
        TestClient(create_app(FakeBedrock(), ""))
        .post("/v1/ask", json={"question": "a"})
        .status_code
        == 503
    )
