;; NGO Project Accountability DAO
;; A decentralized system for milestone-based project funding with donor voting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-voting-closed (err u107))
(define-constant err-voting-open (err u108))
(define-constant err-already-voted (err u109))
(define-constant err-threshold-not-met (err u110))
(define-constant err-milestone-incomplete (err u111))
(define-constant err-milestone-complete (err u112))
(define-constant err-invalid-milestone (err u113))
(define-constant err-project-not-active (err u114))
(define-constant err-max-milestones (err u115))
(define-constant err-insufficient-balance (err u116))

;; Project status constants
(define-constant status-draft u0)
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-cancelled u3)

;; Milestone status constants
(define-constant milestone-pending u0)
(define-constant milestone-in-progress u1)
(define-constant milestone-submitted u2)
(define-constant milestone-approved u3)
(define-constant milestone-rejected u4)

;; Configuration constants
(define-constant max-milestones-per-project u20)
(define-constant voting-period-blocks u1008) ;; Approximately 7 days
(define-constant approval-threshold u60) ;; 60% required
(define-constant min-donation u1000000) ;; 1 STX in microSTX

;; Data Variables
(define-data-var project-nonce uint u0)
(define-data-var milestone-nonce uint u0)

;; Data Maps

;; Projects: Store all project information
(define-map projects
  { project-id: uint }
  {
    ngo-address: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    funding-goal: uint,
    total-raised: uint,
    milestone-count: uint,
    current-milestone: uint,
    status: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Milestones: Track project milestones
(define-map milestones
  { milestone-id: uint }
  {
    project-id: uint,
    milestone-number: uint,
    description: (string-utf8 300),
    funding-amount: uint,
    status: uint,
    submitted-at: (optional uint),
    voting-end-block: (optional uint),
    votes-for: uint,
    votes-against: uint,
    total-voting-power: uint,
    released: bool
  }
)

;; Donations: Track donor contributions
(define-map donations
  { project-id: uint, donor: principal }
  {
    amount: uint,
    voting-power: uint,
    donated-at: uint,
    refunded: bool
  }
)

;; Votes: Track individual votes on milestones
(define-map votes
  { milestone-id: uint, voter: principal }
  {
    vote: bool, ;; true = approve, false = reject
    voting-power: uint,
    voted-at: uint
  }
)

;; Project balances: Track funds held per project
(define-map project-balances
  { project-id: uint }
  { balance: uint }
)

;; Project milestone mapping
(define-map project-milestone-ids
  { project-id: uint, milestone-number: uint }
  { milestone-id: uint }
)

;; Read-only functions

(define-read-only (get-project-details (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-milestone-info (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-donation-info (project-id uint) (donor principal))
  (map-get? donations { project-id: project-id, donor: donor })
)

(define-read-only (get-vote-info (milestone-id uint) (voter principal))
  (map-get? votes { milestone-id: milestone-id, voter: voter })
)

(define-read-only (get-project-balance (project-id uint))
  (default-to { balance: u0 }
    (map-get? project-balances { project-id: project-id })
  )
)

(define-read-only (get-donor-voting-power (project-id uint) (donor principal))
  (let ((donation (map-get? donations { project-id: project-id, donor: donor })))
    (match donation
      info (get voting-power info)
      u0
    )
  )
)

(define-read-only (get-milestone-by-project-and-number (project-id uint) (milestone-number uint))
  (let ((mapping (map-get? project-milestone-ids { project-id: project-id, milestone-number: milestone-number })))
    (match mapping
      info (map-get? milestones { milestone-id: (get milestone-id info) })
      none
    )
  )
)

(define-read-only (calculate-approval-percentage (votes-for uint) (votes-against uint))
  (let ((total-votes (+ votes-for votes-against)))
    (if (is-eq total-votes u0)
      u0
      (/ (* votes-for u100) total-votes)
    )
  )
)

(define-read-only (is-voting-period-active (milestone-id uint) (current-block uint))
  (let ((milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) false)))
    (match (get voting-end-block milestone)
      end-block (<= current-block end-block)
      false
    )
  )
)

;; Public functions

;; Create a new project
(define-public (create-project (title (string-ascii 100)) (description (string-utf8 500)) (funding-goal uint))
  (let
    (
      (project-id (var-get project-nonce))
    )
    (asserts! (> funding-goal u0) err-invalid-amount)
    
    (map-set projects
      { project-id: project-id }
      {
        ngo-address: tx-sender,
        title: title,
        description: description,
        funding-goal: funding-goal,
        total-raised: u0,
        milestone-count: u0,
        current-milestone: u0,
        status: status-draft,
        created-at: stacks-block-height,
        completed-at: none
      }
    )
    
    (map-set project-balances
      { project-id: project-id }
      { balance: u0 }
    )
    
    (var-set project-nonce (+ project-id u1))
    (ok project-id)
  )
)

;; Add a milestone to a project
(define-public (add-milestone (project-id uint) (description (string-utf8 300)) (funding-amount uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (milestone-id (var-get milestone-nonce))
      (new-milestone-count (+ (get milestone-count project) u1))
    )
    (asserts! (is-eq tx-sender (get ngo-address project)) err-unauthorized)
    (asserts! (is-eq (get status project) status-draft) err-invalid-status)
    (asserts! (> funding-amount u0) err-invalid-amount)
    (asserts! (<= new-milestone-count max-milestones-per-project) err-max-milestones)
    
    (map-set milestones
      { milestone-id: milestone-id }
      {
        project-id: project-id,
        milestone-number: new-milestone-count,
        description: description,
        funding-amount: funding-amount,
        status: milestone-pending,
        submitted-at: none,
        voting-end-block: none,
        votes-for: u0,
        votes-against: u0,
        total-voting-power: u0,
        released: false
      }
    )
    
    (map-set project-milestone-ids
      { project-id: project-id, milestone-number: new-milestone-count }
      { milestone-id: milestone-id }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project { milestone-count: new-milestone-count })
    )
    
    (var-set milestone-nonce (+ milestone-id u1))
    (ok milestone-id)
  )
)

;; Activate a project to accept donations
(define-public (activate-project (project-id uint))
  (let ((project (unwrap! (map-get? projects { project-id: project-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get ngo-address project)) err-unauthorized)
    (asserts! (is-eq (get status project) status-draft) err-invalid-status)
    (asserts! (> (get milestone-count project) u0) err-invalid-milestone)
    
    (map-set projects
      { project-id: project-id }
      (merge project { status: status-active, current-milestone: u1 })
    )
    (ok true)
  )
)

;; Donate to a project
(define-public (donate-to-project (project-id uint) (amount uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (existing-donation (map-get? donations { project-id: project-id, donor: tx-sender }))
      (current-balance (get balance (get-project-balance project-id)))
    )
    (asserts! (is-eq (get status project) status-active) err-project-not-active)
    (asserts! (>= amount min-donation) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update or create donation record
    (match existing-donation
      existing
      (map-set donations
        { project-id: project-id, donor: tx-sender }
        {
          amount: (+ (get amount existing) amount),
          voting-power: (+ (get voting-power existing) amount),
          donated-at: (get donated-at existing),
          refunded: false
        }
      )
      (map-set donations
        { project-id: project-id, donor: tx-sender }
        {
          amount: amount,
          voting-power: amount,
          donated-at: stacks-block-height,
          refunded: false
        }
      )
    )
    
    ;; Update project balance
    (map-set project-balances
      { project-id: project-id }
      { balance: (+ current-balance amount) }
    )
    
    ;; Update project total raised
    (map-set projects
      { project-id: project-id }
      (merge project { total-raised: (+ (get total-raised project) amount) })
    )
    
    (ok true)
  )
)

;; Submit milestone for voting
(define-public (submit-milestone-for-voting (project-id uint) (milestone-number uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (milestone-mapping (unwrap! (map-get? project-milestone-ids { project-id: project-id, milestone-number: milestone-number }) err-not-found))
      (milestone-id (get milestone-id milestone-mapping))
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (voting-end (+ stacks-block-height voting-period-blocks))
    )
    (asserts! (is-eq tx-sender (get ngo-address project)) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-project-not-active)
    (asserts! (is-eq (get current-milestone project) milestone-number) err-invalid-milestone)
    (asserts! (is-eq (get status milestone) milestone-pending) err-invalid-status)
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone {
        status: milestone-submitted,
        submitted-at: (some stacks-block-height),
        voting-end-block: (some voting-end)
      })
    )
    
    (ok true)
  )
)

;; Vote on a milestone
(define-public (vote-on-milestone (milestone-id uint) (approve bool))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (project-id (get project-id milestone))
      (donation (unwrap! (map-get? donations { project-id: project-id, donor: tx-sender }) err-unauthorized))
      (voting-power (get voting-power donation))
      (existing-vote (map-get? votes { milestone-id: milestone-id, voter: tx-sender }))
    )
    (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
    (asserts! (is-voting-period-active milestone-id stacks-block-height) err-voting-closed)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (> voting-power u0) err-unauthorized)
    
    ;; Record vote
    (map-set votes
      { milestone-id: milestone-id, voter: tx-sender }
      {
        vote: approve,
        voting-power: voting-power,
        voted-at: stacks-block-height
      }
    )
    
    ;; Update milestone vote counts
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone {
        votes-for: (if approve (+ (get votes-for milestone) voting-power) (get votes-for milestone)),
        votes-against: (if approve (get votes-against milestone) (+ (get votes-against milestone) voting-power)),
        total-voting-power: (+ (get total-voting-power milestone) voting-power)
      })
    )
    
    (ok true)
  )
)

;; Finalize milestone voting and release funds if approved
(define-public (finalize-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (project-id (get project-id milestone))
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (current-balance (get balance (get-project-balance project-id)))
      (funding-amount (get funding-amount milestone))
      (votes-for (get votes-for milestone))
      (votes-against (get votes-against milestone))
      (approval-pct (calculate-approval-percentage votes-for votes-against))
    )
    (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
    (asserts! (not (is-voting-period-active milestone-id stacks-block-height)) err-voting-open)
    (asserts! (>= approval-pct approval-threshold) err-threshold-not-met)
    (asserts! (>= current-balance funding-amount) err-insufficient-balance)
    
    ;; Transfer funds to NGO
    (try! (as-contract (stx-transfer? funding-amount tx-sender (get ngo-address project))))
    
    ;; Update milestone status
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone {
        status: milestone-approved,
        released: true
      })
    )
    
    ;; Update project balance
    (map-set project-balances
      { project-id: project-id }
      { balance: (- current-balance funding-amount) }
    )
    
    ;; Update project current milestone
    (let ((next-milestone (+ (get current-milestone project) u1)))
      (if (<= next-milestone (get milestone-count project))
        (map-set projects
          { project-id: project-id }
          (merge project { current-milestone: next-milestone })
        )
        (map-set projects
          { project-id: project-id }
          (merge project {
            status: status-completed,
            completed-at: (some stacks-block-height)
          })
        )
      )
    )
    
    (ok true)
  )
)

;; Cancel a project (only by NGO before completion)
(define-public (cancel-project (project-id uint))
  (let ((project (unwrap! (map-get? projects { project-id: project-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get ngo-address project)) err-unauthorized)
    (asserts! (not (is-eq (get status project) status-completed)) err-invalid-status)
    
    (map-set projects
      { project-id: project-id }
      (merge project { status: status-cancelled })
    )
    (ok true)
  )
)

;; Request refund (only for cancelled projects)
(define-public (request-refund (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (donation (unwrap! (map-get? donations { project-id: project-id, donor: tx-sender }) err-not-found))
      (refund-amount (get amount donation))
      (current-balance (get balance (get-project-balance project-id)))
      (donor-address tx-sender)
    )
    (asserts! (is-eq (get status project) status-cancelled) err-invalid-status)
    (asserts! (not (get refunded donation)) err-invalid-status)
    (asserts! (>= current-balance refund-amount) err-insufficient-balance)
    
    ;; Transfer refund
    (try! (as-contract (stx-transfer? refund-amount tx-sender donor-address)))
    
    ;; Mark as refunded
    (map-set donations
      { project-id: project-id, donor: tx-sender }
      (merge donation { refunded: true })
    )
    
    ;; Update project balance
    (map-set project-balances
      { project-id: project-id }
      { balance: (- current-balance refund-amount) }
    )
    
    (ok true)
  )
)


