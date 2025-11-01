;; title: deadline-reality-checker
;; version: 1.0.0
;; summary: Translates 'easy' into hours and tears
;; description: Records time estimates vs actual delivery times and builds calibration models

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_ALREADY_COMPLETED (err u202))
(define-constant ERR_INVALID_TIME (err u203))
(define-constant ERR_NOT_STARTED (err u204))
(define-constant ERR_ALREADY_STARTED (err u205))

;; Task category constants
(define-constant CATEGORY_FRONTEND u1)
(define-constant CATEGORY_BACKEND u2)
(define-constant CATEGORY_DATABASE u3)
(define-constant CATEGORY_DEVOPS u4)
(define-constant CATEGORY_TESTING u5)
(define-constant CATEGORY_DOCUMENTATION u6)

;; Multiplier precision (100 = 1.00x)
(define-constant MULTIPLIER_PRECISION u100)
(define-constant DEFAULT_MULTIPLIER u150) ;; 1.5x default

;; Data Variables
(define-data-var task-counter uint u0)
(define-data-var total-tasks-completed uint u0)
(define-data-var global-accuracy-score uint u100)

;; Data Maps

;; Store task information
(define-map tasks
  { task-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: uint,
    estimator: principal,
    estimated-hours: uint,
    actual-hours: uint,
    start-block: uint,
    completion-block: uint,
    is-completed: bool,
    is-started: bool
  }
)

;; Track category-specific multipliers
(define-map category-multipliers
  { category: uint }
  {
    total-estimated: uint,
    total-actual: uint,
    task-count: uint,
    avg-multiplier: uint
  }
)

;; Track user estimation accuracy
(define-map user-accuracy
  { user: principal }
  {
    tasks-estimated: uint,
    tasks-completed: uint,
    total-estimated-hours: uint,
    total-actual-hours: uint,
    accuracy-score: uint
  }
)

;; Store historical accuracy data for trend analysis
(define-map estimation-history
  { task-id: uint }
  {
    estimation-quality: uint,
    variance-percentage: uint,
    category: uint,
    recorded-at: uint
  }
)

;; Public Functions

;; Record a new time estimate
(define-public (record-estimate (title (string-ascii 100)) (description (string-ascii 500)) (category uint) (estimated-hours uint))
  (let
    (
      (task-id (+ (var-get task-counter) u1))
    )
    ;; Validate inputs
    (asserts! (> estimated-hours u0) ERR_INVALID_TIME)
    (asserts! (and (>= category CATEGORY_FRONTEND) (<= category CATEGORY_DOCUMENTATION)) ERR_INVALID_TIME)
    
    ;; Create task record
    (map-set tasks
      { task-id: task-id }
      {
        title: title,
        description: description,
        category: category,
        estimator: tx-sender,
        estimated-hours: estimated-hours,
        actual-hours: u0,
        start-block: u0,
        completion-block: u0,
        is-completed: false,
        is-started: false
      }
    )
    
    ;; Update user stats
    (update-user-estimation-stats tx-sender estimated-hours)
    
    ;; Increment counter
    (var-set task-counter task-id)
    
    (ok task-id)
  )
)

;; Mark task as started
(define-public (start-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) ERR_NOT_FOUND))
    )
    ;; Only estimator can start
    (asserts! (is-eq tx-sender (get estimator task)) ERR_UNAUTHORIZED)
    
    ;; Check not already started
    (asserts! (not (get is-started task)) ERR_ALREADY_STARTED)
    
    ;; Update task
    (map-set tasks
      { task-id: task-id }
      (merge task {
        is-started: true,
        start-block: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Record actual completion time
(define-public (record-actual (task-id uint) (actual-hours uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) ERR_NOT_FOUND))
      (estimated-hours (get estimated-hours task))
      (category (get category task))
    )
    ;; Validate
    (asserts! (> actual-hours u0) ERR_INVALID_TIME)
    (asserts! (is-eq tx-sender (get estimator task)) ERR_UNAUTHORIZED)
    (asserts! (not (get is-completed task)) ERR_ALREADY_COMPLETED)
    (asserts! (get is-started task) ERR_NOT_STARTED)
    
    ;; Update task
    (map-set tasks
      { task-id: task-id }
      (merge task {
        actual-hours: actual-hours,
        completion-block: stacks-block-height,
        is-completed: true
      })
    )
    
    ;; Update category multiplier
    (update-category-multiplier category estimated-hours actual-hours)
    
    ;; Update user accuracy
    (update-user-completion-stats tx-sender actual-hours)
    
    ;; Store estimation history
    (store-estimation-quality task-id estimated-hours actual-hours category)
    
    ;; Update global stats
    (var-set total-tasks-completed (+ (var-get total-tasks-completed) u1))
    
    (ok true)
  )
)

;; Calculate reality multiplier for a category
(define-public (calculate-multiplier (category uint))
  (match (map-get? category-multipliers { category: category })
    stats 
      (if (> (get task-count stats) u0)
        (ok (get avg-multiplier stats))
        (ok DEFAULT_MULTIPLIER)
      )
    (ok DEFAULT_MULTIPLIER)
  )
)

;; Get adjusted estimate based on historical data
(define-public (get-adjusted-estimate (category uint) (estimated-hours uint))
  (match (map-get? category-multipliers { category: category })
    stats
      (let
        (
          (multiplier (get avg-multiplier stats))
          (adjusted (/ (* estimated-hours multiplier) MULTIPLIER_PRECISION))
        )
        (ok adjusted)
      )
    (ok (/ (* estimated-hours DEFAULT_MULTIPLIER) MULTIPLIER_PRECISION))
  )
)

;; Read-Only Functions

;; Get task details
(define-read-only (get-task (task-id uint))
  (map-get? tasks { task-id: task-id })
)

;; Get category statistics
(define-read-only (get-category-stats (category uint))
  (map-get? category-multipliers { category: category })
)

;; Get user accuracy data
(define-read-only (get-user-accuracy (user principal))
  (map-get? user-accuracy { user: user })
)

;; Get estimation history
(define-read-only (get-estimation-history (task-id uint))
  (map-get? estimation-history { task-id: task-id })
)

;; Get total task count
(define-read-only (get-task-count)
  (ok (var-get task-counter))
)

;; Get completed task count
(define-read-only (get-completed-count)
  (ok (var-get total-tasks-completed))
)

;; Get global accuracy score
(define-read-only (get-global-accuracy)
  (ok (var-get global-accuracy-score))
)

;; Calculate variance percentage between estimate and actual
(define-read-only (calculate-variance (estimated uint) (actual uint))
  (if (is-eq estimated u0)
    (ok u0)
    (if (>= actual estimated)
      (ok (/ (* (- actual estimated) u100) estimated))
      (ok u0)
    )
  )
)

;; Private Functions

;; Update category multiplier statistics
(define-private (update-category-multiplier (category uint) (estimated uint) (actual uint))
  (let
    (
      (current-stats (default-to
        { total-estimated: u0, total-actual: u0, task-count: u0, avg-multiplier: DEFAULT_MULTIPLIER }
        (map-get? category-multipliers { category: category })
      ))
      (new-total-estimated (+ (get total-estimated current-stats) estimated))
      (new-total-actual (+ (get total-actual current-stats) actual))
      (new-count (+ (get task-count current-stats) u1))
      (new-multiplier (if (> new-total-estimated u0)
        (/ (* new-total-actual MULTIPLIER_PRECISION) new-total-estimated)
        DEFAULT_MULTIPLIER
      ))
    )
    (map-set category-multipliers
      { category: category }
      {
        total-estimated: new-total-estimated,
        total-actual: new-total-actual,
        task-count: new-count,
        avg-multiplier: new-multiplier
      }
    )
  )
)

;; Update user estimation statistics
(define-private (update-user-estimation-stats (user principal) (estimated-hours uint))
  (let
    (
      (current-stats (default-to
        { tasks-estimated: u0, tasks-completed: u0, total-estimated-hours: u0, total-actual-hours: u0, accuracy-score: u100 }
        (map-get? user-accuracy { user: user })
      ))
    )
    (map-set user-accuracy
      { user: user }
      (merge current-stats {
        tasks-estimated: (+ (get tasks-estimated current-stats) u1),
        total-estimated-hours: (+ (get total-estimated-hours current-stats) estimated-hours)
      })
    )
  )
)

;; Update user completion statistics
(define-private (update-user-completion-stats (user principal) (actual-hours uint))
  (let
    (
      (current-stats (unwrap-panic (map-get? user-accuracy { user: user })))
      (new-total-actual (+ (get total-actual-hours current-stats) actual-hours))
      (new-completed (+ (get tasks-completed current-stats) u1))
      (new-accuracy (if (> (get total-estimated-hours current-stats) u0)
        (/ (* (get total-estimated-hours current-stats) u100) new-total-actual)
        u100
      ))
    )
    (map-set user-accuracy
      { user: user }
      (merge current-stats {
        tasks-completed: new-completed,
        total-actual-hours: new-total-actual,
        accuracy-score: new-accuracy
      })
    )
  )
)

;; Store estimation quality for historical analysis
(define-private (store-estimation-quality (task-id uint) (estimated uint) (actual uint) (category uint))
  (let
    (
      (variance (if (> estimated u0)
        (if (>= actual estimated)
          (/ (* (- actual estimated) u100) estimated)
          u0
        )
        u0
      ))
      (quality (if (<= variance u20)
        u90
        (if (<= variance u50)
          u70
          u40
        )
      ))
    )
    (map-set estimation-history
      { task-id: task-id }
      {
        estimation-quality: quality,
        variance-percentage: variance,
        category: category,
        recorded-at: stacks-block-height
      }
    )
  )
)

