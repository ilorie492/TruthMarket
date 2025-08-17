;; TruthMarket Smart Contract - Decentralized Truth Discovery Platform

;; Define constants
(define-constant truth-arbiter tx-sender)
(define-constant minimum-conviction-threshold u100000) ;; Minimum conviction amount (100,000 microSTX)
(define-constant oracle-commission-rate u2) ;; 2% oracle commission
(define-constant max-proposition-id u1000000) ;; Maximum proposition ID

;; Define error constants
(define-constant ERROR_UNAUTHORIZED_ORACLE (err u100))
(define-constant ERROR_PROPOSITION_CRYSTALLIZED (err u101))
(define-constant ERROR_PROPOSITION_PENDING (err u102))
(define-constant ERROR_INSUFFICIENT_CONVICTION (err u103))
(define-constant ERROR_INADEQUATE_BALANCE (err u104))
(define-constant ERROR_PROPOSITION_NULLIFIED (err u105))
(define-constant ERROR_INVALID_OUTCOME_PATH (err u106))
(define-constant ERROR_INVALID_PROPOSITION_ID (err u107))
(define-constant ERROR_INVALID_CRYSTALLIZATION_BLOCK (err u108))
(define-constant ERROR_INVALID_HYPOTHESIS (err u109))
(define-constant ERROR_INVALID_NARRATIVE (err u110))

;; Define data maps
(define-map proposition-ledger
  { proposition-id: uint }
  {
    hypothesis-statement: (string-ascii 256),
    narrative-context: (string-ascii 1024),
    crystallization-block: uint,
    verified-outcome: (optional uint),
    conviction-pools: (list 20 uint),
    truth-crystallized: bool,
    proposition-nullified: bool
  }
)

(define-map conviction-registry
  { proposition-id: uint, truth-seeker: principal }
  {
    conviction-allocation: (list 20 uint)
  }
)

(define-map outcome-possibilities
  { proposition-id: uint }
  {
    potential-outcomes: (list 20 (string-ascii 64))
  }
)

;; Define variables
(define-data-var proposition-sequence uint u0)

;; Helper functions

(define-private (is-valid-proposition-id (id uint))
  (and (> id u0) (<= id max-proposition-id))
)

(define-private (is-valid-hypothesis (hypothesis (string-ascii 256)))
  (> (len hypothesis) u0)
)

(define-private (is-valid-narrative (narrative (string-ascii 1024)))
  (> (len narrative) u0)
)

(define-private (is-valid-crystallization-block (crystal-block uint))
  (> crystal-block block-height)
)

;; Custom maximum function
(define-private (discover-maximum (first-value uint) (second-value uint))
  (if (> first-value second-value) first-value second-value)
)

;; Helper function to safely get an element from a list or return a default value
(define-private (extract-pool-element (conviction-pools (list 20 uint)) (pool-index uint) (fallback-value uint))
  (default-to fallback-value (element-at? conviction-pools pool-index))
)

;; Custom take function
(define-private (harvest-prefix (element-count uint) (conviction-pools (list 20 uint)))
  (let ((pool-length (len conviction-pools)))
    (if (>= element-count pool-length)
      conviction-pools
      (concat (list) (unwrap-panic (slice? conviction-pools u0 element-count)))
    )
  )
)

;; Custom drop function
(define-private (discard-prefix (element-count uint) (conviction-pools (list 20 uint)))
  (let ((pool-length (len conviction-pools)))
    (if (>= element-count pool-length)
      (list)
      (concat (list) (unwrap-panic (slice? conviction-pools element-count pool-length)))
    )
  )
)

;; Helper function to update a value at a specific index in a list
(define-private (mutate-pool-element (conviction-pools (list 20 uint)) (pool-index uint) (updated-value uint))
  (let ((prefix-pools (harvest-prefix pool-index conviction-pools))
        (suffix-pools (discard-prefix (+ pool-index u1) conviction-pools)))
    (unwrap-panic (as-max-len? (concat (concat prefix-pools (list updated-value)) suffix-pools) u20))
  )
)

;; Functions

;; Create a new truth proposition
(define-public (forge-truth-proposition (hypothesis-statement (string-ascii 256)) (narrative-context (string-ascii 1024)) (crystallization-block uint) (outcome-paths (list 20 (string-ascii 64))))
  (let
    (
      (proposition-id (var-get proposition-sequence))
      (outcome-diversity (len outcome-paths))
      (virgin-conviction-pools (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0))
    )
    (asserts! (> outcome-diversity u1) ERROR_INVALID_OUTCOME_PATH)
    (asserts! (is-valid-hypothesis hypothesis-statement) ERROR_INVALID_HYPOTHESIS)
    (asserts! (is-valid-narrative narrative-context) ERROR_INVALID_NARRATIVE)
    (asserts! (is-valid-crystallization-block crystallization-block) ERROR_INVALID_CRYSTALLIZATION_BLOCK)
    (map-set proposition-ledger
      { proposition-id: proposition-id }
      {
        hypothesis-statement: hypothesis-statement,
        narrative-context: narrative-context,
        crystallization-block: crystallization-block,
        verified-outcome: none,
        conviction-pools: virgin-conviction-pools,
        truth-crystallized: false,
        proposition-nullified: false
      }
    )
    (map-set outcome-possibilities
      { proposition-id: proposition-id }
      {
        potential-outcomes: outcome-paths
      }
    )
    (var-set proposition-sequence (+ proposition-id u1))
    (ok proposition-id)
  )
)

;; Place conviction on a truth proposition
(define-public (channel-conviction (proposition-id uint) (chosen-outcome-index uint) (conviction-magnitude uint))
  (let
    (
      (proposition-data (unwrap! (map-get? proposition-ledger { proposition-id: proposition-id }) ERROR_INVALID_PROPOSITION_ID))
      (outcome-data (unwrap! (map-get? outcome-possibilities { proposition-id: proposition-id }) ERROR_INVALID_PROPOSITION_ID))
      (existing-conviction (default-to { conviction-allocation: (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0 u0) } 
        (map-get? conviction-registry { proposition-id: proposition-id, truth-seeker: tx-sender })))
    )
    (asserts! (is-valid-proposition-id proposition-id) ERROR_INVALID_PROPOSITION_ID)
    (asserts! (not (get truth-crystallized proposition-data)) ERROR_PROPOSITION_CRYSTALLIZED)
    (asserts! (not (get proposition-nullified proposition-data)) ERROR_PROPOSITION_NULLIFIED)
    (asserts! (>= conviction-magnitude minimum-conviction-threshold) ERROR_INSUFFICIENT_CONVICTION)
    (asserts! (<= conviction-magnitude (stx-get-balance tx-sender)) ERROR_INADEQUATE_BALANCE)
    (asserts! (< chosen-outcome-index (len (get potential-outcomes outcome-data))) ERROR_INVALID_OUTCOME_PATH)
    
    (let
      (
        (current-pool-conviction (extract-pool-element (get conviction-pools proposition-data) chosen-outcome-index u0))
        (amplified-pool-conviction (+ current-pool-conviction conviction-magnitude))
        (evolved-conviction-pools (mutate-pool-element (get conviction-pools proposition-data) chosen-outcome-index amplified-pool-conviction))
        (current-seeker-conviction (extract-pool-element (get conviction-allocation existing-conviction) chosen-outcome-index u0))
        (amplified-seeker-conviction (+ current-seeker-conviction conviction-magnitude))
        (evolved-seeker-allocation (mutate-pool-element (get conviction-allocation existing-conviction) chosen-outcome-index amplified-seeker-conviction))
      )
      (map-set proposition-ledger { proposition-id: proposition-id }
        (merge proposition-data { conviction-pools: evolved-conviction-pools })
      )
      
      (map-set conviction-registry
        { proposition-id: proposition-id, truth-seeker: tx-sender }
        { conviction-allocation: evolved-seeker-allocation }
      )
      
      (stx-transfer? conviction-magnitude tx-sender (as-contract tx-sender))
    )
  )
)

;; Crystallize truth for a proposition
(define-public (crystallize-truth-proposition (proposition-id uint) (verified-outcome-index uint))
  (let
    (
      (proposition-data (unwrap! (map-get? proposition-ledger { proposition-id: proposition-id }) ERROR_INVALID_PROPOSITION_ID))
      (outcome-data (unwrap! (map-get? outcome-possibilities { proposition-id: proposition-id }) ERROR_INVALID_PROPOSITION_ID))
    )
    (asserts! (is-valid-proposition-id proposition-id) ERROR_INVALID_PROPOSITION_ID)
    (asserts! (is-eq tx-sender truth-arbiter) ERROR_UNAUTHORIZED_ORACLE)
    (asserts! (not (get truth-crystallized proposition-data)) ERROR_PROPOSITION_CRYSTALLIZED)
    (asserts! (not (get proposition-nullified proposition-data)) ERROR_PROPOSITION_NULLIFIED)
    (asserts! (>= block-height (get crystallization-block proposition-data)) ERROR_UNAUTHORIZED_ORACLE)
    (asserts! (< verified-outcome-index (len (get potential-outcomes outcome-data))) ERROR_INVALID_OUTCOME_PATH)
    
    (map-set proposition-ledger { proposition-id: proposition-id }
      (merge proposition-data {
        verified-outcome: (some verified-outcome-index),
        truth-crystallized: true
      })
    )
    (ok true)
  )
)

;; Nullify a truth proposition
(define-public (nullify-truth-proposition (proposition-id uint))
  (let
    (
      (proposition-data (unwrap! (map-get? proposition-ledger { proposition-id: proposition-id }) ERROR_INVALID_PROPOSITION_ID))
    )
    (asserts! (is-valid-proposition-id proposition-id) ERROR_INVALID_PROPOSITION_ID)
    (asserts! (is-eq tx-sender truth-arbiter) ERROR_UNAUTHORIZED_ORACLE)
    (asserts! (not (get truth-crystallized proposition-data)) ERROR_PROPOSITION_CRYSTALLIZED)
    (asserts! (not (get proposition-nullified proposition-data)) ERROR_PROPOSITION_NULLIFIED)
    
    (map-set proposition-ledger { proposition-id: proposition-id }
      (merge proposition-data {
        proposition-nullified: true
      })
    )
    (ok true)
  )
)

;; Withdraw partial conviction before truth crystallization
(define-public (extract-partial-conviction (proposition-id uint) (outcome-index uint) (extraction-amount uint))
  (let
    (
      (proposition-data (unwrap! (map-get? proposition-ledger { proposition-id: proposition-id }) ERROR_INVALID_PROPOSITION_ID))
      (seeker-conviction (unwrap! (map-get? conviction-registry { proposition-id: proposition-id, truth-seeker: tx-sender }) ERROR_INVALID_PROPOSITION_ID))
    )
    (asserts! (is-valid-proposition-id proposition-id) ERROR_INVALID_PROPOSITION_ID)
    (asserts! (not (get truth-crystallized proposition-data)) ERROR_PROPOSITION_CRYSTALLIZED)
    (asserts! (not (get proposition-nullified proposition-data)) ERROR_PROPOSITION_NULLIFIED)
    (asserts! (< outcome-index (len (get conviction-allocation seeker-conviction))) ERROR_INVALID_OUTCOME_PATH)
    (let
      (
        (current-conviction-amount (extract-pool-element (get conviction-allocation seeker-conviction) outcome-index u0))
      )
      (asserts! (>= current-conviction-amount extraction-amount) ERROR_INSUFFICIENT_CONVICTION)
      
      (let
        (
          (diminished-conviction-pools (mutate-pool-element (get conviction-pools proposition-data) outcome-index 
            (- (extract-pool-element (get conviction-pools proposition-data) outcome-index u0) extraction-amount)))
          (diminished-seeker-allocation (mutate-pool-element (get conviction-allocation seeker-conviction) outcome-index 
            (- current-conviction-amount extraction-amount)))
        )
        (map-set proposition-ledger { proposition-id: proposition-id }
          (merge proposition-data { conviction-pools: diminished-conviction-pools })
        )
        
        (map-set conviction-registry
          { proposition-id: proposition-id, truth-seeker: tx-sender }
          { conviction-allocation: diminished-seeker-allocation }
        )
        
        (as-contract (stx-transfer? extraction-amount (as-contract tx-sender) tx-sender))
      )
    )
  )
)

;; Claim truth rewards or refund
(define-public (harvest-truth-rewards (proposition-id uint))
  (let
    (
      (proposition-data (unwrap! (map-get? proposition-ledger { proposition-id: proposition-id }) ERROR_INVALID_PROPOSITION_ID))
      (seeker-conviction (unwrap! (map-get? conviction-registry { proposition-id: proposition-id, truth-seeker: tx-sender }) ERROR_INVALID_PROPOSITION_ID))
    )
    (asserts! (is-valid-proposition-id proposition-id) ERROR_INVALID_PROPOSITION_ID)
    (asserts! (or (get truth-crystallized proposition-data) (get proposition-nullified proposition-data)) ERROR_PROPOSITION_PENDING)
    
    (if (get proposition-nullified proposition-data)
      (let
        (
          (total-refund (fold + (get conviction-allocation seeker-conviction) u0))
        )
        (map-delete conviction-registry { proposition-id: proposition-id, truth-seeker: tx-sender })
        (as-contract (stx-transfer? total-refund (as-contract tx-sender) tx-sender))
      )
      (let
        (
          (verified-outcome-index (unwrap! (get verified-outcome proposition-data) ERROR_PROPOSITION_PENDING))
          (truth-seeker-conviction (extract-pool-element (get conviction-allocation seeker-conviction) verified-outcome-index u0))
          (total-truth-pool (extract-pool-element (get conviction-pools proposition-data) verified-outcome-index u0))
          (total-proposition-pool (fold + (get conviction-pools proposition-data) u0))
          (gross-truth-reward (/ (* truth-seeker-conviction total-proposition-pool) total-truth-pool))
          (oracle-commission (/ (* gross-truth-reward oracle-commission-rate) u100))
          (net-truth-reward (- gross-truth-reward oracle-commission))
        )
        (map-delete conviction-registry { proposition-id: proposition-id, truth-seeker: tx-sender })
        (as-contract (stx-transfer? net-truth-reward (as-contract tx-sender) tx-sender))
      )
    )
  )
)

;; Temporal automatic crystallization
(define-public (auto-crystallize-propositions (max-propositions-to-process uint))
  (let
    (
      (total-propositions (var-get proposition-sequence))
      (initial-state { current-proposition-id: u0, total-proposition-count: total-propositions, remaining-iterations: max-propositions-to-process })
    )
    (ok (get current-proposition-id (fold process-proposition-crystallization
                              (list initial-state)
                              initial-state)))
  )
)

(define-private (process-proposition-crystallization
  (current-state { current-proposition-id: uint, total-proposition-count: uint, remaining-iterations: uint }) 
  (accumulator { current-proposition-id: uint, total-proposition-count: uint, remaining-iterations: uint })
)
  (let (
    (current-proposition-id (get current-proposition-id current-state))
    (total-propositions (get total-proposition-count current-state))
    (remaining-iterations (get remaining-iterations current-state))
  )
    (if (and (< current-proposition-id total-propositions) (> remaining-iterations u0))
      (let
        (
          (proposition-data (map-get? proposition-ledger { proposition-id: current-proposition-id }))
        )
        (if (is-some proposition-data)
          (let
            (
              (proposition-crystallized (match proposition-data prop-info (crystallize-if-expired current-proposition-id prop-info) false))
            )
            { 
              current-proposition-id: (+ current-proposition-id u1),
              total-proposition-count: total-propositions,
              remaining-iterations: (- remaining-iterations u1)
            }
          )
          { 
            current-proposition-id: (+ current-proposition-id u1),
            total-proposition-count: total-propositions,
            remaining-iterations: (- remaining-iterations u1)
          }
        )
      )
      current-state
    )
  )
)

(define-private (crystallize-if-expired (proposition-id uint) (proposition-data { hypothesis-statement: (string-ascii 256), narrative-context: (string-ascii 1024), crystallization-block: uint, verified-outcome: (optional uint), conviction-pools: (list 20 uint), truth-crystallized: bool, proposition-nullified: bool }))
  (if (and (>= block-height (get crystallization-block proposition-data)) 
           (not (get truth-crystallized proposition-data)) 
           (not (get proposition-nullified proposition-data)))
    (let
      (
        (dominant-outcome-index (discover-dominant-outcome (get conviction-pools proposition-data)))
      )
      (map-set proposition-ledger 
        { proposition-id: proposition-id }
        (merge proposition-data {
          verified-outcome: (some dominant-outcome-index),
          truth-crystallized: true
        })
      )
      true
    )
    false
  )
)

(define-private (discover-dominant-outcome (conviction-pools (list 20 uint)))
  (let
    (
      (maximum-conviction (fold discover-maximum conviction-pools u0))
    )
    (unwrap-panic (index-of conviction-pools maximum-conviction))
  )
)

;; Read-only functions

;; Get truth proposition details
(define-read-only (get-proposition-details (proposition-id uint))
  (map-get? proposition-ledger { proposition-id: proposition-id })
)

;; Get truth proposition outcomes
(define-read-only (get-proposition-outcomes (proposition-id uint))
  (map-get? outcome-possibilities { proposition-id: proposition-id })
)

;; Get truth seeker conviction details
(define-read-only (get-seeker-conviction-details (proposition-id uint) (truth-seeker principal))
  (map-get? conviction-registry { proposition-id: proposition-id, truth-seeker: truth-seeker })
)

;; Get contract balance
(define-read-only (get-truth-vault-balance)
  (stx-get-balance (as-contract tx-sender))
)