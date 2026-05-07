FROM mcr.microsoft.com/devcontainers/php:3-8

RUN sudo a2enmod rewrite setenvif headers

RUN cat > /etc/apache2/sites-available/000-default.conf <<EOF
ServerName 127.0.0.1
<VirtualHost *:80>
    ServerAdmin webmaster@localhost
    DocumentRoot $(realpath ../..)/wordpress
    <Directory $(realpath ../..)/wordpress>
        Require all granted
        AllowOverride all
    </Directory>
</VirtualHost>
EOF

RUN echo memory_limit=512M > /usr/local/etc/php/conf.d/memory.ini
RUN sudo sed -n -e '/^xdebug\.log_level=0$/q' -e '$a\
xdebug.log_level=0' -i /usr/local/etc/php/conf.d/xdebug.ini

RUN bash - <<EOF
export DEBIAN_FRONTEND=noninteractive \

apt-get update \
&& apt-get install -y --upgrade npm \
&& (npm install -g @google/gemini-cli &) \
&& apt-get install -y --upgrade mariadb-client \
&& apt-get clean -y \
&& rm -rf /var/lib/apt/lists/* \

docker-php-ext-install mysqli pdo pdo_mysql & \

( \
    curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x wp-cli.phar && mv wp-cli.phar /usr/local/bin/wp \
    && /usr/local/bin/wp core download --locale=fr_FR --path=../wordpress \
) & \
wait
EOF
