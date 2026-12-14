FROM php:8.3.1-apache
RUN docker-php-ext-install mysqli && docker-php-ext-enable mysqli
RUN printf 'output_buffering=4096\n' > /usr/local/etc/php/conf.d/buffering.ini
COPY . /var/www/html/
RUN chown -R www-data:www-data /var/www/html
EXPOSE 80
