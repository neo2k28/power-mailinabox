#!/bin/bash
# Ubuntu 26.04 does not ship php-imap. Z-Push and Nextcloud's IMAP
# authentication need the extension, so build PECL imap 1.0.3 for the
# system PHP when it is missing.
source setup/functions.sh
source /etc/mailinabox.conf

if php -m 2>/dev/null | grep -qx imap; then
	return 0 2>/dev/null || exit 0
fi

echo "Building the PHP imap extension..."
apt_install php-dev libc-client2007e-dev libkrb5-dev libssl-dev pkg-config build-essential

IMAP_VERSION=1.0.3
IMAP_HASH=c308d7f8d14c88acb206936a3892bdccc8695f43
wget_verify "https://pecl.php.net/get/imap-${IMAP_VERSION}.tgz" "$IMAP_HASH" /tmp/imap.tgz
rm -rf "/tmp/imap-${IMAP_VERSION}"
tar -xzf /tmp/imap.tgz -C /tmp
(
	cd "/tmp/imap-${IMAP_VERSION}"
	phpize
	./configure --with-imap --with-imap-ssl --with-kerberos
	make -j"$(nproc)"
	make install
)
rm -rf "/tmp/imap-${IMAP_VERSION}" /tmp/imap.tgz

PHP_VER=$(php_version)
cat > "/etc/php/${PHP_VER}/mods-available/imap.ini" << EOF
; Built from PECL imap ${IMAP_VERSION} because Ubuntu 26.04 has no php-imap package.
extension=imap.so
EOF
phpenmod -v "$PHP_VER" imap

if ! php -m 2>/dev/null | grep -qx imap; then
	echo "PHP imap extension failed to load. Z-Push will be skipped."
fi
