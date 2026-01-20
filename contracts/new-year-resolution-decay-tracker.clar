;; title: new-year-resolution-decay-tracker
;; version: 1.0.0
;; summary: Tracks gym membership usage with exponential decay prediction
;; description: Predicts the exact date users will abandon their New Year's gym resolutions

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INVALID-DATE (err u104))
(define-constant ERR-NO-VISITS (err u105))
(define-constant ERR-CALCULATION-ERROR (err u106))

;; Base decay rate (percentage per week)
(define-constant BASE-DECAY-RATE u10)
(define-constant WEEKS-IN-YEAR u52)
(define-constant DAYS-IN-WEEK u7)
(define-constant MOTIVATION-THRESHOLD u50)

;; Data Variables
(define-data-var total-resolutions uint u0)
(define-data-var total-visits uint u0)
(define-data-var global-abandonment-rate uint u0)

;; Data Maps
(define-map resolutions
  principal
  {
    start-date: uint,
    membership-cost: uint,
    total-visits: uint,
    last-visit-date: uint,
    active: bool,
    weekly-goal: uint,
    motivation-score: uint
  }
)

(define-map visit-history
  { user: principal, visit-number: uint }
  {
    visit-date: uint,
    week-number: uint,
    days-since-last: uint
  }
)

(define-map weekly-stats
  { user: principal, week: uint }
  {
    visits-count: uint,
    decay-coefficient: uint,
    motivation-level: uint
  }
)

(define-map predictions
  principal
  {
    predicted-abandonment-date: uint,
    current-decay-rate: uint,
    confidence-level: uint,
    cost-per-visit: uint
  }
)

;; Public Functions

;; Initialize a new resolution tracking
(define-public (initialize-resolution (membership-cost uint) (weekly-goal uint))
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
    )
    (asserts! (> membership-cost u0) ERR-INVALID-AMOUNT)
    (asserts! (> weekly-goal u0) ERR-INVALID-AMOUNT)
    (asserts! (is-none (map-get? resolutions user)) ERR-ALREADY-EXISTS)
    
    (map-set resolutions user {
      start-date: current-time,
      membership-cost: membership-cost,
      total-visits: u0,
      last-visit-date: current-time,
      active: true,
      weekly-goal: weekly-goal,
      motivation-score: u100
    })
    
    (var-set total-resolutions (+ (var-get total-resolutions) u1))
    (ok true)
  )
)

;; Log a gym visit
(define-public (log-visit)
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (resolution (unwrap! (map-get? resolutions user) ERR-NOT-FOUND))
      (visit-count (+ (get total-visits resolution) u1))
      (days-since-last (- current-time (get last-visit-date resolution)))
      (current-week (/ (- current-time (get start-date resolution)) DAYS-IN-WEEK))
    )
    (asserts! (get active resolution) ERR-NOT-AUTHORIZED)
    
    ;; Update resolution data
    (map-set resolutions user (merge resolution {
      total-visits: visit-count,
      last-visit-date: current-time
    }))
    
    ;; Record visit history
    (map-set visit-history { user: user, visit-number: visit-count } {
      visit-date: current-time,
      week-number: current-week,
      days-since-last: days-since-last
    })
    
    ;; Update weekly stats
    (update-weekly-stats user current-week)
    
    ;; Update global counter
    (var-set total-visits (+ (var-get total-visits) u1))
    
    ;; Recalculate predictions
    (try! (calculate-decay-prediction user))
    
    (ok visit-count)
  )
)

;; Update motivation score based on consistency
(define-public (update-motivation (user principal))
  (let
    (
      (resolution (unwrap! (map-get? resolutions user) ERR-NOT-FOUND))
      (current-week (/ (- stacks-block-height (get start-date resolution)) DAYS-IN-WEEK))
      (weekly-data (default-to { visits-count: u0, decay-coefficient: u100, motivation-level: u0 }
                                 (map-get? weekly-stats { user: user, week: current-week })))
      (visits-this-week (get visits-count weekly-data))
      (goal (get weekly-goal resolution))
      (new-motivation (if (>= visits-this-week goal)
                          (min-uint u100 (+ (get motivation-score resolution) u10))
                          (if (> (get motivation-score resolution) u10)
                              (- (get motivation-score resolution) u10)
                              u0)))
    )
    (map-set resolutions user (merge resolution { motivation-score: new-motivation }))
    (ok new-motivation)
  )
)

;; Deactivate resolution (user gave up)
(define-public (abandon-resolution)
  (let
    (
      (user tx-sender)
      (resolution (unwrap! (map-get? resolutions user) ERR-NOT-FOUND))
    )
    (asserts! (get active resolution) ERR-NOT-AUTHORIZED)
    (map-set resolutions user (merge resolution { active: false }))
    (ok true)
  )
)

;; Private Functions

;; Helper function to calculate minimum of two values
(define-private (min-uint (a uint) (b uint))
  (if (<= a b) a b)
)

;; Update weekly statistics
(define-private (update-weekly-stats (user principal) (week uint))
  (let
    (
      (current-stats (default-to { visits-count: u0, decay-coefficient: u100, motivation-level: u100 }
                                   (map-get? weekly-stats { user: user, week: week })))
      (new-visits (+ (get visits-count current-stats) u1))
    )
    (map-set weekly-stats { user: user, week: week } (merge current-stats {
      visits-count: new-visits
    }))
    true
  )
)

;; Calculate decay prediction
(define-private (calculate-decay-prediction (user principal))
  (let
    (
      (resolution (unwrap! (map-get? resolutions user) ERR-NOT-FOUND))
      (user-visits (get total-visits resolution))
      (start-date (get start-date resolution))
      (current-time stacks-block-height)
      (days-elapsed (- current-time start-date))
      (weeks-elapsed (/ days-elapsed DAYS-IN-WEEK))
      (membership-cost (get membership-cost resolution))
    )
    (asserts! (> user-visits u0) ERR-NO-VISITS)
    (asserts! (> weeks-elapsed u0) ERR-CALCULATION-ERROR)
    
    (let
      (
        (visits-per-week (/ user-visits weeks-elapsed))
        (decay-rate (if (<= visits-per-week u1)
                        (+ BASE-DECAY-RATE u20)
                        BASE-DECAY-RATE))
        (weeks-until-abandonment (/ u100 decay-rate))
        (predicted-date (+ current-time (* weeks-until-abandonment DAYS-IN-WEEK)))
        (cost-per-visit (if (> user-visits u0)
                           (/ membership-cost user-visits)
                           u0))
        (confidence (min-uint u100 (* weeks-elapsed u5)))
      )
      (map-set predictions user {
        predicted-abandonment-date: predicted-date,
        current-decay-rate: decay-rate,
        confidence-level: confidence,
        cost-per-visit: cost-per-visit
      })
      (ok true)
    )
  )
)

;; Read-Only Functions

;; Get resolution data
(define-read-only (get-resolution (user principal))
  (ok (map-get? resolutions user))
)

;; Get prediction data
(define-read-only (get-prediction (user principal))
  (ok (map-get? predictions user))
)

;; Get visit history entry
(define-read-only (get-visit (user principal) (visit-number uint))
  (ok (map-get? visit-history { user: user, visit-number: visit-number }))
)

;; Get weekly stats
(define-read-only (get-weekly-stats (user principal) (week uint))
  (ok (map-get? weekly-stats { user: user, week: week }))
)

;; Calculate current cost per visit
(define-read-only (calculate-cost-per-visit (user principal))
  (let
    (
      (resolution (unwrap! (map-get? resolutions user) ERR-NOT-FOUND))
      (user-visits (get total-visits resolution))
      (membership-cost (get membership-cost resolution))
    )
    (if (> user-visits u0)
        (ok (/ membership-cost user-visits))
        (ok membership-cost))
  )
)

;; Get total active resolutions
(define-read-only (get-total-resolutions)
  (ok (var-get total-resolutions))
)

;; Get total visits globally
(define-read-only (get-total-visits)
  (ok (var-get total-visits))
)

;; Check if user is likely to abandon soon
(define-read-only (is-abandonment-imminent (user principal))
  (let
    (
      (resolution (unwrap! (map-get? resolutions user) ERR-NOT-FOUND))
      (motivation (get motivation-score resolution))
    )
    (ok (< motivation MOTIVATION-THRESHOLD))
  )
)

