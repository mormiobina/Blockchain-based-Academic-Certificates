(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-certificate (err u103))
(define-constant err-already-revoked (err u104))
(define-constant err-unauthorized-issuer (err u105))
(define-constant err-invalid-student (err u106))
(define-constant err-expired-certificate (err u107))

(define-map certificates
    { certificate-id: uint }
    {
        student: principal,
        issuer: principal,
        institution: (string-ascii 100),
        program: (string-ascii 100),
        degree: (string-ascii 50),
        graduation-date: uint,
        issue-date: uint,
        expiry-date: (optional uint),
        grade: (string-ascii 10),
        credits: uint,
        is-revoked: bool,
        revocation-date: (optional uint),
        revocation-reason: (optional (string-ascii 200)),
        ipfs-hash: (optional (string-ascii 100)),
    }
)

(define-map authorized-issuers
    { issuer: principal }
    {
        institution: (string-ascii 100),
        authorized-by: principal,
        authorized-date: uint,
        is-active: bool,
    }
)

(define-map student-certificates
    { student: principal }
    { certificate-ids: (list 50 uint) }
)

(define-map issuer-certificates
    { issuer: principal }
    { certificate-ids: (list 100 uint) }
)

(define-data-var next-certificate-id uint u1)
(define-data-var total-certificates uint u0)
(define-data-var total-issuers uint u0)

(define-read-only (get-certificate (certificate-id uint))
    (map-get? certificates { certificate-id: certificate-id })
)

(define-read-only (get-issuer-info (issuer principal))
    (map-get? authorized-issuers { issuer: issuer })
)

(define-read-only (get-student-certificates (student principal))
    (default-to { certificate-ids: (list) }
        (map-get? student-certificates { student: student })
    )
)

(define-read-only (get-issuer-certificates (issuer principal))
    (default-to { certificate-ids: (list) }
        (map-get? issuer-certificates { issuer: issuer })
    )
)

(define-read-only (is-certificate-valid (certificate-id uint))
    (match (get-certificate certificate-id)
        cert-data (let ((current-block u0))
            (and
                (not (get is-revoked cert-data))
                (match (get expiry-date cert-data)
                    expiry (>= expiry current-block)
                    true
                )
            )
        )
        false
    )
)

(define-read-only (is-authorized-issuer (issuer principal))
    (match (get-issuer-info issuer)
        issuer-data (get is-active issuer-data)
        false
    )
)

(define-read-only (get-contract-stats)
    {
        total-certificates: (var-get total-certificates),
        total-issuers: (var-get total-issuers),
        next-certificate-id: (var-get next-certificate-id),
    }
)

(define-read-only (verify-certificate-integrity
        (certificate-id uint)
        (expected-hash (string-ascii 100))
    )
    (match (get-certificate certificate-id)
        cert-data (match (get ipfs-hash cert-data)
            stored-hash (is-eq stored-hash expected-hash)
            false
        )
        false
    )
)

(define-public (authorize-issuer
        (issuer principal)
        (institution (string-ascii 100))
    )
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? authorized-issuers { issuer: issuer }))
            err-already-exists
        )
        (map-set authorized-issuers { issuer: issuer } {
            institution: institution,
            authorized-by: tx-sender,
            authorized-date: u0,
            is-active: true,
        })
        (var-set total-issuers (+ (var-get total-issuers) u1))
        (ok true)
    )
)

(define-public (deauthorize-issuer (issuer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? authorized-issuers { issuer: issuer }))
            err-not-found
        )
        (map-set authorized-issuers { issuer: issuer } {
            institution: (get institution
                (unwrap-panic (map-get? authorized-issuers { issuer: issuer }))
            ),
            authorized-by: (get authorized-by
                (unwrap-panic (map-get? authorized-issuers { issuer: issuer }))
            ),
            authorized-date: (get authorized-date
                (unwrap-panic (map-get? authorized-issuers { issuer: issuer }))
            ),
            is-active: false,
        })
        (ok true)
    )
)

(define-public (issue-certificate
        (student principal)
        (institution (string-ascii 100))
        (program (string-ascii 100))
        (degree (string-ascii 50))
        (graduation-date uint)
        (expiry-date (optional uint))
        (grade (string-ascii 10))
        (credits uint)
        (ipfs-hash (optional (string-ascii 100)))
    )
    (let (
            (certificate-id (var-get next-certificate-id))
            (current-block u0)
        )
        (begin
            (asserts! (is-authorized-issuer tx-sender) err-unauthorized-issuer)
            (asserts! (not (is-eq student tx-sender)) err-invalid-student)
            (asserts!
                (is-none (map-get? certificates { certificate-id: certificate-id }))
                err-already-exists
            )
            (map-set certificates { certificate-id: certificate-id } {
                student: student,
                issuer: tx-sender,
                institution: institution,
                program: program,
                degree: degree,
                graduation-date: graduation-date,
                issue-date: current-block,
                expiry-date: expiry-date,
                grade: grade,
                credits: credits,
                is-revoked: false,
                revocation-date: none,
                revocation-reason: none,
                ipfs-hash: ipfs-hash,
            })
            (update-student-certificates student certificate-id)
            (update-issuer-certificates tx-sender certificate-id)
            (var-set next-certificate-id (+ certificate-id u1))
            (var-set total-certificates (+ (var-get total-certificates) u1))
            (ok certificate-id)
        )
    )
)

(define-public (revoke-certificate
        (certificate-id uint)
        (reason (string-ascii 200))
    )
    (match (get-certificate certificate-id)
        cert-data (begin
            (asserts!
                (or (is-eq tx-sender (get issuer cert-data)) (is-eq tx-sender contract-owner))
                err-unauthorized-issuer
            )
            (asserts! (not (get is-revoked cert-data)) err-already-revoked)
            (map-set certificates { certificate-id: certificate-id } {
                student: (get student cert-data),
                issuer: (get issuer cert-data),
                institution: (get institution cert-data),
                program: (get program cert-data),
                degree: (get degree cert-data),
                graduation-date: (get graduation-date cert-data),
                issue-date: (get issue-date cert-data),
                expiry-date: (get expiry-date cert-data),
                grade: (get grade cert-data),
                credits: (get credits cert-data),
                is-revoked: true,
                revocation-date: (some u0),
                revocation-reason: (some reason),
                ipfs-hash: (get ipfs-hash cert-data),
            })
            (ok true)
        )
        err-not-found
    )
)

(define-private (update-student-certificates
        (student principal)
        (certificate-id uint)
    )
    (let ((current-certs (get certificate-ids (get-student-certificates student))))
        (map-set student-certificates { student: student } { certificate-ids: (unwrap-panic (as-max-len? (append current-certs certificate-id) u50)) })
    )
)

(define-private (update-issuer-certificates
        (issuer principal)
        (certificate-id uint)
    )
    (let ((current-certs (get certificate-ids (get-issuer-certificates issuer))))
        (map-set issuer-certificates { issuer: issuer } { certificate-ids: (unwrap-panic (as-max-len? (append current-certs certificate-id) u100)) })
    )
)

(define-data-var batch-institution (string-ascii 100) "")
(define-data-var batch-program (string-ascii 100) "")
(define-data-var batch-degree (string-ascii 50) "")
(define-data-var batch-graduation-date uint u0)
(define-data-var batch-expiry-date (optional uint) none)

(define-public (batch-issue-certificates
        (students (list 20 principal))
        (institution (string-ascii 100))
        (program (string-ascii 100))
        (degree (string-ascii 50))
        (graduation-date uint)
        (expiry-date (optional uint))
        (grades (list 20 (string-ascii 10)))
        (credits-list (list 20 uint))
        (ipfs-hashes (list 20 (optional (string-ascii 100))))
    )
    (begin
        (asserts! (is-authorized-issuer tx-sender) err-unauthorized-issuer)
        (var-set batch-institution institution)
        (var-set batch-program program)
        (var-set batch-degree degree)
        (var-set batch-graduation-date graduation-date)
        (var-set batch-expiry-date expiry-date)
        (ok (map process-single-certificate students grades credits-list ipfs-hashes))
    )
)

(define-private (process-single-certificate
        (student principal)
        (grade (string-ascii 10))
        (credits uint)
        (ipfs-hash (optional (string-ascii 100)))
    )
    (let (
            (certificate-id (var-get next-certificate-id))
            (current-block u0)
        )
        (begin
            (map-set certificates { certificate-id: certificate-id } {
                student: student,
                issuer: tx-sender,
                institution: (var-get batch-institution),
                program: (var-get batch-program),
                degree: (var-get batch-degree),
                graduation-date: (var-get batch-graduation-date),
                issue-date: current-block,
                expiry-date: (var-get batch-expiry-date),
                grade: grade,
                credits: credits,
                is-revoked: false,
                revocation-date: none,
                revocation-reason: none,
                ipfs-hash: ipfs-hash,
            })
            (update-student-certificates student certificate-id)
            (update-issuer-certificates tx-sender certificate-id)
            (var-set next-certificate-id (+ certificate-id u1))
            (var-set total-certificates (+ (var-get total-certificates) u1))
            certificate-id
        )
    )
)

(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok true)
    )
)
