;; Citizen Registry Contract for ConsDAO
;; Manages citizen registration, verification, and voting eligibility

;; ====================
;; CONSTANTS AND ERROR CODES
;; ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INVALID-REGISTRATION (err u103))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u104))
(define-constant ERR-REGISTRATION-CLOSED (err u105))
(define-constant ERR-INVALID-PARAMETER (err u106))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MINIMUM-REPUTATION u0)
(define-constant REGISTRATION-FEE u1000000) ;; 1 STX in microstacks
(define-constant MAX-CITIZENS u10000)
(define-constant REPUTATION-BOOST-VOTING u10)
(define-constant REPUTATION-BOOST-PROPOSAL u25)

;; ====================
;; DATA STRUCTURES
;; ====================

;; Citizen data structure
(define-map citizens
  principal
  {
    registered-at: uint,
    reputation: uint,
    votes-cast: uint,
    proposals-submitted: uint,
    is-active: bool,
    last-activity: uint
  }
)

;; Registry statistics
(define-map registry-stats
  { key: (string-ascii 20) }
  { value: uint }
)

;; Registration settings
(define-map registration-settings
  { setting: (string-ascii 30) }
  { enabled: bool, value: uint }
)

;; Citizen activity log for reputation tracking
(define-map citizen-activities
  { citizen: principal, activity-id: uint }
  {
    activity-type: (string-ascii 20),
    timestamp: uint,
    reputation-delta: int
  }
)

;; ====================
;; DATA VARIABLES
;; ====================

(define-data-var total-citizens uint u0)
(define-data-var next-activity-id uint u1)
(define-data-var registration-open bool true)
(define-data-var governance-contract (optional principal) none)

;; ====================
;; PRIVATE FUNCTIONS
;; ====================

;; Initialize registry statistics
(define-private (init-registry-stats)
  (begin
    (map-set registry-stats { key: "total-votes" } { value: u0 })
    (map-set registry-stats { key: "total-proposals" } { value: u0 })
    (map-set registry-stats { key: "active-citizens" } { value: u0 })
    true
  )
)

;; Update registry statistics
(define-private (update-registry-stat (key (string-ascii 20)) (increment uint))
  (let
    ((current-stat (default-to { value: u0 } (map-get? registry-stats { key: key }))))
    (map-set registry-stats 
             { key: key } 
             { value: (+ (get value current-stat) increment) })
  )
)

;; Record citizen activity for reputation tracking
(define-private (record-activity (citizen principal) (activity-type (string-ascii 20)) (reputation-delta int))
  (let
    ((activity-id (var-get next-activity-id)))
    (map-set citizen-activities
             { citizen: citizen, activity-id: activity-id }
             {
               activity-type: activity-type,
               timestamp: stacks-block-height,
               reputation-delta: reputation-delta
             })
    (var-set next-activity-id (+ activity-id u1))
    true
  )
)

;; Calculate reputation based on activities
(define-private (calculate-base-reputation (votes-cast uint) (proposals-submitted uint))
  (+ 
    (* votes-cast REPUTATION-BOOST-VOTING)
    (* proposals-submitted REPUTATION-BOOST-PROPOSAL)
  )
)

;; Validate registration parameters
(define-private (validate-registration-params (citizen principal))
  (and
    (var-get registration-open)
    (< (var-get total-citizens) MAX-CITIZENS)
    (is-none (map-get? citizens citizen))
  )
)

;; ====================
;; PUBLIC FUNCTIONS
;; ====================

;; Register a new citizen
(define-public (register-citizen)
  (let
    ((citizen tx-sender)
     (current-height stacks-block-height))
    (asserts! (validate-registration-params citizen) ERR-INVALID-REGISTRATION)
    (asserts! (>= (stx-get-balance tx-sender) REGISTRATION-FEE) ERR-INSUFFICIENT-REPUTATION)
    
    ;; Transfer registration fee
    (try! (stx-transfer? REGISTRATION-FEE tx-sender (as-contract tx-sender)))
    
    ;; Create citizen record
    (map-set citizens citizen
             {
               registered-at: current-height,
               reputation: u0,
               votes-cast: u0,
               proposals-submitted: u0,
               is-active: true,
               last-activity: current-height
             })
    
    ;; Update statistics
    (var-set total-citizens (+ (var-get total-citizens) u1))
    (update-registry-stat "active-citizens" u1)
    
    ;; Record registration activity
    (record-activity citizen "registration" 0)
    
    (ok citizen)
  )
)

;; Update citizen reputation after voting
(define-public (update-reputation-voting (citizen principal))
  (let
    ((citizen-data (unwrap! (map-get? citizens citizen) ERR-NOT-REGISTERED))
     (new-votes (+ (get votes-cast citizen-data) u1))
     (new-reputation (+ (get reputation citizen-data) REPUTATION-BOOST-VOTING)))
    
    ;; Only governance contract can update reputation
    (asserts! (is-eq tx-sender (unwrap! (var-get governance-contract) ERR-NOT-AUTHORIZED)) ERR-NOT-AUTHORIZED)
    
    ;; Update citizen data
    (map-set citizens citizen
             (merge citizen-data
                    {
                      votes-cast: new-votes,
                      reputation: new-reputation,
                      last-activity: stacks-block-height
                    }))
    
    ;; Update statistics
    (update-registry-stat "total-votes" u1)
    
    ;; Record activity
    (record-activity citizen "vote-cast" (to-int REPUTATION-BOOST-VOTING))
    
    (ok new-reputation)
  )
)

;; Update citizen reputation after proposal submission
(define-public (update-reputation-proposal (citizen principal))
  (let
    ((citizen-data (unwrap! (map-get? citizens citizen) ERR-NOT-REGISTERED))
     (new-proposals (+ (get proposals-submitted citizen-data) u1))
     (new-reputation (+ (get reputation citizen-data) REPUTATION-BOOST-PROPOSAL)))
    
    ;; Only governance contract can update reputation
    (asserts! (is-eq tx-sender (unwrap! (var-get governance-contract) ERR-NOT-AUTHORIZED)) ERR-NOT-AUTHORIZED)
    
    ;; Update citizen data
    (map-set citizens citizen
             (merge citizen-data
                    {
                      proposals-submitted: new-proposals,
                      reputation: new-reputation,
                      last-activity: stacks-block-height
                    }))
    
    ;; Update statistics
    (update-registry-stat "total-proposals" u1)
    
    ;; Record activity
    (record-activity citizen "proposal-submitted" (to-int REPUTATION-BOOST-PROPOSAL))
    
    (ok new-reputation)
  )
)

;; Set governance contract address (only owner)
(define-public (set-governance-contract (contract-address principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set governance-contract (some contract-address))
    (ok contract-address)
  )
)

;; Toggle registration status (only owner)
(define-public (toggle-registration)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set registration-open (not (var-get registration-open)))
    (ok (var-get registration-open))
  )
)

;; Deactivate citizen (only governance contract)
(define-public (deactivate-citizen (citizen principal))
  (let
    ((citizen-data (unwrap! (map-get? citizens citizen) ERR-NOT-REGISTERED)))
    
    (asserts! (is-eq tx-sender (unwrap! (var-get governance-contract) ERR-NOT-AUTHORIZED)) ERR-NOT-AUTHORIZED)
    
    (map-set citizens citizen
             (merge citizen-data { is-active: false }))
    
    (ok true)
  )
)

;; ====================
;; READ-ONLY FUNCTIONS
;; ====================

;; Check if citizen is registered and active
(define-read-only (is-eligible-voter (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data (and (get is-active citizen-data) 
                      (>= (get reputation citizen-data) MINIMUM-REPUTATION))
    false
  )
)

;; Get citizen information
(define-read-only (get-citizen-info (citizen principal))
  (map-get? citizens citizen)
)

;; Get total number of registered citizens
(define-read-only (get-total-citizens)
  (var-get total-citizens)
)

;; Get registry statistics
(define-read-only (get-registry-stat (key (string-ascii 20)))
  (map-get? registry-stats { key: key })
)

;; Get citizen reputation
(define-read-only (get-citizen-reputation (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data (ok (get reputation citizen-data))
    ERR-NOT-REGISTERED
  )
)

;; Check if registration is open
(define-read-only (is-registration-open)
  (var-get registration-open)
)

;; Get governance contract address
(define-read-only (get-governance-contract)
  (var-get governance-contract)
)

;; Get citizen activity history
(define-read-only (get-citizen-activity (citizen principal) (activity-id uint))
  (map-get? citizen-activities { citizen: citizen, activity-id: activity-id })
)

;; Calculate voting power based on reputation
(define-read-only (calculate-voting-power (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data 
      (if (get is-active citizen-data)
          (ok (+ u1 (/ (get reputation citizen-data) u100))) ;; Base vote + reputation bonus
          (err u0))
    (err u0)
  )
)

;; Check if citizen has minimum activity
(define-read-only (has-minimum-activity (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data (>= (- stacks-block-height (get last-activity citizen-data)) u144) ;; 1 day in blocks
    false
  )
)

;; ====================
;; CONTRACT INITIALIZATION
;; ====================

;; Initialize the contract
(init-registry-stats)

;; title: citizen-registry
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

