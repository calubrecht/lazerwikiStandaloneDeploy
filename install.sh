#!/bin/bash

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



mkdir -p /opt/lazerwiki
mkdir -p /opt/lazerwiki/logs

adduser --no-create-home --system --group lazerwiki

touch /etc/authbind/byport/443
chmod 500 /etc/authbind/byport/443
chown lazerwiki /etc/authbind/byport/443
touch /etc/authbind/byport/80
chmod 500 /etc/authbind/byport/80
chown lazerwiki /etc/authbind/byport/80

cp -R lazerwiki.sh lazerwiki.jar lazerwiki.db lib /opt/lazerwiki
chown -R lazerwiki:lazerwiki /opt/lazerwiki
chmod -R 664 /opt/lazerwiki/*
chmod -R +X /opt/lazerwiki/*
chmod +x /opt/lazerwiki/lazerwiki.sh
chmod 660 /opt/lazerwiki/lazerwiki.db

./createAdminUser.sh

cp lazerwiki.service /etc/systemd/system/
systemctl enable lazerwiki
systemctl start lazerwiki
