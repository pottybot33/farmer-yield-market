;; Tokenized Farmer Yield Prediction Market
;; A decentralized platform for transparent speculation on seasonal agricultural yields

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-market-closed (err u103))
(define-constant err-market-not-closed (err u104))
(define-constant err-already-resolved (err u105))
(define-constant err-not-resolved (err u106))
(define-constant err-invalid-outcome (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-already-claimed (err u109))
(define-constant err-no-position (err u110))
(define-constant err-invalid-deadline (err u111))
(define-constant err-market-active (err u112))
(define-constant err-insufficient-funds (err u113))
(define-constant err-transfer-failed (err u114))
(define-constant err-invalid-fee (err u115))

;; Platform fee percentage (in basis points, 100 = 1%)
(define-data-var platform-fee-bps uint u200)

;; Market counter
(define-data-var market-nonce uint u0)

;; Platform statistics
(define-data-var total-markets-created uint u0)
(define-data-var total-volume uint u0)
(define-data-var total-fees-collected uint u0)

;; Market status constants
(define-constant status-active u1)
(define-constant status-closed u2)
(define-constant status-resolved u3)
(define-constant status-cancelled u4)

;; Outcome constants
(define-constant outcome-low u1)
(define-constant outcome-medium u2)
(define-constant outcome-high u3)

;; Data Maps

;; Market details
(define-map markets
  { market-id: uint }
  {
    creator: principal,
    crop-type: (string-ascii 50),
    season: (string-ascii 20),
    prediction-deadline: uint,
    resolution-deadline: uint,
    status: uint,
    pool-low: uint,
    pool-medium: uint,
    pool-high: uint,
    total-pool: uint,
    winning-outcome: (optional uint),
    resolver: principal,
    created-at: uint
  }
)

;; User positions in markets
(define-map positions
  { market-id: uint, participant: principal, outcome: uint }
  {
    shares: uint,
    amount-paid: uint,
    claimed: bool,
    timestamp: uint
  }
)

;; Track user participation per market for enumeration
(define-map market-participants
  { market-id: uint, participant: principal }
  { participated: bool }
)

;; Resolver authorization
(define-map authorized-resolvers
  { resolver: principal }
  { authorized: bool }
)

;; Private Functions

(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get platform-fee-bps)) u10000)
)

(define-private (is-valid-outcome (outcome uint))
  (or (is-eq outcome outcome-low)
      (or (is-eq outcome outcome-medium)
          (is-eq outcome outcome-high)))
)

(define-private (get-pool-for-outcome (market-id uint) (outcome uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) u0))
  )
    (if (is-eq outcome outcome-low)
      (get pool-low market)
      (if (is-eq outcome outcome-medium)
        (get pool-medium market)
        (get pool-high market)
      )
    )
  )
)

(define-private (update-pool-for-outcome (market-id uint) (outcome uint) (new-amount uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) false))
  )
    (if (is-eq outcome outcome-low)
      (map-set markets { market-id: market-id }
        (merge market { pool-low: new-amount }))
      (if (is-eq outcome outcome-medium)
        (map-set markets { market-id: market-id }
          (merge market { pool-medium: new-amount }))
        (map-set markets { market-id: market-id }
          (merge market { pool-high: new-amount }))
      )
    )
    true
  )
)

;; Public Functions

;; Create a new yield prediction market
(define-public (create-market 
  (crop-type (string-ascii 50))
  (season (string-ascii 20))
  (prediction-deadline uint)
  (resolution-deadline uint)
  (resolver principal)
)
  (let (
    (market-id (+ (var-get market-nonce) u1))
  )
    (asserts! (> prediction-deadline stacks-block-height) err-invalid-deadline)
    (asserts! (> resolution-deadline prediction-deadline) err-invalid-deadline)
    
    (map-set markets
      { market-id: market-id }
      {
        creator: tx-sender,
        crop-type: crop-type,
        season: season,
        prediction-deadline: prediction-deadline,
        resolution-deadline: resolution-deadline,
        status: status-active,
        pool-low: u0,
        pool-medium: u0,
        pool-high: u0,
        total-pool: u0,
        winning-outcome: none,
        resolver: resolver,
        created-at: stacks-block-height
      }
    )
    
    (var-set market-nonce market-id)
    (var-set total-markets-created (+ (var-get total-markets-created) u1))
    
    (ok market-id)
  )
)

;; Purchase prediction shares for a specific outcome
(define-public (purchase-shares (market-id uint) (outcome uint) (amount uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
    (current-pool (get-pool-for-outcome market-id outcome))
    (new-pool (+ current-pool amount))
    (current-total (get total-pool market))
    (new-total (+ current-total amount))
    (existing-position (default-to 
      { shares: u0, amount-paid: u0, claimed: false, timestamp: u0 }
      (map-get? positions { market-id: market-id, participant: tx-sender, outcome: outcome })
    ))
  )
    (asserts! (is-eq (get status market) status-active) err-market-closed)
    (asserts! (<= stacks-block-height (get prediction-deadline market)) err-market-closed)
    (asserts! (is-valid-outcome outcome) err-invalid-outcome)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from participant to contract
    (unwrap! (stx-transfer? amount tx-sender (as-contract tx-sender)) err-transfer-failed)
    
    ;; Update position
    (map-set positions
      { market-id: market-id, participant: tx-sender, outcome: outcome }
      {
        shares: (+ (get shares existing-position) amount),
        amount-paid: (+ (get amount-paid existing-position) amount),
        claimed: false,
        timestamp: stacks-block-height
      }
    )
    
    ;; Mark participant
    (map-set market-participants
      { market-id: market-id, participant: tx-sender }
      { participated: true }
    )
    
    ;; Update market pools
    (update-pool-for-outcome market-id outcome new-pool)
    (map-set markets
      { market-id: market-id }
      (merge market { total-pool: new-total })
    )
    
    (var-set total-volume (+ (var-get total-volume) amount))
    
    (ok true)
  )
)

;; Close market when prediction deadline is reached
(define-public (close-market (market-id uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
  )
    (asserts! (is-eq (get status market) status-active) err-already-resolved)
    (asserts! (>= stacks-block-height (get prediction-deadline market)) err-market-active)
    
    (map-set markets
      { market-id: market-id }
      (merge market { status: status-closed })
    )
    
    (ok true)
  )
)

;; Resolve market with actual yield outcome (oracle function)
(define-public (resolve-market (market-id uint) (winning-outcome uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get resolver market)) err-unauthorized)
    (asserts! (>= stacks-block-height (get resolution-deadline market)) err-market-not-closed)
    (asserts! (or (is-eq (get status market) status-active)
                  (is-eq (get status market) status-closed)) err-already-resolved)
    (asserts! (is-valid-outcome winning-outcome) err-invalid-outcome)
    
    (map-set markets
      { market-id: market-id }
      (merge market { 
        status: status-resolved,
        winning-outcome: (some winning-outcome)
      })
    )
    
    (ok true)
  )
)

;; Claim rewards after market resolution
(define-public (claim-rewards (market-id uint) (outcome uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
    (position (unwrap! (map-get? positions 
      { market-id: market-id, participant: tx-sender, outcome: outcome }) err-no-position))
    (winning-outcome (unwrap! (get winning-outcome market) err-not-resolved))
    (total-pool (get total-pool market))
    (winning-pool (get-pool-for-outcome market-id winning-outcome))
    (user-shares (get shares position))
  )
    (asserts! (is-eq (get status market) status-resolved) err-not-resolved)
    (asserts! (not (get claimed position)) err-already-claimed)
    (asserts! (is-eq outcome winning-outcome) err-invalid-outcome)
    (asserts! (> winning-pool u0) err-invalid-amount)
    
    ;; Calculate payout: (user-shares / winning-pool) * total-pool
    (let (
      (gross-payout (/ (* user-shares total-pool) winning-pool))
      (fee (calculate-fee gross-payout))
      (net-payout (- gross-payout fee))
    )
      (asserts! (> net-payout u0) err-invalid-amount)
      
      ;; Transfer payout to winner
      (unwrap! (as-contract (stx-transfer? net-payout tx-sender tx-sender)) err-transfer-failed)
      
      ;; Mark as claimed
      (map-set positions
        { market-id: market-id, participant: tx-sender, outcome: outcome }
        (merge position { claimed: true })
      )
      
      (var-set total-fees-collected (+ (var-get total-fees-collected) fee))
      
      (ok net-payout)
    )
  )
)

;; Cancel market (emergency only, by creator)
(define-public (cancel-market (market-id uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator market)) err-unauthorized)
    (asserts! (or (is-eq (get status market) status-active)
                  (is-eq (get status market) status-closed)) err-already-resolved)
    
    (map-set markets
      { market-id: market-id }
      (merge market { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Refund shares when market is cancelled
(define-public (refund-shares (market-id uint) (outcome uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
    (position (unwrap! (map-get? positions 
      { market-id: market-id, participant: tx-sender, outcome: outcome }) err-no-position))
    (refund-amount (get amount-paid position))
  )
    (asserts! (is-eq (get status market) status-cancelled) err-market-active)
    (asserts! (not (get claimed position)) err-already-claimed)
    (asserts! (> refund-amount u0) err-invalid-amount)
    
    ;; Transfer refund
    (unwrap! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)) err-transfer-failed)
    
    ;; Mark as claimed
    (map-set positions
      { market-id: market-id, participant: tx-sender, outcome: outcome }
      (merge position { claimed: true })
    )
    
    (ok refund-amount)
  )
)

;; Authorize resolver
(define-public (authorize-resolver (resolver principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-resolvers { resolver: resolver } { authorized: true })
    (ok true)
  )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee-bps uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-bps u1000) err-invalid-fee)
    (var-set platform-fee-bps new-fee-bps)
    (ok true)
  )
)

;; Withdraw collected fees (owner only)
(define-public (withdraw-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get total-fees-collected)) err-insufficient-funds)
    (unwrap! (as-contract (stx-transfer? amount tx-sender contract-owner)) err-transfer-failed)
    (var-set total-fees-collected (- (var-get total-fees-collected) amount))
    (ok true)
  )
)

;; Read-Only Functions

;; Get market details
(define-read-only (get-market-details (market-id uint))
  (map-get? markets { market-id: market-id })
)

;; Get user position
(define-read-only (get-user-position (market-id uint) (participant principal) (outcome uint))
  (map-get? positions { market-id: market-id, participant: participant, outcome: outcome })
)

;; Calculate potential payout
(define-read-only (calculate-payout (market-id uint) (participant principal) (outcome uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) (err u0)))
    (position (unwrap! (map-get? positions 
      { market-id: market-id, participant: participant, outcome: outcome }) (err u0)))
    (total-pool (get total-pool market))
    (outcome-pool (get-pool-for-outcome market-id outcome))
    (user-shares (get shares position))
  )
    (if (is-eq outcome-pool u0)
      (ok u0)
      (let (
        (gross-payout (/ (* user-shares total-pool) outcome-pool))
        (fee (calculate-fee gross-payout))
        (net-payout (- gross-payout fee))
      )
        (ok net-payout)
      )
    )
  )
)

;; Get current market odds (share distribution)
(define-read-only (get-market-odds (market-id uint))
  (let (
    (market (unwrap! (map-get? markets { market-id: market-id }) (err u0)))
    (total (get total-pool market))
  )
    (if (is-eq total u0)
      (ok { low: u0, medium: u0, high: u0 })
      (ok {
        low: (/ (* (get pool-low market) u10000) total),
        medium: (/ (* (get pool-medium market) u10000) total),
        high: (/ (* (get pool-high market) u10000) total)
      })
    )
  )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-markets: (var-get total-markets-created),
    total-volume: (var-get total-volume),
    total-fees: (var-get total-fees-collected),
    current-fee-bps: (var-get platform-fee-bps)
  })
)

;; Get current market nonce
(define-read-only (get-market-nonce)
  (ok (var-get market-nonce))
)

;; Check if resolver is authorized
(define-read-only (is-authorized-resolver (resolver principal))
  (default-to false (get authorized (map-get? authorized-resolvers { resolver: resolver })))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-bps))
)

;; title: yield-prediction-market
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

