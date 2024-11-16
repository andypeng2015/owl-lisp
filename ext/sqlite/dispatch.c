/* -*- mode: c; c-basic-offset: 2; -*- */

case 100: { /* filename → ptr */
  sqlite3 *db;
  if (sqlite3_open(cstr(a), &db) != SQLITE_OK)
    return IFALSE;
  return PTR(db);
}
case 101: /* ptr → #t ;; close sqlite context*/
  if (sqlite3_close(cptr(a)) == SQLITE_OK)
    return ITRUE;
  s3Eout(sqlite3_errmsg(cptr(a)));
case 102: { /* ptr sql → #t | #f ;; exec sqlite statement */
  char *err = NULL;
  if (sqlite3_exec(cptr(a), cstr(b), 0, 0, &err) != SQLITE_OK)
    s3Eout(err);
  return ITRUE;
}
case 103: { /* ptr sql (data-to-bind) → array ;; exec statement with bind and return values */
  sqlite3_stmt *res;
  int i = 1, v = sqlite3_prepare_v2(cptr(a), cstr(b), -1, &res, 0);
  word ret = INULL, l;

  if (v != SQLITE_OK)
    s3Eout(sqlite3_errmsg(cptr(a)));

  while (c != INULL) {
    if (is_type(car(c), TNUM))
      sqlite3_bind_int(res, i++, cnum(car(c)));
    else if (stringp(car(c)))
      sqlite3_bind_text(res, i++, cstr(car(c)), -1, SQLITE_STATIC);
    else
      s3Eout("Unsupported type for bind");

    c = cdr(c);
  }

  while (sqlite3_step(res) == SQLITE_ROW) {
    l = INULL;
    for (i = 0; i < sqlite3_column_count(res); ++i) {
      switch (sqlite3_column_type(res, i)) {
      case SQLITE_INTEGER: l = cons(onum(sqlite3_column_int(res, i), 1), l); break;
      case SQLITE_TEXT:    l = cons(mkstring((uint8_t*)sqlite3_column_text(res, i)), l); break;
      case SQLITE_NULL:    l = cons(IFALSE, l); break;
      default: s3Eout("Unsupported type for select");
      }
    }
    ret = cons(l, ret);
  }

  if (sqlite3_finalize(res) != SQLITE_OK)
    s3Eout(sqlite3_errmsg(cptr(a)));

  return ret;
}
