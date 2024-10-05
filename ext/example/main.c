
/* This file is included to VM */

int ext_example(int a, int b) {
   int c = a ^ b;
   printf("ext_example(%d,%d) = %d\n", a, b, c);
   return c;
}

