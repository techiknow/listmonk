# syntax=docker/dockerfile:1.7

# Stage 1: Build SSR admin frontend and visual email builder
FROM oven/bun:1.4.3-alpine AS frontend-builder

WORKDIR /app

COPY static/admin/assets/js/email-builder/package.json static/admin/assets/js/email-builder/bun.lock ./static/admin/assets/js/email-builder/
RUN --mount=type=cache,target=/root/.bun/install/cache \
    cd static/admin/assets/js/email-builder && bun install --frozen-lockfile

COPY static/admin/package.json static/admin/bun.lock ./static/admin/
COPY static/admin/patches ./static/admin/patches
RUN --mount=type=cache,target=/root/.bun/install/cache \
    cd static/admin && bun install --frozen-lockfile

COPY static/admin/build.mjs ./static/admin/
COPY static/admin/assets ./static/admin/assets
RUN mkdir -p static/public/static \
    && cd static/admin/assets/js/email-builder && bun --bun run build \
    && cd /app/static/admin && bun run build

# Stage 2: Build Go binary and pack static assets with stuffbin
FROM golang:1.27.5-alpine AS go-builder

WORKDIR /app

COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download \
    && go install github.com/knadh/stuffbin/stuffbin@v1.4.0

COPY . .
COPY --from=frontend-builder /app/static/admin/dist ./static/admin/dist
COPY --from=frontend-builder /app/static/public/static/altcha.umd.js ./static/public/static/altcha.umd.js

ARG GIT_HASH=""
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    HASH="$(printf '%s' "${GIT_HASH}" | tr -d '[:space:]' | cut -c1-7)"; \
    [ -n "${HASH}" ] || HASH="local"; \
    VERSION="v$(date -u +%Y%m%d).${HASH}"; \
    BUILDSTR="${VERSION} (#${HASH} $(date -u +%Y-%m-%dT%H:%M:%S+0000))"; \
    mkdir -p /build && \
    CGO_ENABLED=0 go build -o /build/listmonk \
      -ldflags="-s -w -X 'main.buildString=${BUILDSTR}' -X 'main.versionString=${VERSION}'" \
      ./cmd && \
    stuffbin -a stuff -in /build/listmonk -out /build/listmonk \
      config.toml.sample \
      schema.sql \
      queries:/queries \
      permissions.json \
      static/public:/public \
      static/admin/views:/admin/views \
      static/admin/partials:/admin/partials \
      static/admin/dist:/admin/static \
      static/admin/i18n.txt:/admin/i18n.txt \
      static/email-templates \
      i18n:/i18n

# Stage 3: Minimal non-root runtime image
FROM alpine:3.21 AS runner

WORKDIR /listmonk

RUN apk --no-cache add ca-certificates tzdata dumb-init \
    && addgroup -g 1001 -S listmonk \
    && adduser -u 1001 -S -G listmonk -H -s /sbin/nologin listmonk \
    && mkdir -p /listmonk/uploads \
    && chown -R 1001:1001 /listmonk

COPY --from=go-builder --chown=1001:1001 /build/listmonk /listmonk/listmonk

USER 1001:1001

EXPOSE 9000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD wget -qO- http://127.0.0.1:9000/health >/dev/null || exit 1

ENTRYPOINT ["dumb-init", "--"]
CMD ["./listmonk", "--config", ""]
