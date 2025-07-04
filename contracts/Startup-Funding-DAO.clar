(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_MEMBER (err u101))
(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_VOTING_ENDED (err u104))
(define-constant ERR_VOTING_ACTIVE (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_INSUFFICIENT_FUNDS (err u107))
(define-constant ERR_PROPOSAL_NOT_PASSED (err u108))
(define-constant ERR_ALREADY_EXECUTED (err u109))
(define-constant ERR_INVALID_AMOUNT (err u110))

(define-data-var next-proposal-id uint u1)
(define-data-var total-members uint u0)
(define-data-var dao-treasury uint u0)

(define-map members principal bool)
(define-map member-contributions principal uint)

(define-map proposals
  uint
  {
    startup-name: (string-ascii 50),
    funding-amount: uint,
    recipient: principal,
    description: (string-ascii 200),
    proposer: principal,
    votes-for: uint,
    votes-against: uint,
    voting-end-block: uint,
    executed: bool,
    created-at: uint
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

(define-public (join-dao)
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? members caller)) ERR_ALREADY_MEMBER)
    (map-set members caller true)
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

(define-public (contribute-funds (amount uint))
  (let ((caller tx-sender))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-some (map-get? members caller)) ERR_NOT_MEMBER)
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    (let ((current-contribution (default-to u0 (map-get? member-contributions caller))))
      (map-set member-contributions caller (+ current-contribution amount))
      (var-set dao-treasury (+ (var-get dao-treasury) amount))
      (ok true)
    )
  )
)

(define-public (create-proposal 
  (startup-name (string-ascii 50))
  (funding-amount uint)
  (recipient principal)
  (description (string-ascii 200))
  (voting-duration uint)
)
  (let (
    (caller tx-sender)
    (proposal-id (var-get next-proposal-id))
    (voting-end (+ stacks-block-height voting-duration))
  )
    (asserts! (is-some (map-get? members caller)) ERR_NOT_MEMBER)
    (asserts! (> funding-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= funding-amount (var-get dao-treasury)) ERR_INSUFFICIENT_FUNDS)
    
    (map-set proposals proposal-id {
      startup-name: startup-name,
      funding-amount: funding-amount,
      recipient: recipient,
      description: description,
      proposer: caller,
      votes-for: u0,
      votes-against: u0,
      voting-end-block: voting-end,
      executed: false,
      created-at: stacks-block-height
    })
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (caller tx-sender)
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (member-contribution (default-to u0 (map-get? member-contributions caller)))
    (voting-power (if (> member-contribution u0) member-contribution u1))
  )
    (asserts! (is-some (map-get? members caller)) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get voting-end-block proposal)) ERR_VOTING_ENDED)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: caller })) ERR_ALREADY_VOTED)
    
    (map-set proposal-votes 
      { proposal-id: proposal-id, voter: caller }
      { vote: vote-for, voting-power: voting-power }
    )
    
    (let (
      (new-votes-for (if vote-for (+ (get votes-for proposal) voting-power) (get votes-for proposal)))
      (new-votes-against (if vote-for (get votes-against proposal) (+ (get votes-against proposal) voting-power)))
    )
      (map-set proposals proposal-id (merge proposal {
        votes-for: new-votes-for,
        votes-against: new-votes-against
      }))
      (ok true)
    )
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (caller tx-sender)
  )
    (asserts! (is-some (map-get? members caller)) ERR_NOT_MEMBER)
    (asserts! (> stacks-block-height (get voting-end-block proposal)) ERR_VOTING_ACTIVE)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR_PROPOSAL_NOT_PASSED)
    (asserts! (>= (var-get dao-treasury) (get funding-amount proposal)) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? (get funding-amount proposal) tx-sender (get recipient proposal))))
    
    (map-set proposals proposal-id (merge proposal { executed: true }))
    (var-set dao-treasury (- (var-get dao-treasury) (get funding-amount proposal)))
    (ok true)
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-member-info (member principal))
  {
    is-member: (default-to false (map-get? members member)),
    contribution: (default-to u0 (map-get? member-contributions member))
  }
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-dao-stats)
  {
    total-members: (var-get total-members),
    treasury-balance: (var-get dao-treasury),
    next-proposal-id: (var-get next-proposal-id)
  }
)

(define-read-only (is-proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and 
      (> stacks-block-height (get voting-end-block proposal))
      (> (get votes-for proposal) (get votes-against proposal))
    )
    false
  )
)

(define-read-only (get-voting-power (member principal))
  (let ((contribution (default-to u0 (map-get? member-contributions member))))
    (if (> contribution u0) contribution u1)
  )
)
