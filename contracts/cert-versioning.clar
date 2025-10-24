(define-constant contract-owner tx-sender)
(define-constant MAX_HISTORY u10)
(define-constant ERR_UNAUTHORIZED u100)
(define-constant ERR_ALREADY_EXISTS u101)
(define-constant ERR_NOT_FOUND u102)
(define-constant ERR_SAME_HASH u103)
(define-constant ERR_INDEX_OUT_OF_RANGE u104)

(define-map certificate-current
  { cert-id: uint }
  { hash: (string-ascii 100), version: uint })

(define-map certificate-history
  { cert-id: uint, version: uint }
  { hash: (string-ascii 100) })

(define-map authorized-issuers
  { issuer: principal }
  { enabled: bool })

(define-read-only (is-issuer (who principal))
  (match (map-get? authorized-issuers { issuer: who })
    data (get enabled data)
    false))

(define-read-only (is-authorized (who principal))
  (or (is-eq who contract-owner) (is-issuer who)))

(define-public (add-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err ERR_UNAUTHORIZED))
    (map-set authorized-issuers { issuer: issuer } { enabled: true })
    (ok true)))

(define-public (remove-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err ERR_UNAUTHORIZED))
    (map-set authorized-issuers { issuer: issuer } { enabled: false })
    (ok true)))

(define-public (register-certificate (cert-id uint) (ipfs (string-ascii 100)))
  (begin
    (asserts! (is-authorized tx-sender) (err ERR_UNAUTHORIZED))
    (match (map-get? certificate-current { cert-id: cert-id })
      existing (err ERR_ALREADY_EXISTS)
      (begin
        (map-set certificate-current { cert-id: cert-id } { hash: ipfs, version: u0 })
        (ok true)))))

(define-public (update-certificate-hash (cert-id uint) (new-ipfs (string-ascii 100)))
  (begin
    (asserts! (is-authorized tx-sender) (err ERR_UNAUTHORIZED))
    (match (map-get? certificate-current { cert-id: cert-id })
      current (let
                ((cur-hash (get hash current))
                 (cur-ver (get version current)))
                (begin
                  (asserts! (not (is-eq cur-hash new-ipfs)) (err ERR_SAME_HASH))
                  (map-set certificate-history { cert-id: cert-id, version: cur-ver } { hash: cur-hash })
                  (if (>= cur-ver MAX_HISTORY)
                      (let ((old-ver (- cur-ver MAX_HISTORY)))
                        (begin
                          (map-delete certificate-history { cert-id: cert-id, version: old-ver })
                          true))
                      false)
                  (map-set certificate-current { cert-id: cert-id } { hash: new-ipfs, version: (+ cur-ver u1) })
                  (ok (+ cur-ver u1))))
      (err ERR_NOT_FOUND))))

(define-read-only (get-certificate (cert-id uint))
  (map-get? certificate-current { cert-id: cert-id }))

(define-read-only (get-current-hash (cert-id uint))
  (match (map-get? certificate-current { cert-id: cert-id })
    current (some (get hash current))
    none))

(define-read-only (get-current-version (cert-id uint))
  (match (map-get? certificate-current { cert-id: cert-id })
    current (get version current)
    u0))

(define-read-only (get-previous-count (cert-id uint))
  (let
    ((v (match (map-get? certificate-current { cert-id: cert-id })
            current (get version current)
            u0)))
    (if (> v MAX_HISTORY) MAX_HISTORY v)))

(define-read-only (get-previous-hash-at (cert-id uint) (index uint))
  (if (>= index MAX_HISTORY)
      none
      (match (map-get? certificate-current { cert-id: cert-id })
        current (let
                  ((v (get version current)))
                  (if (>= index v)
                      none
                      (let ((target (- v (+ index u1))))
                        (match (map-get? certificate-history { cert-id: cert-id, version: target })
                          h (some (get hash h))
                          none))))
        none)))
