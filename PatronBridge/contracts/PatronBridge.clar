;; PatronBridge - Collective Backing Protocol
;; A quadratic funding system for creator and project support on Stacks

;; Constants
(define-constant protocol-admin tx-sender)
(define-constant err-admin-restricted (err u100))
(define-constant err-resource-missing (err u101))
(define-constant err-duplicate-entry (err u102))
(define-constant err-amount-invalid (err u103))
(define-constant err-campaign-inactive (err u104))
(define-constant err-campaign-concluded (err u105))
(define-constant err-duplicate-backing (err u106))
(define-constant err-access-denied (err u107))

;; Data Variables
(define-data-var campaign-index uint u0)
(define-data-var service-fee-bps uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map backing-campaigns
  uint
  {
    campaign-title: (string-ascii 50),
    campaign-summary: (string-ascii 500),
    facilitator: principal,
    subsidy-reserve: uint,
    aggregate-pledges: uint,
    initiated-height: uint,
    deadline-height: uint,
    is-open: bool,
    is-closed: bool
  }
)

(define-map projects
  { campaign-id: uint, project-id: uint }
  {
    founder: principal,
    project-title: (string-ascii 50),
    project-summary: (string-ascii 500),
    pledges-collected: uint,
    patron-count: uint,
    is-open: bool
  }
)

(define-map project-index
  uint
  uint
)

(define-map patron-ledger
  { campaign-id: uint, project-id: uint, patron: principal }
  {
    pledge-value: uint,
    pledge-timestamp: uint
  }
)

(define-map project-patrons
  { campaign-id: uint, project-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-backing-campaign (campaign-id uint))
  (map-get? backing-campaigns campaign-id)
)

(define-read-only (get-project (campaign-id uint) (project-id uint))
  (map-get? projects { campaign-id: campaign-id, project-id: project-id })
)

(define-read-only (get-patron-ledger (campaign-id uint) (project-id uint) (patron principal))
  (map-get? patron-ledger { campaign-id: campaign-id, project-id: project-id, patron: patron })
)

(define-read-only (get-campaign-index)
  (var-get campaign-index)
)

(define-read-only (get-project-total (campaign-id uint))
  (default-to u0 (map-get? project-index campaign-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common patron count values
(define-read-only (approx-sqrt (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate subsidy allocation for a project using quadratic formula
(define-read-only (compute-subsidy-share (campaign-id uint) (project-id uint))
  (let
    (
      (campaign-data (unwrap! (get-backing-campaign campaign-id) u0))
      (project-data (unwrap! (get-project campaign-id project-id) u0))
      (subsidy-available (get subsidy-reserve campaign-data))
      (patron-tally (get patron-count project-data))
    )
    ;; Quadratic funding formula: sqrt(patron-count) * base-amount
    ;; In production, calculate sum of sqrt of individual pledges
    (if (> patron-tally u0)
      (* (approx-sqrt patron-tally) u1000000) ;; 1 STX per sqrt of patrons
      u0
    )
  )
)

;; Public functions

;; Initialize a new backing campaign
(define-public (launch-campaign 
  (campaign-title (string-ascii 50))
  (campaign-summary (string-ascii 500))
  (active-duration uint))
  (let
    (
      (next-campaign-id (+ (var-get campaign-index) u1))
      (initiated-height stacks-block-height)
      (deadline-height (+ stacks-block-height active-duration))
    )
    (map-set backing-campaigns next-campaign-id {
      campaign-title: campaign-title,
      campaign-summary: campaign-summary,
      facilitator: tx-sender,
      subsidy-reserve: u0,
      aggregate-pledges: u0,
      initiated-height: initiated-height,
      deadline-height: deadline-height,
      is-open: true,
      is-closed: false
    })
    (var-set campaign-index next-campaign-id)
    (map-set project-index next-campaign-id u0)
    (ok next-campaign-id)
  )
)

;; Contribute to subsidy reserve
(define-public (deposit-subsidy (campaign-id uint) (amount uint))
  (let
    (
      (campaign-data (unwrap! (get-backing-campaign campaign-id) err-resource-missing))
    )
    (asserts! (> amount u0) err-amount-invalid)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set backing-campaigns campaign-id
      (merge campaign-data { subsidy-reserve: (+ (get subsidy-reserve campaign-data) amount) })
    )
    (ok true)
  )
)

;; Add a project to a backing campaign
(define-public (register-project
  (campaign-id uint)
  (project-title (string-ascii 50))
  (project-summary (string-ascii 500)))
  (let
    (
      (campaign-data (unwrap! (get-backing-campaign campaign-id) err-resource-missing))
      (current-project-count (get-project-total campaign-id))
      (next-project-id (+ current-project-count u1))
    )
    (asserts! (get is-open campaign-data) err-campaign-inactive)
    (asserts! (< stacks-block-height (get deadline-height campaign-data)) err-campaign-concluded)
    
    (map-set projects 
      { campaign-id: campaign-id, project-id: next-project-id }
      {
        founder: tx-sender,
        project-title: project-title,
        project-summary: project-summary,
        pledges-collected: u0,
        patron-count: u0,
        is-open: true
      }
    )
    (map-set project-index campaign-id next-project-id)
    (ok next-project-id)
  )
)

;; Make pledge to a project
(define-public (pledge-support (campaign-id uint) (project-id uint) (amount uint))
  (let
    (
      (campaign-data (unwrap! (get-backing-campaign campaign-id) err-resource-missing))
      (project-data (unwrap! (get-project campaign-id project-id) err-resource-missing))
      (prior-pledge (get-patron-ledger campaign-id project-id tx-sender))
    )
    (asserts! (get is-open campaign-data) err-campaign-inactive)
    (asserts! (>= stacks-block-height (get initiated-height campaign-data)) err-campaign-inactive)
    (asserts! (< stacks-block-height (get deadline-height campaign-data)) err-campaign-concluded)
    (asserts! (> amount u0) err-amount-invalid)
    (asserts! (is-none prior-pledge) err-duplicate-backing)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record pledge
    (map-set patron-ledger
      { campaign-id: campaign-id, project-id: project-id, patron: tx-sender }
      { pledge-value: amount, pledge-timestamp: stacks-block-height }
    )
    
    ;; Update project stats
    (map-set projects
      { campaign-id: campaign-id, project-id: project-id }
      (merge project-data {
        pledges-collected: (+ (get pledges-collected project-data) amount),
        patron-count: (+ (get patron-count project-data) u1)
      })
    )
    
    ;; Update campaign stats
    (map-set backing-campaigns campaign-id
      (merge campaign-data {
        aggregate-pledges: (+ (get aggregate-pledges campaign-data) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize backing campaign and enable distributions
(define-public (close-campaign (campaign-id uint))
  (let
    (
      (campaign-data (unwrap! (get-backing-campaign campaign-id) err-resource-missing))
    )
    (asserts! (is-eq tx-sender (get facilitator campaign-data)) err-access-denied)
    (asserts! (>= stacks-block-height (get deadline-height campaign-data)) err-campaign-inactive)
    (asserts! (not (get is-closed campaign-data)) err-duplicate-entry)
    
    (map-set backing-campaigns campaign-id
      (merge campaign-data { is-closed: true, is-open: false })
    )
    (ok true)
  )
)

;; Claim funds (for project founders after campaign closes)
(define-public (claim-proceeds (campaign-id uint) (project-id uint))
  (let
    (
      (campaign-data (unwrap! (get-backing-campaign campaign-id) err-resource-missing))
      (project-data (unwrap! (get-project campaign-id project-id) err-resource-missing))
      (subsidy-share (compute-subsidy-share campaign-id project-id))
      (total-distribution (+ (get pledges-collected project-data) subsidy-share))
    )
    (asserts! (is-eq tx-sender (get founder project-data)) err-access-denied)
    (asserts! (get is-closed campaign-data) err-campaign-inactive)
    
    ;; Transfer funds from contract to project founder
    (try! (as-contract (stx-transfer? total-distribution tx-sender (get founder project-data))))
    
    ;; Mark project as closed
    (map-set projects
      { campaign-id: campaign-id, project-id: project-id }
      (merge project-data { is-open: false })
    )
    
    (ok total-distribution)
  )
)

;; Admin function to modify service fee
(define-public (revise-service-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender protocol-admin) err-admin-restricted)
    (asserts! (<= new-fee u1000) err-amount-invalid) ;; Max 10%
    (var-set service-fee-bps new-fee)
    (ok true)
  )
)