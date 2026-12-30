FROM balena/open-balena-base:24.0.0-s6-overlay@sha256:223b423adf2c59ee2c4ff2780130501eea7043b7338122cb597b5ac4fc17ad70 AS base

# hadolint ignore=DL3008
RUN apt-get update && \
    apt-get install -yq --no-install-recommends \
    libdbus-glib-1-dev \
    avahi-utils \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /usr/src/app

# Copies the package.json first for better cache on later pushes
COPY package.json package-lock.json /usr/src/app/

# Install the publisher
RUN JOBS=MAX npm ci --omit=dev && npm cache clean --force && rm -rf /tmp/*

# Build service
FROM base AS build

RUN JOBS=MAX npm ci

COPY . /usr/src/app/

RUN JOBS=MAX npm run build

# Final image
FROM base

# Copy built code
COPY --from=build /usr/src/app/build /usr/src/app/build
COPY --from=build /usr/src/app/bin /usr/src/app/bin
COPY --from=base /usr/src/app/node_modules /usr/src/app/node_modules

COPY docker-hc /usr/src/app/

COPY entry.sh /usr/src/app/
RUN chmod +x entry.sh

# s6 runs every CMD under with-contenv, so CMD sees the container env.
ENV S6_CMD_ARG0=/command/with-contenv

CMD [ "/usr/src/app/entry.sh" ]
