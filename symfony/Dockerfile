FROM php:8.5-cli-alpine

RUN apk update && apk add --no-cache \
    libpq-dev \
    unzip \
    git \
    curl \
    && docker-php-ext-install pdo pdo_pgsql

COPY --from=composer:latest /usr/bin/composer /usr/bin/composer
COPY --link \
    --from=ghcr.io/symfony-cli/symfony-cli:latest \
    /usr/local/bin/symfony /usr/local/bin/symfony
WORKDIR /app
#
## Create official Symfony skeleton project (minimal CLI app)
#RUN composer create-project symfony/skeleton:^7.2 . --no-interaction --no-progress
#
## Install Doctrine DBAL + Bundle (official Symfony way) via Flex
#RUN composer require doctrine/doctrine-bundle doctrine/orm --no-interaction --no-progress
#
## Copy our benchmark command into the Symfony src tree
#COPY src/Command/FetchRecordsCommand.php src/Command/FetchRecordsCommand.php
#
#RUN composer dump-autoload --optimize

CMD ["tail", "-f", "/dev/null"]
