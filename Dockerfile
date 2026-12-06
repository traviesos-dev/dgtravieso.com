# syntax=docker/dockerfile:1

FROM docker.io/library/debian:12-slim AS builder

# Extended edition is required: the hermit theme and site assets use SCSS.
# Pinned to 0.111.3, the last release before the v0.112 i18n overhaul: the
# unmaintained hermit theme uses .Site.Language.Get, .Site.Author,
# .Site.DisqusShortname and _internal/google_analytics_async, all removed
# from Hugo after v0.111.
ARG HUGO_VERSION=0.111.3
RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_extended_${HUGO_VERSION}_linux-amd64.tar.gz" \
        | tar -xz -C /usr/local/bin hugo \
    && hugo version

# hermit is a git submodule. Clone it in the build so the image also builds
# from a plain checkout (no `git submodule update --init` needed).
# Keep this commit in sync with the submodule pin when updating the theme.
ARG HERMIT_COMMIT=2dc35c5c6a52168a3a7b35c5ad51209f40a851cf

WORKDIR /src

RUN git clone https://github.com/Track3/hermit.git themes/hermit \
    && git -C themes/hermit checkout ${HERMIT_COMMIT}

COPY . .

RUN hugo --minify

FROM docker.io/library/nginx:alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /src/public /usr/share/nginx/html

EXPOSE 80
