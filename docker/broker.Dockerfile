# token-broker: mints and refreshes the repo-scoped GitHub App token.
FROM alpine:3.20
RUN apk add --no-cache bash curl jq openssl git
COPY token-broker.sh /usr/local/bin/token-broker
RUN chmod 755 /usr/local/bin/token-broker
ENTRYPOINT ["token-broker"]
