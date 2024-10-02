# Extension Libraries

Extensions provide a way to extend the VM with optional system calls.
One or more extensions can be enabled at a time, but they must not use
the same opcodes. Use `grep case */dispatch.c` to check the currently
used ones.

ext/example is an example extension with a custom primop 48, an example
C-function, an Owl library and a sample program using the library and
the extension.


## Enabling Extensions

To enable an extension, add a file called enabled to the directory. Then
after `make clean` and `make`, you can include the libraries or call the
primitives directly.

Example:

```
$ touch ext/example/enabled
$ make clean
$ make
$ bin/ol
You see a prompt.
> (import (ext example main))
ext_example(11,22) = 29
ext_example(111,222) = 177
Example library OK
;; Library (ext example main) added
> loaded
> (test-call 1 2)
3
```

It is sufficient to rebuild just the vm for a faster extension code development
cycle. In this case you would do something like:

```
$ make clean
$ make
$ bin/vm fasl/init.fasl --run ext/example/program.scm
```

## Compiling

In case you want to compile the program running extensions, first build Owl
with the desired extensions and then use it to build your program.

```
$ bin/ol -o test.c ext/example/program.scm
ext_example(11,22) = 29
ext_example(111,222) = 177
Example library OK
$ cc -o test test.c
$ ./test
ext_example(11,22) = 29
29
```
