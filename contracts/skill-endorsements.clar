(define-constant err-endorsement-exists (err u200))
(define-constant err-self-endorsement (err u201))
(define-constant err-endorser-no-credentials (err u202))
(define-constant err-endorsement-not-found (err u203))

(define-data-var last-endorsement-id uint u0)

(define-map skill-endorsements
  { endorsement-id: uint }
  {
    endorser: principal,
    endorsed: principal,
    skill: (string-ascii 50),
    strength: uint,
    created-at: uint,
    message: (optional (string-ascii 200))
  }
)

(define-map endorser-skill-tracking
  { endorser: principal, endorsed: principal, skill: (string-ascii 50) }
  { endorsement-id: uint }
)

(define-map skill-reputation
  { holder: principal, skill: (string-ascii 50) }
  {
    total-score: uint,
    endorsement-count: uint,
    average-rating: uint
  }
)

(define-map holder-endorsements
  { holder: principal, index: uint }
  { endorsement-id: uint }
)

(define-map holder-endorsement-count
  { holder: principal }
  { count: uint }
)

(define-read-only (get-endorsement (endorsement-id uint))
  (map-get? skill-endorsements { endorsement-id: endorsement-id })
)

(define-read-only (get-skill-reputation (holder principal) (skill (string-ascii 50)))
  (map-get? skill-reputation { holder: holder, skill: skill })
)

(define-read-only (get-holder-endorsement-count (holder principal))
  (default-to u0 (get count (map-get? holder-endorsement-count { holder: holder })))
)

(define-read-only (get-holder-endorsement-at-index (holder principal) (index uint))
  (map-get? holder-endorsements { holder: holder, index: index })
)

(define-read-only (has-endorsed-skill (endorser principal) (endorsed principal) (skill (string-ascii 50)))
  (is-some (map-get? endorser-skill-tracking { endorser: endorser, endorsed: endorsed, skill: skill }))
)

(define-public (endorse-skill 
  (endorsed principal) 
  (skill (string-ascii 50)) 
  (strength uint) 
  (message (optional (string-ascii 200)))
)
  (let
    ((endorsement-id (+ (var-get last-endorsement-id) u1))
     (holder-count (get-holder-endorsement-count endorsed))
     (current-reputation (get-skill-reputation endorsed skill)))
    
    (asserts! (not (is-eq tx-sender endorsed)) err-self-endorsement)
    (asserts! (not (has-endorsed-skill tx-sender endorsed skill)) err-endorsement-exists)
    (asserts! (> (len skill) u0) (err u104))
    (asserts! (and (>= strength u1) (<= strength u5)) (err u104))
    
    (map-set skill-endorsements
      { endorsement-id: endorsement-id }
      {
        endorser: tx-sender,
        endorsed: endorsed,
        skill: skill,
        strength: strength,
        created-at: stacks-block-height,
        message: message
      }
    )
    
    (map-set endorser-skill-tracking
      { endorser: tx-sender, endorsed: endorsed, skill: skill }
      { endorsement-id: endorsement-id }
    )
    
    (let
      ((new-total (+ (default-to u0 (get total-score current-reputation)) strength))
       (new-count (+ (default-to u0 (get endorsement-count current-reputation)) u1)))
      
      (map-set skill-reputation
        { holder: endorsed, skill: skill }
        {
          total-score: new-total,
          endorsement-count: new-count,
          average-rating: (/ new-total new-count)
        }
      )
    )
    
    (map-set holder-endorsements
      { holder: endorsed, index: holder-count }
      { endorsement-id: endorsement-id }
    )
    
    (map-set holder-endorsement-count
      { holder: endorsed }
      { count: (+ holder-count u1) }
    )
    
    (var-set last-endorsement-id endorsement-id)
    (ok endorsement-id)
  )
)
