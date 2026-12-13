FROM ruby:3.4-alpine3.25 AS base
ENV MAILCATCHER_VERSION=0.11.0

FROM base AS builder
RUN apk add --no-cache build-base sqlite-dev \
    && gem install sqlite3 -v '~> 2.0' --platform=ruby --no-document -- --enable-system-libraries \
    && gem install mailcatcher -v "${MAILCATCHER_VERSION}" --no-document

FROM base

LABEL maintainer="ales.langer@yahoo.com" \
      version="${MAILCATCHER_VERSION}" \
      description="MailCatcher on Ruby and Alpine Linux"

# Install runtime dependencies and create a non-privileged user and group in one RUN command
RUN apk add --no-cache sqlite-libs libstdc++ curl \
    && addgroup -S mailcatcher \
    && adduser -S mailcatcher -G mailcatcher

# Copy installed gems from the builder stage
COPY --from=builder /usr/local/bundle /usr/local/bundle

# Set the working directory and change ownership
WORKDIR /home/mailcatcher
RUN chown mailcatcher:mailcatcher /home/mailcatcher

# Expose necessary ports
EXPOSE 1025 1080

# Define HEALTHCHECK to ensure the service is running
HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
  CMD curl -f http://localhost:1080/ || exit 1

# Switch to the non-privileged user
USER mailcatcher

# Command to start MailCatcher
CMD ["mailcatcher", "--foreground", "--ip=0.0.0.0"]
