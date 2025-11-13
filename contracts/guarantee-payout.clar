;; Guarantee Payout Contract
;; Automated performance-based payments for IAQ compliance and attendance improvements
;; Implements multi-tier reward structures and escrow mechanisms

(define-read-only (get-block-height)
  stacks-block-height
)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-invalid-data (err u301))
(define-constant err-contract-not-found (err u302))
(define-constant err-insufficient-funds (err u303))
(define-constant err-unauthorized (err u304))
(define-constant err-already-paid (err u305))
(define-constant err-not-eligible (err u306))

;; Payment tier thresholds (compliance percentage)
(define-constant tier-bronze u70)  ;; 70%
(define-constant tier-silver u85)  ;; 85%
(define-constant tier-gold u95)    ;; 95%

;; Payment multipliers (basis points)
(define-constant multiplier-bronze u10000)  ;; 1.0x
(define-constant multiplier-silver u15000)  ;; 1.5x
(define-constant multiplier-gold u20000)    ;; 2.0x

;; Minimum improvement for attendance bonus (basis points)
(define-constant min-improvement u100) ;; 1%

;; Data Variables
(define-data-var total-contracts uint u0)
(define-data-var total-payouts uint u0)
(define-data-var total-amount-paid uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps
(define-map performance-contracts
  { contract-id: uint }
  {
    facility-name: (string-ascii 50),
    provider: principal,
    client: principal,
    base-payment: uint,
    start-block: uint,
    end-block: uint,
    active: bool,
    escrow-amount: uint
  }
)

(define-map compliance-data
  { contract-id: uint, period: uint }
  {
    total-hours: uint,
    compliant-hours: uint,
    compliance-rate: uint,
    iaq-score: uint,
    attendance-improvement: uint,
    recorded-block: uint
  }
)

(define-map payout-records
  { payout-id: uint }
  {
    contract-id: uint,
    period: uint,
    recipient: principal,
    base-amount: uint,
    compliance-bonus: uint,
    attendance-bonus: uint,
    total-amount: uint,
    payment-tier: (string-ascii 10),
    paid-block: uint,
    paid-by: principal
  }
)

(define-map contract-payouts
  { contract-id: uint }
  {
    total-payouts: uint,
    total-earned: uint,
    last-payout-block: uint,
    periods-completed: uint
  }
)

(define-map authorized-validators
  { validator: principal }
  { authorized: bool }
)

;; Authorization Functions
(define-public (authorize-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-validators { validator: validator } { authorized: true }))
  )
)

(define-public (revoke-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-validators { validator: validator } { authorized: false }))
  )
)

(define-read-only (is-authorized-validator (validator principal))
  (default-to false (get authorized (map-get? authorized-validators { validator: validator })))
)

;; Contract Management
(define-public (create-contract
  (contract-id uint)
  (facility-name (string-ascii 50))
  (provider principal)
  (client principal)
  (base-payment uint)
  (duration-blocks uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? performance-contracts { contract-id: contract-id })) err-invalid-data)
    (map-set performance-contracts
      { contract-id: contract-id }
      {
        facility-name: facility-name,
        provider: provider,
        client: client,
        base-payment: base-payment,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration-blocks),
        active: true,
        escrow-amount: u0
      }
    )
    (var-set total-contracts (+ (var-get total-contracts) u1))
    (ok contract-id)
  )
)

(define-public (deposit-escrow (contract-id uint) (amount uint))
  (let (
    (contract (unwrap! (map-get? performance-contracts { contract-id: contract-id }) err-contract-not-found))
  )
    (asserts! (is-eq tx-sender (get client contract)) err-unauthorized)
    (asserts! (get active contract) err-invalid-data)
    (map-set performance-contracts
      { contract-id: contract-id }
      (merge contract { escrow-amount: (+ (get escrow-amount contract) amount) })
    )
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok (get escrow-amount (merge contract { escrow-amount: (+ (get escrow-amount contract) amount) })))
  )
)

(define-public (terminate-contract (contract-id uint))
  (let (
    (contract (unwrap! (map-get? performance-contracts { contract-id: contract-id }) err-contract-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set performance-contracts
      { contract-id: contract-id }
      (merge contract { active: false })
    )
    (ok true)
  )
)

;; Compliance Recording
(define-public (record-compliance
  (contract-id uint)
  (period uint)
  (total-hours uint)
  (compliant-hours uint)
  (iaq-score uint)
  (attendance-improvement uint)
)
  (let (
    (contract (unwrap! (map-get? performance-contracts { contract-id: contract-id }) err-contract-not-found))
    (compliance-rate (if (> total-hours u0) (/ (* compliant-hours u100) total-hours) u0))
  )
    (asserts! (get active contract) err-invalid-data)
    (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-validator tx-sender)) err-unauthorized)
    (asserts! (<= compliant-hours total-hours) err-invalid-data)
    (asserts! (<= iaq-score u100) err-invalid-data)
    
    (map-set compliance-data
      { contract-id: contract-id, period: period }
      {
        total-hours: total-hours,
        compliant-hours: compliant-hours,
        compliance-rate: compliance-rate,
        iaq-score: iaq-score,
        attendance-improvement: attendance-improvement,
        recorded-block: stacks-block-height
      }
    )
    (ok compliance-rate)
  )
)

;; Payment Calculation
(define-private (calculate-tier (compliance-rate uint))
  (if (>= compliance-rate tier-gold)
    { tier: "gold", multiplier: multiplier-gold }
    (if (>= compliance-rate tier-silver)
      { tier: "silver", multiplier: multiplier-silver }
      (if (>= compliance-rate tier-bronze)
        { tier: "bronze", multiplier: multiplier-bronze }
        { tier: "none", multiplier: u0 }
      )
    )
  )
)

(define-private (calculate-payout
  (base-payment uint)
  (compliance-rate uint)
  (attendance-improvement uint)
)
  (let (
    (tier-data (calculate-tier compliance-rate))
    (compliance-bonus (/ (* base-payment (get multiplier tier-data)) u10000))
    (attendance-bonus (if (>= attendance-improvement min-improvement)
      (/ (* base-payment attendance-improvement) u100)
      u0
    ))
  )
    {
      tier: (get tier tier-data),
      compliance-bonus: compliance-bonus,
      attendance-bonus: attendance-bonus,
      total: (+ base-payment compliance-bonus attendance-bonus)
    }
  )
)

;; Process Payment
(define-public (process-payout (contract-id uint) (period uint))
  (let (
    (contract (unwrap! (map-get? performance-contracts { contract-id: contract-id }) err-contract-not-found))
    (compliance (unwrap! (map-get? compliance-data { contract-id: contract-id, period: period }) err-invalid-data))
    (payout-calc (calculate-payout
      (get base-payment contract)
      (get compliance-rate compliance)
      (get attendance-improvement compliance)
    ))
    (payout-id (var-get total-payouts))
    (current-contract-stats (default-to
      { total-payouts: u0, total-earned: u0, last-payout-block: u0, periods-completed: u0 }
      (map-get? contract-payouts { contract-id: contract-id })
    ))
  )
    (asserts! (get active contract) err-invalid-data)
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get client contract))) err-unauthorized)
    (asserts! (>= (get escrow-amount contract) (get total payout-calc)) err-insufficient-funds)
    (asserts! (>= (get compliance-rate compliance) tier-bronze) err-not-eligible)
    
    ;; Record payout
    (map-set payout-records
      { payout-id: payout-id }
      {
        contract-id: contract-id,
        period: period,
        recipient: (get provider contract),
        base-amount: (get base-payment contract),
        compliance-bonus: (get compliance-bonus payout-calc),
        attendance-bonus: (get attendance-bonus payout-calc),
        total-amount: (get total payout-calc),
        payment-tier: (get tier payout-calc),
        paid-block: stacks-block-height,
        paid-by: tx-sender
      }
    )
    
    ;; Update escrow
    (map-set performance-contracts
      { contract-id: contract-id }
      (merge contract { escrow-amount: (- (get escrow-amount contract) (get total payout-calc)) })
    )
    
    ;; Update statistics
    (map-set contract-payouts
      { contract-id: contract-id }
      {
        total-payouts: (+ (get total-payouts current-contract-stats) u1),
        total-earned: (+ (get total-earned current-contract-stats) (get total payout-calc)),
        last-payout-block: stacks-block-height,
        periods-completed: (+ (get periods-completed current-contract-stats) u1)
      }
    )
    
    (var-set total-payouts (+ payout-id u1))
    (var-set total-amount-paid (+ (var-get total-amount-paid) (get total payout-calc)))
    (var-set contract-balance (- (var-get contract-balance) (get total payout-calc)))
    
    (ok payout-id)
  )
)

;; Read-only Functions
(define-read-only (get-contract-info (contract-id uint))
  (ok (map-get? performance-contracts { contract-id: contract-id }))
)

(define-read-only (get-compliance-data (contract-id uint) (period uint))
  (ok (map-get? compliance-data { contract-id: contract-id, period: period }))
)

(define-read-only (get-payout-record (payout-id uint))
  (ok (map-get? payout-records { payout-id: payout-id }))
)

(define-read-only (get-contract-payout-stats (contract-id uint))
  (ok (map-get? contract-payouts { contract-id: contract-id }))
)

(define-read-only (estimate-payout
  (base-payment uint)
  (compliance-rate uint)
  (attendance-improvement uint)
)
  (ok (calculate-payout base-payment compliance-rate attendance-improvement))
)

(define-read-only (get-total-contracts)
  (ok (var-get total-contracts))
)

(define-read-only (get-total-payouts)
  (ok (var-get total-payouts))
)

(define-read-only (get-total-paid)
  (ok (var-get total-amount-paid))
)

(define-read-only (get-contract-balance)
  (ok (var-get contract-balance))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: guarantee-payout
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

