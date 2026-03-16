;; Film Production Fund Smart Contract
;; Enables transparent film financing with automatic profit distribution to investors

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-campaign (err u101))
(define-constant err-campaign-not-active (err u102))
(define-constant err-campaign-ended (err u103))
(define-constant err-insufficient-amount (err u104))
(define-constant err-campaign-not-finalized (err u105))
(define-constant err-campaign-failed (err u106))
(define-constant err-already-finalized (err u107))
(define-constant err-no-investment (err u108))
(define-constant err-no-profits (err u109))
(define-constant err-transfer-failed (err u110))
(define-constant err-goal-not-reached (err u111))
(define-constant err-deadline-not-passed (err u112))
(define-constant err-already-withdrawn (err u113))
(define-constant err-campaign-active (err u114))
(define-constant err-invalid-amount (err u115))

;; Data Variables
(define-data-var campaign-counter uint u0)

;; Data Maps
(define-map campaigns
  { campaign-id: uint }
  {
    filmmaker: principal,
    title: (string-ascii 100),
    funding-goal: uint,
    deadline: uint,
    total-raised: uint,
    finalized: bool,
    successful: bool,
    funds-withdrawn: bool,
    total-investors: uint
  }
)

(define-map investments
  { campaign-id: uint, investor: principal }
  { amount: uint }
)

(define-map investor-list
  { campaign-id: uint, index: uint }
  { investor: principal }
)

(define-map investor-index
  { campaign-id: uint, investor: principal }
  { index: uint }
)

(define-map profit-balances
  { campaign-id: uint, investor: principal }
  { balance: uint }
)

(define-map total-sales
  { campaign-id: uint }
  { amount: uint }
)

;; Private Functions

(define-private (calculate-profit-share (investment-amount uint) (total-raised uint) (sale-amount uint))
  (/ (* investment-amount sale-amount) total-raised)
)

(define-private (get-investment-amount (campaign-id uint) (investor principal))
  (default-to u0
    (get amount (map-get? investments { campaign-id: campaign-id, investor: investor }))
  )
)

(define-private (add-to-investor-list (campaign-id uint) (investor principal) (current-count uint))
  (begin
    (map-set investor-list
      { campaign-id: campaign-id, index: current-count }
      { investor: investor }
    )
    (map-set investor-index
      { campaign-id: campaign-id, investor: investor }
      { index: current-count }
    )
    (+ current-count u1)
  )
)

(define-private (distribute-profit-to-investor
    (investor-idx uint)
    (context { campaign-id: uint, sale-amount: uint, total-raised: uint })
  )
  (let
    (
      (campaign-id (get campaign-id context))
      (sale-amount (get sale-amount context))
      (total-raised (get total-raised context))
      (investor-data (map-get? investor-list { campaign-id: campaign-id, index: investor-idx }))
    )
    (match investor-data
      investor-info
      (let
        (
          (investor (get investor investor-info))
          (investment-amount (get-investment-amount campaign-id investor))
          (profit-share (calculate-profit-share investment-amount total-raised sale-amount))
          (current-balance (default-to u0
            (get balance (map-get? profit-balances { campaign-id: campaign-id, investor: investor }))
          ))
        )
        (begin
          (map-set profit-balances
            { campaign-id: campaign-id, investor: investor }
            { balance: (+ current-balance profit-share) }
          )
          context
        )
      )
      context
    )
  )
)

;; Read-Only Functions

(define-read-only (get-campaign-details (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

(define-read-only (get-investor-stake (campaign-id uint) (investor principal))
  (let
    (
      (investment (get-investment-amount campaign-id investor))
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (err u0)))
      (total (get total-raised campaign))
    )
    (if (> total u0)
      (ok (/ (* investment u10000) total))
      (ok u0)
    )
  )
)

(define-read-only (get-investor-profit-balance (campaign-id uint) (investor principal))
  (default-to u0
    (get balance (map-get? profit-balances { campaign-id: campaign-id, investor: investor }))
  )
)

(define-read-only (get-total-raised (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok (get total-raised campaign))
    (err err-invalid-campaign)
  )
)

(define-read-only (get-campaign-status (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok {
      finalized: (get finalized campaign),
      successful: (get successful campaign),
      funds-withdrawn: (get funds-withdrawn campaign)
    })
    (err err-invalid-campaign)
  )
)

(define-read-only (get-total-sales (campaign-id uint))
  (default-to u0
    (get amount (map-get? total-sales { campaign-id: campaign-id }))
  )
)

(define-read-only (get-investment (campaign-id uint) (investor principal))
  (ok (get-investment-amount campaign-id investor))
)

(define-read-only (get-investor-count (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok (get total-investors campaign))
    (err err-invalid-campaign)
  )
)

;; Public Functions

(define-public (create-campaign (title (string-ascii 100)) (funding-goal uint) (deadline uint))
  (let
    (
      (campaign-id (+ (var-get campaign-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-deadline-not-passed)
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        filmmaker: tx-sender,
        title: title,
        funding-goal: funding-goal,
        deadline: deadline,
        total-raised: u0,
        finalized: false,
        successful: false,
        funds-withdrawn: false,
        total-investors: u0
      }
    )
    (var-set campaign-counter campaign-id)
    (ok campaign-id)
  )
)

(define-public (invest-in-film (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-invalid-campaign))
      (current-investment (get-investment-amount campaign-id tx-sender))
      (new-total (+ (get total-raised campaign) amount))
      (is-new-investor (is-eq current-investment u0))
      (investor-count (get total-investors campaign))
    )
    (asserts! (not (get finalized campaign)) err-already-finalized)
    (asserts! (<= stacks-block-height (get deadline campaign)) err-campaign-ended)
    (asserts! (> amount u0) err-insufficient-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set investments
      { campaign-id: campaign-id, investor: tx-sender }
      { amount: (+ current-investment amount) }
    )
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { 
        total-raised: new-total,
        total-investors: (if is-new-investor
          (add-to-investor-list campaign-id tx-sender investor-count)
          investor-count
        )
      })
    )
    (ok true)
  )
)

(define-public (finalize-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-invalid-campaign))
    )
    (asserts! (is-eq tx-sender (get filmmaker campaign)) err-owner-only)
    (asserts! (not (get finalized campaign)) err-already-finalized)
    (asserts! (> stacks-block-height (get deadline campaign)) err-deadline-not-passed)
    (let
      (
        (goal-reached (>= (get total-raised campaign) (get funding-goal campaign)))
      )
      (map-set campaigns
        { campaign-id: campaign-id }
        (merge campaign {
          finalized: true,
          successful: goal-reached
        })
      )
      (ok goal-reached)
    )
  )
)

(define-public (withdraw-funds (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-invalid-campaign))
    )
    (asserts! (is-eq tx-sender (get filmmaker campaign)) err-owner-only)
    (asserts! (get finalized campaign) err-campaign-not-finalized)
    (asserts! (get successful campaign) err-campaign-failed)
    (asserts! (not (get funds-withdrawn campaign)) err-already-withdrawn)
    (let
      (
        (amount (get total-raised campaign))
      )
      (try! (as-contract (stx-transfer? amount tx-sender (get filmmaker campaign))))
      (map-set campaigns
        { campaign-id: campaign-id }
        (merge campaign { funds-withdrawn: true })
      )
      (ok amount)
    )
  )
)

(define-public (claim-refund (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-invalid-campaign))
      (investment (get-investment-amount campaign-id tx-sender))
    )
    (asserts! (get finalized campaign) err-campaign-not-finalized)
    (asserts! (not (get successful campaign)) err-campaign-active)
    (asserts! (> investment u0) err-no-investment)
    (try! (as-contract (stx-transfer? investment tx-sender tx-sender)))
    (map-delete investments { campaign-id: campaign-id, investor: tx-sender })
    (ok investment)
  )
)

(define-public (record-sale (campaign-id uint) (sale-amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-invalid-campaign))
      (current-sales (get-total-sales campaign-id))
      (investor-count (get total-investors campaign))
    )
    (asserts! (is-eq tx-sender (get filmmaker campaign)) err-owner-only)
    (asserts! (get finalized campaign) err-campaign-not-finalized)
    (asserts! (get successful campaign) err-campaign-failed)
    (asserts! (> sale-amount u0) err-invalid-amount)
    (map-set total-sales
      { campaign-id: campaign-id }
      { amount: (+ current-sales sale-amount) }
    )
    (begin
      (fold distribute-profit-to-investor
        (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19
              u20 u21 u22 u23 u24 u25 u26 u27 u28 u29 u30 u31 u32 u33 u34 u35 u36 u37 u38 u39
              u40 u41 u42 u43 u44 u45 u46 u47 u48 u49 u50 u51 u52 u53 u54 u55 u56 u57 u58 u59
              u60 u61 u62 u63 u64 u65 u66 u67 u68 u69 u70 u71 u72 u73 u74 u75 u76 u77 u78 u79
              u80 u81 u82 u83 u84 u85 u86 u87 u88 u89 u90 u91 u92 u93 u94 u95 u96 u97 u98 u99)
        { campaign-id: campaign-id, sale-amount: sale-amount, total-raised: (get total-raised campaign) }
      )
      (ok sale-amount)
    )
  )
)

(define-public (withdraw-profits (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-invalid-campaign))
      (profit-balance (get-investor-profit-balance campaign-id tx-sender))
    )
    (asserts! (get finalized campaign) err-campaign-not-finalized)
    (asserts! (get successful campaign) err-campaign-failed)
    (asserts! (> profit-balance u0) err-no-profits)
    (try! (as-contract (stx-transfer? profit-balance tx-sender tx-sender)))
    (map-set profit-balances
      { campaign-id: campaign-id, investor: tx-sender }
      { balance: u0 }
    )
    (ok profit-balance)
  )
)

;; title: film-fund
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

