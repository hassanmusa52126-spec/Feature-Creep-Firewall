;; title: scope-creep-sentinel
;; version: 1.0.0
;; summary: Flags requirements disguised as suggestions
;; description: Tracks feature requests, complexity scores, and identifies scope creep patterns

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_COMPLEXITY (err u103))
(define-constant ERR_INVALID_STATUS (err u104))

;; Complexity score thresholds
(define-constant COMPLEXITY_LOW u1)
(define-constant COMPLEXITY_MEDIUM u5)
(define-constant COMPLEXITY_HIGH u10)
(define-constant COMPLEXITY_CRITICAL u20)

;; Status constants
(define-constant STATUS_PROPOSED u0)
(define-constant STATUS_APPROVED u1)
(define-constant STATUS_FLAGGED u2)
(define-constant STATUS_REJECTED u3)
(define-constant STATUS_COMPLETED u4)

;; Data Variables
(define-data-var feature-counter uint u0)
(define-data-var creep-threshold uint u15)

;; Data Maps
;; Store feature information
(define-map features
  { feature-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    requester: principal,
    complexity-score: uint,
    status: uint,
    created-at: uint,
    updated-at: uint,
    update-count: uint
  }
)

;; Track feature history for scope creep detection
(define-map feature-history
  { feature-id: uint, version: uint }
  {
    old-complexity: uint,
    new-complexity: uint,
    old-description: (string-ascii 500),
    changed-by: principal,
    changed-at: uint
  }
)

;; Track user statistics
(define-map user-stats
  { user: principal }
  {
    features-requested: uint,
    features-flagged: uint,
    total-complexity: uint
  }
)

;; Public Functions

;; Register a new feature request
(define-public (register-feature (title (string-ascii 100)) (description (string-ascii 500)) (complexity uint))
  (let
    (
      (feature-id (+ (var-get feature-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Validate complexity score
    (asserts! (and (>= complexity COMPLEXITY_LOW) (<= complexity COMPLEXITY_CRITICAL)) ERR_INVALID_COMPLEXITY)
    
    ;; Create feature record
    (map-set features
      { feature-id: feature-id }
      {
        title: title,
        description: description,
        requester: tx-sender,
        complexity-score: complexity,
        status: STATUS_PROPOSED,
        created-at: current-block,
        updated-at: current-block,
        update-count: u0
      }
    )
    
    ;; Update user statistics
    (update-user-stats tx-sender complexity)
    
    ;; Increment counter
    (var-set feature-counter feature-id)
    
    (ok feature-id)
  )
)

;; Update complexity score of an existing feature
(define-public (update-complexity (feature-id uint) (new-complexity uint))
  (let
    (
      (feature (unwrap! (map-get? features { feature-id: feature-id }) ERR_NOT_FOUND))
      (old-complexity (get complexity-score feature))
      (update-count (get update-count feature))
      (current-block stacks-block-height)
    )
    ;; Validate new complexity
    (asserts! (and (>= new-complexity COMPLEXITY_LOW) (<= new-complexity COMPLEXITY_CRITICAL)) ERR_INVALID_COMPLEXITY)
    
    ;; Only requester can update
    (asserts! (is-eq tx-sender (get requester feature)) ERR_UNAUTHORIZED)
    
    ;; Store history
    (map-set feature-history
      { feature-id: feature-id, version: (+ update-count u1) }
      {
        old-complexity: old-complexity,
        new-complexity: new-complexity,
        old-description: (get description feature),
        changed-by: tx-sender,
        changed-at: current-block
      }
    )
    
    ;; Update feature
    (map-set features
      { feature-id: feature-id }
      (merge feature {
        complexity-score: new-complexity,
        updated-at: current-block,
        update-count: (+ update-count u1)
      })
    )
    
    ;; Auto-flag if complexity increased significantly
    (if (>= new-complexity (var-get creep-threshold))
      (flag-creep feature-id)
      (ok true)
    )
  )
)

;; Flag a feature as scope creep
(define-public (flag-creep (feature-id uint))
  (let
    (
      (feature (unwrap! (map-get? features { feature-id: feature-id }) ERR_NOT_FOUND))
    )
    ;; Update status to flagged
    (map-set features
      { feature-id: feature-id }
      (merge feature {
        status: STATUS_FLAGGED,
        updated-at: stacks-block-height
      })
    )
    
    ;; Update user stats
    (increment-flagged-count (get requester feature))
    
    (ok true)
  )
)

;; Approve a feature
(define-public (approve-feature (feature-id uint))
  (update-feature-status feature-id STATUS_APPROVED)
)

;; Reject a feature
(define-public (reject-feature (feature-id uint))
  (update-feature-status feature-id STATUS_REJECTED)
)

;; Mark feature as completed
(define-public (complete-feature (feature-id uint))
  (update-feature-status feature-id STATUS_COMPLETED)
)

;; Read-Only Functions

;; Get feature details
(define-read-only (get-feature (feature-id uint))
  (map-get? features { feature-id: feature-id })
)

;; Get feature history
(define-read-only (get-feature-history (feature-id uint) (version uint))
  (map-get? feature-history { feature-id: feature-id, version: version })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get current feature counter
(define-read-only (get-feature-count)
  (ok (var-get feature-counter))
)

;; Get creep threshold
(define-read-only (get-creep-threshold)
  (ok (var-get creep-threshold))
)

;; Check if feature is flagged
(define-read-only (is-flagged (feature-id uint))
  (match (map-get? features { feature-id: feature-id })
    feature (ok (is-eq (get status feature) STATUS_FLAGGED))
    ERR_NOT_FOUND
  )
)

;; Private Functions

;; Update feature status (internal)
(define-private (update-feature-status (feature-id uint) (new-status uint))
  (let
    (
      (feature (unwrap! (map-get? features { feature-id: feature-id }) ERR_NOT_FOUND))
    )
    ;; Validate status
    (asserts! (<= new-status STATUS_COMPLETED) ERR_INVALID_STATUS)
    
    ;; Update status
    (map-set features
      { feature-id: feature-id }
      (merge feature {
        status: new-status,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (complexity uint))
  (let
    (
      (current-stats (default-to 
        { features-requested: u0, features-flagged: u0, total-complexity: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      {
        features-requested: (+ (get features-requested current-stats) u1),
        features-flagged: (get features-flagged current-stats),
        total-complexity: (+ (get total-complexity current-stats) complexity)
      }
    )
  )
)

;; Increment flagged count for user
(define-private (increment-flagged-count (user principal))
  (let
    (
      (current-stats (default-to 
        { features-requested: u0, features-flagged: u0, total-complexity: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      (merge current-stats {
        features-flagged: (+ (get features-flagged current-stats) u1)
      })
    )
  )
)

