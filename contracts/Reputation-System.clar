(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_INVALID_ACTION (err u501))
(define-constant ERR_REPUTATION_OVERFLOW (err u502))

(define-data-var decay-factor uint u95)

(define-constant MAIN_CONTRACT .Startup-Funding-DAO)

(define-map member-reputation
  principal
  {
    base-score: uint,
    proposal-successes: uint,
    validation-accuracy: uint,
    milestone-votes: uint,
    total-actions: uint,
    last-updated: uint
  }
)

(define-map reputation-actions
  { member: principal, action: (string-ascii 20), block: uint }
  { points: uint, weight: uint }
)

(define-public (record-successful-proposal (proposer principal))
  (begin
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info proposer)) ERR_NOT_MEMBER)
    (let (
      (current-rep (get-member-reputation proposer))
      (new-successes (+ (get proposal-successes current-rep) u1))
      (bonus-points u25)
    )
      (map-set member-reputation proposer (merge current-rep {
        proposal-successes: new-successes,
        base-score: (+ (get base-score current-rep) bonus-points),
        total-actions: (+ (get total-actions current-rep) u1),
        last-updated: stacks-block-height
      }))
      (map-set reputation-actions 
        { member: proposer, action: "proposal-success", block: stacks-block-height }
        { points: bonus-points, weight: u3 }
      )
      (ok true)
    )
  )
)

(define-public (record-validation-accuracy (validator principal) (accurate bool))
  (begin
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info validator)) ERR_NOT_MEMBER)
    (let (
      (current-rep (get-member-reputation validator))
      (points-earned (if accurate u15 u0))
      (points-lost (if accurate u0 u5))
      (current-score (get base-score current-rep))
      (new-score (if accurate 
        (+ current-score points-earned)
        (if (>= current-score points-lost) (- current-score points-lost) u0)))
      (new-accuracy (+ (get validation-accuracy current-rep) (if accurate u1 u0)))
    )
      (map-set member-reputation validator (merge current-rep {
        validation-accuracy: new-accuracy,
        base-score: new-score,
        total-actions: (+ (get total-actions current-rep) u1),
        last-updated: stacks-block-height
      }))
      (map-set reputation-actions 
        { member: validator, action: "validation", block: stacks-block-height }
        { points: (if accurate points-earned points-lost), weight: u2 }
      )
      (ok true)
    )
  )
)

(define-public (record-milestone-participation (voter principal))
  (begin
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info voter)) ERR_NOT_MEMBER)
    (let (
      (current-rep (get-member-reputation voter))
      (participation-points u10)
      (new-milestone-votes (+ (get milestone-votes current-rep) u1))
    )
      (map-set member-reputation voter (merge current-rep {
        milestone-votes: new-milestone-votes,
        base-score: (+ (get base-score current-rep) participation-points),
        total-actions: (+ (get total-actions current-rep) u1),
        last-updated: stacks-block-height
      }))
      (ok true)
    )
  )
)

(define-public (apply-reputation-decay (member principal))
  (let (
    (current-rep (get-member-reputation member))
    (blocks-since-update (- stacks-block-height (get last-updated current-rep)))
    (decay-threshold u1000)
  )
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info member)) ERR_NOT_MEMBER)
    (if (> blocks-since-update decay-threshold)
      (let ((decayed-score (/ (* (get base-score current-rep) (var-get decay-factor)) u100)))
        (map-set member-reputation member (merge current-rep {
          base-score: decayed-score,
          last-updated: stacks-block-height
        }))
        (ok decayed-score)
      )
      (ok (get base-score current-rep))
    )
  )
)

(define-read-only (get-member-reputation (member principal))
  (default-to 
    { base-score: u100, proposal-successes: u0, validation-accuracy: u0, milestone-votes: u0, total-actions: u0, last-updated: u0 }
    (map-get? member-reputation member)
  )
)

(define-read-only (get-reputation-weighted-power (member principal) (base-voting-power uint))
  (let (
    (reputation-data (get-member-reputation member))
    (reputation-multiplier (/ (get base-score reputation-data) u100))
  )
    (+ base-voting-power (/ (* base-voting-power reputation-multiplier) u10))
  )
)

(define-read-only (get-reputation-rank (member principal))
  (let (
    (current-rep (get-member-reputation member))
    (total-score (get base-score current-rep))
  )
    (if (>= total-score u500)
      "Expert"
      (if (>= total-score u300)
        "Veteran"
        (if (>= total-score u150)
          "Contributor"
          "Newcomer"
        )
      )
    )
  )
)
