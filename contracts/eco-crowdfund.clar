;; Green Startup Crowdfunding Launchpad
;; Blockchain-based investment platform for eco-friendly startups
;; Investors stake STX to support sustainable ventures and receive revenue shares

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-deadline-passed (err u104))
(define-constant err-deadline-not-passed (err u105))
(define-constant err-campaign-not-active (err u106))
(define-constant err-target-not-met (err u107))
(define-constant err-target-met (err u108))
(define-constant err-no-investment (err u109))
(define-constant err-already-claimed (err u110))
(define-constant err-insufficient-balance (err u111))
(define-constant err-invalid-campaign (err u112))
(define-constant err-transfer-failed (err u113))
(define-constant err-campaign-closed (err u114))
(define-constant err-below-minimum (err u115))
(define-constant err-above-maximum (err u116))
(define-constant err-already-finalized (err u117))

;; Campaign status constants
(define-constant status-active u1)
(define-constant status-successful u2)
(define-constant status-failed u3)
(define-constant status-closed u4)

;; Data Variables
(define-data-var campaign-nonce uint u0)
(define-data-var total-campaigns-created uint u0)
(define-data-var total-funds-raised uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% in basis points

;; Data Maps

;; Campaign registry storing all campaign details
(define-map campaigns
  { campaign-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-target: uint,
    deadline: uint,
    minimum-investment: uint,
    maximum-investment: uint,
    total-raised: uint,
    investor-count: uint,
    status: uint,
    revenue-share-percentage: uint,
    carbon-offset-target: uint,
    created-at: uint,
    finalized: bool
  }
)

;; Track investor stakes per campaign
(define-map investments
  { campaign-id: uint, investor: principal }
  {
    amount: uint,
    timestamp: uint,
    claimed-revenue: uint,
    active: bool
  }
)

;; Track total revenue deposited per campaign
(define-map campaign-revenue
  { campaign-id: uint }
  {
    total-revenue: uint,
    distributed-revenue: uint,
    last-distribution: uint
  }
)

;; Track investor earnings per campaign
(define-map investor-earnings
  { campaign-id: uint, investor: principal }
  {
    total-earned: uint,
    total-claimed: uint,
    pending: uint
  }
)

;; Campaign creator registry
(define-map creator-campaigns
  { creator: principal, campaign-index: uint }
  { campaign-id: uint }
)

(define-map creator-campaign-count
  { creator: principal }
  { count: uint }
)

;; Public Functions

;; Launch a new crowdfunding campaign
(define-public (launch-campaign 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-target uint)
  (deadline uint)
  (minimum-investment uint)
  (maximum-investment uint)
  (revenue-share-percentage uint)
  (carbon-offset-target uint))
  (let
    (
      (campaign-id (+ (var-get campaign-nonce) u1))
      (creator-count (default-to u0 (get count (map-get? creator-campaign-count { creator: tx-sender }))))
    )
    ;; Validations
    (asserts! (> funding-target u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-deadline-passed)
    (asserts! (> minimum-investment u0) err-invalid-amount)
    (asserts! (<= minimum-investment maximum-investment) err-invalid-amount)
    (asserts! (<= revenue-share-percentage u10000) err-invalid-amount)
    
    ;; Create campaign
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        funding-target: funding-target,
        deadline: deadline,
        minimum-investment: minimum-investment,
        maximum-investment: maximum-investment,
        total-raised: u0,
        investor-count: u0,
        status: status-active,
        revenue-share-percentage: revenue-share-percentage,
        carbon-offset-target: carbon-offset-target,
        created-at: stacks-block-height,
        finalized: false
      }
    )
    
    ;; Initialize revenue tracking
    (map-set campaign-revenue
      { campaign-id: campaign-id }
      {
        total-revenue: u0,
        distributed-revenue: u0,
        last-distribution: u0
      }
    )
    
    ;; Track creator's campaigns
    (map-set creator-campaigns
      { creator: tx-sender, campaign-index: creator-count }
      { campaign-id: campaign-id }
    )
    
    (map-set creator-campaign-count
      { creator: tx-sender }
      { count: (+ creator-count u1) }
    )
    
    ;; Update global counters
    (var-set campaign-nonce campaign-id)
    (var-set total-campaigns-created (+ (var-get total-campaigns-created) u1))
    
    (ok campaign-id)
  )
)

;; Invest STX into an active campaign
(define-public (invest-in-campaign (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (existing-investment (map-get? investments { campaign-id: campaign-id, investor: tx-sender }))
      (current-stake (default-to u0 (get amount existing-investment)))
      (new-total-stake (+ current-stake amount))
      (new-total-raised (+ (get total-raised campaign) amount))
      (is-new-investor (is-none existing-investment))
    )
    ;; Validations
    (asserts! (is-eq (get status campaign) status-active) err-campaign-not-active)
    (asserts! (<= stacks-block-height (get deadline campaign)) err-deadline-passed)
    (asserts! (>= amount (get minimum-investment campaign)) err-below-minimum)
    (asserts! (<= new-total-stake (get maximum-investment campaign)) err-above-maximum)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update or create investment record
    (map-set investments
      { campaign-id: campaign-id, investor: tx-sender }
      {
        amount: new-total-stake,
        timestamp: stacks-block-height,
        claimed-revenue: u0,
        active: true
      }
    )
    
    ;; Initialize earnings tracking for new investors
    (if is-new-investor
      (map-set investor-earnings
        { campaign-id: campaign-id, investor: tx-sender }
        {
          total-earned: u0,
          total-claimed: u0,
          pending: u0
        }
      )
      true
    )
    
    ;; Update campaign totals
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign {
        total-raised: new-total-raised,
        investor-count: (if is-new-investor (+ (get investor-count campaign) u1) (get investor-count campaign))
      })
    )
    
    ;; Update global statistics
    (var-set total-funds-raised (+ (var-get total-funds-raised) amount))
    
    (ok true)
  )
)

;; Finalize campaign after deadline or when target is met
(define-public (finalize-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    ;; Validations
    (asserts! (is-eq (get status campaign) status-active) err-campaign-not-active)
    (asserts! (not (get finalized campaign)) err-already-finalized)
    
    ;; Determine campaign outcome
    (let
      (
        (target-met (>= (get total-raised campaign) (get funding-target campaign)))
        (deadline-passed (> stacks-block-height (get deadline campaign)))
        (new-status (if target-met status-successful status-failed))
      )
      ;; Campaign can only be finalized if deadline passed or target met
      (asserts! (or deadline-passed target-met) err-deadline-not-passed)
      
      ;; Update campaign status
      (map-set campaigns
        { campaign-id: campaign-id }
        (merge campaign {
          status: new-status,
          finalized: true
        })
      )
      
      (ok new-status)
    )
  )
)

;; Campaign creator deposits revenue for distribution to investors
(define-public (distribute-revenue (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (revenue-data (unwrap! (map-get? campaign-revenue { campaign-id: campaign-id }) err-not-found))
    )
    ;; Validations
    (asserts! (is-eq tx-sender (get creator campaign)) err-owner-only)
    (asserts! (is-eq (get status campaign) status-successful) err-campaign-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer revenue to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update revenue tracking
    (map-set campaign-revenue
      { campaign-id: campaign-id }
      (merge revenue-data {
        total-revenue: (+ (get total-revenue revenue-data) amount),
        last-distribution: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Investor claims their share of distributed revenue
(define-public (claim-earnings (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (investment (unwrap! (map-get? investments { campaign-id: campaign-id, investor: tx-sender }) err-no-investment))
      (revenue-data (unwrap! (map-get? campaign-revenue { campaign-id: campaign-id }) err-not-found))
      (investor-stake (get amount investment))
      (total-raised (get total-raised campaign))
      (total-revenue (get total-revenue revenue-data))
      (earnings-data (unwrap! (map-get? investor-earnings { campaign-id: campaign-id, investor: tx-sender }) err-not-found))
    )
    ;; Validations
    (asserts! (is-eq (get status campaign) status-successful) err-campaign-not-active)
    (asserts! (get active investment) err-no-investment)
    
    ;; Calculate investor's share
    (let
      (
        (investor-share (/ (* total-revenue investor-stake) total-raised))
        (already-claimed (get total-claimed earnings-data))
        (claimable-amount (if (> investor-share already-claimed) (- investor-share already-claimed) u0))
      )
      (asserts! (> claimable-amount u0) err-already-claimed)
      
      ;; Transfer earnings to investor
      (try! (as-contract (stx-transfer? claimable-amount tx-sender (unwrap-panic (some tx-sender)))))
      
      ;; Update earnings record
      (map-set investor-earnings
        { campaign-id: campaign-id, investor: tx-sender }
        (merge earnings-data {
          total-earned: investor-share,
          total-claimed: investor-share,
          pending: u0
        })
      )
      
      ;; Update revenue distribution tracking
      (map-set campaign-revenue
        { campaign-id: campaign-id }
        (merge revenue-data {
          distributed-revenue: (+ (get distributed-revenue revenue-data) claimable-amount)
        })
      )
      
      (ok claimable-amount)
    )
  )
)

;; Refund investment from failed campaign
(define-public (refund-investment (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (investment (unwrap! (map-get? investments { campaign-id: campaign-id, investor: tx-sender }) err-no-investment))
      (refund-amount (get amount investment))
    )
    ;; Validations
    (asserts! (is-eq (get status campaign) status-failed) err-target-met)
    (asserts! (get active investment) err-already-claimed)
    (asserts! (> refund-amount u0) err-invalid-amount)
    
    ;; Transfer refund to investor
    (try! (as-contract (stx-transfer? refund-amount tx-sender (unwrap-panic (some tx-sender)))))
    
    ;; Mark investment as inactive
    (map-set investments
      { campaign-id: campaign-id, investor: tx-sender }
      (merge investment { active: false })
    )
    
    (ok refund-amount)
  )
)

;; Campaign creator can close successful campaign after completion
(define-public (close-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    ;; Validations
    (asserts! (is-eq tx-sender (get creator campaign)) err-owner-only)
    (asserts! (is-eq (get status campaign) status-successful) err-invalid-campaign)
    
    ;; Update status to closed
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: status-closed })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get complete campaign details
(define-read-only (get-campaign-details (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get investor's stake in a campaign
(define-read-only (get-investor-stake (campaign-id uint) (investor principal))
  (map-get? investments { campaign-id: campaign-id, investor: investor })
)

;; Get investor's pending earnings
(define-read-only (get-pending-earnings (campaign-id uint) (investor principal))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (ok u0)))
      (investment (unwrap! (map-get? investments { campaign-id: campaign-id, investor: investor }) (ok u0)))
      (revenue-data (unwrap! (map-get? campaign-revenue { campaign-id: campaign-id }) (ok u0)))
      (earnings-data (unwrap! (map-get? investor-earnings { campaign-id: campaign-id, investor: investor }) (ok u0)))
      (investor-stake (get amount investment))
      (total-raised (get total-raised campaign))
      (total-revenue (get total-revenue revenue-data))
      (already-claimed (get total-claimed earnings-data))
    )
    (if (and (> total-raised u0) (> investor-stake u0))
      (let
        (
          (investor-share (/ (* total-revenue investor-stake) total-raised))
          (pending (if (> investor-share already-claimed) (- investor-share already-claimed) u0))
        )
        (ok pending)
      )
      (ok u0)
    )
  )
)

;; Get campaign revenue information
(define-read-only (get-campaign-revenue (campaign-id uint))
  (map-get? campaign-revenue { campaign-id: campaign-id })
)

;; Get campaign statistics
(define-read-only (get-campaign-statistics (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (ok { exists: false, funded-percentage: u0, investor-count: u0, status: u0 })))
      (total-raised (get total-raised campaign))
      (target (get funding-target campaign))
      (funded-percentage (if (> target u0) (/ (* total-raised u10000) target) u0))
    )
    (ok {
      exists: true,
      funded-percentage: funded-percentage,
      investor-count: (get investor-count campaign),
      status: (get status campaign)
    })
  )
)

;; Get total campaigns created by a creator
(define-read-only (get-creator-campaign-count (creator principal))
  (default-to u0 (get count (map-get? creator-campaign-count { creator: creator })))
)

;; Get specific campaign ID for a creator
(define-read-only (get-creator-campaign (creator principal) (index uint))
  (map-get? creator-campaigns { creator: creator, campaign-index: index })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-campaigns: (var-get total-campaigns-created),
    total-funds-raised: (var-get total-funds-raised),
    current-campaign-nonce: (var-get campaign-nonce)
  })
)

;; Check if campaign is active and accepting investments
(define-read-only (is-campaign-active (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (ok false)))
    )
    (ok (and 
      (is-eq (get status campaign) status-active)
      (<= stacks-block-height (get deadline campaign))
    ))
  )
)

;; Calculate investment capacity remaining for an investor
(define-read-only (get-investment-capacity (campaign-id uint) (investor principal))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (ok u0)))
      (investment (map-get? investments { campaign-id: campaign-id, investor: investor }))
      (current-stake (default-to u0 (get amount investment)))
      (max-investment (get maximum-investment campaign))
    )
    (ok (if (> max-investment current-stake) (- max-investment current-stake) u0))
  )
)

;; title: eco-crowdfund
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

