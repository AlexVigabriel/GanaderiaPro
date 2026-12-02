# App Flutter compilada para la web y servida con nginx.
#   docker build --build-arg API_URL=http://localhost:5199 -t ganaderiapro-app GanaderiaPro.App
FROM debian:bookworm-slim AS compilacion
RUN apt-get update && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates \
    && rm -rf /var/lib/apt/lists/*
# Misma versión de Flutter que la integración continua.
ARG FLUTTER_VERSION=3.47.5
RUN git clone https://github.com/flutter/flutter.git --depth 1 -b ${FLUTTER_VERSION} /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics && flutter precache --web

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
ARG API_URL=http://localhost:5199
RUN flutter build web --release --dart-define=API_URL=${API_URL}

FROM nginx:1.27-alpine
COPY --from=compilacion /app/build/web /usr/share/nginx/html
EXPOSE 80
