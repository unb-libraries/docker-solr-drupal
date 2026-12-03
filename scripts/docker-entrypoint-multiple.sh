#!/bin/bash
#
# Creates each listed Solr core that does not exist yet, then runs Solr in the foreground.
#
# Each argument is CORE or CORE:CONFIGSET. A configset is a directory holding conf/, and
# defaults to /solr-conf, the search_api_solr configset built into this image.
set -euo pipefail

if [[ "${VERBOSE:-}" == "yes" ]]; then
  set -x
fi

if [[ $# -eq 0 ]]; then
  echo "Usage: $0 CORE[:CONFIGSET] [CORE[:CONFIGSET] ...]" >&2
  exit 64
fi

for spec in "$@"; do
  core="${spec%%:*}"
  configset=/solr-conf
  if [[ "$spec" == *:* ]]; then
    configset="${spec#*:}"
  fi

  if [[ -z "$core" || "$core" == */* || "$core" == .* ]]; then
    echo "Invalid core name in '$spec'" >&2
    exit 64
  fi
  if [[ ! -f "$configset/conf/solrconfig.xml" ]]; then
    echo "Core $core: $configset/conf/solrconfig.xml does not exist" >&2
    exit 66
  fi

  precreate-core "$core" "$configset"

done

exec docker-entrypoint.sh solr-foreground
