;; format.scm

(define-library (tests mkrat format)
  (export
    format
    render-format
  )
  (import
    (owl core)
    (owl math)
    (owl math rational)
    (owl math extra)
    (owl list)
    (owl char)
    (only (owl syscall) error)
    (owl render)
    (owl string)
    (owl io)
    (owl port)
    (scheme base)
  )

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

  (define (pad-left ask res tal)
    (let woop ((wid (length-upto res tal)) (res res))
        (if (>= wid ask) res (woop (+ wid 1) (cons #\space res)))))

  (define (render-f num digs tl)
    (cond ((eq? (type num) type-rational)
           (lets ((unum (abs num))
                  (scale (expt 10 digs))
                  (xnum (round (* unum scale)))
                  (q r (truncate/ xnum scale))
                  (tlr (if (> digs 0) (cons #\. (render-number r tl 10)) tl))
                  (tln (render-number q tlr 10)))
              (if (negative? num) (cons #\- tln) tln)))
          ;; complex as two ~f format nums
          ((eq? (type num) type-complex)
           (lets ((nr ni num)
                  (tli (render-f ni digs (cons #\i tl))))
            (render-f nr digs (if (= (car tli) #\-) tli (cons #\+ tli)))))
          ((number? num)
           (lets ((d (expt 10 digs))
                  (tlr (if (> digs 0) (cons #\. (cdr (render-number d tl 10))) tl)))
            (render-number num tlr 10)))
          (else
           (render num tl))))

  (define (render-format tl format-string objects)
    (let loop ((format-list (string->runes format-string))
                (objects objects))
      (cond ((null? format-list) '())
            ((char=? (car format-list) #\~)
              (let plop ((format-list (cdr format-list))
                          (d-arg 0) ; for ~[w[,d]]? format parameters
                          (w-arg 0) ;  or ~[w[,'c]]? format parameters
                          (in-width? #t))
                (if (null? format-list)
                    (fmt-error "Incomplete escape sequence")
                    (case (car format-list)
                      ((#\% #\&)
                        (cons #\newline (loop (cdr format-list) objects)))
                      ((#\_)
                        (cons #\space (loop (cdr format-list) objects)))
                      ((#\t #\T)
                        (cons #\tab (loop (cdr format-list) objects)))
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
                      ((#\a #\A)
                        (if (null? objects)
                          (fmt-error "No value for escape sequence")
                          (lets ((tal (loop (cdr format-list) (cdr objects)))
                                  (res (render (car objects) tal)))
                            (pad-left w-arg res tal))))
                      ((#\s #\S)
                        (if (null? objects)
                          (fmt-error "No value for escape sequence")
                          (lets ((tal (loop (cdr format-list) (cdr objects)))
                                  (res (render* (car objects) tal)))
                            (pad-left w-arg res tal))))
                      ((#\f #\F)
                        (if (null? objects)
                          (fmt-error "No value for escape sequence")
                          (lets ((tal (loop (cdr format-list) (cdr objects)))
                                  (res (render-f (car objects) d-arg tal)))
                            (pad-left w-arg res tal))))
                      (else
                        (fmt-error "Unrecognized escape sequence"))))))
            (else
              (cons (car format-list) (loop (cdr format-list) objects))))))

  (define (format to format-string . objects)
    (cond ((eq? to #f)
           (runes->string (render-format '() format-string objects)))
          ((eq? to #t)
           (write-bytes stdout (render-format to format-string objects)))
          ((port? to)
           (write-bytes to (render-format to format-string objects)))
          ((or (pair? to) (null? to))
           (render-format to format-string objects))
          ((string? to) ; assume it's a format string
           (runes->string (render-format '() to (cons format-string objects))))
          (else
           (fmt-error "bad destination"))))

))

#|
; (import (tests mkrat format))
(format "~a ~s~%" "foo" "bar")            → "foo \"bar\"\n"
(format "~a ~s ~11a~%" "foo" "bar" "baz") → "foo \"bar\"         baz\n"
(format "~a ~s ~1a~%" "foo" "bar" "baz")  → "foo \"bar\" baz\n"
(format "~10,4f~%" 45)                    → "   45.0000\n"
(format "~10,4f~%" 45.99888)              → "   45.9989\n"
(format "~10,4f~%" -45.99888)             → "  -45.9989\n"
(format "~10,4f~%" "foo")                 → "       foo\n"
(format "~10,2f~%" 1-2/3i)                → "1.00-0.67i\n"
|#
