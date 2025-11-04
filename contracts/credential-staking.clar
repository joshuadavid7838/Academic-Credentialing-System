(define-constant err-credential-not-owned (err u400))
(define-constant err-stake-exists (err u401))
(define-constant err-stake-not-found (err u402))
(define-constant err-too-early-unstake (err u403))
(define-constant err-invalid-field (err u404))

(define-data-var last-stake-id uint u0)
(define-constant min-stake-duration u144)
(define-constant reputation-multiplier  u10)

(define-map credential-stakes
  { stake-id: uint }
  {
    staker: principal,
    credential-id: uint,
    field: (string-ascii 50),
    staked-at: uint,
    initial-weight: uint,
    active: bool,
    unstaked-at: (optional uint)
  }
)

(define-map active-stakes-by-credential
  { credential-id: uint }
  { stake-id: uint }
)

(define-map field-reputation
  { staker: principal, field: (string-ascii 50) }
  {
    total-reputation: uint,
    active-stakes: uint,
    last-calculated: uint
  }
)

(define-map staker-stakes
  { staker: principal, index: uint }
  { stake-id: uint }
)

(define-map staker-stake-count
  { staker: principal }
  { count: uint }
)

(define-read-only (get-stake (stake-id uint))
  (map-get? credential-stakes { stake-id: stake-id })
)

(define-read-only (get-field-reputation (staker principal) (field (string-ascii 50)))
  (default-to { total-reputation: u0, active-stakes: u0, last-calculated: u0 }
    (map-get? field-reputation { staker: staker, field: field }))
)

(define-read-only (calculate-current-reputation (stake-id uint))
  (match (get-stake stake-id)
    stake-data
    (if (get active stake-data)
      (let ((duration (- stacks-block-height (get staked-at stake-data))))
        (* (get initial-weight stake-data) 
           (+ u1 (/ (* duration reputation-multiplier) u1000))))
      u0)
    u0)
)

(define-public (stake-credential (credential-id uint) (field (string-ascii 50)) (weight uint))
  (let
    (
      (stake-id (+ (var-get last-stake-id) u1))
      (current-reputation (get-field-reputation tx-sender field))
      (staker-count (default-to u0 (get count (map-get? staker-stake-count { staker: tx-sender }))))
    )
    (asserts! (> (len field) u0) err-invalid-field)
    (asserts! (and (>= weight u1) (<= weight u100)) err-invalid-field)
    (asserts! (is-none (map-get? active-stakes-by-credential { credential-id: credential-id })) 
      err-stake-exists)
    
    (map-set credential-stakes
      { stake-id: stake-id }
      {
        staker: tx-sender,
        credential-id: credential-id,
        field: field,
        staked-at: stacks-block-height,
        initial-weight: weight,
        active: true,
        unstaked-at: none
      }
    )
    
    (map-set active-stakes-by-credential
      { credential-id: credential-id }
      { stake-id: stake-id }
    )
    
    (map-set field-reputation
      { staker: tx-sender, field: field }
      {
        total-reputation: (get total-reputation current-reputation),
        active-stakes: (+ (get active-stakes current-reputation) u1),
        last-calculated: stacks-block-height
      }
    )
    
    (map-set staker-stakes
      { staker: tx-sender, index: staker-count }
      { stake-id: stake-id }
    )
    
    (map-set staker-stake-count
      { staker: tx-sender }
      { count: (+ staker-count u1) }
    )
    
    (var-set last-stake-id stake-id)
    (ok stake-id)
  )
)

(define-public (unstake-credential (stake-id uint))
  (match (get-stake stake-id)
    stake-data
    (let
      (
        (field (get field stake-data))
        (current-reputation (get-field-reputation tx-sender field))
        (earned-reputation (calculate-current-reputation stake-id))
        (stake-duration (- stacks-block-height (get staked-at stake-data)))
      )
      (asserts! (is-eq tx-sender (get staker stake-data)) err-credential-not-owned)
      (asserts! (get active stake-data) err-stake-not-found)
      (asserts! (>= stake-duration min-stake-duration) err-too-early-unstake)
      
      (map-set credential-stakes
        { stake-id: stake-id }
        (merge stake-data { active: false, unstaked-at: (some stacks-block-height) })
      )
      
      (map-delete active-stakes-by-credential { credential-id: (get credential-id stake-data) })
      
      (map-set field-reputation
        { staker: tx-sender, field: field }
        {
          total-reputation: (+ (get total-reputation current-reputation) earned-reputation),
          active-stakes: (- (get active-stakes current-reputation) u1),
          last-calculated: stacks-block-height
        }
      )
      
      (ok earned-reputation)
    )
    err-stake-not-found
  )
)
