FROM python:3.12-slim AS build
WORKDIR /build
COPY pyproject.toml ./
RUN pip install --no-cache-dir --prefix=/install fastapi "uvicorn[standard]" boto3 pydantic

FROM python:3.12-slim
# Non-root, read-only root filesystem friendly (the task definition sets readonlyRootFilesystem).
RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin app
COPY --from=build /install /usr/local
COPY src/app /srv/app
WORKDIR /srv
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
USER 10001
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log"]
