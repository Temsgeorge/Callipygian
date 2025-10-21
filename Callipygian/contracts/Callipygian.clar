;; Callipygian Analytics & Insights Module
;; Advanced analytics for governance metrics and DAO health

;; ===================================
;; Constants
;; ===================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u800))
(define-constant ERR_INVALID_PERIOD (err u801))
(define-constant ERR_NO_DATA (err u802))

;; Time periods for analysis
(define-constant PERIOD_DAILY u144)
(define-constant PERIOD_WEEKLY u1008)
(define-constant PERIOD_MONTHLY u4032)
(define-constant PERIOD_QUARTERLY u12096)

;; ===================================
;; Data Variables
;; ===================================

(define-data-var core-contract principal .callipygian-core)
(define-data-var reputation-contract principal .callipygian-reputation)
(define-data-var marketplace-contract principal .callipygian-marketplace)

;; ===================================
;; Data Maps
;; ===================================

;; Aggregated governance metrics per period
(define-map governance-metrics
    uint ;; period-start block
    {
        total-proposals: uint,
        proposals-passed: uint,
        proposals-failed: uint,
        total-votes-cast: uint,
        unique-voters: uint,
        avg-participation: uint,
        avg-proposal-duration: uint,
        total-voting-power-used: uint
    }
)

;; Delegation metrics per period
(define-map delegation-metrics
    uint ;; period-start block
    {
        total-delegations: uint,
        delegation-changes: uint,
        avg-delegation-depth: uint,
        most-delegated-to: (optional principal),
        delegation-concentration: uint ;; Gini coefficient * 10000
    }
)

;; Domain-specific metrics
(define-map domain-metrics
    {domain: uint, period: uint}
    {
        proposals-count: uint,
        participation-rate: uint,
        avg-expertise-level: uint,
        top-contributors: (list 5 principal)
    }
)

;; Member activity scores
(define-map member-activity-scores
    {member: principal, period: uint}
    {
        proposals-created: uint,
        votes-cast: uint,
        delegations-received: uint,
        activity-score: uint,
        engagement-rank: uint
    }
)

;; Trend analysis
(define-map trend-indicators
    uint ;; period-start
    {
        participation-trend: int, ;; positive/negative change
        delegation-trend: int,
        proposal-success-trend: int,
        treasury-growth-trend: int
    }
)

;; Insights cache
(define-map cached-insights
    (string-ascii 64) ;; insight-type
    {
        data: (string-utf8 512),
        calculated-at: uint,
        expires-at: uint
    }
)

;; ===================================
;; Private Functions
;; ===================================

;; Calculate period bucket
(define-private (get-period-bucket (period-length uint))
    (/ stacks-block-height period-length)
)

;; Calculate percentage change
(define-private (calculate-percentage-change (old uint) (new uint))
    (if (is-eq old u0)
        (if (> new u0) (to-int u10000) 0)
        (if (> new old)
            (to-int (/ (* (- new old) u10000) old))
            (- 0 (to-int (/ (* (- old new) u10000) old)))
        )
    )
)

;; Calculate average
(define-private (safe-average (total uint) (count uint))
    (if (> count u0)
        (/ total count)
        u0
    )
)

;; Min function helper
(define-private (min-uint (a uint) (b uint))
    (if (<= a b) a b)
)

;; Max function helper
(define-private (max-uint (a uint) (b uint))
    (if (>= a b) a b)
)

;; ===================================
;; Public Functions - Data Collection
;; ===================================

;; Record governance activity (called by core contract)
(define-public (record-governance-activity
    (period uint)
    (proposal-created bool)
    (proposal-passed (optional bool))
    (votes-cast uint)
    (voting-power-used uint)
)
    (begin
        (asserts! (is-eq tx-sender (var-get core-contract)) ERR_UNAUTHORIZED)
        
        (let (
            (current (default-to 
                {
                    total-proposals: u0,
                    proposals-passed: u0,
                    proposals-failed: u0,
                    total-votes-cast: u0,
                    unique-voters: u0,
                    avg-participation: u0,
                    avg-proposal-duration: u0,
                    total-voting-power-used: u0
                }
                (map-get? governance-metrics period)
            ))
        )
            (ok (map-set governance-metrics period {
                total-proposals: (if proposal-created 
                    (+ (get total-proposals current) u1)
                    (get total-proposals current)),
                proposals-passed: (match proposal-passed
                    passed (if passed 
                        (+ (get proposals-passed current) u1)
                        (get proposals-passed current))
                    (get proposals-passed current)
                ),
                proposals-failed: (match proposal-passed
                    passed (if (not passed)
                        (+ (get proposals-failed current) u1)
                        (get proposals-failed current))
                    (get proposals-failed current)
                ),
                total-votes-cast: (+ (get total-votes-cast current) votes-cast),
                unique-voters: (get unique-voters current),
                avg-participation: (get avg-participation current),
                avg-proposal-duration: (get avg-proposal-duration current),
                total-voting-power-used: (+ (get total-voting-power-used current) voting-power-used)
            }))
        )
    )
)

;; Record delegation activity
(define-public (record-delegation-activity
    (period uint)
    (delegation-added bool)
    (delegation-removed bool)
    (delegate principal)
)
    (begin
        (asserts! (is-eq tx-sender (var-get core-contract)) ERR_UNAUTHORIZED)
        
        (let (
            (current (default-to 
                {
                    total-delegations: u0,
                    delegation-changes: u0,
                    avg-delegation-depth: u0,
                    most-delegated-to: none,
                    delegation-concentration: u0
                }
                (map-get? delegation-metrics period)
            ))
        )
            (ok (map-set delegation-metrics period {
                total-delegations: (if delegation-added
                    (+ (get total-delegations current) u1)
                    (if delegation-removed
                        (- (get total-delegations current) u1)
                        (get total-delegations current)
                    )
                ),
                delegation-changes: (+ (get delegation-changes current) u1),
                avg-delegation-depth: (get avg-delegation-depth current),
                most-delegated-to: (some delegate),
                delegation-concentration: (get delegation-concentration current)
            }))
        )
    )
)

;; Update member activity score
(define-public (update-member-activity
    (member principal)
    (period uint)
    (proposals-created uint)
    (votes-cast uint)
    (delegations-received uint)
)
    (begin
        (asserts! (is-eq tx-sender (var-get reputation-contract)) ERR_UNAUTHORIZED)
        
        (let (
            (activity-score (+ 
                (* proposals-created u100)
                (* votes-cast u10)
                (* delegations-received u50)
            ))
        )
            (ok (map-set member-activity-scores {member: member, period: period} {
                proposals-created: proposals-created,
                votes-cast: votes-cast,
                delegations-received: delegations-received,
                activity-score: activity-score,
                engagement-rank: u0 ;; Would be calculated relative to others
            }))
        )
    )
)

;; ===================================
;; Read-Only Functions - Analytics
;; ===================================

;; Get governance health score
(define-read-only (get-governance-health-score (period uint))
    (let (
        (metrics (map-get? governance-metrics period))
        (delegation-metrics-data (map-get? delegation-metrics period))
    )
        (match metrics m
            (let (
                (participation-score (if (> (get total-proposals m) u0)
                    (min-uint u10000 (/ (* (get total-votes-cast m) u10000) (get total-proposals m)))
                    u5000
                ))
                (success-score (if (> (get total-proposals m) u0)
                    (/ (* (get proposals-passed m) u10000) (get total-proposals m))
                    u5000
                ))
                (engagement-score (if (> (get unique-voters m) u0)
                    (min-uint u10000 (* (get unique-voters m) u100))
                    u5000
                ))
                (delegation-score (match delegation-metrics-data d
                    (min-uint u10000 (* (get total-delegations d) u10))
                    u5000
                ))
            )
                (ok {
                    overall-health: (/ (+ participation-score success-score engagement-score delegation-score) u4),
                    participation-score: participation-score,
                    success-score: success-score,
                    engagement-score: engagement-score,
                    delegation-score: delegation-score,
                    period: period
                })
            )
            (ok {
                overall-health: u0,
                participation-score: u0,
                success-score: u0,
                engagement-score: u0,
                delegation-score: u0,
                period: period
            })
        )
    )
)

;; Get participation trends
(define-read-only (get-participation-trend (periods uint))
    (let (
        (current-period (get-period-bucket PERIOD_WEEKLY))
        (current-metrics (map-get? governance-metrics current-period))
        (previous-metrics (map-get? governance-metrics (- current-period u1)))
    )
        (match current-metrics curr
            (match previous-metrics prev
                (ok {
                    current-participation: (get total-votes-cast curr),
                    previous-participation: (get total-votes-cast prev),
                    change-percentage: (calculate-percentage-change 
                        (get total-votes-cast prev)
                        (get total-votes-cast curr)
                    ),
                    trend: (if (> (get total-votes-cast curr) (get total-votes-cast prev))
                        "increasing"
                        "decreasing"
                    )
                })
                (ok {
                    current-participation: (get total-votes-cast curr),
                    previous-participation: u0,
                    change-percentage: 0,
                    trend: "insufficient-data"
                })
            )
            (ok {
                current-participation: u0,
                previous-participation: u0,
                change-percentage: 0,
                trend: "no-data"
            })
        )
    )
)

;; Get domain expertise distribution
(define-read-only (get-domain-expertise-distribution (domain uint) (period uint))
    (let (
        (domain-data (map-get? domain-metrics {domain: domain, period: period}))
    )
        (match domain-data data
            (ok {
                domain: domain,
                period: period,
                proposals: (get proposals-count data),
                participation: (get participation-rate data),
                avg-expertise: (get avg-expertise-level data),
                top-contributors: (get top-contributors data)
            })
            (ok {
                domain: domain,
                period: period,
                proposals: u0,
                participation: u0,
                avg-expertise: u0,
                top-contributors: (list)
            })
        )
    )
)

;; Get member engagement metrics
(define-read-only (get-member-engagement 
    (member principal) 
    (period uint)
)
    (let (
        (activity (map-get? member-activity-scores {member: member, period: period}))
    )
        (match activity act
            (ok {
                member: member,
                period: period,
                proposals-created: (get proposals-created act),
                votes-cast: (get votes-cast act),
                delegations-received: (get delegations-received act),
                activity-score: (get activity-score act),
                engagement-level: (if (> (get activity-score act) u1000)
                    "high"
                    (if (> (get activity-score act) u100)
                        "medium"
                        "low"
                    )
                )
            })
            (ok {
                member: member,
                period: period,
                proposals-created: u0,
                votes-cast: u0,
                delegations-received: u0,
                activity-score: u0,
                engagement-level: "none"
            })
        )
    )
)

;; Calculate delegation concentration (Gini coefficient approximation)
(define-read-only (calculate-delegation-concentration (period uint))
    (let (
        (metrics (map-get? delegation-metrics period))
    )
        (match metrics m
            (ok {
                period: period,
                total-delegations: (get total-delegations m),
                concentration-index: (get delegation-concentration m),
                distribution-quality: (if (< (get delegation-concentration m) u3000)
                    "well-distributed"
                    (if (< (get delegation-concentration m) u6000)
                        "moderately-concentrated"
                        "highly-concentrated"
                    )
                )
            })
            ERR_NO_DATA
        )
    )
)

;; Get comprehensive DAO analytics
(define-read-only (get-dao-analytics-summary)
    (let (
        (current-period (get-period-bucket PERIOD_WEEKLY))
        (health (unwrap-panic (get-governance-health-score current-period)))
        (trend (unwrap-panic (get-participation-trend u4)))
        (metrics (map-get? governance-metrics current-period))
    )
        (ok {
            health-score: (get overall-health health),
            participation-trend: (get trend trend),
            current-period: current-period,
            total-proposals: (match metrics m (get total-proposals m) u0),
            success-rate: (match metrics m 
                (if (> (get total-proposals m) u0)
                    (/ (* (get proposals-passed m) u10000) (get total-proposals m))
                    u0
                )
                u0
            ),
            generated-at: stacks-block-height
        })
    )
)

;; Get top contributors
(define-read-only (get-top-contributors (period uint) (limit uint))
    (ok {
        period: period,
        limit: limit,
        note: "Top contributors would be calculated from activity scores",
                    calculated-at: stacks-block-height
    })
)

;; Predict proposal outcome based on historical data
(define-read-only (predict-proposal-success 
    (domain uint)
    (proposal-characteristics uint)
)
    (let (
        (current-period (get-period-bucket PERIOD_MONTHLY))
        (historical-metrics (map-get? governance-metrics current-period))
    )
        (match historical-metrics metrics
            (ok {
                predicted-success-probability: (if (> (get total-proposals metrics) u0)
                    (/ (* (get proposals-passed metrics) u10000) (get total-proposals metrics))
                    u5000
                ),
                confidence-level: (if (> (get total-proposals metrics) u10)
                    "high"
                    (if (> (get total-proposals metrics) u3)
                        "medium"
                        "low"
                    )
                ),
                based-on-proposals: (get total-proposals metrics)
            })
            (ok {
                predicted-success-probability: u5000,
                confidence-level: "insufficient-data",
                based-on-proposals: u0
            })
        )
    )
)