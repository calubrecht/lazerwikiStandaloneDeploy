#!/bin/bash

export INSTALL_DIR=${INSTALL_DIR:-/opt/lazerwiki}

if [ ! -w $INSTALL_DIR/lazerwiki.db ] ; then
  echo "To create admin user, must run as root (or another user with access to db)"
  exit 1
fi

LOG_DIR=${LW_LOG_DIR:-logs}
cd $INSTALL_DIR

java -jar -Dspring.profiles.active=standalone,cli -DLOG_DIR=$LOG_DIR lazerwiki.jar -createAdminUser
