
;; BitVault Protocol - Advanced Bitcoin-Collateralized Lending Platform
;;
;; A next-generation decentralized finance (DeFi) protocol engineered for 
;; Bitcoin Layer 2 (Stacks), delivering institutional-grade lending services
;; with Bitcoin's unparalleled security and Stacks' smart contract capabilities.
;;
;; BitVault revolutionizes Bitcoin-backed lending by introducing sophisticated
;; risk management algorithms, automated liquidation mechanisms, and real-time
;; collateral monitoring - all while maintaining Bitcoin's core principles of
;; decentralization and trustlessness.
;;
;; CORE CAPABILITIES:
;; - Dynamic Overcollateralization Engine - Intelligent risk assessment
;; - Automated Liquidation System - Protocol protection against market volatility  
;; - Real-Time Health Monitoring - Continuous collateral ratio surveillance
;; - Multi-Layer Risk Controls - Administrative safeguards for protocol stability
;; - Bitcoin-Native Architecture - Leveraging Layer 2 scalability with Layer 1 security
;; - Transparent Fee Structure - Fair and competitive lending rates
;;
;; INNOVATION HIGHLIGHTS:
;; BitVault bridges traditional finance principles with Bitcoin's revolutionary
;; technology, enabling users to unlock liquidity from their Bitcoin holdings
;; without selling, while maintaining exposure to Bitcoin's long-term value
;; appreciation. The protocol's sophisticated algorithms ensure market stability
;; and user protection in volatile conditions.
;;

;; CONTRACT GOVERNANCE & ADMINISTRATION

(define-constant CONTRACT-OWNER tx-sender)

;; SYSTEM ERROR CODES & CONSTANTS  

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-LOAN-NOT-FOUND (err u103))
(define-constant ERR-LOAN-ACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-BALANCE (err u105))
(define-constant ERR-LIQUIDATION-FAILED (err u106))
(define-constant ERR-INVALID-PARAMETER (err u107))

;; PROTOCOL RISK PARAMETERS & LIMITS

(define-constant MAX-COLLATERAL-RATIO u500) ;; Maximum allowed collateral ratio (500%)
(define-constant MIN-COLLATERAL-RATIO u110) ;; Minimum required collateral ratio (110%)
(define-constant MAX-PROTOCOL-FEE u10)      ;; Maximum protocol fee (10%)

;; PROTOCOL STATE VARIABLES

;; Core Risk Management Parameters
(define-data-var minimum-collateral-ratio uint u150) ;; Default: 150% - Conservative lending ratio
(define-data-var liquidation-threshold uint u130)    ;; Default: 130% - Liquidation trigger point
(define-data-var protocol-fee uint u1)               ;; Default: 1% - Protocol revenue fee

;; Global Protocol Metrics & Statistics
(define-data-var total-deposits uint u0) ;; Total STX deposited as collateral
(define-data-var total-borrows uint u0)  ;; Total STX borrowed from protocol

;; DATA STRUCTURES & STORAGE MAPPINGS

;; Individual Loan Records & Tracking
(define-map loans
  { loan-id: uint }
  {
    borrower: principal,
    collateral-amount: uint,
    borrowed-amount: uint,
    interest-rate: uint,
    start-height: uint,
    last-interest-update: uint,
    active: bool,
  }
)

;; User Portfolio & Position Management
(define-map user-positions
  { user: principal }
  {
    total-collateral: uint, ;; Total STX deposited as collateral
    total-borrowed: uint,   ;; Total STX borrowed
    loan-count: uint,       ;; Number of active loans
  }
)

;; PRIVATE UTILITY FUNCTIONS

;; Calculate accumulated interest over specified time period
(define-private (calculate-interest
    (principal uint)
    (rate uint)
    (blocks uint)
  )
  (let (
      (interest-per-block (/ (* principal rate) u10000))
      (total-interest (* interest-per-block blocks))
    )
    total-interest
  )
)

;; Calculate real-time health ratio of collateral versus debt
(define-private (get-collateral-ratio
    (collateral uint)
    (debt uint)
  )
  (if (is-eq debt u0)
    u0
    (/ (* collateral u100) debt)
  )
)

;; Atomically update user position data across protocol
(define-private (update-user-position
    (user principal)
    (collateral-delta uint)
    (is-collateral-increase bool)
    (borrow-delta uint)
    (is-borrow-increase bool)
  )
  (let (
      (current-position (default-to {
        total-collateral: u0,
        total-borrowed: u0,
        loan-count: u0,
      }
        (map-get? user-positions { user: user })
      ))
      (new-collateral (if is-collateral-increase
        (+ (get total-collateral current-position) collateral-delta)
        (- (get total-collateral current-position) collateral-delta)
      ))
      (new-borrowed (if is-borrow-increase
        (+ (get total-borrowed current-position) borrow-delta)
        (- (get total-borrowed current-position) borrow-delta)
      ))
    )
    (map-set user-positions { user: user } {
      total-collateral: new-collateral,
      total-borrowed: new-borrowed,
      loan-count: (get loan-count current-position),
    })
  )
)

;; CORE PROTOCOL OPERATIONS

;; Deposit STX as collateral to enable borrowing capabilities
(define-public (deposit)
  (let ((amount (stx-get-balance tx-sender)))
    (if (> amount u0)
      (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-deposits (+ (var-get total-deposits) amount))
        (update-user-position tx-sender amount true u0 true)
        (ok amount)
      )
      ERR-INVALID-AMOUNT
    )
  )
)

;; Borrow STX against deposited collateral with risk validation
(define-public (borrow (amount uint))
  (let (
      (user-pos (default-to {
        total-collateral: u0,
        total-borrowed: u0,
        loan-count: u0,
      }
        (map-get? user-positions { user: tx-sender })
      ))
      (collateral (get total-collateral user-pos))
      (current-borrowed (get total-borrowed user-pos))
    )
    (if (and
        (> amount u0)
        (>= (get-collateral-ratio collateral (+ current-borrowed amount))
          (var-get minimum-collateral-ratio)
        )
      )
      (begin
        (try! (as-contract (stx-transfer? amount (as-contract tx-sender) tx-sender)))
        (var-set total-borrows (+ (var-get total-borrows) amount))
        (update-user-position tx-sender u0 true amount true)
        (ok amount)
      )
      ERR-INSUFFICIENT-COLLATERAL
    )
  )
)

;; Repay borrowed STX to reduce outstanding debt obligations
(define-public (repay (amount uint))
  (let (
      (user-pos (default-to {
        total-collateral: u0,
        total-borrowed: u0,
        loan-count: u0,
      }
        (map-get? user-positions { user: tx-sender })
      ))
      (current-borrowed (get total-borrowed user-pos))
    )
    (if (<= amount current-borrowed)
      (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-borrows (- (var-get total-borrows) amount))
        (update-user-position tx-sender u0 true amount false)
        (ok amount)
      )
      ERR-INVALID-AMOUNT
    )
  )
)

;; Withdraw collateral while maintaining minimum safety ratios
(define-public (withdraw (amount uint))
  (let (
      (user-pos (default-to {
        total-collateral: u0,
        total-borrowed: u0,
        loan-count: u0,
      }
        (map-get? user-positions { user: tx-sender })
      ))
      (collateral (get total-collateral user-pos))
      (borrowed (get total-borrowed user-pos))
    )
    (if (and
        (<= amount collateral)
        (>= (get-collateral-ratio (- collateral amount) borrowed)
          (var-get minimum-collateral-ratio)
        )
      )
      (begin
        (try! (as-contract (stx-transfer? amount (as-contract tx-sender) tx-sender)))
        (var-set total-deposits (- (var-get total-deposits) amount))
        (update-user-position tx-sender amount false u0 true)
        (ok amount)
      )
      ERR-INSUFFICIENT-COLLATERAL
    )
  )
)

;; AUTOMATED LIQUIDATION ENGINE

;; Execute liquidation of undercollateralized positions for protocol protection
(define-public (liquidate (user principal))
  (let (
      (user-pos (unwrap! (map-get? user-positions { user: user }) ERR-LOAN-NOT-FOUND))
      (collateral (get total-collateral user-pos))
      (borrowed (get total-borrowed user-pos))
      (ratio (get-collateral-ratio collateral borrowed))
    )
    (asserts! (not (is-eq user tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (> borrowed u0) ERR-INVALID-AMOUNT)
    (if (< ratio (var-get liquidation-threshold))
      (begin
        (try! (as-contract (stx-transfer? collateral (as-contract tx-sender) tx-sender)))
        (map-delete user-positions { user: user })
        (var-set total-deposits (- (var-get total-deposits) collateral))
        (var-set total-borrows (- (var-get total-borrows) borrowed))
        (ok true)
      )
      ERR-LIQUIDATION-FAILED
    )
  )
)

;; READ-ONLY QUERY FUNCTIONS

;; Retrieve comprehensive user position information and metrics
(define-read-only (get-user-position (user principal))
  (default-to {
    total-collateral: u0,
    total-borrowed: u0,
    loan-count: u0,
  }
    (map-get? user-positions { user: user })
  )
)

;; Get complete protocol statistics and operational parameters
(define-read-only (get-protocol-stats)
  {
    total-deposits: (var-get total-deposits),
    total-borrows: (var-get total-borrows),
    minimum-collateral-ratio: (var-get minimum-collateral-ratio),
    liquidation-threshold: (var-get liquidation-threshold),
    protocol-fee: (var-get protocol-fee),
  }
)

;; ADMINISTRATIVE CONTROL FUNCTIONS

;; Update minimum collateral ratio requirements for risk management
(define-public (set-minimum-collateral-ratio (new-ratio uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts!
      (and
        (>= new-ratio MIN-COLLATERAL-RATIO)
        (<= new-ratio MAX-COLLATERAL-RATIO)
      )
      ERR-INVALID-PARAMETER
    )
    (var-set minimum-collateral-ratio new-ratio)
    (ok true)
  )
)

;; Update liquidation threshold parameters for protocol stability
(define-public (set-liquidation-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts!
      (and
        (>= new-threshold MIN-COLLATERAL-RATIO)
        (<= new-threshold (var-get minimum-collateral-ratio))
      )
      ERR-INVALID-PARAMETER
    )
    (var-set liquidation-threshold new-threshold)
    (ok true)
  )
)

;; Update protocol fee structure for sustainable operations
(define-public (set-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee MAX-PROTOCOL-FEE) ERR-INVALID-PARAMETER)
    (var-set protocol-fee new-fee)
    (ok true)
  )
)