#!/bin/sh

cd ext

test -f functions.c && rm functions.c
test -f dispatch.c && rm dispatch.c

touch functions.c
touch dispatch.c

echo "Creating VM code"

# find enabled extensions
for EXT in *
do
   test -f $EXT/enabled || continue
   echo " - enabled $EXT"
   cat $EXT/main.c >> functions.c
   cat $EXT/dispatch.c >> dispatch.c
done

cd ..

# inline the content to correct place

cat c/ovm.h c/ovm.c \
   | sed -e "/\/\/ EXTENSION FUNCTIONS HERE/{r ext/functions.c" -e "d" -e "}" \
   | sed -e "/\/\/ EXTENSION DISPATCH HERE/{r ext/dispatch.c" -e "d" -e "}" \
   > c/_vm.c

