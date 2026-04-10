FROM php:8.5-cli-alpine

RUN apk update && apk add --no-cache libpq-dev \
    && docker-php-ext-install pdo pdo_pgsql

WORKDIR /app

#COPY fetch.php /app/fetch.php

CMD ["tail", "-f", "/dev/null"]
