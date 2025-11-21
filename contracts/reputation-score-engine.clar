;; Reputation Score Engine Contract
;; Calculates decentralized credit and reliability scores for tenants

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u400))
(define-constant err-score-not-found (err u401))
(define-constant err-invalid-input (err u402))
(define-constant err-insufficient-data (err u403))

;; Scoring weight constants (in basis points, total = 10000)
(define-constant weight-payment-history u4000)  ;; 40%
(define-constant weight-lease-completion u2500) ;; 25%
(define-constant weight-property-care u2000)    ;; 20%
(define-constant weight-rental-duration u1500)  ;; 15%

;; Score ranges
(define-constant max-score u1000)
(define-constant min-score u0)

;; Recency weight decay (more recent = higher weight)
(define-constant recency-decay-factor u80) ;; 80% weight for most recent, decreases for older

;; Data Variables
(define-data-var total-scores-calculated uint u0)

;; Tenant reputation scores
(define-map reputation-scores
  { tenant: principal }
  {
    overall-score: uint,
    payment-score: uint,
    completion-score: uint,
    care-score: uint,
    duration-score: uint,
    total-rentals-scored: uint,
    last-updated: uint,
    calculation-count: uint
  }
)

;; Score history for tracking changes over time
(define-map score-history
  { tenant: principal, calculation-index: uint }
  {
    score: uint,
    calculated-at: uint,
    rentals-included: uint
  }
)

;; Component score details
(define-map component-scores
  { tenant: principal }
  {
    total-on-time-payments: uint,
    total-late-payments: uint,
    completed-leases: uint,
    broken-leases: uint,
    average-property-score: uint,
    average-rental-months: uint
  }
)

;; Read-only functions

(define-read-only (get-reputation-score (tenant principal))
  (map-get? reputation-scores { tenant: tenant })
)

(define-read-only (get-component-scores (tenant principal))
  (map-get? component-scores { tenant: tenant })
)

(define-read-only (get-score-history (tenant principal) (calculation-index uint))
  (map-get? score-history { tenant: tenant, calculation-index: calculation-index })
)

(define-read-only (get-total-scores-calculated)
  (ok (var-get total-scores-calculated))
)

;; Private helper functions

(define-private (calculate-payment-score (on-time uint) (late uint))
  (let
    (
      (total-payments (+ on-time late))
    )
    (if (is-eq total-payments u0)
      u0
      (/ (* on-time max-score) total-payments)
    )
  )
)

(define-private (calculate-completion-score (completed uint) (broken uint))
  (let
    (
      (total-leases (+ completed broken))
    )
    (if (is-eq total-leases u0)
      u0
      (/ (* completed max-score) total-leases)
    )
  )
)

(define-private (calculate-care-score (avg-condition uint))
  ;; avg-condition is 0-10, normalize to 0-1000
  (if (<= avg-condition u10)
    (* avg-condition u100)
    max-score
  )
)

(define-private (calculate-duration-score (avg-months uint))
  ;; Longer tenancies score higher
  ;; 12+ months = max score, scales linearly
  (if (>= avg-months u12)
    max-score
    (/ (* avg-months max-score) u12)
  )
)

;; Public functions

(define-public (calculate-score
    (tenant principal)
    (total-on-time uint)
    (total-late uint)
    (completed-leases uint)
    (broken-leases uint)
    (avg-property-score uint)
    (avg-rental-months uint)
  )
  (let
    (
      (payment-score (calculate-payment-score total-on-time total-late))
      (completion-score (calculate-completion-score completed-leases broken-leases))
      (care-score (calculate-care-score avg-property-score))
      (duration-score (calculate-duration-score avg-rental-months))
      (total-rentals (+ completed-leases broken-leases))
      (current-time stacks-block-height)
      (existing-score (map-get? reputation-scores { tenant: tenant }))
      (calc-count (match existing-score
        score (+ (get calculation-count score) u1)
        u1
      ))
    )
    ;; Validate minimum data
    (asserts! (> total-rentals u0) err-insufficient-data)
    (asserts! (<= avg-property-score u10) err-invalid-input)

    ;; Calculate weighted overall score
    (let
      (
        (weighted-payment (* payment-score weight-payment-history))
        (weighted-completion (* completion-score weight-lease-completion))
        (weighted-care (* care-score weight-property-care))
        (weighted-duration (* duration-score weight-rental-duration))
        (overall-score (/ (+ weighted-payment weighted-completion weighted-care weighted-duration) u10000))
      )

      ;; Store component scores
      (map-set component-scores
        { tenant: tenant }
        {
          total-on-time-payments: total-on-time,
          total-late-payments: total-late,
          completed-leases: completed-leases,
          broken-leases: broken-leases,
          average-property-score: avg-property-score,
          average-rental-months: avg-rental-months
        }
      )

      ;; Store overall reputation score
      (map-set reputation-scores
        { tenant: tenant }
        {
          overall-score: overall-score,
          payment-score: payment-score,
          completion-score: completion-score,
          care-score: care-score,
          duration-score: duration-score,
          total-rentals-scored: total-rentals,
          last-updated: current-time,
          calculation-count: calc-count
        }
      )

      ;; Store in history
      (map-set score-history
        { tenant: tenant, calculation-index: calc-count }
        {
          score: overall-score,
          calculated-at: current-time,
          rentals-included: total-rentals
        }
      )

      (var-set total-scores-calculated (+ (var-get total-scores-calculated) u1))
      (ok overall-score)
    )
  )
)

(define-public (recalculate-score-with-new-rental
    (tenant principal)
    (rental-on-time-payments uint)
    (rental-late-payments uint)
    (rental-completed bool)
    (rental-property-score uint)
    (rental-duration-months uint)
  )
  (let
    (
      (current-components (unwrap! (map-get? component-scores { tenant: tenant }) err-score-not-found))
      (new-on-time (+ (get total-on-time-payments current-components) rental-on-time-payments))
      (new-late (+ (get total-late-payments current-components) rental-late-payments))
      (new-completed (if rental-completed
        (+ (get completed-leases current-components) u1)
        (get completed-leases current-components)
      ))
      (new-broken (if rental-completed
        (get broken-leases current-components)
        (+ (get broken-leases current-components) u1)
      ))
      (total-rentals (+ new-completed new-broken))
      (old-avg-property (* (get average-property-score current-components) (- total-rentals u1)))
      (new-avg-property (/ (+ old-avg-property rental-property-score) total-rentals))
      (old-avg-duration (* (get average-rental-months current-components) (- total-rentals u1)))
      (new-avg-duration (/ (+ old-avg-duration rental-duration-months) total-rentals))
    )
    ;; Validate
    (asserts! (<= rental-property-score u10) err-invalid-input)

    ;; Recalculate with updated data
    (calculate-score
      tenant
      new-on-time
      new-late
      new-completed
      new-broken
      new-avg-property
      new-avg-duration
    )
  )
)

(define-public (get-score-rating (tenant principal))
  (match (map-get? reputation-scores { tenant: tenant })
    score-data
      (let
        ((score (get overall-score score-data)))
        (if (>= score u800)
          (ok "Excellent")
          (if (>= score u600)
            (ok "Good")
            (if (>= score u400)
              (ok "Fair")
              (if (>= score u200)
                (ok "Poor")
                (ok "Very Poor")
              )
            )
          )
        )
      )
    err-score-not-found
  )
)

;; title: reputation-score-engine
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

