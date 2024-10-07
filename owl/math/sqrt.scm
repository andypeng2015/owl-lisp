
(define-library (owl math sqrt)

   (export sqrt-approx sqrt-integer-approx)

   (import ; match (own math extra) in anticipation of this being merged with it
      (owl core)
      (owl math complex)
      (owl iff)
      (owl list)
      (owl list-extra)
      (owl sort)
      (only (owl syscall))
      (only (owl math integer) to-int+ to-fix+ quotient negate)
      (prefix (owl math integer) i)
      (prefix (owl math rational) r)
      (only (owl math rational) < > gcd rational)
      (only (owl math integer) << >> band bior ncar ncdr ediv fx-width big-bad-args truncate/ zero?)
      (only (owl syscall) error)
      (owl proof)
      (owl format) ; debug
      (only (owl math extra)
         log2 negative?))

   (begin

      (define (sqrt-integer-approx x iters)
         (cond
            ((negative? x)
               (error 'sqrt-integer-approx x))
            ((= 0 x)
               (values 0 iters))
            (else
               (lets ((lg (log2 x))
                     (g (<< 1 (>> lg 1)))) ; first guess
                  (let sqrt ((g g) (n iters))
                     (if (< n 1)
                        (values g 0) ;; approx answer
                        (let ((h (/ (+ g (/ x g)) 2)))
                           (format #t "n: ~4d g: ~0,10f~%" n g)
                           (if (= g h)
                              (values g n) ;; exact answer
                              (sqrt h (- n 1))))))))))

      (define (sqrt-complex-approx c iters)
         (values 0 0)) ;; TO DO

      (define (sqrt-approx x iters)
         (case (type x)
            ((type-complex)
               (sqrt-complex-approx x iters))
            ((type-rational)
               (lets ((n nits (sqrt-approx (ncar x) iters))
                      (d dits (sqrt-approx (ncdr x) iters)))
                  (values (/ n d) (+ nits dits))))
            ;; integer or fix (otherwise negative? will give an error)
            ((negative? x)
               (lets ((n nits (sqrt-approx (- 0 x) iters)))
                  (values (* 0+1i n) nits)))
            (else
               (sqrt-integer-approx x iters))))
   ))
