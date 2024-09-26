

(define (hello-from-c)
  (sys-prim 100 #f #f #f))

(define (mkrat-approx p q)
    (sys-prim 101 p q #f))

(define (run-accuracy-check n)
    (sys-prim 102 19551203 #f #f)
    (let loop ((n n))
        (unless (zero? n)
        (sys-prim 103 #f #f #f)
        (loop (- n 1))))
    (sys-prim 104 #f #f #f) ; report
    )

(λ (_)
  (hello-from-c)
  (print (mkrat-approx 1 2))
  (run-accuracy-check 10000000)
  0)
