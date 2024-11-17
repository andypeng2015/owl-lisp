#!/bin/sh

cd ext

clean() {
    printf "" > $1
}

clean functions.c
clean dispatch.c
clean feature.list
clean libraries.scm

echo "Creating VM code"

# find enabled extensions
for EXT in *
do
   test -f $EXT/enabled || continue
   echo " - enabled $EXT"
   cat $EXT/main.c >> functions.c
   cat $EXT/dispatch.c >> dispatch.c
   echo $EXT >> feature.list
   for scm in $EXT/*.scm; do
       tr -d '\n' < $scm \
           | grep -Eo '\(define-library\s+\([^\)]+)' \
           | sed 's/define-library\(.*\)/import\1)/' >> libraries.scm
   done
done

cd ..

# inline the content to correct place

cat c/ovm.h c/ovm.c \
   | sed -e "/\/\/ EXTENSION FUNCTIONS HERE/{r ext/functions.c" -e "d" -e "}" \
   | sed -e "/\/\/ EXTENSION DISPATCH HERE/{r ext/dispatch.c" -e "d" -e "}" \
   > c/_vm.c

