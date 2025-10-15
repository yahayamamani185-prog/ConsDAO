;; Governance Contract for ConsDAO
;; Manages constitutional amendment proposals, voting, and execution

;; ====================
;; CONSTANTS AND ERROR CODES
;; ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-VOTED (err u202))
(define-constant ERR-VOTING-CLOSED (err u203))
(define-constant ERR-VOTING-NOT-ENDED (err u204))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u205))
(define-constant ERR-ALREADY-EXECUTED (err u206))
(define-constant ERR-INSUFFICIENT-QUORUM (err u207))
(define-constant ERR-INVALID-PROPOSAL (err u208))
(define-constant ERR-INSUFFICIENT-DEPOSIT (err u209))
(define-constant ERR-CITIZEN-NOT-ELIGIBLE (err u210))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant VOTING-PERIOD u2016) ;; ~2 weeks in blocks (assuming 10 min blocks)
(define-constant PROPOSAL-DEPOSIT u5000000) ;; 5 STX in microstacks
(define-constant QUORUM-THRESHOLD u30) ;; 30% participation required
(define-constant MAJORITY-THRESHOLD u60) ;; 60% approval required
(define-constant MAX-PROPOSAL-LENGTH u500)
(define-constant MAX-TITLE-LENGTH u100)

;; Vote types
(define-constant VOTE-YES u1)
(define-constant VOTE-NO u2)
(define-constant VOTE-ABSTAIN u3)

;; Proposal status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)
(define-constant STATUS-EXPIRED u5)

;; ====================
;; DATA STRUCTURES
;; ====================

;; Proposal data structure
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    votes-abstain: uint,
    total-voters: uint,
    status: uint,
    deposit-amount: uint,
    amendment-type: (string-ascii 50),
    implementation-data: (optional (string-ascii 500))
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-type: uint,
    voting-power: uint,
    cast-at: uint
  }
)

;; Constitutional amendments storage
(define-map constitution-amendments
  uint
  {
    amendment-id: uint,
    title: (string-ascii 100),
    content: (string-ascii 500),
    enacted-at: uint,
    proposal-id: uint
  }
)

;; Governance statistics
(define-map governance-stats
  { key: (string-ascii 30) }
  { value: uint }
)

;; Citizen registry contract reference
(define-data-var citizen-registry-contract (optional principal) none)

;; ====================
;; DATA VARIABLES
;; ====================

(define-data-var next-proposal-id uint u1)
(define-data-var next-amendment-id uint u1)
(define-data-var total-proposals uint u0)
(define-data-var active-proposals uint u0)
(define-data-var governance-paused bool false)

;; ====================
;; PRIVATE FUNCTIONS
;; ====================

;; Initialize governance statistics
(define-private (init-governance-stats)
  (begin
    (map-set governance-stats { key: "total-proposals" } { value: u0 })
    (map-set governance-stats { key: "approved-proposals" } { value: u0 })
    (map-set governance-stats { key: "total-votes-cast" } { value: u0 })
    (map-set governance-stats { key: "total-amendments" } { value: u0 })
    true
  )
)

;; Update governance statistics
(define-private (update-governance-stat (key (string-ascii 30)) (increment uint))
  (let
    ((current-stat (default-to { value: u0 } (map-get? governance-stats { key: key }))))
    (map-set governance-stats 
             { key: key } 
             { value: (+ (get value current-stat) increment) })
  )
)

;; Validate proposal parameters
(define-private (validate-proposal-params (title (string-ascii 100)) (description (string-ascii 500)))
  (and
    (> (len title) u0)
    (<= (len title) MAX-TITLE-LENGTH)
    (> (len description) u0)
    (<= (len description) MAX-PROPOSAL-LENGTH)
  )
)

;; Check if citizen is eligible to vote
(define-private (is-citizen-eligible (citizen principal))
  ;; For now, return true - this would be replaced with actual contract call
  ;; when deployed with proper contract references
  true
)

;; Get voting power for citizen
(define-private (get-citizen-voting-power (citizen principal))
  ;; For now, return base voting power of 1
  ;; This would be replaced with actual contract call when deployed
  (ok u1)
)

;; Calculate if proposal meets quorum
(define-private (meets-quorum (total-voters uint) (total-citizens uint))
  (>= (* total-voters u100) (* total-citizens QUORUM-THRESHOLD))
)

;; Calculate if proposal is approved
(define-private (is-proposal-approved (votes-for uint) (total-votes uint))
  (>= (* votes-for u100) (* total-votes MAJORITY-THRESHOLD))
)

;; Finalize proposal status
(define-private (finalize-proposal-status (proposal-id uint))
  (let
    ((proposal (unwrap! (map-get? proposals proposal-id) (err u0)))
     (total-votes (+ (+ (get votes-for proposal) (get votes-against proposal)) (get votes-abstain proposal)))
     (registry-contract (unwrap! (var-get citizen-registry-contract) (err u0)))
     (total-citizens u100)) ;; Default for testing - would use actual contract call when deployed
    
    (let
      ((has-quorum (meets-quorum (get total-voters proposal) total-citizens))
       (is-approved (is-proposal-approved (get votes-for proposal) total-votes))
       (new-status (if (and has-quorum is-approved) STATUS-APPROVED STATUS-REJECTED)))
      
      ;; Update proposal status
      (map-set proposals proposal-id
               (merge proposal { status: new-status }))
      
      ;; Update statistics
      (if (is-eq new-status STATUS-APPROVED)
          (update-governance-stat "approved-proposals" u1)
          true)
      
      (ok new-status)
    )
  )
)

;; ====================
;; PUBLIC FUNCTIONS
;; ====================

;; Submit a new constitutional amendment proposal
(define-public (submit-proposal 
                (title (string-ascii 100)) 
                (description (string-ascii 500))
                (amendment-type (string-ascii 50)))
  (let
    ((proposal-id (var-get next-proposal-id))
     (proposer tx-sender)
     (current-height stacks-block-height))
    
    ;; Validate inputs
    (asserts! (not (var-get governance-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (validate-proposal-params title description) ERR-INVALID-PROPOSAL)
    (asserts! (is-citizen-eligible proposer) ERR-CITIZEN-NOT-ELIGIBLE)
    (asserts! (>= (stx-get-balance proposer) PROPOSAL-DEPOSIT) ERR-INSUFFICIENT-DEPOSIT)
    
    ;; Transfer deposit
    (try! (stx-transfer? PROPOSAL-DEPOSIT proposer (as-contract tx-sender)))
    
    ;; Create proposal
    (map-set proposals proposal-id
             {
               proposer: proposer,
               title: title,
               description: description,
               created-at: current-height,
               voting-ends-at: (+ current-height VOTING-PERIOD),
               votes-for: u0,
               votes-against: u0,
               votes-abstain: u0,
               total-voters: u0,
               status: STATUS-ACTIVE,
               deposit-amount: PROPOSAL-DEPOSIT,
               amendment-type: amendment-type,
               implementation-data: none
             })
    
    ;; Update counters and statistics
    (var-set next-proposal-id (+ proposal-id u1))
    (var-set total-proposals (+ (var-get total-proposals) u1))
    (var-set active-proposals (+ (var-get active-proposals) u1))
    (update-governance-stat "total-proposals" u1)
    
    ;; Update citizen reputation for proposal submission
    ;; Would call citizen registry contract when deployed
    u0
    
    (ok proposal-id)
  )
)

;; Cast vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-type uint))
  (let
    ((voter tx-sender)
     (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
     (voting-power-result (unwrap! (get-citizen-voting-power voter) ERR-CITIZEN-NOT-ELIGIBLE)))
    
    ;; Validate vote
    (asserts! (is-citizen-eligible voter) ERR-CITIZEN-NOT-ELIGIBLE)
    (asserts! (<= stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-VOTING-CLOSED)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: voter })) ERR-ALREADY-VOTED)
    (asserts! (or (or (is-eq vote-type VOTE-YES) (is-eq vote-type VOTE-NO)) (is-eq vote-type VOTE-ABSTAIN)) ERR-INVALID-PROPOSAL)
    
    ;; Record vote
    (map-set votes
             { proposal-id: proposal-id, voter: voter }
             {
               vote-type: vote-type,
               voting-power: voting-power-result,
               cast-at: stacks-block-height
             })
    
    ;; Update proposal vote counts
    (let
      ((updated-proposal
         (if (is-eq vote-type VOTE-YES)
             (merge proposal 
                    { 
                      votes-for: (+ (get votes-for proposal) voting-power-result),
                      total-voters: (+ (get total-voters proposal) u1)
                    })
             (if (is-eq vote-type VOTE-NO)
                 (merge proposal 
                        { 
                          votes-against: (+ (get votes-against proposal) voting-power-result),
                          total-voters: (+ (get total-voters proposal) u1)
                        })
                 (merge proposal 
                        { 
                          votes-abstain: (+ (get votes-abstain proposal) voting-power-result),
                          total-voters: (+ (get total-voters proposal) u1)
                        })))))
      
      (map-set proposals proposal-id updated-proposal)
      
      ;; Update statistics
      (update-governance-stat "total-votes-cast" u1)
      
      ;; Update citizen reputation for voting
      ;; Would call citizen registry contract when deployed
      u0
      
      (ok true)
    )
  )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint) (implementation-data (string-ascii 500)))
  (let
    ((proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
     (amendment-id (var-get next-amendment-id)))
    
    ;; Validate execution
    (asserts! (> stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-NOT-ENDED)
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-ALREADY-EXECUTED)
    
    ;; Finalize proposal status if needed
    (let
      ((final-status (try! (finalize-proposal-status proposal-id))))
      
      (asserts! (is-eq final-status STATUS-APPROVED) ERR-PROPOSAL-NOT-APPROVED)
      
      ;; Create constitutional amendment
      (map-set constitution-amendments amendment-id
               {
                 amendment-id: amendment-id,
                 title: (get title proposal),
                 content: implementation-data,
                 enacted-at: stacks-block-height,
                 proposal-id: proposal-id
               })
      
      ;; Update proposal with execution details
      (map-set proposals proposal-id
               (merge proposal 
                      { 
                        status: STATUS-EXECUTED,
                        implementation-data: (some implementation-data)
                      }))
      
      ;; Update counters
      (var-set next-amendment-id (+ amendment-id u1))
      (var-set active-proposals (- (var-get active-proposals) u1))
      (update-governance-stat "total-amendments" u1)
      
      ;; Return deposit to proposer
      (try! (as-contract (stx-transfer? (get deposit-amount proposal) tx-sender (get proposer proposal))))
      
      (ok amendment-id)
    )
  )
)

;; Close expired proposals
(define-public (close-expired-proposal (proposal-id uint))
  (let
    ((proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND)))
    
    ;; Check if proposal is expired
    (asserts! (> stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-NOT-ENDED)
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-ALREADY-EXECUTED)
    
    ;; Finalize and close proposal
    (let
      ((final-status (try! (finalize-proposal-status proposal-id))))
      
      (var-set active-proposals (- (var-get active-proposals) u1))
      
      ;; Return deposit if rejected
      (if (is-eq final-status STATUS-REJECTED)
          (try! (as-contract (stx-transfer? (get deposit-amount proposal) tx-sender (get proposer proposal))))
          true)
      
      (ok final-status)
    )
  )
)

;; Set citizen registry contract (only owner)
(define-public (set-citizen-registry (contract-address principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set citizen-registry-contract (some contract-address))
    (ok contract-address)
  )
)

;; Toggle governance pause (only owner)
(define-public (toggle-governance-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set governance-paused (not (var-get governance-paused)))
    (ok (var-get governance-paused))
  )
)

;; ====================
;; READ-ONLY FUNCTIONS
;; ====================

;; Get proposal details
(define-read-only (get-proposal-details (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get constitutional amendment
(define-read-only (get-constitution-amendment (amendment-id uint))
  (map-get? constitution-amendments amendment-id)
)

;; Get governance statistics
(define-read-only (get-governance-stat (key (string-ascii 30)))
  (map-get? governance-stats { key: key })
)

;; Get current proposal voting results
(define-read-only (get-voting-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal 
      (ok {
        votes-for: (get votes-for proposal),
        votes-against: (get votes-against proposal),
        votes-abstain: (get votes-abstain proposal),
        total-voters: (get total-voters proposal),
        status: (get status proposal)
      })
    ERR-PROPOSAL-NOT-FOUND
  )
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and 
               (is-eq (get status proposal) STATUS-ACTIVE)
               (<= stacks-block-height (get voting-ends-at proposal)))
    false
  )
)

;; Get total proposals count
(define-read-only (get-total-proposals)
  (var-get total-proposals)
)

;; Get active proposals count
(define-read-only (get-active-proposals)
  (var-get active-proposals)
)

;; Check if governance is paused
(define-read-only (is-governance-paused)
  (var-get governance-paused)
)

;; Get citizen registry contract
(define-read-only (get-citizen-registry-contract)
  (var-get citizen-registry-contract)
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Get proposal status by ID
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (get status proposal))
    ERR-PROPOSAL-NOT-FOUND
  )
)

;; ====================
;; CONTRACT INITIALIZATION
;; ====================

;; Initialize the contract
(init-governance-stats)

;; title: governance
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

