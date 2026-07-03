#!/bin/bash

export INSTALL_DIR=${INSTALL_DIR:-/opt/lazerwiki}

if [ $(id -u) -ne 0 ]
then
  echo "Error: this script must be run as root."
  exit 1
fi

if [ -f /etc/systemd/system/lazerwiki.service ]
then
  echo "Error: lazerwiki appears to already be installed (found /etc/systemd/system/lazerwiki.service)."
  echo "This script does not support upgrades. To upgrade manually:"
  echo "  1. systemctl stop lazerwiki"
  echo "  2. Back up $INSTALL_DIR/lazerwiki.db"
  echo "  3. Copy the new lazerwiki.jar (and lib/) into $INSTALL_DIR"
  echo "  4. Apply any upgrade SQL scripts to $INSTALL_DIR/lazerwiki.db"
  echo "  5. systemctl start lazerwiki"
  exit 1
fi

if ! command -v java &> /dev/null
then
  echo "Error: lazerwiki requires a Java JRE, version 17 or higher, to be installed."
  exit 1
fi

JAVA_VERSION_STRING=$(java -version 2>&1 | awk -F '"' '/version/ {print $2}')
JAVA_MAJOR_VERSION=$(echo "$JAVA_VERSION_STRING" | awk -F. '{ if ($1 == "1") print $2; else print $1 }')
if ! [[ $JAVA_MAJOR_VERSION =~ ^[0-9]+$ ]] || [ "$JAVA_MAJOR_VERSION" -lt 17 ]
then
  echo "Error: lazerwiki requires Java 17 or higher, but found version $JAVA_VERSION_STRING."
  exit 1
fi

read -r -p "Which port should lazerwiki listen on? [8080] " PORT
PORT=${PORT:-8080}
if ! [[ $PORT =~ ^[0-9]+$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]
then
  echo "Error: '$PORT' is not a valid port number."
  exit 1
fi

NEEDS_AUTHBIND=false
if [ "$PORT" -lt 1024 ]
then
  NEEDS_AUTHBIND=true
fi

if $NEEDS_AUTHBIND && ! command -v authbind &> /dev/null
then
  if ! command -v apt &> /dev/null
  then
    echo "Error: authbind is required to run lazerwiki on port $PORT, but it is not installed and apt is unavailable."
    echo "Please install authbind manually and re-run this script."
    exit 1
  fi

  read -r -p "authbind is required to run lazerwiki on port $PORT. Install it now via apt? [y/N] " install
  if [[ $install != [yY] ]]
  then
    echo "Aborting install."
    exit 1
  fi
  echo "Installing authbind..."
  apt install authbind
  if [ $? -ne 0 ]
  then
    echo "Error: failed to install authbind."
    exit 1
  fi
fi

echo "Creating lazerwiki system user..."
systemd-sysusers lazerwiki-sysusers.conf

echo "Installing lazerwiki to $INSTALL_DIR..."
sed -e "s|__INSTALL_DIR__|$INSTALL_DIR|g" lazerwiki-tmpfiles.conf.in | systemd-tmpfiles --create -

if $NEEDS_AUTHBIND
then
  AUTHBIND_FILE=/etc/authbind/byport/$PORT
  if [ -e $AUTHBIND_FILE ]
  then
    EXISTING_OWNER=$(stat -c '%U' $AUTHBIND_FILE)
    if [ "$EXISTING_OWNER" != "lazerwiki" ]
    then
      echo "Error: $AUTHBIND_FILE already exists and is owned by '$EXISTING_OWNER', not 'lazerwiki'."
      echo "Another service may already be using authbind on port $PORT. Choose a different port or resolve the conflict manually."
      exit 1
    fi
    echo "authbind access to port $PORT is already configured for lazerwiki."
  else
    echo "Granting lazerwiki authbind access to port $PORT..."
    touch $AUTHBIND_FILE
    chmod 500 $AUTHBIND_FILE
    chown lazerwiki $AUTHBIND_FILE
  fi
fi

echo "Copying application files..."
cp -R lazerwiki.sh lazerwiki.jar lazerwiki.db lib $INSTALL_DIR
chown -R lazerwiki:lazerwiki $INSTALL_DIR
chmod -R 664 $INSTALL_DIR/*
chmod -R +X $INSTALL_DIR/*
chmod +x $INSTALL_DIR/lazerwiki.sh
chmod 660 $INSTALL_DIR/lazerwiki.db

echo "Creating admin user..."
./createAdminUser.sh
chown -R lazerwiki:lazerwiki $INSTALL_DIR/logs/*

echo "Installing lazerwiki systemd service..."
if $NEEDS_AUTHBIND
then
  EXEC_START="authbind --deep $INSTALL_DIR/lazerwiki.sh"
else
  EXEC_START="$INSTALL_DIR/lazerwiki.sh"
fi
sed \
  -e "s|__INSTALL_DIR__|$INSTALL_DIR|g" \
  -e "s|__EXEC_START__|$EXEC_START|g" \
  -e "s|__PORT__|$PORT|g" \
  lazerwiki.service > /etc/systemd/system/lazerwiki.service

systemctl daemon-reload
systemctl enable lazerwiki
systemctl start lazerwiki

STARTUP_TIMEOUT=30
echo "Waiting for lazerwiki to start (up to ${STARTUP_TIMEOUT}s)..."
started=false
for ((elapsed=0; elapsed<STARTUP_TIMEOUT; elapsed++))
do
  if ! systemctl is-active --quiet lazerwiki
  then
    echo "Error: lazerwiki service failed to start. Check 'systemctl status lazerwiki' and 'journalctl -u lazerwiki' for details."
    exit 1
  fi

  if (exec 3<>/dev/tcp/127.0.0.1/$PORT) 2>/dev/null
  then
    exec 3<&- 3>&-
    started=true
    break
  fi

  echo "Still waiting for lazerwiki to accept connections on port $PORT... (${elapsed}s)"
  sleep 1
done

if ! $started
then
  echo "Error: lazerwiki did not start accepting connections on port $PORT within ${STARTUP_TIMEOUT}s. Check 'systemctl status lazerwiki' and 'journalctl -u lazerwiki' for details."
  exit 1
fi

echo "lazerwiki installed successfully, listening on port $PORT."
