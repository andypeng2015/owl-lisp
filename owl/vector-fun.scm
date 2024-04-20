
;; new experimental functional vectors with to-be support for assignment and push to end

(define-library (owl vector-fun)

   (import
      (owl core)
      (owl math integer)
      (owl list)
      (owl list-extra)
      (owl syscall)
      (owl lazy)
      (owl proof))

   (export
      vector
      vector?
      list->vector
      vector->list
      vector-ref   vref
      vector-set   vset
      vector-map
      vec-iter
      vec-iterr
      vec-fold
      vec-foldr)

   (begin

      (define type-vector 6) ;; get via (owl core) when in use

      (define (vector? x)
         (eq? (type x) type-vector))

      (define *pad* "<>") ;; an eq? value

      (define (padding n)
         (if (eq? n 0)
            null
            (cons *pad* (padding (- n 1)))))

      (define (hibit n)
         (if (< n 2)
            1
            (let loop ((n (- n 1)) (b 1))
               (if (eq? n 1)
                  b
                  (loop (>> n 1) (<< b 1))))))

      ;; vcons

      (define (vcons a b)
         (cond
            ((eq? a *pad*)
               *pad*)
            ((eq? b *pad*)
               (λ (c) (c a *pad*)))
            (else
               (λ (c) (c a b)))))

      ;; get

      (define (vref-find root bit pos)
         (if (eq? bit 0)
            root
            (lets
               ((x (fxand bit pos))
                (bit _ (fx>> bit 1)))
               (if (eq? x 0)
                  (root (λ (l r) (vref-find l bit pos)))
                  (root (λ (l r) (vref-find r bit pos)))))))

      (define (vref vec pos)
         (lets ((root len hibit vec))
            (if (< pos len)
               (vref-find root hibit pos)
               (error "out of vector: " pos))))

      ;; set

      ; (fxbits fx pos mask) = ((fx & (mask << pos)) >> pos)

      (define (vref-set root bit pos val)
         (if (eq? bit 0)
            val
            (lets
               ((x (fxand bit pos))
                (bit _ (fx>> bit 1)))
               (if (eq? x 0)
                  (root (λ (l r) (vcons (vref-set l bit pos val) r)))
                  (root (λ (l r) (vcons l (vref-set r bit pos val))))))))

      (define (vset vec pos val)
         (lets ((root len hibit vec))
            (if (< pos len)
               (let ((tree (vref-set root hibit pos val)))
                  (mkt type-vector tree len hibit))
               (error "vector-set: out of vector: " pos))))


      ;; construction

      (define (zip-step lst)
         (cond
            ((null? lst)
               null)
            ((null? (cdr lst))
               ;; not a power of 2
               (error "bug in vector construction, list " lst))
            (else
               (cons
                  (vcons (car lst) (cadr lst))
                  (zip-step (cddr lst))))))

      (define (enzip lst n)
         (cond
            ((null? lst)
               (mkt type-vector lst 0 1))
            ((null? (cdr lst))
               (mkt type-vector (car lst) n (hibit n)))
            (else
               (enzip (zip-step lst) n))))

      (define (next-pow n)
         (let loop ((p 2))
            (if (>= p n)
               p
               (loop (<< p 1)))))

      (define (vec lst)
         (let ((len (length lst)))
            (enzip
               (append lst (padding (- (next-pow len) len)))
               len)))

      ;; vector mapping

      (define (vmap node bit fn)
         (cond
            ((eq? node *pad*)
               node)
            ((eq? bit 0)
               (fn node))
            (else
               (let ((bit (>> bit 1)))
                  (node
                     (λ (l r)
                        (vcons
                           (vmap l bit fn)
                           (vmap r bit fn))))))))

      (define (vector-map fn vec)
         (lets ((root len hibit vec))
            (mkt type-vector
               (vmap root hibit fn)
               len hibit)))

      ;; iterator, left to right

      (define (viter-node node bit tail)
         (cond
            ((eq? node *pad*)
               tail)
            ((eq? bit 0)
               (cons node tail))
            (else
               (lets ((bit _ (fx>> bit 1)))
                  (node
                     (λ (l r)
                        (viter-node l bit
                           (λ () (viter-node r bit tail)))))))))

      (define (vec-iter vec)
         (lets ((root len hibit vec))
            (viter-node root hibit null)))

      ;; iterator, right to left

      (define (viterr-node node bit tail)
         (cond
            ((eq? node *pad*)
               tail)
            ((eq? bit 0)
               (cons node tail))
            (else
               (lets ((bit _ (fx>> bit 1)))
                  (node
                     (λ (l r)
                        (viterr-node r bit
                           (λ () (viterr-node l bit tail)))))))))

      (define (vec-iterr vec)
         (lets ((root len hibit vec))
            (viterr-node root hibit null)))

      ;; folds via iterator for now

      (define (vec-fold o s v)
         (lfold o s (vec-iter v)))

      (define (vec-foldr o s v)
         (lfoldr o s (vec-iterr v)))

      (define list->vector vec)

      (define (vector->list vec)
         (force-ll (vec-iter vec)))

      (define vector-ref vref)

      (define vector-set vset)

      (define (vector . args)
         (list->vector args))

      (define (make-vector n . elem?)
         (list->vector 
            (make-list n 
               (if (null? elem?) #f (car elem?)))))

      (example
         (vector? (vector 1 2 3)) = #t
         (vector? (vector)) = #t
         (vector? (list 1 2 3)) = #f
         (vector->list (list->vector '())) = '()
         (vector->list (list->vector '(a))) = '(a)
         (vector->list (list->vector '(a b))) = '(a b)
         (vector->list (list->vector (iota 0 1 100))) = (iota 0 1 100)
         (vector-ref (make-vector 100 42) 99) = 42
         (vector-map (λ (x) (+ x 10)) (vector 1 2 3)) = (vector 11 12 13)
         (vec-fold  - 0 (vector 1 2 3 4)) = (fold  - 0 (list 1 2 3 4))
         (vec-foldr - 0 (vector 1 2 3 4)) = (foldr - 0 (list 1 2 3 4))
         (vset (vector 1 2 3) 0 42) = (vector 42 2 3)
         (vset (vector 1 2 3) 1 42) = (vector 1 42 3)
         (vset (vector 1 2 3) 2 42) = (vector 1 2 42))

))

;(import (owl vector-fun))
;
;(define len 1000000)
;(define l (iota 0 1 len))
;(define v (list->vector l))
;
;(print "LIST FOLD + " len)
;,time (fold + 0 l)
;(print "VECTOR FOLD + " len ", 100ms")
;,time (vec-fold + 0 v)
;
;;(print "LIST FOLD lref " len)
;;,time (fold (lambda (last p) (lref l p)) 0 l)
;(print "VECTOR FOLD vref " len ", 690ms functional fixnum -> 1.35s (pairs)")
;,time (fold (lambda (last p) (vref v p)) 0 l)
;
;;(print "LIST FOLD lset " len)
;;,time (fold (lambda (last p) (lset l p p)) 0 l)
;(print "VECTOR FOLD vset " len ", 1.30s functional fixnum, 1.85s")
;,time (fold (lambda (last p) (vector-set v p p)) 0 l)
;
;
