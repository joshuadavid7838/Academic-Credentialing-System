(define-constant err-milestone-not-found (err u300))
(define-constant err-already-claimed (err u301))
(define-constant err-requirements-not-met (err u302))
(define-constant err-invalid-milestone (err u303))

(define-non-fungible-token achievement-badge uint)

(define-data-var last-milestone-id uint u0)
(define-data-var last-achievement-id uint u0)

(define-map milestones
  { milestone-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 200),
    required-credentials: uint,
    required-institutions: uint,
    credential-type-filter: (optional (string-ascii 50)),
    reward-points: uint,
    active: bool
  }
)

(define-map user-achievements
  { user: principal, milestone-id: uint }
  {
    achievement-id: uint,
    claimed-at: uint,
    credential-count-at-claim: uint
  }
)

(define-map achievement-details
  { achievement-id: uint }
  {
    user: principal,
    milestone-id: uint,
    badge-metadata: (string-ascii 200)
  }
)

(define-map user-points
  { user: principal }
  { total-points: uint, achievements-count: uint }
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-user-achievement (user principal) (milestone-id uint))
  (map-get? user-achievements { user: user, milestone-id: milestone-id })
)

(define-read-only (get-user-points (user principal))
  (default-to { total-points: u0, achievements-count: u0 } 
    (map-get? user-points { user: user }))
)

(define-read-only (has-claimed-milestone (user principal) (milestone-id uint))
  (is-some (get-user-achievement user milestone-id))
)

(define-public (create-milestone
  (title (string-ascii 100))
  (description (string-ascii 200))
  (required-credentials uint)
  (required-institutions uint)
  (credential-type-filter (optional (string-ascii 50)))
  (reward-points uint)
)
  (let ((milestone-id (+ (var-get last-milestone-id) u1)))
    (asserts! (> (len title) u0) err-invalid-milestone)
    (asserts! (> required-credentials u0) err-invalid-milestone)
    
    (map-set milestones
      { milestone-id: milestone-id }
      {
        title: title,
        description: description,
        required-credentials: required-credentials,
        required-institutions: required-institutions,
        credential-type-filter: credential-type-filter,
        reward-points: reward-points,
        active: true
      }
    )
    (var-set last-milestone-id milestone-id)
    (ok milestone-id)
  )
)

(define-public (claim-milestone (milestone-id uint) (credential-count uint))
  (let
    (
      (milestone-data (unwrap! (get-milestone milestone-id) err-milestone-not-found))
      (achievement-id (+ (var-get last-achievement-id) u1))
      (current-points (get-user-points tx-sender))
    )
    (asserts! (get active milestone-data) err-milestone-not-found)
    (asserts! (not (has-claimed-milestone tx-sender milestone-id)) err-already-claimed)
    (asserts! (>= credential-count (get required-credentials milestone-data)) err-requirements-not-met)
    
    (try! (nft-mint? achievement-badge achievement-id tx-sender))
    
    (map-set user-achievements
      { user: tx-sender, milestone-id: milestone-id }
      {
        achievement-id: achievement-id,
        claimed-at: stacks-block-height,
        credential-count-at-claim: credential-count
      }
    )
    
    (map-set achievement-details
      { achievement-id: achievement-id }
      {
        user: tx-sender,
        milestone-id: milestone-id,
        badge-metadata: (get title milestone-data)
      }
    )
    
    (map-set user-points
      { user: tx-sender }
      {
        total-points: (+ (get total-points current-points) (get reward-points milestone-data)),
        achievements-count: (+ (get achievements-count current-points) u1)
      }
    )
    
    (var-set last-achievement-id achievement-id)
    (ok achievement-id)
  )
)
