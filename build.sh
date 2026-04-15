#!/bin/bash

rm -rf lazerwiki
mkdir lazerwiki
cp -R lib lazerwiki
cp lazerwiki.db lazerwiki
cp lazerwiki.jar lazerwiki
cp *.sh lazerwiki
rm lazerwiki/build.sh
cp *.service lazerwiki
tar cfz lazerwiki.tar.gz lazerwiki
