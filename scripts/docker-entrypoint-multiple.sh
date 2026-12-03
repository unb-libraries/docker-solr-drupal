#!/bin/bash
#
# Creates each listed Solr core that does not exist yet, then runs Solr in the foreground.
#
# Each argument is CORE or CORE:CONFIGSET. A configset is a directory holding conf/, and
# defaults to /solr-conf, the search_api_solr configset built into this image.
#
# precreate-core leaves an existing core's conf/ as it is, so a core keeps the configset it was
# created with. When that configset's schema differs from the one it is given here, this script
# reports both. With SOLR_UPDATE_CONF=yes it replaces the core's conf/ with the new one and keeps
# the old one as conf.previous/.
set -euo pipefail

if [[ "${VERBOSE:-}" == "yes" ]]; then
  set -x
fi

if [[ $# -eq 0 ]]; then
  echo "Usage: $0 CORE[:CONFIGSET] [CORE[:CONFIGSET] ...]" >&2
  exit 64
fi

schema_name() {
  sed -n 's/.*<schema name="\([^"]*\)".*/\1/p' "$1" 2>/dev/null | head -n 1
}

cores_dir=/var/solr/data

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

  wanted="$(schema_name "$configset/conf/schema.xml")"
  have="$(schema_name "$cores_dir/$core/conf/schema.xml")"
  if [[ -n "$wanted" && "$have" != "$wanted" ]]; then
    if [[ "${SOLR_UPDATE_CONF:-}" == "yes" ]]; then
      rm -rf "$cores_dir/$core/conf.previous"
      mv "$cores_dir/$core/conf" "$cores_dir/$core/conf.previous"
      cp -r "$configset/conf" "$cores_dir/$core/conf"
      echo "Core $core: replaced configset ${have:-unknown} with $wanted; the old one is in conf.previous/"
    else
      echo "Core $core: has configset ${have:-unknown}, this image carries $wanted." \
        "Start once with SOLR_UPDATE_CONF=yes to replace it."
    fi
  fi
done

exec docker-entrypoint.sh solr-foreground
