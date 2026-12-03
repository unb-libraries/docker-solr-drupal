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

COPY --from=configset /solr-conf /solr-conf
COPY --chmod=755 scripts /scripts

# Compose files mount a named volume at /var/solr/data. Docker seeds a new named volume from the
# image's directory at that path, owner included, so the directory must exist and belong to solr.
RUN mkdir /var/solr/data

ARG BUILD_DATE
ARG VCS_REF
ARG VERSION
LABEL ca.unb.lib.generator="solr" \
  com.microscaling.docker.dockerfile="/Dockerfile" \
  com.microscaling.license="MIT" \
  org.label-schema.build-date=$BUILD_DATE \
  org.label-schema.description="solr-drupal provides a quickstart basis for local Solr development in Drupal 8." \
  org.label-schema.name="solr-drupal" \
  org.label-schema.schema-version="1.0" \
  org.label-schema.vcs-ref=$VCS_REF \
  org.label-schema.vcs-url="https://github.com/unb-libraries/docker-solr-drupal" \
  org.label-schema.vendor="University of New Brunswick Libraries" \
  org.label-schema.version=$VERSION \
  org.opencontainers.image.authors="UNB Libraries <libsupport@unb.ca>" \
  org.opencontainers.image.source="https://github.com/unb-libraries/docker-solr-drupal"
