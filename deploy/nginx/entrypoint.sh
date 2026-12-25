#!/bin/sh
set -eu

envsubst '${APP_HOST}' \
    < /etc/nginx/templates/https.conf.template \
    > /etc/nginx/conf.d/https.conf

if [ ! -s "/etc/letsencrypt/live/${APP_HOST}/fullchain.pem" ] || \
   [ ! -s "/etc/letsencrypt/live/${APP_HOST}/privkey.pem" ]; then
    rm -f /etc/nginx/conf.d/https.conf
fi

exec nginx -g 'daemon off;'
