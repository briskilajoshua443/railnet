;; RailNet - Blockchain Rail Freight Platform
;; Multi-state railway cargo management system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-cargo-in-transit (err u107))
(define-constant err-carrier-not-active (err u108))
(define-constant err-route-not-found (err u109))
(define-constant err-invalid-weight (err u110))

;; Cargo status types
(define-constant status-pending u0)
(define-constant status-in-transit u1)
(define-constant status-delivered u2)
(define-constant status-cancelled u3)

;; Data Variables
(define-data-var cargo-id-nonce uint u0)
(define-data-var carrier-id-nonce uint u0)
(define-data-var route-id-nonce uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps

;; Cargo records
(define-map cargos
  uint
  {
    owner: principal,
    carrier-id: uint,
    route-id: uint,
    description: (string-ascii 256),
    weight-kg: uint,
    volume-m3: uint,
    declared-value: uint,
    origin-station: (string-ascii 100),
    destination-station: (string-ascii 100),
    origin-state: (string-ascii 50),
    destination-state: (string-ascii 50),
    current-location: (string-ascii 100),
    status: uint,
    freight-cost: uint,
    payment-status: bool,
    created-at: uint,
    updated-at: uint,
    delivered-at: (optional uint)
  }
)

;; Carrier records
(define-map carriers
  uint
  {
    operator: principal,
    company-name: (string-ascii 200),
    registration-number: (string-ascii 100),
    active: bool,
    total-shipments: uint,
    completed-shipments: uint,
    reputation-score: uint,
    max-capacity-kg: uint,
    current-load-kg: uint,
    registered-at: uint
  }
)

;; Routes
(define-map routes
  uint
  {
    origin-station: (string-ascii 100),
    destination-station: (string-ascii 100),
    origin-state: (string-ascii 50),
    destination-state: (string-ascii 50),
    distance-km: uint,
    base-price-per-kg: uint,
    estimated-days: uint,
    active: bool,
    created-by: principal
  }
)

;; Payment escrow
(define-map payment-escrow
  uint  ;; cargo-id
  {
    amount: uint,
    paid-by: principal,
    released: bool
  }
)

;; Carrier authorization mapping
(define-map authorized-carriers principal bool)

;; Track cargo by owner
(define-map owner-cargos
  { owner: principal, cargo-id: uint }
  bool
)

;; Track carrier shipments
(define-map carrier-shipments
  { carrier-id: uint, cargo-id: uint }
  bool
)

;; Read-only functions

(define-read-only (get-cargo (cargo-id uint))
  (map-get? cargos cargo-id)
)

(define-read-only (get-carrier (carrier-id uint))
  (map-get? carriers carrier-id)
)

(define-read-only (get-route (route-id uint))
  (map-get? routes route-id)
)

(define-read-only (get-payment-escrow (cargo-id uint))
  (map-get? payment-escrow cargo-id)
)

(define-read-only (is-carrier-authorized (carrier principal))
  (default-to false (map-get? authorized-carriers carrier))
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (calculate-freight-cost (route-id uint) (weight-kg uint))
  (let
    (
      (route-data (unwrap! (map-get? routes route-id) err-route-not-found))
      (base-price (get base-price-per-kg route-data))
      (total-cost (* base-price weight-kg))
      (platform-fee (/ (* total-cost (var-get platform-fee-percentage)) u100))
    )
    (ok (+ total-cost platform-fee))
  )
)

(define-read-only (get-cargo-id-nonce)
  (ok (var-get cargo-id-nonce))
)

(define-read-only (get-carrier-id-nonce)
  (ok (var-get carrier-id-nonce))
)

(define-read-only (get-route-id-nonce)
  (ok (var-get route-id-nonce))
)

;; Public functions

;; Register a new carrier
(define-public (register-carrier 
    (company-name (string-ascii 200))
    (registration-number (string-ascii 100))
    (max-capacity-kg uint)
  )
  (let
    (
      (new-carrier-id (+ (var-get carrier-id-nonce) u1))
    )
    (asserts! (> max-capacity-kg u0) err-invalid-amount)
    (map-set carriers new-carrier-id
      {
        operator: tx-sender,
        company-name: company-name,
        registration-number: registration-number,
        active: true,
        total-shipments: u0,
        completed-shipments: u0,
        reputation-score: u100,
        max-capacity-kg: max-capacity-kg,
        current-load-kg: u0,
        registered-at: stacks-block-height
      }
    )
    (var-set carrier-id-nonce new-carrier-id)
    (map-set authorized-carriers tx-sender true)
    (ok new-carrier-id)
  )
)

;; Create a new route
(define-public (create-route
    (origin-station (string-ascii 100))
    (destination-station (string-ascii 100))
    (origin-state (string-ascii 50))
    (destination-state (string-ascii 50))
    (distance-km uint)
    (base-price-per-kg uint)
    (estimated-days uint)
  )
  (let
    (
      (new-route-id (+ (var-get route-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> distance-km u0) (> base-price-per-kg u0)) err-invalid-amount)
    (map-set routes new-route-id
      {
        origin-station: origin-station,
        destination-station: destination-station,
        origin-state: origin-state,
        destination-state: destination-state,
        distance-km: distance-km,
        base-price-per-kg: base-price-per-kg,
        estimated-days: estimated-days,
        active: true,
        created-by: tx-sender
      }
    )
    (var-set route-id-nonce new-route-id)
    (ok new-route-id)
  )
)

;; Register new cargo shipment
(define-public (register-cargo
    (carrier-id uint)
    (route-id uint)
    (description (string-ascii 256))
    (weight-kg uint)
    (volume-m3 uint)
    (declared-value uint)
  )
  (let
    (
      (new-cargo-id (+ (var-get cargo-id-nonce) u1))
      (carrier-data (unwrap! (map-get? carriers carrier-id) err-not-found))
      (route-data (unwrap! (map-get? routes route-id) err-route-not-found))
      (freight-cost (unwrap! (calculate-freight-cost route-id weight-kg) err-invalid-amount))
    )
    (asserts! (get active carrier-data) err-carrier-not-active)
    (asserts! (get active route-data) err-route-not-found)
    (asserts! (> weight-kg u0) err-invalid-weight)
    (asserts! (<= (+ (get current-load-kg carrier-data) weight-kg) 
                   (get max-capacity-kg carrier-data)) 
              err-invalid-amount)
    
    (map-set cargos new-cargo-id
      {
        owner: tx-sender,
        carrier-id: carrier-id,
        route-id: route-id,
        description: description,
        weight-kg: weight-kg,
        volume-m3: volume-m3,
        declared-value: declared-value,
        origin-station: (get origin-station route-data),
        destination-station: (get destination-station route-data),
        origin-state: (get origin-state route-data),
        destination-state: (get destination-state route-data),
        current-location: (get origin-station route-data),
        status: status-pending,
        freight-cost: freight-cost,
        payment-status: false,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        delivered-at: none
      }
    )
    
    (map-set owner-cargos { owner: tx-sender, cargo-id: new-cargo-id } true)
    (map-set carrier-shipments { carrier-id: carrier-id, cargo-id: new-cargo-id } true)
    (var-set cargo-id-nonce new-cargo-id)
    (ok new-cargo-id)
  )
)

;; Process payment for cargo
(define-public (pay-for-cargo (cargo-id uint))
  (let
    (
      (cargo-data (unwrap! (map-get? cargos cargo-id) err-not-found))
      (freight-cost (get freight-cost cargo-data))
    )
    (asserts! (is-eq tx-sender (get owner cargo-data)) err-unauthorized)
    (asserts! (not (get payment-status cargo-data)) err-already-exists)
    (asserts! (> freight-cost u0) err-invalid-amount)
    
    ;; Transfer payment to contract (escrow)
    (try! (stx-transfer? freight-cost tx-sender (as-contract tx-sender)))
    
    ;; Update payment escrow
    (map-set payment-escrow cargo-id
      {
        amount: freight-cost,
        paid-by: tx-sender,
        released: false
      }
    )
    
    ;; Update cargo payment status
    (map-set cargos cargo-id
      (merge cargo-data { payment-status: true, updated-at: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Update cargo status
(define-public (update-cargo-status 
    (cargo-id uint)
    (new-status uint)
    (current-location (string-ascii 100))
  )
  (let
    (
      (cargo-data (unwrap! (map-get? cargos cargo-id) err-not-found))
      (carrier-data (unwrap! (map-get? carriers (get carrier-id cargo-data)) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get operator carrier-data))
                  (is-eq tx-sender contract-owner))
              err-unauthorized)
    (asserts! (<= new-status status-cancelled) err-invalid-status)
    
    (if (is-eq new-status status-delivered)
      (begin
        (map-set cargos cargo-id
          (merge cargo-data {
            status: new-status,
            current-location: current-location,
            updated-at: stacks-block-height,
            delivered-at: (some stacks-block-height)
          })
        )
        ;; Release payment to carrier
        (try! (release-payment cargo-id))
      )
      (map-set cargos cargo-id
        (merge cargo-data {
          status: new-status,
          current-location: current-location,
          updated-at: stacks-block-height
        })
      )
    )
    (ok true)
  )
)

;; Release payment from escrow
(define-private (release-payment (cargo-id uint))
  (let
    (
      (cargo-data (unwrap! (map-get? cargos cargo-id) err-not-found))
      (carrier-data (unwrap! (map-get? carriers (get carrier-id cargo-data)) err-not-found))
      (escrow-data (unwrap! (map-get? payment-escrow cargo-id) err-not-found))
      (amount (get amount escrow-data))
      (platform-fee (/ (* amount (var-get platform-fee-percentage)) u100))
      (carrier-payment (- amount platform-fee))
    )
    (asserts! (not (get released escrow-data)) err-already-exists)
    (asserts! (is-eq (get status cargo-data) status-delivered) err-invalid-status)
    
    ;; Transfer payment to carrier
    (try! (as-contract (stx-transfer? carrier-payment tx-sender (get operator carrier-data))))
    
    ;; Transfer platform fee to contract owner
    (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
    
    ;; Update escrow status
    (map-set payment-escrow cargo-id
      (merge escrow-data { released: true })
    )
    
    ;; Update carrier statistics
    (map-set carriers (get carrier-id cargo-data)
      (merge carrier-data {
        completed-shipments: (+ (get completed-shipments carrier-data) u1),
        current-load-kg: (- (get current-load-kg carrier-data) (get weight-kg cargo-data))
      })
    )
    
    (ok true)
  )
)

;; Start cargo transit
(define-public (start-cargo-transit (cargo-id uint))
  (let
    (
      (cargo-data (unwrap! (map-get? cargos cargo-id) err-not-found))
      (carrier-data (unwrap! (map-get? carriers (get carrier-id cargo-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get operator carrier-data)) err-unauthorized)
    (asserts! (is-eq (get status cargo-data) status-pending) err-invalid-status)
    (asserts! (get payment-status cargo-data) err-insufficient-payment)
    
    ;; Update cargo status
    (map-set cargos cargo-id
      (merge cargo-data {
        status: status-in-transit,
        updated-at: stacks-block-height
      })
    )
    
    ;; Update carrier load
    (map-set carriers (get carrier-id cargo-data)
      (merge carrier-data {
        current-load-kg: (+ (get current-load-kg carrier-data) (get weight-kg cargo-data)),
        total-shipments: (+ (get total-shipments carrier-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Cancel cargo shipment
(define-public (cancel-cargo (cargo-id uint))
  (let
    (
      (cargo-data (unwrap! (map-get? cargos cargo-id) err-not-found))
      (escrow-data (map-get? payment-escrow cargo-id))
    )
    (asserts! (is-eq tx-sender (get owner cargo-data)) err-unauthorized)
    (asserts! (is-eq (get status cargo-data) status-pending) err-cargo-in-transit)
    
    ;; Refund payment if already paid
    (match escrow-data
      escrow
      (if (not (get released escrow))
        (begin
          (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get paid-by escrow))))
          (map-set payment-escrow cargo-id
            (merge escrow { released: true })
          )
        )
        true
      )
      true
    )
    
    ;; Update cargo status
    (map-set cargos cargo-id
      (merge cargo-data {
        status: status-cancelled,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Update carrier status
(define-public (update-carrier-status (carrier-id uint) (active bool))
  (let
    (
      (carrier-data (unwrap! (map-get? carriers carrier-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get operator carrier-data))
                  (is-eq tx-sender contract-owner))
              err-unauthorized)
    
    (map-set carriers carrier-id
      (merge carrier-data { active: active })
    )
    (ok true)
  )
)

;; Update carrier reputation
(define-public (update-carrier-reputation (carrier-id uint) (new-score uint))
  (let
    (
      (carrier-data (unwrap! (map-get? carriers carrier-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-amount)
    
    (map-set carriers carrier-id
      (merge carrier-data { reputation-score: new-score })
    )
    (ok true)
  )
)

;; Update route status
(define-public (update-route-status (route-id uint) (active bool))
  (let
    (
      (route-data (unwrap! (map-get? routes route-id) err-route-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set routes route-id
      (merge route-data { active: active })
    )
    (ok true)
  )
)

;; Update platform fee
(define-public (set-platform-fee-percentage (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Emergency functions

;; Emergency pause route
(define-public (emergency-pause-route (route-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (update-route-status route-id false)
  )
)

;; Emergency pause carrier
(define-public (emergency-pause-carrier (carrier-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (update-carrier-status carrier-id false)
  )
)

;; title: railnet-freight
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

