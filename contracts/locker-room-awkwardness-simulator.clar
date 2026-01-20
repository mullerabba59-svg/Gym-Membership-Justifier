;; title: locker-room-awkwardness-simulator
;; version: 1.0.0
;; summary: Generates realistic scenarios to justify gym avoidance
;; description: Simulates social barriers and awkward situations that prevent gym attendance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ALREADY-EXISTS (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-INVALID-PARAMS (err u203))
(define-constant ERR-SIMULATION-FAILED (err u204))
(define-constant ERR-NO-SCENARIOS (err u205))

;; Scenario type constants
(define-constant SCENARIO-CROWDED u1)
(define-constant SCENARIO-EQUIPMENT-WAIT u2)
(define-constant SCENARIO-SOCIAL-ANXIETY u3)
(define-constant SCENARIO-WEATHER u4)
(define-constant SCENARIO-FATIGUE u5)
(define-constant SCENARIO-TIME-CONFLICT u6)

;; Thresholds
(define-constant HIGH-AWKWARDNESS-THRESHOLD u70)
(define-constant RECOMMENDATION-THRESHOLD u60)
(define-constant MAX-SCENARIOS u100)

;; Data Variables
(define-data-var total-profiles uint u0)
(define-data-var total-simulations uint u0)
(define-data-var global-stay-home-rate uint u0)

;; Data Maps
(define-map user-profiles
  principal
  {
    social-anxiety-level: uint,
    crowd-tolerance: uint,
    weather-sensitivity: uint,
    equipment-patience: uint,
    active: bool,
    total-simulations: uint,
    stayed-home-count: uint
  }
)

(define-map scenarios
  { user: principal, scenario-id: uint }
  {
    scenario-type: uint,
    awkwardness-score: uint,
    likelihood: uint,
    description: (string-ascii 100),
    recommendation: (string-ascii 50)
  }
)

(define-map simulation-results
  { user: principal, simulation-number: uint }
  {
    timestamp: uint,
    total-awkwardness: uint,
    decision: bool,
    scenarios-evaluated: uint,
    confidence-level: uint
  }
)

(define-map barrier-scores
  principal
  {
    crowding-barrier: uint,
    social-barrier: uint,
    practical-barrier: uint,
    combined-score: uint,
    last-updated: uint
  }
)

(define-map decision-history
  { user: principal, decision-number: uint }
  {
    went-to-gym: bool,
    justification-strength: uint,
    regret-level: uint,
    timestamp: uint
  }
)

;; Public Functions

;; Initialize user profile
(define-public (initialize-profile (social-anxiety uint) (crowd-tolerance uint) (weather-sensitivity uint) (equipment-patience uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (and (<= social-anxiety u100) (<= crowd-tolerance u100) 
                   (<= weather-sensitivity u100) (<= equipment-patience u100)) ERR-INVALID-PARAMS)
    (asserts! (is-none (map-get? user-profiles user)) ERR-ALREADY-EXISTS)
    
    (map-set user-profiles user {
      social-anxiety-level: social-anxiety,
      crowd-tolerance: crowd-tolerance,
      weather-sensitivity: weather-sensitivity,
      equipment-patience: equipment-patience,
      active: true,
      total-simulations: u0,
      stayed-home-count: u0
    })
    
    (var-set total-profiles (+ (var-get total-profiles) u1))
    (ok true)
  )
)

;; Generate a new scenario
(define-public (generate-scenario (scenario-type uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) ERR-NOT-FOUND))
      (scenario-id (+ (get total-simulations profile) u1))
    )
    (asserts! (get active profile) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= scenario-type u1) (<= scenario-type u6)) ERR-INVALID-PARAMS)
    
    (let
      (
        (awkwardness (calculate-awkwardness-score user scenario-type))
        (likelihood (calculate-scenario-likelihood user scenario-type))
        (description (get-scenario-description scenario-type))
        (recommendation (get-recommendation awkwardness))
      )
      (map-set scenarios { user: user, scenario-id: scenario-id } {
        scenario-type: scenario-type,
        awkwardness-score: awkwardness,
        likelihood: likelihood,
        description: description,
        recommendation: recommendation
      })
      
      (ok scenario-id)
    )
  )
)

;; Run full simulation
(define-public (run-simulation)
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) ERR-NOT-FOUND))
      (sim-number (+ (get total-simulations profile) u1))
    )
    (asserts! (get active profile) ERR-NOT-AUTHORIZED)
    
    ;; Calculate all barrier types
    (let
      (
        (crowding (calculate-crowding-barrier user))
        (social (calculate-social-barrier user))
        (practical (calculate-practical-barrier user))
        (combined (/ (+ (+ crowding social) practical) u3))
        (decision (< combined RECOMMENDATION-THRESHOLD))
        (confidence (min-uint u100 (* sim-number u2)))
      )
      ;; Update barrier scores
      (map-set barrier-scores user {
        crowding-barrier: crowding,
        social-barrier: social,
        practical-barrier: practical,
        combined-score: combined,
        last-updated: stacks-block-height
      })
      
      ;; Record simulation result
      (map-set simulation-results { user: user, simulation-number: sim-number } {
        timestamp: stacks-block-height,
        total-awkwardness: combined,
        decision: decision,
        scenarios-evaluated: u6,
        confidence-level: confidence
      })
      
      ;; Update profile
      (map-set user-profiles user (merge profile {
        total-simulations: sim-number,
        stayed-home-count: (if decision 
                              (get stayed-home-count profile)
                              (+ (get stayed-home-count profile) u1))
      }))
      
      (var-set total-simulations (+ (var-get total-simulations) u1))
      (ok decision)
    )
  )
)

;; Record actual decision made
(define-public (record-decision (went-to-gym bool) (justification-strength uint) (regret-level uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) ERR-NOT-FOUND))
      (decision-num (+ (get total-simulations profile) u1))
    )
    (asserts! (<= justification-strength u100) ERR-INVALID-PARAMS)
    (asserts! (<= regret-level u100) ERR-INVALID-PARAMS)
    
    (map-set decision-history { user: user, decision-number: decision-num } {
      went-to-gym: went-to-gym,
      justification-strength: justification-strength,
      regret-level: regret-level,
      timestamp: stacks-block-height
    })
    
    (ok true)
  )
)

;; Update profile parameters
(define-public (update-profile (social-anxiety uint) (crowd-tolerance uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) ERR-NOT-FOUND))
    )
    (asserts! (and (<= social-anxiety u100) (<= crowd-tolerance u100)) ERR-INVALID-PARAMS)
    
    (map-set user-profiles user (merge profile {
      social-anxiety-level: social-anxiety,
      crowd-tolerance: crowd-tolerance
    }))
    
    (ok true)
  )
)

;; Private Functions

;; Helper function to calculate minimum of two values
(define-private (min-uint (a uint) (b uint))
  (if (<= a b) a b)
)

;; Calculate awkwardness score for scenario type
(define-private (calculate-awkwardness-score (user principal) (scenario-type uint))
  (let
    (
      (profile (unwrap-panic (map-get? user-profiles user)))
    )
    (if (is-eq scenario-type SCENARIO-CROWDED)
        (- u100 (get crowd-tolerance profile))
        (if (is-eq scenario-type SCENARIO-SOCIAL-ANXIETY)
            (get social-anxiety-level profile)
            (if (is-eq scenario-type SCENARIO-WEATHER)
                (get weather-sensitivity profile)
                (if (is-eq scenario-type SCENARIO-EQUIPMENT-WAIT)
                    (- u100 (get equipment-patience profile))
                    u50))))
  )
)

;; Calculate scenario likelihood
(define-private (calculate-scenario-likelihood (user principal) (scenario-type uint))
  (if (is-eq scenario-type SCENARIO-CROWDED)
      u80
      (if (is-eq scenario-type SCENARIO-SOCIAL-ANXIETY)
          u70
          (if (is-eq scenario-type SCENARIO-EQUIPMENT-WAIT)
              u60
              (if (is-eq scenario-type SCENARIO-WEATHER)
                  u40
                  u50))))
)

;; Get scenario description
(define-private (get-scenario-description (scenario-type uint))
  (if (is-eq scenario-type SCENARIO-CROWDED)
      "Gym is packed, all equipment taken"
      (if (is-eq scenario-type SCENARIO-SOCIAL-ANXIETY)
          "Everyone seems to be staring and judging"
          (if (is-eq scenario-type SCENARIO-EQUIPMENT-WAIT)
              "45-minute wait for squat rack"
              (if (is-eq scenario-type SCENARIO-WEATHER)
                  "It's raining and cold outside"
                  "Just feeling tired today"))))
)

;; Get recommendation based on awkwardness
(define-private (get-recommendation (awkwardness uint))
  (if (> awkwardness HIGH-AWKWARDNESS-THRESHOLD)
      "Stay home, valid excuse"
      (if (> awkwardness RECOMMENDATION-THRESHOLD)
          "Maybe go, but understandable if not"
          "You should probably go"))
)

;; Calculate crowding barrier
(define-private (calculate-crowding-barrier (user principal))
  (let
    (
      (profile (unwrap-panic (map-get? user-profiles user)))
      (tolerance (get crowd-tolerance profile))
    )
    (- u100 tolerance)
  )
)

;; Calculate social barrier
(define-private (calculate-social-barrier (user principal))
  (let
    (
      (profile (unwrap-panic (map-get? user-profiles user)))
      (anxiety (get social-anxiety-level profile))
    )
    anxiety
  )
)

;; Calculate practical barrier
(define-private (calculate-practical-barrier (user principal))
  (let
    (
      (profile (unwrap-panic (map-get? user-profiles user)))
      (weather (get weather-sensitivity profile))
      (patience (get equipment-patience profile))
    )
    (/ (+ weather (- u100 patience)) u2)
  )
)

;; Read-Only Functions

;; Get user profile
(define-read-only (get-profile (user principal))
  (ok (map-get? user-profiles user))
)

;; Get scenario details
(define-read-only (get-scenario (user principal) (scenario-id uint))
  (ok (map-get? scenarios { user: user, scenario-id: scenario-id }))
)

;; Get simulation result
(define-read-only (get-simulation-result (user principal) (sim-number uint))
  (ok (map-get? simulation-results { user: user, simulation-number: sim-number }))
)

;; Get barrier scores
(define-read-only (get-barrier-scores (user principal))
  (ok (map-get? barrier-scores user))
)

;; Get decision from history
(define-read-only (get-decision (user principal) (decision-number uint))
  (ok (map-get? decision-history { user: user, decision-number: decision-number }))
)

;; Check if user should stay home
(define-read-only (should-stay-home (user principal))
  (let
    (
      (barriers (map-get? barrier-scores user))
    )
    (match barriers
      barrier-data (ok (>= (get combined-score barrier-data) RECOMMENDATION-THRESHOLD))
      (ok false)
    )
  )
)

;; Get total profiles
(define-read-only (get-total-profiles)
  (ok (var-get total-profiles))
)

;; Get total simulations
(define-read-only (get-total-simulations)
  (ok (var-get total-simulations))
)

;; Calculate stay-home percentage
(define-read-only (get-stay-home-rate (user principal))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) ERR-NOT-FOUND))
      (total-sims (get total-simulations profile))
      (stayed-home (get stayed-home-count profile))
    )
    (if (> total-sims u0)
        (ok (/ (* stayed-home u100) total-sims))
        (ok u0))
  )
)

