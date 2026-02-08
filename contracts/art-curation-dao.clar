;; CurateX - Blockchain Art Curation DAO
;; A decentralized platform for curating and verifying art exhibitions through community voting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-insufficient-votes (err u108))
(define-constant err-not-verified (err u109))
(define-constant err-exhibition-ended (err u110))

;; Data Variables
(define-data-var next-exhibition-id uint u1)
(define-data-var next-member-id uint u1)
(define-data-var voting-period uint u1440) ;; blocks (~10 days)
(define-data-var quorum-percentage uint u20) ;; 20% of members must vote
(define-data-var approval-threshold uint u60) ;; 60% approval needed
(define-data-var total-members uint u0)
(define-data-var dao-active bool true)

;; Exhibition Data Structure
(define-map exhibitions
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    artist-name: (string-ascii 100),
    description: (string-utf8 500),
    venue: (string-ascii 100),
    start-date: uint,
    end-date: uint,
    created-at: uint,
    verified: bool,
    total-votes: uint,
    approval-votes: uint,
    rejection-votes: uint,
    voting-end-block: uint,
    finalized: bool
  }
)

;; Member Data Structure
(define-map members
  principal
  {
    member-id: uint,
    joined-at: uint,
    voting-power: uint,
    total-votes-cast: uint,
    proposals-submitted: uint,
    reputation-score: uint,
    active: bool
  }
)

;; Vote Records
(define-map votes
  { exhibition-id: uint, voter: principal }
  {
    vote-type: bool, ;; true = approve, false = reject
    voting-power: uint,
    voted-at: uint
  }
)

;; Member ID Lookup
(define-map member-ids
  uint
  principal
)

;; Exhibition Metadata Extended
(define-map exhibition-metadata
  uint
  {
    artwork-count: uint,
    category: (string-ascii 50),
    curator-notes: (string-utf8 300),
    website: (string-ascii 100),
    social-media: (string-ascii 100)
  }
)

;; Member Participation History
(define-map member-vote-history
  { member: principal, index: uint }
  uint ;; exhibition-id
)

;; Exhibition Tags
(define-map exhibition-tags
  { exhibition-id: uint, tag-index: uint }
  (string-ascii 30)
)

;; DAO Configuration History
(define-map config-changes
  uint
  {
    changed-by: principal,
    changed-at: uint,
    parameter: (string-ascii 50),
    old-value: uint,
    new-value: uint
  }
)

(define-data-var next-config-change-id uint u1)

;; Read-only Functions

(define-read-only (get-exhibition (exhibition-id uint))
  (map-get? exhibitions exhibition-id)
)

(define-read-only (get-member (member-address principal))
  (map-get? members member-address)
)

(define-read-only (get-vote (exhibition-id uint) (voter principal))
  (map-get? votes { exhibition-id: exhibition-id, voter: voter })
)

(define-read-only (get-exhibition-metadata (exhibition-id uint))
  (map-get? exhibition-metadata exhibition-id)
)

(define-read-only (get-exhibition-tag (exhibition-id uint) (tag-index uint))
  (map-get? exhibition-tags { exhibition-id: exhibition-id, tag-index: tag-index })
)

(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

(define-read-only (get-quorum-percentage)
  (ok (var-get quorum-percentage))
)

(define-read-only (get-approval-threshold)
  (ok (var-get approval-threshold))
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)

(define-read-only (get-dao-status)
  (ok (var-get dao-active))
)

(define-read-only (get-next-exhibition-id)
  (ok (var-get next-exhibition-id))
)

(define-read-only (is-member (address principal))
  (ok (is-some (map-get? members address)))
)

(define-read-only (has-voted (exhibition-id uint) (voter principal))
  (ok (is-some (map-get? votes { exhibition-id: exhibition-id, voter: voter })))
)

(define-read-only (calculate-quorum-required)
  (let
    (
      (total (var-get total-members))
      (quorum-pct (var-get quorum-percentage))
    )
    (ok (/ (* total quorum-pct) u100))
  )
)

(define-read-only (is-voting-active (exhibition-id uint))
  (match (map-get? exhibitions exhibition-id)
    exhibition
      (ok (and 
        (<= stacks-block-height (get voting-end-block exhibition))
        (not (get finalized exhibition))
      ))
    (err err-not-found)
  )
)

(define-read-only (get-vote-results (exhibition-id uint))
  (match (map-get? exhibitions exhibition-id)
    exhibition
      (ok {
        total-votes: (get total-votes exhibition),
        approval-votes: (get approval-votes exhibition),
        rejection-votes: (get rejection-votes exhibition),
        verified: (get verified exhibition),
        finalized: (get finalized exhibition)
      })
    (err err-not-found)
  )
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (member-exists (member-address principal))
  (is-some (map-get? members member-address))
)

;; Public Functions

(define-public (register-member (voting-power uint))
  (let
    (
      (member-id (var-get next-member-id))
      (caller tx-sender)
    )
    (asserts! (not (member-exists caller)) (err err-already-exists))
    (asserts! (> voting-power u0) (err err-invalid-params))
    (asserts! (var-get dao-active) (err err-unauthorized))
    
    (map-set members
      caller
      {
        member-id: member-id,
        joined-at: stacks-block-height,
        voting-power: voting-power,
        total-votes-cast: u0,
        proposals-submitted: u0,
        reputation-score: u0,
        active: true
      }
    )
    
    (map-set member-ids member-id caller)
    (var-set next-member-id (+ member-id u1))
    (var-set total-members (+ (var-get total-members) u1))
    
    (ok member-id)
  )
)

(define-public (propose-exhibition
    (title (string-ascii 100))
    (artist-name (string-ascii 100))
    (description (string-utf8 500))
    (venue (string-ascii 100))
    (start-date uint)
    (end-date uint)
  )
  (let
    (
      (exhibition-id (var-get next-exhibition-id))
      (caller tx-sender)
      (current-block stacks-block-height)
      (voting-end (+ current-block (var-get voting-period)))
    )
    (asserts! (member-exists caller) (err err-unauthorized))
    (asserts! (> end-date start-date) (err err-invalid-params))
    (asserts! (> (len title) u0) (err err-invalid-params))
    (asserts! (> (len artist-name) u0) (err err-invalid-params))
    (asserts! (var-get dao-active) (err err-unauthorized))
    
    (map-set exhibitions
      exhibition-id
      {
        proposer: caller,
        title: title,
        artist-name: artist-name,
        description: description,
        venue: venue,
        start-date: start-date,
        end-date: end-date,
        created-at: current-block,
        verified: false,
        total-votes: u0,
        approval-votes: u0,
        rejection-votes: u0,
        voting-end-block: voting-end,
        finalized: false
      }
    )
    
    ;; Update proposer stats
    (match (map-get? members caller)
      member
        (map-set members
          caller
          (merge member { proposals-submitted: (+ (get proposals-submitted member) u1) })
        )
      false
    )
    
    (var-set next-exhibition-id (+ exhibition-id u1))
    (ok exhibition-id)
  )
)

(define-public (cast-vote (exhibition-id uint) (approve bool))
  (let
    (
      (caller tx-sender)
      (exhibition (unwrap! (map-get? exhibitions exhibition-id) (err err-not-found)))
      (member-data (unwrap! (map-get? members caller) (err err-unauthorized)))
      (voter-power (get voting-power member-data))
      (current-block stacks-block-height)
    )
    (asserts! (not (get finalized exhibition)) (err err-voting-closed))
    (asserts! (<= current-block (get voting-end-block exhibition)) (err err-voting-closed))
    (asserts! (is-none (map-get? votes { exhibition-id: exhibition-id, voter: caller })) 
              (err err-already-voted))
    (asserts! (get active member-data) (err err-unauthorized))
    (asserts! (var-get dao-active) (err err-unauthorized))
    
    ;; Record vote
    (map-set votes
      { exhibition-id: exhibition-id, voter: caller }
      {
        vote-type: approve,
        voting-power: voter-power,
        voted-at: current-block
      }
    )
    
    ;; Update exhibition vote counts
    (map-set exhibitions
      exhibition-id
      (merge exhibition {
        total-votes: (+ (get total-votes exhibition) u1),
        approval-votes: (if approve 
                          (+ (get approval-votes exhibition) voter-power)
                          (get approval-votes exhibition)),
        rejection-votes: (if approve
                           (get rejection-votes exhibition)
                           (+ (get rejection-votes exhibition) voter-power))
      })
    )
    
    ;; Update member stats
    (map-set members
      caller
      (merge member-data {
        total-votes-cast: (+ (get total-votes-cast member-data) u1),
        reputation-score: (+ (get reputation-score member-data) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (finalize-exhibition (exhibition-id uint))
  (let
    (
      (exhibition (unwrap! (map-get? exhibitions exhibition-id) (err err-not-found)))
      (current-block stacks-block-height)
      (total-votes (get total-votes exhibition))
      (approval-votes (get approval-votes exhibition))
      (total-voting-power (+ (get approval-votes exhibition) (get rejection-votes exhibition)))
      (quorum-required (unwrap! (calculate-quorum-required) (err err-invalid-params)))
    )
    (asserts! (> current-block (get voting-end-block exhibition)) (err err-voting-active))
    (asserts! (not (get finalized exhibition)) (err err-voting-closed))
    (asserts! (>= total-votes quorum-required) (err err-insufficient-votes))
    (asserts! (var-get dao-active) (err err-unauthorized))
    
    (let
      (
        (approval-percentage (if (> total-voting-power u0)
                               (/ (* approval-votes u100) total-voting-power)
                               u0))
        (is-approved (>= approval-percentage (var-get approval-threshold)))
      )
      (map-set exhibitions
        exhibition-id
        (merge exhibition {
          verified: is-approved,
          finalized: true
        })
      )
      
      (ok is-approved)
    )
  )
)

(define-public (add-exhibition-metadata
    (exhibition-id uint)
    (artwork-count uint)
    (category (string-ascii 50))
    (curator-notes (string-utf8 300))
    (website (string-ascii 100))
    (social-media (string-ascii 100))
  )
  (let
    (
      (exhibition (unwrap! (map-get? exhibitions exhibition-id) (err err-not-found)))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get proposer exhibition)) (err err-unauthorized))
    (asserts! (not (get finalized exhibition)) (err err-voting-closed))
    
    (map-set exhibition-metadata
      exhibition-id
      {
        artwork-count: artwork-count,
        category: category,
        curator-notes: curator-notes,
        website: website,
        social-media: social-media
      }
    )
    
    (ok true)
  )
)

(define-public (add-exhibition-tag (exhibition-id uint) (tag-index uint) (tag (string-ascii 30)))
  (let
    (
      (exhibition (unwrap! (map-get? exhibitions exhibition-id) (err err-not-found)))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get proposer exhibition)) (err err-unauthorized))
    (asserts! (> (len tag) u0) (err err-invalid-params))
    
    (map-set exhibition-tags
      { exhibition-id: exhibition-id, tag-index: tag-index }
      tag
    )
    
    (ok true)
  )
)

(define-public (update-member-voting-power (member-address principal) (new-power uint))
  (let
    (
      (member-data (unwrap! (map-get? members member-address) (err err-not-found)))
    )
    (asserts! (is-contract-owner) (err err-owner-only))
    (asserts! (> new-power u0) (err err-invalid-params))
    
    (map-set members
      member-address
      (merge member-data { voting-power: new-power })
    )
    
    (ok true)
  )
)

(define-public (deactivate-member (member-address principal))
  (let
    (
      (member-data (unwrap! (map-get? members member-address) (err err-not-found)))
    )
    (asserts! (is-contract-owner) (err err-owner-only))
    
    (map-set members
      member-address
      (merge member-data { active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-member (member-address principal))
  (let
    (
      (member-data (unwrap! (map-get? members member-address) (err err-not-found)))
    )
    (asserts! (is-contract-owner) (err err-owner-only))
    
    (map-set members
      member-address
      (merge member-data { active: true })
    )
    
    (ok true)
  )
)

(define-public (update-voting-period (new-period uint))
  (let
    (
      (change-id (var-get next-config-change-id))
      (old-value (var-get voting-period))
    )
    (asserts! (is-contract-owner) (err err-owner-only))
    (asserts! (> new-period u0) (err err-invalid-params))
    
    (var-set voting-period new-period)
    
    (map-set config-changes
      change-id
      {
        changed-by: tx-sender,
        changed-at: stacks-block-height,
        parameter: "voting-period",
        old-value: old-value,
        new-value: new-period
      }
    )
    
    (var-set next-config-change-id (+ change-id u1))
    (ok true)
  )
)

(define-public (update-quorum-percentage (new-quorum uint))
  (let
    (
      (change-id (var-get next-config-change-id))
      (old-value (var-get quorum-percentage))
    )
    (asserts! (is-contract-owner) (err err-owner-only))
    (asserts! (and (> new-quorum u0) (<= new-quorum u100)) (err err-invalid-params))
    
    (var-set quorum-percentage new-quorum)
    
    (map-set config-changes
      change-id
      {
        changed-by: tx-sender,
        changed-at: stacks-block-height,
        parameter: "quorum-percentage",
        old-value: old-value,
        new-value: new-quorum
      }
    )
    
    (var-set next-config-change-id (+ change-id u1))
    (ok true)
  )
)

(define-public (update-approval-threshold (new-threshold uint))
  (let
    (
      (change-id (var-get next-config-change-id))
      (old-value (var-get approval-threshold))
    )
    (asserts! (is-contract-owner) (err err-owner-only))
    (asserts! (and (> new-threshold u0) (<= new-threshold u100)) (err err-invalid-params))
    
    (var-set approval-threshold new-threshold)
    
    (map-set config-changes
      change-id
      {
        changed-by: tx-sender,
        changed-at: stacks-block-height,
        parameter: "approval-threshold",
        old-value: old-value,
        new-value: new-threshold
      }
    )
    
    (var-set next-config-change-id (+ change-id u1))
    (ok true)
  )
)

(define-public (toggle-dao-status)
  (begin
    (asserts! (is-contract-owner) (err err-owner-only))
    (var-set dao-active (not (var-get dao-active)))
    (ok (var-get dao-active))
  )
)

(define-public (emergency-stop)
  (begin
    (asserts! (is-contract-owner) (err err-owner-only))
    (var-set dao-active false)
    (ok true)
  )
)

;; title: art-curation-dao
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

