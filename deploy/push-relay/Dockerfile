FROM golang:1.27-alpine AS builder
WORKDIR /src
COPY go.work go.work.sum ./
COPY packages/protocol packages/protocol
COPY apps/backend apps/backend
RUN CGO_ENABLED=0 GOOS=linux go -C apps/backend build -trimpath -ldflags="-s -w" -o /out/reeve-push-relay ./cmd/reeve-push-relay

FROM alpine:3.21
RUN apk add --no-cache ca-certificates tzdata && adduser -D -u 10001 reeve
USER 10001
COPY --from=builder /out/reeve-push-relay /usr/local/bin/reeve-push-relay
EXPOSE 8792
ENTRYPOINT ["/usr/local/bin/reeve-push-relay"]
