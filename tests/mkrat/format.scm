;; format.scm

(define-library (tests mkrat format)
  (export format)
  (import
    (owl core)
    (owl math)
    (owl list)
    (owl char)
    (only (owl syscall) error)
    (owl render)
    (owl string)
    (scheme base))

(begin

  (define (fmt-error irr)
    (error "format: " irr))

  (define (char-digit-val c)
    (- c #\0))

  (define (length-upto lst end)
    (let loop ((lst lst) (n 0))
      (cond
        ((eq? lst end) n)
        ((null? lst) n)
        (else (loop (cdr lst) (+ n 1))))))

  (define (format format-string . objects)
    (runes->string
      (let loop ((format-list (string->runes format-string))
                  (objects objects))
        (cond ((null? format-list) '())
              ((char=? (car format-list) #\~)
                (if (null? (cdr format-list))
                    (fmt-error "Incomplete escape sequence")
                    (let plop ((format-list (cdr format-list))
                               (d-arg 0) ; for ~[w[,d]]? format parameters
                               (w-arg 0) ;  or ~[w[,'c]]? format parameters
                               (in-width? #t))
                      (case (car format-list)
                        ((#\a)
                          (if (null? objects)
                            (fmt-error "No value for escape sequence")
                            (lets ((tal (loop (cdr format-list) (cdr objects)))
                                   (res (render (car objects) tal))
                                   (wid (length-upto res tal)))
                              (let woop ((wid wid) (res res))
                                (if (>= wid w-arg) res (woop (+ wid 1) (cons #\space res)))))))
                        ((#\s)
                          (if (null? objects)
                            (fmt-error "No value for escape sequence")
                            (lets ((tal (loop (cdr format-list) (cdr objects)))
                                   (res (render* (car objects) tal))
                                   (wid (length-upto res tal)))
                              (let woop ((wid wid) (res res))
                                (if (>= wid w-arg) res (woop (+ wid 1) (cons #\space res)))))))
                        ((#\%)
                          (cons #\newline (loop (cdr format-list) objects)))
                        ((#\~)
                          (cons #\~ (loop (cdr format-list) objects)))
                        ((#\0 #\1 #\2 #\3 #\4 #\5 #\6 #\7 #\8 #\9)
                          (let ((v (char-digit-val (car format-list))))
                            (plop (cdr format-list)
                                (if in-width? d-arg (+ (* 10 d-arg) v))
                                (if in-width? (+ (* 10 w-arg) v) w-arg)
                                in-width?)))
                        ((#\,)
                          (if in-width?
                              (plop (cdr format-list) d-arg w-arg #f)
                              (fmt-error "too many commas in format directive")))
                        ((#\f) ; TODO use d-arg and do rat to decimal conversion!
                          (if (null? objects)
                            (fmt-error "No value for escape sequence")
                            (lets ((tal (loop (cdr format-list) (cdr objects)))
                                   (res (render (car objects) tal))
                                   (wid (length-upto res tal)))
                              (let woop ((wid wid) (res res))
                                (if (>= wid w-arg) res (woop (+ wid 1) (cons #\space res)))))))
                        (else
                          (fmt-error "Unrecognized escape sequence"))))))
                (else
                  (cons (car format-list) (loop (cdr format-list) objects)))))))

))

#|
; (import (tests mkrat format))
(format "~a ~s~%" "foo" "bar")            → "foo \"bar\"\n"
(format "~a ~s ~11a~%" "foo" "bar" "baz") → "foo \"bar\"         baz\n"
(format "~a ~s ~1a~%" "foo" "bar" "baz")  → "foo \"bar\" baz\n"
|#
