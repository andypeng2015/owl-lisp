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

  (define (format format-string . objects)
    (runes->string
      (let loop ((format-list (string->runes format-string))
                  (objects objects))
        (cond ((null? format-list) '())
              ((char=? (car format-list) #\~)
                (if (null? (cdr format-list))
                    (error "format: " "Incomplete escape sequence")
                    (let plop ((format-list (cdr format-list))
                               (d-digits '()) ; for ~w[,d]? format parameters
                               (w-digits '())
                               (in-width? #t))
                      (case (car format-list)
                        ((#\a)
                          (if (null? objects)
                            (error "format: " "No value for escape sequence")
                            (render (car objects) (loop (cdr format-list) (cdr objects)))))
                        ((#\s)
                          (if (null? objects)
                            (error "format: " "No value for escape sequence")
                            (render* (car objects) (loop (cdr format-list) (cdr objects)))))
                        ((#\%)
                          (cons #\newline (loop (cdr format-list) objects)))
                        ((#\~)
                          (cons #\~ (loop (cdr format-list) objects)))
                        ((#\0 #\1 #\2 #\3 #\4 #\5 #\6 #\7 #\8 #\9)
                          (plop (cdr format-list)
                                (if in-width? d-digits (cons (car format-list) d-digits))
                                (if in-width? (cons (car format-list) w-digits) w-digits)
                                in-width?))
                        ((#\,)
                          (if in-width?
                              (plop (cdr format-list) d-digits w-digits #f)
                              (error "format: " "too many commas in format directive")))
                        ((#\f) ; TODO use d-digits and do rat to decimal conversion!
                          (if (null? objects)
                            (error "format: " "No value for escape sequence")
                            (lets ((tal (loop (cdr format-list) (cdr objects)))
                                   (len (length tal))
                                   (res (render* (car objects) tal))
                                   (wid (- (length res) len))
                                   (ask (if (null? w-digits)
                                            0
                                            (string->number (runes->string (reverse w-digits))))))
                              (let woop ((wid wid) (res res))
                                (if (>= wid ask) res (woop (+ wid 1) (cons #\space res)))))))
                        (else
                          (error "format: " "Unrecognized escape sequence"))))))
                (else
                  (cons (car format-list) (loop (cdr format-list) objects)))))))

))

#|
(format "~a ~s~%" "foo" "bar") -> "foo \"bar\"\n"
(format "~a ~s ~11f~%" "foo" "bar" "baz")
|#
