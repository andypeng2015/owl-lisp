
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
      (only (owl math integer) to-int+ to-fix+ quotient negate integer?) ;; added integer?
      (prefix (owl math integer) i)
      (prefix (owl math rational) r)
      (only (owl math rational) < > gcd rational)
      (only (owl math integer) << >> band bior ncar ncdr ediv fx-width big-bad-args truncate/ zero?)
      (only (owl syscall) error)
      (owl proof)
      (owl format) ; debug
      (only (owl math extra)
         log2 negative? exact-integer-sqrt))

   (begin

      (define (sqrt-integer-approx x iters)
         (cond
            ((not (integer? x))
               (error 'sqrt-integer-approx " non-integer arg"))
            ((negative? x)
               (error 'sqrt-integer-approx " negative arg"))
            ((= 0 x)
               (values 0 iters))
            (else
               (lets ((g r (exact-integer-sqrt x)))
                  (if (= r 0)
                     (values g iters) ;; exact answer
                     (let sqrt ((g (+ g 1)) (n iters))
                        (if (< n 1)
                           (values g 0) ;; approx answer
                           (let ((h (/ (+ g (/ x g)) 2)))
                              ;(format #t "n: ~4d g: ~0,10f~%" n g)
                              (if (= g h)
                                 (values g n) ;; exact answer
                                 (sqrt h (- n 1)))))))))))

      (example
         (sqrt-integer-approx 0 6)  = (values 0 6)
         (sqrt-integer-approx 16 6) = (values 4 6)
         (sqrt-integer-approx 7 3)  = (values 32257/12192 0)
         (sqrt-integer-approx 2 6)  = (values 1572584048032918633353217/1111984844349868137938112 0)
      )

      (define (sqrt-noncomplex-approx x iters)
         (cond
            ((eq? (type x) type-complex)
               (error 'sqrt-noncomplex-approx " complex"))
            ((eq? (type x) type-rational)
               (lets ((n nits (sqrt-integer-approx (ncar x) iters))
                      (d dits (sqrt-integer-approx (ncdr x) iters)))
                  (values (/ n d) (+ nits dits))))
            ;; integer or fix (otherwise negative? will give an error)
            ((negative? x)
               (lets ((n nits (sqrt-integer-approx (- 0 x) iters)))
                  (values (* 0+1i n) nits)))
            (else
               (sqrt-integer-approx x iters))))

      (define (sqrt-complex-approx c iters)
         (lets ((re im c)
                (norm nits (sqrt-integer-approx (+ (* re re) (* im im)) iters))
                (u uits (sqrt-noncomplex-approx (/ (+ norm re) 2) iters))
                (v vits (sqrt-noncomplex-approx (/ (- norm re) 2) iters))
                (vs (if (negative? im) (- 0 v) v))
                (s0 (complex u vs))
                (sr (if (< v 0) (* -1 s0) s0)))
            (values sr (+ nits (+ uits vits)))))

      (define (sqrt-approx x iters)
         (cond
            ((eq? (type x) type-complex)
               (sqrt-complex-approx x iters))
            (else
               (sqrt-noncomplex-approx x iters))))

      (example
         (sqrt-approx -4 6)  = (values 0+2i 6)
         (sqrt-approx 1/4 6) = (values 1/2 12)
         (sqrt-approx 5+12i 6) = (values 3+2i 18)
      )
   ))

#|
(lets ((s b (sqrt-approx 6+12i 3)) (c (* s s)) (r i c)) (format "~0,5f + ~0,5fi~%" r i))
|#
