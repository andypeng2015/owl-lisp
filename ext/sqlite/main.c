#include <sqlite3.h>

#define s3Eout(s) { fprintf(stderr, "sqlite3: %s: non-fatal runtime error: %s", __FILE__, s); return IFALSE; }
