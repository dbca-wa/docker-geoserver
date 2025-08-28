# syntax=docker/dockerfile:1
FROM kartoza/geoserver:2.27.2--v2025.08.05 AS builder_base
LABEL org.opencontainers.image.authors="asi@dbca.wa.gov.au>"
LABEL org.opencontainers.image.source="https://github.com/dbca-wa/docker-geoserver"

COPY setup.sh /tmp
RUN /tmp/setup.sh
RUN rm /tmp/setup.sh

ENV \
    GEOSERVER_UID=9999 \
    GEOSERVER_GID=9999 \
    USER=geoserver \
    GROUP_NAME=geoserver \
    GEOSERVER_HOME=/geoserver \
    GEOSERVER_DATA_DIR=/geoserver/data \
    GEOWEBCACHE_CACHE_DIR=/geoserver/data/gwc \
    COMMUNITY_PLUGINS_DIR=/geoserver/community_plugins  \
    EXTRA_CONFIG_DIR=/geoserver/extra_settings \
    STABLE_PLUGINS_DIR=/geoserver/stable_plugins \
    RUN_AS_ROOT=true \
    LOG_MAX_FILE_SIZE=5MB \
    LOG_MAX_BACKUP_INDEX=20

RUN groupadd -r geoserver -g 9999
RUN useradd -l -m -d /home/geoserver -u 9999 --gid 9999 -s /bin/bash -G geoserver geoserver

RUN mkdir -p /etc/certs && chown geoserver:geoserver /etc/certs && chmod 700 /etc/certs

RUN mkdir -p /opt/footprints_dir && chown -R geoserver:geoserver /opt/footprints_dir && chmod -R 750 /opt/footprints_dir

RUN mkdir -p /docker-entrypoint-geoserver.d && chown -R geoserver:geoserver /docker-entrypoint-geoserver.d && chmod -R 750 /docker-entrypoint-geoserver.d

RUN mkdir -p /usr/local/tomcat && chown -R geoserver:geoserver /usr/local/tomcat && chmod -R 755 /usr/local/tomcat

RUN mkdir -p  /stable_plugins && mkdir -p  /community_plugins && mkdir -p  /geoserver/extra_settings && mkdir -p  /geoserver/data/gwc  && chown -R geoserver:geoserver /geoserver && chmod -R 755 /geoserver

RUN mkdir -p /usr/share/fonts && chown -R geoserver:geoserver /usr/share/fonts && chmod -R 755 /usr/share/fonts

RUN chown geoserver:geoserver /tmp && chmod -R 777 /tmp
#RUN chown -R geoserver:geoserver /opt/fonts && chmod -R 775 /opt/fonts

#update_password.sh has some issues,
COPY scripts/update_passwords.sh  /scripts
RUN chown -R geoserver:geoserver /scripts && chmod -R 775 /scripts

COPY build_data /build_data
RUN chown -R geoserver:geoserver /build_data && chmod -R 775 /build_data

COPY WEB-INF  /usr/local/tomcat/webapps/geoserver/WEB-INF
RUN chown -R geoserver:geoserver /usr/local/tomcat/webapps/geoserver/WEB-INF

USER geoserver

EXPOSE 8080
