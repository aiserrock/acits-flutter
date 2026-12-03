# The Flutter SDK is cloned at the tag the project pins (.fvmrc, the CI
# workflows: 3.50.0). Prebuilt Flutter images lag behind stable releases: the
# one used here before had no 3.50.0 tag, so the image could not be built.
# FLUTTER_VERSION must stay equal to .fvmrc.
FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.50.0
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
    && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN git config --global --add safe.directory /opt/flutter \
    && flutter config --no-analytics \
    && flutter precache --web
WORKDIR /usr/src/app
COPY . .
RUN flutter pub get
# prod flavor (lib/main.dart) — same entry point used for release Android/iOS
# builds and the tag-triggered GitHub Pages deploy (see .github/workflows/ci.yml).
# --web-renderer was removed in newer Flutter SDKs (CanvasKit is the only
# renderer now); flavor for web builds is selected via -t/--target, not
# --flavor, which isn't supported by `flutter build web`.
RUN flutter build web -t lib/main.dart --release

FROM nginx:1.27
COPY --from=build /usr/src/app/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /usr/src/app/build/web/ /usr/share/nginx/html/
