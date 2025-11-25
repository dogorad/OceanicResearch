;; OceanicResearch
;; A decentralized deep sea research expedition platform with dive-based discoveries and scientist consensus

;; Constants
(define-constant LEAD_OCEANOGRAPHER tx-sender)
(define-constant MIN_RESEARCHER_FUNDING u500)
(define-constant RESEARCH_WINDOW u1440) ;; ~15 days in blocks
(define-constant SCIENTIST_CONSENSUS u750) ;; 75.0% represented as 750/1000
(define-constant MAX_EXPEDITION_FUNDS u1200000000)
(define-constant MIN_HYPOTHESIS_LENGTH u15)
(define-constant MIN_METHODOLOGY_LENGTH u40)

;; Error codes
(define-constant ERR_OCEANOGRAPHER_ONLY (err u800))
(define-constant ERR_INVALID_EXPEDITION (err u801))
(define-constant ERR_DUPLICATE_FUNDING (err u802))
(define-constant ERR_INSUFFICIENT_FUNDING (err u803))
(define-constant ERR_RESEARCH_EXPIRED (err u804))
(define-constant ERR_DIVE_INVALID (err u805))
(define-constant ERR_EXPEDITION_NOT_FUNDED (err u806))
(define-constant ERR_INVALID_FUNDS (err u807))
(define-constant ERR_INVALID_DIVE_COUNT (err u808))
(define-constant ERR_INVALID_HYPOTHESIS (err u809))
(define-constant ERR_INVALID_METHODOLOGY (err u810))

;; Data Maps and Variables
(define-map ResearchExpeditions
    { expedition-id: uint }
    {
        principal-investigator: principal,
        hypothesis-title: (string-ascii 100),
        methodology-description: (string-ascii 500),
        total-funding: uint,
        dive-count: uint,
        current-dive: uint,
        research-burn-block: uint,
        research-deadline: uint,
        status: (string-ascii 20),
        total-supporters: uint,
        total-opposers: uint,
        total-scientist-weight: uint
    }
)

(define-map ExpeditionDives
    { expedition-id: uint, dive-id: uint }
    {
        dive-budget: uint,
        dive-plan: (string-ascii 200),
        status: (string-ascii 20),
        discovery-data: (optional (string-ascii 200))
    }
)

(define-map ScientistContributions
    { expedition-id: uint, scientist: principal }
    {
        funding-amount: uint,
        supports-expedition: bool,
        allocated-amount: uint
    }
)

(define-map ScientistProfiles
    { scientist: principal }
    { total-allocated: uint }
)

(define-data-var expedition-counter uint u0)

;; Helper function to get current burn block height
(define-private (current-block)
    burn-block-height
)

;; Private functions
(define-private (is-lead-oceanographer)
    (is-eq tx-sender LEAD_OCEANOGRAPHER)
)

(define-private (voting-power-from-funding (funding-amount uint))
    funding-amount
)

(define-private (is-valid-expedition-id (expedition-id uint))
    (and (> expedition-id u0) (<= expedition-id (var-get expedition-counter)))
)

(define-private (is-valid-dive-id (dive-id uint) (dive-count uint))
    (< dive-id dive-count)
)

(define-private (is-valid-funds (amount uint))
    (and (> amount u0) (<= amount MAX_EXPEDITION_FUNDS))
)

(define-private (valid-hypothesis (hypothesis (string-ascii 100)))
    (>= (len hypothesis) MIN_HYPOTHESIS_LENGTH)
)

(define-private (valid-methodology (methodology (string-ascii 500)))
    (>= (len methodology) MIN_METHODOLOGY_LENGTH)
)

(define-private (validate-support (supports bool))
    (if supports true false)
)

(define-private (accumulate-scientists (supports bool) (power uint) (expedition-snapshot (tuple (total-supporters uint) (total-opposers uint) (total-scientist-weight uint))))
    (let (
        (safe-support (validate-support supports))
        (supporters (get total-supporters expedition-snapshot))
        (opposers (get total-opposers expedition-snapshot))
        (total-power (get total-scientist-weight expedition-snapshot))
    )
        {
            total-supporters: (if safe-support (+ supporters power) supporters),
            total-opposers: (if safe-support opposers (+ opposers power)),
            total-scientist-weight: (+ total-power power)
        }
    )
)

(define-private (merge-expedition-tallies (expedition {
        principal-investigator: principal,
        hypothesis-title: (string-ascii 100),
        methodology-description: (string-ascii 500),
        total-funding: uint,
        dive-count: uint,
        current-dive: uint,
        research-burn-block: uint,
        research-deadline: uint,
        status: (string-ascii 20),
        total-supporters: uint,
        total-opposers: uint,
        total-scientist-weight: uint
    })
    (updates {
        total-supporters: uint,
        total-opposers: uint,
        total-scientist-weight: uint
    }))
    (merge expedition
        {
            total-supporters: (get total-supporters updates),
            total-opposers: (get total-opposers updates),
            total-scientist-weight: (get total-scientist-weight updates)
        }
    )
)

;; Public entrypoints

(define-public (propose-expedition (hypothesis-title (string-ascii 100))
                                   (methodology-description (string-ascii 500))
                                   (total-funding uint)
                                   (dive-count uint))
    (begin
        (asserts! (valid-hypothesis hypothesis-title) ERR_INVALID_HYPOTHESIS)
        (asserts! (valid-methodology methodology-description) ERR_INVALID_METHODOLOGY)
        (asserts! (is-valid-funds total-funding) ERR_INVALID_FUNDS)
        (asserts! (and (> dive-count u0) (<= dive-count u8)) ERR_INVALID_DIVE_COUNT)

        (let (
              (new-id (+ (var-get expedition-counter) u1))
              (current-height (current-block))
        )
            (map-set ResearchExpeditions
                { expedition-id: new-id }
                {
                    principal-investigator: tx-sender,
                    hypothesis-title: hypothesis-title,
                    methodology-description: methodology-description,
                    total-funding: total-funding,
                    dive-count: dive-count,
                    current-dive: u0,
                    research-burn-block: current-height,
                    research-deadline: (+ current-height RESEARCH_WINDOW),
                    status: "PEER_REVIEW",
                    total-supporters: u0,
                    total-opposers: u0,
                    total-scientist-weight: u0
                }
            )
            (var-set expedition-counter new-id)
            (ok new-id)
        )
    )
)

(define-public (plan-dive (expedition-id uint)
                          (dive-id uint)
                          (dive-budget uint)
                          (dive-plan (string-ascii 200)))
    (begin
        (asserts! (>= (len dive-plan) MIN_METHODOLOGY_LENGTH) ERR_INVALID_METHODOLOGY)
        (let ((expedition (unwrap! (map-get? ResearchExpeditions {expedition-id: expedition-id}) ERR_INVALID_EXPEDITION)))
            (asserts! (is-valid-expedition-id expedition-id) ERR_INVALID_EXPEDITION)
            (asserts! (is-valid-funds dive-budget) ERR_INVALID_FUNDS)
            (asserts! (is-valid-dive-id dive-id (get dive-count expedition)) ERR_DIVE_INVALID)
            (asserts! (is-eq (get principal-investigator expedition) tx-sender) ERR_OCEANOGRAPHER_ONLY)

            (map-set ExpeditionDives
                { expedition-id: expedition-id, dive-id: dive-id }
                {
                    dive-budget: dive-budget,
                    dive-plan: dive-plan,
                    status: "PRE_DIVE",
                    discovery-data: none
                }
            )
            (ok true)
        )
    )
)

(define-public (submit-peer-review (expedition-id uint) (support bool) (funding-amount uint))
    (let (
        (expedition (unwrap! (map-get? ResearchExpeditions {expedition-id: expedition-id}) ERR_INVALID_EXPEDITION))
        (current-height (current-block))
        (power (voting-power-from-funding funding-amount))
        (review (validate-support support))
    )
        (asserts! (is-valid-expedition-id expedition-id) ERR_INVALID_EXPEDITION)
        (asserts! (>= funding-amount MIN_RESEARCHER_FUNDING) ERR_INSUFFICIENT_FUNDING)
        (asserts! (<= current-height (get research-deadline expedition)) ERR_RESEARCH_EXPIRED)
        (asserts! (is-none (map-get? ScientistContributions {expedition-id: expedition-id, scientist: tx-sender})) ERR_DUPLICATE_FUNDING)

        (try! (stx-transfer? funding-amount tx-sender (as-contract tx-sender)))

        (map-set ScientistContributions
            {expedition-id: expedition-id, scientist: tx-sender}
            {
                funding-amount: funding-amount,
                supports-expedition: review,
                allocated-amount: funding-amount
            }
        )

        (let (
            (tallies (accumulate-scientists
                review
                power
                {
                    total-supporters: (get total-supporters expedition),
                    total-opposers: (get total-opposers expedition),
                    total-scientist-weight: (get total-scientist-weight expedition)
                }
            ))
        )
            (map-set ResearchExpeditions
                {expedition-id: expedition-id}
                (merge-expedition-tallies expedition tallies)
            )
            (ok true)
        )
    )
)

(define-public (upload-discovery-data (expedition-id uint) (dive-id uint) (data (string-ascii 200)))
    (let (
        (expedition (unwrap! (map-get? ResearchExpeditions {expedition-id: expedition-id}) ERR_INVALID_EXPEDITION))
        (dive (unwrap! (map-get? ExpeditionDives {expedition-id: expedition-id, dive-id: dive-id}) ERR_DIVE_INVALID))
    )
        (asserts! (is-valid-expedition-id expedition-id) ERR_INVALID_EXPEDITION)
        (asserts! (is-valid-dive-id dive-id (get dive-count expedition)) ERR_DIVE_INVALID)
        (asserts! (is-eq (get principal-investigator expedition) tx-sender) ERR_OCEANOGRAPHER_ONLY)
        (asserts! (is-eq dive-id (get current-dive expedition)) ERR_DIVE_INVALID)

        (map-set ExpeditionDives
            {expedition-id: expedition-id, dive-id: dive-id}
            (merge dive
                {
                    status: "POST_DIVE",
                    discovery-data: (some data)
                }
            )
        )
        (ok true)
    )
)

(define-public (authorize-dive-disbursement (expedition-id uint) (dive-id uint))
    (let (
        (expedition (unwrap! (map-get? ResearchExpeditions {expedition-id: expedition-id}) ERR_INVALID_EXPEDITION))
        (dive (unwrap! (map-get? ExpeditionDives {expedition-id: expedition-id, dive-id: dive-id}) ERR_DIVE_INVALID))
    )
        (asserts! (is-valid-expedition-id expedition-id) ERR_INVALID_EXPEDITION)
        (asserts! (is-valid-dive-id dive-id (get dive-count expedition)) ERR_DIVE_INVALID)
        (asserts! (is-lead-oceanographer) ERR_OCEANOGRAPHER_ONLY)

        (try! (as-contract (stx-transfer? (get dive-budget dive) tx-sender (get principal-investigator expedition))))

        (map-set ExpeditionDives
            {expedition-id: expedition-id, dive-id: dive-id}
            (merge dive {status: "PUBLISHED"})
        )

        (map-set ResearchExpeditions
            {expedition-id: expedition-id}
            (merge expedition
                {
                    current-dive: (+ dive-id u1),
                    status: (if (>= (+ dive-id u1) (get dive-count expedition))
                        "CONCLUDED"
                        "ACTIVE"
                    )
                }
            )
        )
        (ok true)
    )
)

;; Read-only view functions
(define-read-only (get-expedition (expedition-id uint))
    (map-get? ResearchExpeditions {expedition-id: expedition-id})
)

(define-read-only (get-dive (expedition-id uint) (dive-id uint))
    (map-get? ExpeditionDives {expedition-id: expedition-id, dive-id: dive-id})
)

(define-read-only (get-scientist-contribution (expedition-id uint) (scientist principal))
    (map-get? ScientistContributions {expedition-id: expedition-id, scientist: scientist})
)

(define-read-only (get-expedition-verdict (expedition-id uint))
    (let ((expedition (unwrap! (map-get? ResearchExpeditions {expedition-id: expedition-id}) ERR_INVALID_EXPEDITION))
          (current-height (current-block)))
        (asserts! (is-valid-expedition-id expedition-id) ERR_INVALID_EXPEDITION)
        (if (>= current-height (get research-deadline expedition))
            (let (
                (total-power (get total-scientist-weight expedition))
                (supporters (get total-supporters expedition))
            )
                (if (and
                    (> total-power u0)
                    (>= (* supporters u1000) (* total-power SCIENTIST_CONSENSUS))
                )
                    (ok "FUNDED")
                    (ok "REJECTED")
                )
            )
            (ok "REVIEW_ACTIVE")
        )
    )
)

(define-read-only (get-expedition-counter)
    (var-get expedition-counter)
)

(define-read-only (get-scientist-profile (scientist principal))
    (default-to { total-allocated: u0 } (map-get? ScientistProfiles { scientist: scientist }))
)