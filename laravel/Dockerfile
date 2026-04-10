FROM php:8.5-cli-alpine

RUN apk update && apk add --no-cache \
    libpq-dev \
    unzip \
    git \
    curl \
    && docker-php-ext-install pdo pdo_pgsql

COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

WORKDIR /app

RUN composer global require laravel/installer

## Create official Laravel project (includes Eloquent, Artisan, etc.)
#RUN composer create-project laravel/laravel:^11.0 . --no-interaction --no-progress
#
## Copy our benchmark Artisan command and model
#COPY app/Console/Commands/FetchRecordsCommand.php app/Console/Commands/FetchRecordsCommand.php
#COPY app/Models/Record.php app/Models/Record.php
#
#RUN composer dump-autoload --optimize

CMD ["tail", "-f", "/dev/null"]
