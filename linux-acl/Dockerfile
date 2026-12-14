FROM ubuntu:24.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends acl \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd --gid 2101 svc-backup \
 && useradd --uid 2101 --gid 2101 --no-create-home --shell /usr/sbin/nologin svc-backup \
 && groupadd --gid 2102 svc-monitor \
 && useradd --uid 2102 --gid 2102 --no-create-home --shell /usr/sbin/nologin svc-monitor \
 && groupadd --gid 2103 svc-app \
 && useradd --uid 2103 --gid 2103 --no-create-home --shell /usr/sbin/nologin svc-app
