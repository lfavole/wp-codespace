#! /bin/bash
set -euo pipefail

REPO_FOLDER="/workspaces/$RepositoryName"

# Apache
cat > tmp.conf <<EOF
ServerName 127.0.0.1
<VirtualHost *:80>
    ServerAdmin webmaster@localhost
    DocumentRoot $REPO_FOLDER/wordpress
    <Directory $REPO_FOLDER/wordpress>
        Require all granted
        AllowOverride all
    </Directory>
</VirtualHost>
EOF
cat tmp.conf | sudo tee /etc/apache2/sites-available/000-default.conf > /dev/null
rm tmp.conf

# update-rc.d apache2 defaults
# sudo a2enmod rewrite setenvif headers
sudo apache2ctl restart

LOCALE="fr_FR"

# WordPress Core install
if [ ! -d wordpress ]; then
    wp core download --locale=$LOCALE --path=wordpress
fi

cd wordpress

if [ ! -f wp-config.php ]; then
    wp config create --dbname=wordpress --dbuser=wordpress --dbpass=wordpress --dbhost=db
fi

cat > ../wp-cli.yml <<EOF
apache_modules:
  - mod_rewrite
EOF

HOST="${CODESPACE_NAME}-80.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN}"
URL="https://${HOST}/"

wp core install --url=$URL --title=WordPress --admin_user=admin --admin_password=admin --admin_email=mail@example.com
if ! grep -q "define( 'WP_SITEURL'," wp-config.php; then
    LINE_NUMBER=$(grep -n -o 'stop editing!' wp-config.php | cut -d ':' -f 1)
    sed -i "${LINE_NUMBER}"'i\
define( '"'"'WP_SITEURL'"'"', '"''"' );\
define( '"'"'WP_HOME'"'"', '"''"' );\
define( '"'"'FS_METHOD'"'"', '"'"'direct'"'"' );\
\$_SERVER['"'"'HTTP_HOST'"'"'] = '"''"';\
\$_SERVER['"'"'HTTPS'"'"'] = '"'"'on'"'"';' wp-config.php
fi
sed -i -e "s@define( 'WP_SITEURL', '.*' );@define( 'WP_SITEURL', '${URL}' );@g" \
    -e "s@define( 'WP_HOME', '.*' );@define( 'WP_HOME', '${URL}' );@g" \
    -e "s@\$_SERVER\['HTTP_HOST'\] = '.*';@\$_SERVER['HTTP_HOST'] = '${HOST}';@g" \
    wp-config.php
wp rewrite structure --hard '/%year%/%month%/%day%/%postname%/'

# Selected plugins
wp plugin delete akismet

# Xdebug
sudo sed -n -e '/^xdebug\.log_level=0$/q' -e '$a\
xdebug.log_level=0' -i /usr/local/etc/php/conf.d/xdebug.ini

rm ../wp-cli.yml
