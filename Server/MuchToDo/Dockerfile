# Build stage
FROM golang:1.25.1-alpine AS builder

WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY . .

RUN GOMAXPROCS=1 CGO_ENABLED=0 GOOS=linux go build -p 1 -o /much-todo ./cmd/api

# Runtime stage
FROM alpine:3.21

RUN apk --no-cache add ca-certificates && \
    adduser -D -H -u 10001 appuser

WORKDIR /app

COPY --from=builder /much-todo /app/much-todo

USER appuser

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/health || exit 1

CMD ["/app/much-todo"]
