# docker-solr-drupal

`ghcr.io/unb-libraries/solr-drupal:9.x-11.x` is Solr 9.11 with the Solr 9 configset from the
Drupal module [search_api_solr](https://www.drupal.org/project/search_api_solr), for Drupal 9 to
11 sites, for local development only: each site's `docker-compose.yml` runs it. Deployed Solr
instances run `ghcr.io/unb-libraries/solr`, and each core's configset lives on that instance's
data volume.

It adds four things to `ghcr.io/unb-libraries/solr:9.11`:

- `/solr-conf`: search_api_solr's own `jump-start/solr9/config-set`, taken unchanged from the
  module's release tarball at build time. The version is `SEARCH_API_SOLR_VERSION` in the
  `Dockerfile`.
- `SOLR_MODULES=extraction,langid,ltr,analysis-extras`: the Solr modules that configset loads
  classes from.
- `/scripts/docker-entrypoint-multiple.sh`: creates any number of cores, then starts Solr.
- Logging to the container's output only, set up the way the `unblib-daemon-solr` chart in
  `unb-libraries/kubernetes-metadata` sets up deployed Solr: `LOG4J_PROPS` points at
  `/etc/solr/log4j2.xml`, upstream Solr's `log4j2.xml` with its file appenders removed;
  `SOLR_REQUESTLOG_ENABLED=false`; and `GC_LOG_OPTS` sends JVM warnings to stdout and writes no
  GC log. Read the logs with `docker compose logs`. When the chart's `log4j2.xml` changes, copy
  it here.

## Use in a site's docker-compose.yml

```yaml
drupal-solr-lib-unb-ca:
  image: ghcr.io/unb-libraries/solr-drupal:9.x-11.x
  expose:
    - "8983"
  entrypoint:
    - /scripts/docker-entrypoint-multiple.sh
    - newspapers.lib.unb.ca
    - pages.newspapers.lib.unb.ca
  volumes:
    - solr-data:/var/solr/data
```

Each argument is a core, as `CORE` or `CORE:CONFIGSET`. A configset is a directory that holds
`conf/`, and defaults to `/solr-conf`, so `newspapers.lib.unb.ca` and
`newspapers.lib.unb.ca:/solr-conf` create the same core. Set the heap with `SOLR_HEAP`, for
example `SOLR_HEAP=2g` in an `env_file`.

For a single core, upstream's own form also works:

```yaml
  entrypoint:
    - docker-entrypoint.sh
    - solr-precreate
    - hit.lib.unb.ca
    - /solr-conf
```

Mount the volume at `/var/solr/data` and leave `SOLR_HOME` unset: upstream's `precreate-core`
creates cores in `/var/solr/data` whatever `SOLR_HOME` says.

## Existing cores keep their configset

`precreate-core` creates a core only if its directory does not exist, so a core keeps the
configset it was created with, for as long as the `solr-data` volume lasts. When the
script finds a core whose `schema.xml` differs from its configset's, it logs both schema names:

```text
Core hit.lib.unb.ca: has configset drupal-4.3.11-solr-9.x-1, this image carries drupal-4.4.0-solr-9.x-1. Start once with SOLR_UPDATE_CONF=yes to replace it.
```

Start the container once with `SOLR_UPDATE_CONF=yes` to replace each such core's `conf/` with the
image's. The old one stays in the core's `conf.previous/`. Read the search_api_solr release notes
first: a schema change between releases can need a reindex. Removing the volume also works
locally, at the cost of the index.

## Updating the configset

1. Pick the search_api_solr release the sites run, from their `composer.lock`.
2. Set `SEARCH_API_SOLR_VERSION` in the `Dockerfile`, and the `ADD --checksum` value to the sha256
   of `https://ftp.drupal.org/files/projects/search_api_solr-<version>.tar.gz`.
3. Build with `docker compose up --build`. The build fails if the checksum does not match or the
   schema does not carry the version. Check that both example cores load:
   `curl -s 'http://127.0.0.1:8983/solr/admin/cores?action=STATUS&wt=json'`.
4. Push. Sites get the new configset in new cores, and in existing ones through
   `SOLR_UPDATE_CONF=yes`.

## Updating Solr

Change both `FROM` lines to the new `ghcr.io/unb-libraries/solr` tag. Use a tag that branch of
`unb-libraries/docker-solr` publishes. The image then gets its operating-system fixes, and
`image-mgr` in `unb-libraries/kubernetes-metadata` traces this image to it, so
`image-mgr cascade` rebuilds this image after the base.

## License

MIT. See `LICENSE`.
