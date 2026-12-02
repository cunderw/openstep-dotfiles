#!/bin/sh
# runonce.sh: run by cron each minute; starts /usr/local/var/pkg/job.sh once per job file.
J=/usr/local/var/pkg/job.sh
L=/usr/local/var/pkg/job.lock
[ -f $J ] || exit 0
[ -f $L ] && exit 0
echo $$ > $L
mv $J $J.running
sh $J.running
rm -f $L
