# syntax=docker/dockerfile:1

FROM docker.io/library/debian:12-slim AS builder

# Extended edition is required: the hermit-v2 theme and site assets use SCSS.
# hermit-v2 requires Hugo >= 0.146 (flat template layout); pinned to 0.171.2,
# the stable release the migrated site was built and verified against.
# Keep in sync with .github/workflows/build.yml.
ARG HUGO_VERSION=0.171.2
# Modern Hugo dropped the embedded libsass: toCSS needs the dart-sass binary.
ARG DART_SASS_VERSION=1.108.2
RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_extended_${HUGO_VERSION}_linux-amd64.tar.gz" \
        | tar -xz -C /usr/local/bin hugo \
    && curl -fsSL "https://github.com/sass/dart-sass/releases/download/${DART_SASS_VERSION}/dart-sass-${DART_SASS_VERSION}-linux-x64.tar.gz" \
        | tar -xz -C /opt \
    && hugo version && /opt/dart-sass/sass --version

# hermit-v2 is a git submodule. Clone it in the build so the image also builds
# from a plain checkout (no `git submodule update --init` needed).
# Keep this commit in sync with the submodule pin when updating the theme.
ARG HERMIT_COMMIT=3b3a1dd04f3e5b02806ae6c99615f0c1bf06654a

WORKDIR /src

RUN git clone https://github.com/1bl4z3r/hermit-V2.git themes/hermit-v2 \
    && git -C themes/hermit-v2 checkout ${HERMIT_COMMIT}

COPY . .

ENV PATH="/opt/dart-sass:/usr/local/bin:${PATH}"
RUN hugo --minify

FROM docker.io/library/nginx:alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /src/public /usr/share/nginx/html

EXPOSE 80
