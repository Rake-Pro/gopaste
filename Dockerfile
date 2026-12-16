# syntax=docker/dockerfile:1

# ---- build ----
FROM golang:1.27.5@sha256:69a66737734b5ce5a8fd0d5f4a6f2cfa052d4c5771d9617947b0603680551deb AS build
WORKDIR /src

# Cache modules first.
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download

COPY . .
# VERSION is injected by CI (docker metadata-action) and stamped into the binary.
ARG VERSION=dev
# CGO disabled: pgx and modernc.org/sqlite are pure Go, so the binary is fully
# static and runs on distroless/static (and scratch).
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=linux go build -trimpath \
      -ldflags="-s -w -X main.version=${VERSION}" \
      -o /out/gopaste ./cmd/gopaste

# ---- runtime ----
FROM gcr.io/distroless/static-debian12:nonroot@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab
COPY --from=build /out/gopaste /usr/local/bin/gopaste
EXPOSE 8080
USER nonroot:nonroot
ENTRYPOINT ["/usr/local/bin/gopaste"]
