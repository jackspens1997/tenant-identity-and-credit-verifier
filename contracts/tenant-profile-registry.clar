;; Tenant Profile Registry Contract
;; Stores tenant rental history and verification status for decentralized identity management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u300))
(define-constant err-profile-exists (err u301))
(define-constant err-profile-not-found (err u302))
(define-constant err-invalid-data (err u303))
(define-constant err-not-profile-owner (err u304))
(define-constant err-rental-not-found (err u305))
(define-constant err-access-denied (err u306))
(define-constant err-access-expired (err u307))
(define-constant err-not-landlord (err u308))

;; Profile verification status
(define-constant status-unverified u0)
(define-constant status-pending u1)
(define-constant status-verified u2)
(define-constant status-suspended u3)

;; Data Variables
(define-data-var total-profiles uint u0)
(define-data-var total-rentals uint u0)

;; Tenant profile structure
(define-map tenant-profiles
  { tenant: principal }
  {
    profile-id: uint,
    full-name: (string-ascii 100),
    email-hash: (buff 32),
    phone-hash: (buff 32),
    verification-status: uint,
    created-at: uint,
    updated-at: uint,
    total-rentals: uint
  }
)

;; Rental history entries
(define-map rental-history
  { rental-id: uint }
  {
    tenant: principal,
    landlord: principal,
    property-address-hash: (buff 32),
    lease-start: uint,
    lease-end: uint,
    monthly-rent: uint,
    deposit-amount: uint,
    on-time-payments: uint,
    late-payments: uint,
    completed-successfully: bool,
    landlord-rating: uint,
    property-condition-score: uint,
    added-at: uint
  }
)

;; Tenant rental index
(define-map tenant-rentals
  { tenant: principal, index: uint }
  { rental-id: uint }
)

;; Access control for viewing profiles
(define-map profile-access
  { tenant: principal, accessor: principal }
  {
    granted: bool,
    expires-at: uint,
    granted-at: uint
  }
)

;; Landlord verification
(define-map verified-landlords
  { landlord: principal }
  { verified: bool, verified-at: uint }
)

;; Read-only functions

(define-read-only (get-profile (tenant principal))
  (map-get? tenant-profiles { tenant: tenant })
)

(define-read-only (get-rental (rental-id uint))
  (map-get? rental-history { rental-id: rental-id })
)

(define-read-only (get-total-profiles)
  (ok (var-get total-profiles))
)

(define-read-only (get-total-rentals)
  (ok (var-get total-rentals))
)

(define-read-only (has-profile-access (tenant principal) (accessor principal))
  (match (map-get? profile-access { tenant: tenant, accessor: accessor })
    access-info
      (and
        (get granted access-info)
        (>= (get expires-at access-info) stacks-block-height)
      )
    false
  )
)

(define-read-only (is-verified-landlord (landlord principal))
  (match (map-get? verified-landlords { landlord: landlord })
    info (get verified info)
    false
  )
)

(define-read-only (get-tenant-rental-by-index (tenant principal) (index uint))
  (map-get? tenant-rentals { tenant: tenant, index: index })
)

;; Public functions

(define-public (create-profile
    (full-name (string-ascii 100))
    (email-hash (buff 32))
    (phone-hash (buff 32))
  )
  (let
    (
      (tenant tx-sender)
      (profile-id (+ (var-get total-profiles) u1))
      (current-time stacks-block-height)
    )
    ;; Check if profile already exists
    (asserts! (is-none (map-get? tenant-profiles { tenant: tenant })) err-profile-exists)

    ;; Validate input
    (asserts! (> (len full-name) u0) err-invalid-data)

    ;; Create profile
    (map-set tenant-profiles
      { tenant: tenant }
      {
        profile-id: profile-id,
        full-name: full-name,
        email-hash: email-hash,
        phone-hash: phone-hash,
        verification-status: status-unverified,
        created-at: current-time,
        updated-at: current-time,
        total-rentals: u0
      }
    )

    (var-set total-profiles profile-id)
    (ok profile-id)
  )
)

(define-public (update-profile
    (full-name (string-ascii 100))
    (email-hash (buff 32))
    (phone-hash (buff 32))
  )
  (let
    (
      (tenant tx-sender)
      (profile (unwrap! (map-get? tenant-profiles { tenant: tenant }) err-profile-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (> (len full-name) u0) err-invalid-data)

    (map-set tenant-profiles
      { tenant: tenant }
      (merge profile {
        full-name: full-name,
        email-hash: email-hash,
        phone-hash: phone-hash,
        updated-at: current-time
      })
    )
    (ok true)
  )
)

(define-public (add-rental-history
    (tenant principal)
    (property-address-hash (buff 32))
    (lease-start uint)
    (lease-end uint)
    (monthly-rent uint)
    (deposit-amount uint)
    (on-time-payments uint)
    (late-payments uint)
    (completed-successfully bool)
    (landlord-rating uint)
    (property-condition-score uint)
  )
  (let
    (
      (landlord tx-sender)
      (rental-id (+ (var-get total-rentals) u1))
      (profile (unwrap! (map-get? tenant-profiles { tenant: tenant }) err-profile-not-found))
      (current-time stacks-block-height)
      (tenant-rental-count (get total-rentals profile))
    )
    ;; Validate landlord
    (asserts! (is-verified-landlord landlord) err-not-landlord)

    ;; Validate data
    (asserts! (< lease-start lease-end) err-invalid-data)
    (asserts! (> monthly-rent u0) err-invalid-data)
    (asserts! (<= landlord-rating u10) err-invalid-data)
    (asserts! (<= property-condition-score u10) err-invalid-data)

    ;; Create rental record
    (map-set rental-history
      { rental-id: rental-id }
      {
        tenant: tenant,
        landlord: landlord,
        property-address-hash: property-address-hash,
        lease-start: lease-start,
        lease-end: lease-end,
        monthly-rent: monthly-rent,
        deposit-amount: deposit-amount,
        on-time-payments: on-time-payments,
        late-payments: late-payments,
        completed-successfully: completed-successfully,
        landlord-rating: landlord-rating,
        property-condition-score: property-condition-score,
        added-at: current-time
      }
    )

    ;; Index rental for tenant
    (map-set tenant-rentals
      { tenant: tenant, index: tenant-rental-count }
      { rental-id: rental-id }
    )

    ;; Update profile
    (map-set tenant-profiles
      { tenant: tenant }
      (merge profile {
        total-rentals: (+ tenant-rental-count u1),
        updated-at: current-time
      })
    )

    (var-set total-rentals rental-id)
    (ok rental-id)
  )
)

(define-public (grant-profile-access (accessor principal) (duration uint))
  (let
    (
      (tenant tx-sender)
      (current-time stacks-block-height)
      (expires-at (+ current-time duration))
    )
    ;; Verify profile exists
    (asserts! (is-some (map-get? tenant-profiles { tenant: tenant })) err-profile-not-found)

    (map-set profile-access
      { tenant: tenant, accessor: accessor }
      {
        granted: true,
        expires-at: expires-at,
        granted-at: current-time
      }
    )
    (ok true)
  )
)

(define-public (revoke-profile-access (accessor principal))
  (let
    (
      (tenant tx-sender)
    )
    (map-set profile-access
      { tenant: tenant, accessor: accessor }
      {
        granted: false,
        expires-at: u0,
        granted-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (verify-landlord (landlord principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (map-set verified-landlords
      { landlord: landlord }
      { verified: true, verified-at: stacks-block-height }
    )
    (ok true)
  )
)

;; title: tenant-profile-registry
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

