
FROM alpine:3.25

LABEL maintainer="Docker Lab"
LABEL description="File Browser server"

RUN apk add --no-cache ca-certificates curl

ARG FB_VERSION=v2.32.0

RUN curl -fsSL \
    "https://github.com/filebrowser/filebrowser/releases/download/${FB_VERSION}/linux-amd64-filebrowser.tar.gz" \
    -o /tmp/filebrowser.tar.gz \
    && tar -xzf /tmp/filebrowser.tar.gz -C /usr/local/bin filebrowser \
    && chmod +x /usr/local/bin/filebrowser \
    && rm /tmp/filebrowser.tar.gz

RUN mkdir -p /srv /database /config

EXPOSE 8080

VOLUME ["/srv", "/database", "/config"]

ENTRYPOINT ["filebrowser"]
CMD ["--address", "0.0.0.0", "--port", "8080", "--root", "/srv", "--database", "/database/filebrowser.db"]

