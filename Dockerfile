FROM ghcr.io/getzola/zola:v0.23.6 AS builder

WORKDIR /app
RUN apk add --no-cache git
COPY . .
RUN rm -rf themes/apollo && git clone --depth 1 https://github.com/not-matthias/apollo themes/apollo
RUN zola build

FROM nginx:alpine
COPY --from=builder /app/public /usr/share/nginx/html

EXPOSE 80
