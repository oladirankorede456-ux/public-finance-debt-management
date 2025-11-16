(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u1))
(define-constant err-invalid-amount (err u2))
(define-constant err-portfolio-not-found (err u3))
(define-constant err-insufficient-funds (err u4))
(define-constant err-invalid-terms (err u5))

(define-data-var total-debt-instruments uint u0)
(define-data-var total-portfolios uint u0)
(define-data-var total-refinancing-records uint u0)
(define-data-var system-risk-level uint u3)

(define-map debt-instruments
  { instrument-id: uint }
  {
    principal: uint,
    interest-rate: uint,
    maturity-date: uint,
    issuer: principal,
    status: (string-ascii 16)
  }
)

(define-map portfolios
  { portfolio-id: uint }
  {
    owner: principal,
    total-value: uint,
    instrument-count: uint,
    compliance-status: (string-ascii 16)
  }
)

(define-map refinancing-opportunities
  { opportunity-id: uint }
  {
    source-instrument: uint,
    new-rate: uint,
    potential-savings: uint,
    risk-score: uint
  }
)

(define-map risk-assessments
  { instrument-id: uint }
  {
    default-probability: uint,
    liquidity-score: uint,
    concentration-level: uint
  }
)

(define-public (create-debt-instrument (principal uint) (rate uint) (maturity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (> principal u0) err-invalid-amount)
    (asserts! (and (>= rate u0) (<= rate u100)) err-invalid-terms)
    (let ((instrument-id (+ (var-get total-debt-instruments) u1)))
      (map-set debt-instruments
        { instrument-id: instrument-id }
        {
          principal: principal,
          interest-rate: rate,
          maturity-date: maturity,
          issuer: tx-sender,
          status: "active"
        }
      )
      (var-set total-debt-instruments instrument-id)
      (ok instrument-id)
    )
  )
)

(define-public (create-portfolio (owner principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (let ((portfolio-id (+ (var-get total-portfolios) u1)))
      (map-set portfolios
        { portfolio-id: portfolio-id }
        {
          owner: owner,
          total-value: u0,
          instrument-count: u0,
          compliance-status: "compliant"
        }
      )
      (var-set total-portfolios portfolio-id)
      (ok portfolio-id)
    )
  )
)

(define-public (submit-refinancing-option (source-id uint) (new-rate uint) (savings uint))
  (begin
    (asserts! (is-some (map-get? debt-instruments { instrument-id: source-id })) err-portfolio-not-found)
    (asserts! (and (>= new-rate u0) (<= new-rate u100)) err-invalid-terms)
    (let ((opportunity-id (+ (var-get total-refinancing-records) u1)))
      (map-set refinancing-opportunities
        { opportunity-id: opportunity-id }
        {
          source-instrument: source-id,
          new-rate: new-rate,
          potential-savings: savings,
          risk-score: u5
        }
      )
      (var-set total-refinancing-records opportunity-id)
      (ok opportunity-id)
    )
  )
)

(define-public (assess-instrument-risk (instrument-id uint) (default-prob uint) (liquidity uint) (concentration uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? debt-instruments { instrument-id: instrument-id })) err-portfolio-not-found)
    (map-set risk-assessments
      { instrument-id: instrument-id }
      {
        default-probability: default-prob,
        liquidity-score: liquidity,
        concentration-level: concentration
      }
    )
    (ok true)
  )
)

(define-public (update-instrument-status (instrument-id uint) (new-status (string-ascii 16)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-some (map-get? debt-instruments { instrument-id: instrument-id })) err-portfolio-not-found)
    (let ((instrument (unwrap! (map-get? debt-instruments { instrument-id: instrument-id }) err-portfolio-not-found)))
      (map-set debt-instruments
        { instrument-id: instrument-id }
        (merge instrument { status: new-status })
      )
      (ok true)
    )
  )
)

(define-read-only (get-debt-instrument (instrument-id uint))
  (map-get? debt-instruments { instrument-id: instrument-id })
)

(define-read-only (get-portfolio (portfolio-id uint))
  (map-get? portfolios { portfolio-id: portfolio-id })
)

(define-read-only (get-risk-assessment (instrument-id uint))
  (map-get? risk-assessments { instrument-id: instrument-id })
)

(define-read-only (get-refinancing-opportunity (opportunity-id uint))
  (map-get? refinancing-opportunities { opportunity-id: opportunity-id })
)

(define-read-only (get-system-risk-level)
  (ok (var-get system-risk-level))
)

