(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-institution-not-approved (err u105))
(define-constant err-credential-revoked (err u106))

(define-non-fungible-token academic-credential uint)

(define-data-var last-credential-id uint u0)

(define-map approved-institutions
  { institution: principal }
  { 
    name: (string-ascii 100),
    approved-at: uint,
    active: bool
  }
)

(define-map credentials
  { credential-id: uint }
  {
    recipient: principal,
    institution: principal,
    credential-type: (string-ascii 50),
    program-name: (string-ascii 100),
    issue-date: uint,
    expiry-date: (optional uint),
    grade: (optional (string-ascii 10)),
    metadata-uri: (optional (string-ascii 200)),
    revoked: bool,
    revoked-at: (optional uint),
    revoked-reason: (optional (string-ascii 200))
  }
)

(define-map recipient-credentials
  { recipient: principal, index: uint }
  { credential-id: uint }
)

(define-map recipient-credential-count
  { recipient: principal }
  { count: uint }
)

(define-map institution-credentials
  { institution: principal, index: uint }
  { credential-id: uint }
)

(define-map institution-credential-count
  { institution: principal }
  { count: uint }
)

(define-read-only (get-last-credential-id)
  (var-get last-credential-id)
)

(define-read-only (is-institution-approved (institution principal))
  (match (map-get? approved-institutions { institution: institution })
    institution-data (get active institution-data)
    false
  )
)

(define-read-only (get-institution-info (institution principal))
  (map-get? approved-institutions { institution: institution })
)

(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

(define-read-only (get-credential-owner (credential-id uint))
  (nft-get-owner? academic-credential credential-id)
)

(define-read-only (is-credential-valid (credential-id uint))
  (match (get-credential credential-id)
    credential-data
    (and 
      (not (get revoked credential-data))
      (match (get expiry-date credential-data)
        expiry (>= expiry stacks-block-height)
        true
      )
    )
    false
  )
)

(define-read-only (get-recipient-credential-count (recipient principal))
  (default-to u0 (get count (map-get? recipient-credential-count { recipient: recipient })))
)

(define-read-only (get-recipient-credential-at-index (recipient principal) (index uint))
  (map-get? recipient-credentials { recipient: recipient, index: index })
)

(define-read-only (get-institution-credential-count (institution principal))
  (default-to u0 (get count (map-get? institution-credential-count { institution: institution })))
)

(define-read-only (get-institution-credential-at-index (institution principal) (index uint))
  (map-get? institution-credentials { institution: institution, index: index })
)

(define-public (approve-institution (institution principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len name) u0) err-invalid-input)
    (ok (map-set approved-institutions
      { institution: institution }
      {
        name: name,
        approved-at: stacks-block-height,
        active: true
      }
    ))
  )
)

(define-public (revoke-institution (institution principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? approved-institutions { institution: institution })
      institution-data
      (ok (map-set approved-institutions
        { institution: institution }
        (merge institution-data { active: false })
      ))
      err-not-found
    )
  )
)

(define-public (issue-credential 
  (recipient principal)
  (credential-type (string-ascii 50))
  (program-name (string-ascii 100))
  (expiry-date (optional uint))
  (grade (optional (string-ascii 10)))
  (metadata-uri (optional (string-ascii 200)))
)
  (let
    (
      (credential-id (+ (var-get last-credential-id) u1))
      (recipient-count (get-recipient-credential-count recipient))
      (institution-count (get-institution-credential-count tx-sender))
    )
    (asserts! (is-institution-approved tx-sender) err-institution-not-approved)
    (asserts! (> (len credential-type) u0) err-invalid-input)
    (asserts! (> (len program-name) u0) err-invalid-input)
    
    (try! (nft-mint? academic-credential credential-id recipient))
    
    (map-set credentials
      { credential-id: credential-id }
      {
        recipient: recipient,
        institution: tx-sender,
        credential-type: credential-type,
        program-name: program-name,
        issue-date: stacks-block-height,
        expiry-date: expiry-date,
        grade: grade,
        metadata-uri: metadata-uri,
        revoked: false,
        revoked-at: none,
        revoked-reason: none
      }
    )
    
    (map-set recipient-credentials
      { recipient: recipient, index: recipient-count }
      { credential-id: credential-id }
    )
    
    (map-set recipient-credential-count
      { recipient: recipient }
      { count: (+ recipient-count u1) }
    )
    
    (map-set institution-credentials
      { institution: tx-sender, index: institution-count }
      { credential-id: credential-id }
    )
    
    (map-set institution-credential-count
      { institution: tx-sender }
      { count: (+ institution-count u1) }
    )
    
    (var-set last-credential-id credential-id)
    (ok credential-id)
  )
)

(define-public (revoke-credential (credential-id uint) (reason (string-ascii 200)))
  (match (get-credential credential-id)
    credential-data
    (begin
      (asserts! (is-eq tx-sender (get institution credential-data)) err-unauthorized)
      (asserts! (not (get revoked credential-data)) err-credential-revoked)
      (asserts! (> (len reason) u0) err-invalid-input)
      
      (ok (map-set credentials
        { credential-id: credential-id }
        (merge credential-data {
          revoked: true,
          revoked-at: (some stacks-block-height),
          revoked-reason: (some reason)
        })
      ))
    )
    err-not-found
  )
)

(define-public (transfer-credential (credential-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-unauthorized)
    (match (get-credential credential-id)
      credential-data
      (begin
        (asserts! (not (get revoked credential-data)) err-credential-revoked)
        (try! (nft-transfer? academic-credential credential-id sender recipient))
        
        (let
          ((recipient-count (get-recipient-credential-count recipient)))
          (map-set recipient-credentials
            { recipient: recipient, index: recipient-count }
            { credential-id: credential-id }
          )
          (map-set recipient-credential-count
            { recipient: recipient }
            { count: (+ recipient-count u1) }
          )
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

(define-public (verify-credential (credential-id uint))
  (match (get-credential credential-id)
    credential-data
    (ok {
      valid: (is-credential-valid credential-id),
      credential: credential-data,
      current-owner: (nft-get-owner? academic-credential credential-id)
    })
    err-not-found
  )
)
