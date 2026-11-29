ARG BASE_IMAGE
FROM ${BASE_IMAGE}
USER root
ARG REMOTE_USER
WORKDIR /tmp/feature
COPY install.sh setup.sh ./
RUN _REMOTE_USER="$REMOTE_USER" ./install.sh && _REMOTE_USER="$REMOTE_USER" ./install.sh
