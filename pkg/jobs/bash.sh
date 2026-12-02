#!/bin/sh
# Builds bash from openstep-pkg; log in /usr/local/var/pkg/bash-build.log
PATH=/usr/local/bin:$PATH; export PATH
cd /usr/local/openstep-pkg || exit 1
sh ./pkg install bash > /usr/local/var/pkg/bash-build.log 2>&1
echo "EXIT=$?" >> /usr/local/var/pkg/bash-build.log
