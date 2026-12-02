#!/bin/sh
# Builds openssh from openstep-pkg; log in /usr/local/var/pkg/ssh-build.log
PATH=/usr/local/bin:$PATH; export PATH
cd /usr/local/openstep-pkg || exit 1
sh ./pkg install openssh > /usr/local/var/pkg/ssh-build.log 2>&1
echo "EXIT=$?" >> /usr/local/var/pkg/ssh-build.log
