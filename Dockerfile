# syntax=docker/dockerfile:1

# The configset is search_api_solr's own Solr 9 jump-start configset, taken unchanged from the
# module's release tarball. To move to a new release, set the version and the tarball's sha256.
ARG SEARCH_API_SOLR_VERSION=4.4.0

FROM ghcr.io/unb-libraries/solr:9.11 AS configset
ARG SEARCH_API_SOLR_VERSION
USER root
ADD --checksum=sha256:cb92be9e8d2cb7a1107444cd9b3629dca093bf82fd659ed0541a1d0fc447c7ae \
  https://ftp.drupal.org/files/projects/search_api_solr-${SEARCH_API_SOLR_VERSION}.tar.gz \
  /tmp/search_api_solr.tar.gz
RUN mkdir -p /solr-conf/conf && \
  tar -xzf /tmp/search_api_solr.tar.gz -C /solr-conf/conf --strip-components=4 \
    search_api_solr/jump-start/solr9/config-set && \
  grep -q "<schema name=\"drupal-${SEARCH_API_SOLR_VERSION}-solr-9.x-" /solr-conf/conf/schema.xml

FROM ghcr.io/unb-libraries/solr:9.11

# The configset's solrconfig.xml loads classes from these Solr modules.
ENV SOLR_MODULES="extraction,langid,ltr,analysis-extras"

# Log to the container's output only, as the unblib-daemon-solr chart in
# unb-libraries/kubernetes-metadata sets up deployed Solr: log4j2.xml is upstream's with its file
# appenders removed, there is no request log, and JVM warnings go to stdout with no GC log file.
ENV LOG4J_PROPS="/etc/solr/log4j2.xml" \
  SOLR_REQUESTLOG_ENABLED="false" \
  GC_LOG_OPTS="-Xlog:all=warning:stdout"

COPY --from=configset /solr-conf /solr-conf
COPY --chmod=755 scripts /scripts
COPY log4j2.xml /etc/solr/log4j2.xml

# Compose files mount a named volume at /var/solr/data. Docker seeds a new named volume from the
# image's directory at that path, owner included, so the directory must exist and belong to solr.
RUN mkdir /var/solr/data

ARG BUILD_DATE
ARG VCS_REF
ARG VERSION
ARG SEARCH_API_SOLR_VERSION
LABEL org.opencontainers.image.authors="UNB Libraries <libsupport@unb.ca>" \
  org.opencontainers.image.created="$BUILD_DATE" \
  org.opencontainers.image.description="Solr 9.11 with the search_api_solr ${SEARCH_API_SOLR_VERSION} configset, for Drupal 9 to 11 sites." \
  org.opencontainers.image.licenses="MIT" \
  org.opencontainers.image.revision="$VCS_REF" \
  org.opencontainers.image.source="https://github.com/unb-libraries/docker-solr-drupal" \
  org.opencontainers.image.title="solr-drupal" \
  org.opencontainers.image.url="https://github.com/unb-libraries/docker-solr-drupal" \
  org.opencontainers.image.vendor="University of New Brunswick Libraries" \
  org.opencontainers.image.version="$VERSION"
