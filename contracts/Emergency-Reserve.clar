(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_EMERGENCY_NOT_FOUND (err u401))
(define-constant ERR_VOTING_ENDED (err u104))
(define-constant ERR_VOTING_ACTIVE (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_INSUFFICIENT_RESERVE (err u402))
(define-constant ERR_ALREADY_EXECUTED (err u109))
(define-constant ERR_NOT_PASSED (err u403))

(define-data-var reserve-balance uint u0)
(define-data-var reserve-rate uint u10)
(define-data-var next-emergency-id uint u1)

(define-constant MAIN_CONTRACT .Startup-Funding-DAO)

(define-map emergency-proposals
  uint
  {
    amount: uint,
    reason: (string-ascii 200),
    proposer: principal,
    votes-for: uint,
    votes-against: uint,
    voting-end-block: uint,
    executed: bool
  }
)

(define-map emergency-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, power: uint }
)

(define-public (allocate-to-reserve (contribution-amount uint))
  (let ((reserve-portion (/ (* contribution-amount (var-get reserve-rate)) u100)))
    (var-set reserve-balance (+ (var-get reserve-balance) reserve-portion))
    (ok reserve-portion)
  )
)

(define-public (create-emergency-proposal (amount uint) (reason (string-ascii 200)) (duration uint))
  (let ((proposal-id (var-get next-emergency-id)))
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info tx-sender)) ERR_NOT_MEMBER)
    (asserts! (<= amount (var-get reserve-balance)) ERR_INSUFFICIENT_RESERVE)
    (map-set emergency-proposals proposal-id {
      amount: amount,
      reason: reason,
      proposer: tx-sender,
      votes-for: u0,
      votes-against: u0,
      voting-end-block: (+ stacks-block-height duration),
      executed: false
    })
    (var-set next-emergency-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-emergency (proposal-id uint) (support bool))
  (let (
    (proposal (unwrap! (map-get? emergency-proposals proposal-id) ERR_EMERGENCY_NOT_FOUND))
    (member-info (contract-call? MAIN_CONTRACT get-member-info tx-sender))
    (voting-power (get contribution member-info))
  )
    (asserts! (get is-member member-info) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get voting-end-block proposal)) ERR_VOTING_ENDED)
    (asserts! (is-none (map-get? emergency-votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    (map-set emergency-votes { proposal-id: proposal-id, voter: tx-sender } { vote: support, power: voting-power })
    (map-set emergency-proposals proposal-id (merge proposal {
      votes-for: (if support (+ (get votes-for proposal) voting-power) (get votes-for proposal)),
      votes-against: (if support (get votes-against proposal) (+ (get votes-against proposal) voting-power))
    }))
    (ok true)
  )
)

(define-public (execute-emergency (proposal-id uint))
  (let ((proposal (unwrap! (map-get? emergency-proposals proposal-id) ERR_EMERGENCY_NOT_FOUND)))
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info tx-sender)) ERR_NOT_MEMBER)
    (asserts! (> stacks-block-height (get voting-end-block proposal)) ERR_VOTING_ACTIVE)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (>= (get votes-for proposal) (* (get votes-against proposal) u2)) ERR_NOT_PASSED)
    (var-set reserve-balance (- (var-get reserve-balance) (get amount proposal)))
    (map-set emergency-proposals proposal-id (merge proposal { executed: true }))
    (ok true)
  )
)

(define-read-only (get-reserve-balance)
  (var-get reserve-balance)
)

(define-read-only (get-emergency-proposal (proposal-id uint))
  (map-get? emergency-proposals proposal-id)
)