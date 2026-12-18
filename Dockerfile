FROM debian:bookworm-slim AS builder

WORKDIR /app

RUN apt-get update && \
    apt-get install -y --no-install-recommends git curl ca-certificates tar && \
    rm -rf /var/lib/apt/lists/*

# Install Zola binary for target architecture.
# NOTE: v0.23.6 publishes linux-gnu tarballs for both arches but only x86_64
# gets a musl build, so the builder uses glibc (Debian) and the -gnu assets.
# curl -f makes a missing asset fail loudly instead of piping a 404 page to tar.
ARG TARGETARCH
RUN if [ "$TARGETARCH" = "amd64" ]; then \
      curl -fsSL https://github.com/getzola/zola/releases/download/v0.23.6/zola-v0.23.6-x86_64-unknown-linux-gnu.tar.gz | tar xz -C /usr/local/bin; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
      curl -fsSL https://github.com/getzola/zola/releases/download/v0.23.6/zola-v0.23.6-aarch64-unknown-linux-gnu.tar.gz | tar xz -C /usr/local/bin; \
    else \
      echo "Unsupported architecture: $TARGETARCH" && exit 1; \
    fi

COPY . .

# Clone the theme at the exact commit recorded in the git submodule, so builds
# are reproducible and never silently pick up upstream changes.
# Bump APOLLO_REF when you update themes/apollo (git -C themes/apollo rev-parse HEAD).
ARG APOLLO_REF=31e30e27638aa68394d8625e5c49ad3b8310bf65
RUN rm -rf themes/apollo && \
    git init -q themes/apollo && \
    git -C themes/apollo remote add origin https://github.com/not-matthias/apollo && \
    git -C themes/apollo fetch -q --depth 1 origin "$APOLLO_REF" && \
    git -C themes/apollo checkout -q FETCH_HEAD

RUN zola build

FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/public /usr/share/nginx/html

EXPOSE 80
