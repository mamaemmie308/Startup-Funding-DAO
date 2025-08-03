
(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_ALREADY_EXECUTED (err u109))
(define-constant ERR_PROPOSAL_NOT_PASSED (err u108))


(define-constant ERR_MILESTONE_NOT_FOUND (err u201))
(define-constant ERR_MILESTONE_ALREADY_COMPLETED (err u202))
(define-constant ERR_MILESTONE_NOT_READY (err u203))
(define-constant ERR_INVALID_MILESTONE_COUNT (err u204))
(define-constant ERR_MILESTONE_VOTING_ENDED (err u205))

(define-data-var next-milestone-id uint u1)

(define-constant MAIN_CONTRACT .Startup-Funding-DAO)

(define-map proposal-milestones
  uint
  {
    milestone-count: uint,
    completed-milestones: uint,
    total-released: uint
  }
)

(define-map milestones
  uint
  {
    proposal-id: uint,
    milestone-number: uint,
    description: (string-ascii 200),
    funding-amount: uint,
    completion-votes: uint,
    voting-end-block: uint,
    completed: bool,
    released: bool
  }
)

(define-map milestone-votes
  { milestone-id: uint, voter: principal }
  bool
)

(define-public (create-milestones 
  (proposal-id uint)
  (milestone-descriptions (list 5 (string-ascii 200)))
  (milestone-amounts (list 5 uint))
  (voting-duration uint)
)
  (let (
    (caller tx-sender)
    (milestone-count (len milestone-descriptions))
    (total-amount (fold + milestone-amounts u0))
  )
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info caller)) ERR_NOT_MEMBER)
    (asserts! (and (> milestone-count u0) (<= milestone-count u5)) ERR_INVALID_MILESTONE_COUNT)
    (asserts! (is-some (contract-call? MAIN_CONTRACT get-proposal proposal-id)) ERR_PROPOSAL_NOT_FOUND)
    
    (map-set proposal-milestones proposal-id {
      milestone-count: milestone-count,
      completed-milestones: u0,
      total-released: u0
    })
    
    (let ((milestone-id (var-get next-milestone-id)))
      (map create-milestone-entry 
        milestone-descriptions 
        milestone-amounts 
        (list proposal-id proposal-id proposal-id proposal-id proposal-id)
        (list u1 u2 u3 u4 u5)
        (list voting-duration voting-duration voting-duration voting-duration voting-duration)
      )
      (var-set next-milestone-id (+ milestone-id milestone-count))
      (ok milestone-id)
    )
  )
)

(define-private (create-milestone-entry 
  (description (string-ascii 200))
  (amount uint)
  (proposal-id uint)
  (milestone-number uint)
  (voting-duration uint)
)
  (let ((milestone-id (var-get next-milestone-id)))
    (map-set milestones milestone-id {
      proposal-id: proposal-id,
      milestone-number: milestone-number,
      description: description,
      funding-amount: amount,
      completion-votes: u0,
      voting-end-block: (+ stacks-block-height voting-duration),
      completed: false,
      released: false
    })
    (var-set next-milestone-id (+ milestone-id u1))
    true
  )
)

(define-public (vote-milestone-completion (milestone-id uint) (completed bool))
  (let (
    (caller tx-sender)
    (milestone (unwrap! (map-get? milestones milestone-id) ERR_MILESTONE_NOT_FOUND))
    (voting-power u1)
  )
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info caller)) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get voting-end-block milestone)) ERR_MILESTONE_VOTING_ENDED)
    (asserts! (is-none (map-get? milestone-votes { milestone-id: milestone-id, voter: caller })) ERR_ALREADY_VOTED)
    (asserts! (not (get completed milestone)) ERR_MILESTONE_ALREADY_COMPLETED)
    
    (map-set milestone-votes { milestone-id: milestone-id, voter: caller } completed)
    
    (if completed
      (map-set milestones milestone-id (merge milestone {
        completion-votes: (+ (get completion-votes milestone) voting-power)
      }))
      true
    )
    (ok true)
  )
)

(define-public (release-milestone-funds (milestone-id uint))
  (let (
    (milestone (unwrap! (map-get? milestones milestone-id) ERR_MILESTONE_NOT_FOUND))
    (proposal-id (get proposal-id milestone))
    (proposal (unwrap! (contract-call? MAIN_CONTRACT get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (proposal-milestone-data (unwrap! (map-get? proposal-milestones proposal-id) ERR_MILESTONE_NOT_FOUND))
    (dao-stats (contract-call? MAIN_CONTRACT get-dao-stats))
    (required-votes (/ (get total-members dao-stats) u2))
  )
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info tx-sender)) ERR_NOT_MEMBER)
    (asserts! (>= (get completion-votes milestone) required-votes) ERR_MILESTONE_NOT_READY)
    (asserts! (not (get released milestone)) ERR_ALREADY_EXECUTED)
    (asserts! (get executed proposal) ERR_PROPOSAL_NOT_PASSED)
    
    (try! (as-contract (stx-transfer? (get funding-amount milestone) tx-sender (get recipient proposal))))
    
    (map-set milestones milestone-id (merge milestone { 
      completed: true,
      released: true 
    }))
    
    (map-set proposal-milestones proposal-id (merge proposal-milestone-data {
      completed-milestones: (+ (get completed-milestones proposal-milestone-data) u1),
      total-released: (+ (get total-released proposal-milestone-data) (get funding-amount milestone))
    }))
    
    (ok true)
  )
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones milestone-id)
)

(define-read-only (get-proposal-milestones (proposal-id uint))
  (map-get? proposal-milestones proposal-id)
)

(define-read-only (get-milestone-vote (milestone-id uint) (voter principal))
  (map-get? milestone-votes { milestone-id: milestone-id, voter: voter })
)
