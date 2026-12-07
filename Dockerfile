# syntax=docker/dockerfile:1

FROM debian:bookworm-slim AS base
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates wget && rm -rf /var/lib/apt/lists/*

FROM base AS hugo
ARG HUGO_VERSION=0.171.2
ENV HUGO_VERSION=${HUGO_VERSION}
RUN wget -q -O /tmp/hugo.tar.gz "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_extended_${HUGO_VERSION}_linux-amd64.tar.gz" \
    && tar -xzf /tmp/hugo.tar.gz -C /tmp hugo

FROM base AS sass
ARG DART_SASS_VERSION=1.108.2
ENV DART_SASS_VERSION=${DART_SASS_VERSION}
RUN wget -q -O /tmp/dart-sass.tar.gz "https://github.com/sass/dart-sass/releases/download/${DART_SASS_VERSION}/dart-sass-${DART_SASS_VERSION}-linux-x64.tar.gz" \
    && tar -xzf /tmp/dart-sass.tar.gz -C /tmp

FROM golang:1.27-bookworm AS site

COPY --from=hugo /tmp/hugo /usr/local/bin/hugo
COPY --from=sass /tmp/dart-sass /opt/dart-sass
ENV PATH="/opt/dart-sass:${PATH}"

WORKDIR /src

COPY go.mod go.sum ./
RUN hugo mod get

COPY . .
RUN hugo --minify

FROM docker.io/library/nginx:1.29-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=site /src/public /usr/share/nginx/html

EXPOSE 80
