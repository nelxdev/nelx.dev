FROM alpine:3.20 AS builder

WORKDIR /app

RUN apk add --no-cache git curl tar

# Install Zola binary for target architecture
ARG TARGETARCH
RUN if [ "$TARGETARCH" = "amd64" ]; then \
      curl -sL https://github.com/getzola/zola/releases/download/v0.23.6/zola-v0.23.6-x86_64-unknown-linux-musl.tar.gz | tar xz -C /usr/local/bin; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
      curl -sL https://github.com/getzola/zola/releases/download/v0.23.6/zola-v0.23.6-aarch64-unknown-linux-musl.tar.gz | tar xz -C /usr/local/bin; \
    else \
      echo "Unsupported architecture: $TARGETARCH" && exit 1; \
    fi

COPY . .

# Clone theme fresh (handles submodule absence in build context)
RUN rm -rf themes/apollo && git clone --depth 1 https://github.com/not-matthias/apollo themes/apollo

RUN zola build

FROM nginx:alpine
COPY --from=builder /app/public /usr/share/nginx/html

EXPOSE 80
