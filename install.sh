#!/bin/bash

export INSTALL_DIR=${INSTALL_DIR:-/opt/lazerwiki}

if [ $(id -u)  -ne 0 ]
then
  echo "This script must be run as root"
  exit
fi

if ! command -v authbind
then
  if ! command -v apt
  then
   echo "To install as port 443, authbind is required. Please install and run script again"
   exit 1
  fi
  
  read -p "To install as port 443, authbind is required. Install from apt? (y/n)" install
  if [[ $install != [yY] ]]
  then
    exit 1
  fi
  apt install authbind
  if [ $? -ne 0 ] ; then
    exit 1
  fi
fi

if ! command -v java
then
  echo "To install lazerwiki, a java jre of at least version 17 is requried"
  exit 1
fi



mkdir -p $INSTALL_DIR
mkdir -p $INSTALL_DIR/logs

adduser --no-create-home --system --group lazerwiki

touch /etc/authbind/byport/443
chmod 500 /etc/authbind/byport/443
chown lazerwiki /etc/authbind/byport/443
touch /etc/authbind/byport/80
chmod 500 /etc/authbind/byport/80
chown lazerwiki /etc/authbind/byport/80

cp -R lazerwiki.sh lazerwiki.jar lazerwiki.db lib $INSTALL_DIR
chown -R lazerwiki:lazerwiki $INSTALL_DIR
chmod -R 664 $INSTALL_DIR/*
chmod -R +X $INSTALL_DIR/*
chmod +x $INSTALL_DIR/lazerwiki.sh
chmod 660 $INSTALL_DIR/lazerwiki.db

./createAdminUser.sh
chown -R lazerwiki:lazerwiki $INSTALL_DIR/logs/*

cp lazerwiki.service /etc/systemd/system/
systemctl enable lazerwiki
systemctl start lazerwiki
