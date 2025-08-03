(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_NOT_AUTHORIZED (err u301))
(define-constant ERR_REPORT_NOT_FOUND (err u302))
(define-constant ERR_ALREADY_VALIDATED (err u303))
(define-constant ERR_INVALID_METRICS (err u304))

(define-data-var next-report-id uint u1)

(define-constant MAIN_CONTRACT .Startup-Funding-DAO)

(define-map startup-reports
  uint
  {
    startup-principal: principal,
    revenue: uint,
    user-count: uint,
    monthly-growth-rate: uint,
    reported-at: uint,
    validation-votes: uint,
    is-validated: bool
  }
)

(define-map validation-votes
  { report-id: uint, validator: principal }
  bool
)

(define-map startup-metrics
  principal
  {
    total-reports: uint,
    validated-reports: uint,
    last-revenue: uint,
    last-users: uint,
    performance-score: uint
  }
)

(define-public (submit-performance-report 
  (revenue uint)
  (user-count uint)
  (growth-rate uint)
)
  (let (
    (caller tx-sender)
    (report-id (var-get next-report-id))
    (current-metrics (default-to 
      { total-reports: u0, validated-reports: u0, last-revenue: u0, last-users: u0, performance-score: u0 }
      (map-get? startup-metrics caller)
    ))
  )
    (asserts! (> revenue u0) ERR_INVALID_METRICS)
    (asserts! (> user-count u0) ERR_INVALID_METRICS)
    (asserts! (<= growth-rate u10000) ERR_INVALID_METRICS)
    
    (map-set startup-reports report-id {
      startup-principal: caller,
      revenue: revenue,
      user-count: user-count,
      monthly-growth-rate: growth-rate,
      reported-at: stacks-block-height,
      validation-votes: u0,
      is-validated: false
    })
    
    (map-set startup-metrics caller (merge current-metrics {
      total-reports: (+ (get total-reports current-metrics) u1),
      last-revenue: revenue,
      last-users: user-count
    }))
    
    (var-set next-report-id (+ report-id u1))
    (ok report-id)
  )
)

(define-public (validate-report (report-id uint) (is-valid bool))
  (let (
    (caller tx-sender)
    (report (unwrap! (map-get? startup-reports report-id) ERR_REPORT_NOT_FOUND))
    (startup-principal (get startup-principal report))
  )
    (asserts! (get is-member (contract-call? MAIN_CONTRACT get-member-info caller)) ERR_NOT_MEMBER)
    (asserts! (is-none (map-get? validation-votes { report-id: report-id, validator: caller })) ERR_ALREADY_VALIDATED)
    (asserts! (not (is-eq caller startup-principal)) ERR_NOT_AUTHORIZED)
    
    (map-set validation-votes { report-id: report-id, validator: caller } is-valid)
    
    (if is-valid
      (let (
        (new-votes (+ (get validation-votes report) u1))
        (dao-stats (contract-call? MAIN_CONTRACT get-dao-stats))
        (required-votes (/ (get total-members dao-stats) u3))
      )
        (map-set startup-reports report-id (merge report {
          validation-votes: new-votes,
          is-validated: (>= new-votes required-votes)
        }))
        (if (>= new-votes required-votes)
          (let ((current-metrics (unwrap! (map-get? startup-metrics startup-principal) ERR_REPORT_NOT_FOUND)))
            (map-set startup-metrics startup-principal (merge current-metrics {
              validated-reports: (+ (get validated-reports current-metrics) u1),
              performance-score: (calculate-performance-score startup-principal)
            }))
            true
          )
          true
        )
      )
      true
    )
    (ok true)
  )
)

(define-private (calculate-performance-score (startup principal))
  (let (
    (metrics (unwrap! (map-get? startup-metrics startup) u0))
    (validation-rate (if (> (get total-reports metrics) u0)
      (/ (* (get validated-reports metrics) u100) (get total-reports metrics))
      u0
    ))
    (revenue-score (/ (get last-revenue metrics) u1000))
  )
    (+ validation-rate (if (< revenue-score u50) revenue-score u50))
  )
)

(define-read-only (get-report (report-id uint))
  (map-get? startup-reports report-id)
)

(define-read-only (get-startup-metrics (startup principal))
  (map-get? startup-metrics startup)
)

(define-read-only (get-validation-vote (report-id uint) (validator principal))
  (map-get? validation-votes { report-id: report-id, validator: validator })
)

(define-read-only (get-recent-reports (startup principal))
  (let ((metrics (map-get? startup-metrics startup)))
    (match metrics
      data {
        total-reports: (get total-reports data),
        performance-score: (get performance-score data),
        last-revenue: (get last-revenue data),
        last-users: (get last-users data)
      }
      { total-reports: u0, performance-score: u0, last-revenue: u0, last-users: u0 }
    )
  )
)