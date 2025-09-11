;; Blockchain Verified Community Composting Program Contract
;; A comprehensive system for tracking community composting and waste management

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CONTRIBUTOR-NOT-FOUND (err u101))
(define-constant ERR-HUB-NOT-FOUND (err u102))
(define-constant ERR-INVALID-CONTRIBUTION (err u103))
(define-constant ERR-INSUFFICIENT-COMPOST (err u104))
(define-constant ERR-OFFER-NOT-FOUND (err u105))
(define-constant ERR-INVALID-OFFER (err u106))
(define-constant ERR-INSUFFICIENT-BALANCE (err u107))
(define-constant ERR-ALREADY-COORDINATOR (err u108))
(define-constant ERR-INVALID-HUB-DATA (err u109))
(define-constant ERR-COMPOSTING-IN-PROGRESS (err u110))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Platform fee (2.5%)
(define-constant PLATFORM-FEE-RATE u250)
(define-constant BASIS-POINTS u10000)

;; Hub status constants
(define-constant HUB-STATUS-ACTIVE u0)
(define-constant HUB-STATUS-MAINTENANCE u1)
(define-constant HUB-STATUS-FULL u2)

;; Composting stage constants
(define-constant STAGE-COLLECTION u0)
(define-constant STAGE-COMPOSTING u1)
(define-constant STAGE-CURING u2)
(define-constant STAGE-READY u3)

;; Data structures
(define-map contributors
  { contributor-id: uint }
  {
    wallet: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    total-contributions: uint,
    total-weight-kg: uint,
    carbon-credits-earned: uint,
    reputation-score: uint,
    join-date: uint,
    last-contribution: uint
  })

(define-map composting-hubs
  { hub-id: uint }
  {
    coordinator: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    capacity-kg: uint,
    current-load-kg: uint,
    status: uint,
    total-processed: uint,
    compost-produced: uint,
    carbon-offset-total: uint,
    created-at: uint
  })

(define-map waste-contributions
  { contribution-id: uint }
  {
    contributor-id: uint,
    hub-id: uint,
    waste-type: (string-ascii 50),
    weight-kg: uint,
    quality-score: uint,
    verified: bool,
    contribution-date: uint,
    carbon-credits: uint
  })

(define-map composting-batches
  { batch-id: uint }
  {
    hub-id: uint,
    coordinator: principal,
    input-weight-kg: uint,
    current-stage: uint,
    stage-updated: uint,
    expected-compost-kg: uint,
    actual-compost-kg: uint,
    quality-rating: uint,
    completion-date: (optional uint)
  })

(define-map compost-offers
  { offer-id: uint }
  {
    seller: principal,
    hub-id: uint,
    batch-id: uint,
    compost-kg: uint,
    price-per-kg: uint,
    total-price: uint,
    quality-certification: (string-ascii 100),
    expiry-block: uint,
    status: (string-ascii 20)
  })

(define-map user-balances
  { user: principal }
  { balance: uint }
)

(define-map carbon-credits
  { credit-id: uint }
  {
    owner: principal,
    amount: uint,
    generated-from: (string-ascii 100),
    verification-hash: (string-ascii 64),
    issue-date: uint,
    retired: bool
  })

;; Data variables
(define-data-var next-contributor-id uint u1)
(define-data-var next-hub-id uint u1)
(define-data-var next-contribution-id uint u1)
(define-data-var next-batch-id uint u1)
(define-data-var next-offer-id uint u1)
(define-data-var next-credit-id uint u1)
(define-data-var total-waste-processed uint u0)
(define-data-var total-compost-produced uint u0)
(define-data-var total-carbon-credits uint u0)
(define-data-var platform-revenue uint u0)

;; Read-only functions
(define-read-only (get-contributor (contributor-id uint))
  (map-get? contributors { contributor-id: contributor-id }))

(define-read-only (get-composting-hub (hub-id uint))
  (map-get? composting-hubs { hub-id: hub-id }))

(define-read-only (get-waste-contribution (contribution-id uint))
  (map-get? waste-contributions { contribution-id: contribution-id }))

(define-read-only (get-composting-batch (batch-id uint))
  (map-get? composting-batches { batch-id: batch-id }))

(define-read-only (get-compost-offer (offer-id uint))
  (map-get? compost-offers { offer-id: offer-id }))

(define-read-only (get-carbon-credit (credit-id uint))
  (map-get? carbon-credits { credit-id: credit-id }))

(define-read-only (get-user-balance (user principal))
  (default-to { balance: u0 }
    (map-get? user-balances { user: user })))

(define-read-only (get-platform-stats)
  {
    total-contributors: (var-get next-contributor-id),
    total-hubs: (var-get next-hub-id),
    total-waste-processed: (var-get total-waste-processed),
    total-compost-produced: (var-get total-compost-produced),
    total-carbon-credits: (var-get total-carbon-credits),
    platform-revenue: (var-get platform-revenue)
  })

(define-read-only (calculate-carbon-credits (weight-kg uint))
  ;; Simplified calculation: 1kg organic waste = 0.5 carbon credits
  (/ weight-kg u2))

;; Private functions
(define-private (update-contributor-stats (contributor-id uint) (weight-kg uint))
  (let ((contributor-data (unwrap! (get-contributor contributor-id) false)))
    (map-set contributors
      { contributor-id: contributor-id }
      (merge contributor-data {
        total-contributions: (+ (get total-contributions contributor-data) u1),
        total-weight-kg: (+ (get total-weight-kg contributor-data) weight-kg),
        last-contribution: block-height,
        reputation-score: (+ (get reputation-score contributor-data) u10)
      }))
    true))




















(define-public (register-contributor 
  (name (string-ascii 100))
  (location (string-ascii 200)))
  (let ((contributor-id (var-get next-contributor-id)))
    (asserts! (> (len name) u0) (err u400))
    
    (map-set contributors
      { contributor-id: contributor-id }
      {
        wallet: tx-sender,
        name: name,
        location: location,
        total-contributions: u0,
        total-weight-kg: u0,
        carbon-credits-earned: u0,
        reputation-score: u100,
        join-date: block-height,
        last-contribution: u0
      })
    
    (var-set next-contributor-id (+ contributor-id u1))
    (ok contributor-id)))

(define-public (create-composting-hub
  (name (string-ascii 100))
  (location (string-ascii 200))
  (capacity-kg uint))
  (let ((hub-id (var-get next-hub-id)))
    (asserts! (> (len name) u0) ERR-INVALID-HUB-DATA)
    (asserts! (> capacity-kg u0) ERR-INVALID-HUB-DATA)
    
    (map-set composting-hubs
      { hub-id: hub-id }
      {
        coordinator: tx-sender,
        name: name,
        location: location,
        capacity-kg: capacity-kg,
        current-load-kg: u0,
        status: HUB-STATUS-ACTIVE,
        total-processed: u0,
        compost-produced: u0,
        carbon-offset-total: u0,
        created-at: block-height
      })
    
    (var-set next-hub-id (+ hub-id u1))
    (ok hub-id)))

(define-public (log-waste-contribution
  (contributor-id uint)
  (hub-id uint)
  (waste-type (string-ascii 50))
  (weight-kg uint)
  (quality-score uint))
  (let ((contribution-id (var-get next-contribution-id))
        (contributor-data (unwrap! (get-contributor contributor-id) ERR-CONTRIBUTOR-NOT-FOUND))
        (hub-data (unwrap! (get-composting-hub hub-id) ERR-HUB-NOT-FOUND)))
    
    (asserts! (is-eq tx-sender (get wallet contributor-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status hub-data) HUB-STATUS-ACTIVE) ERR-INVALID-CONTRIBUTION)
    (asserts! (> weight-kg u0) ERR-INVALID-CONTRIBUTION)
    (asserts! (and (>= quality-score u1) (<= quality-score u10)) ERR-INVALID-CONTRIBUTION)
    (asserts! (<= (+ (get current-load-kg hub-data) weight-kg) (get capacity-kg hub-data)) ERR-INVALID-CONTRIBUTION)
    
    ;; Record waste contribution
    (map-set waste-contributions
      { contribution-id: contribution-id }
      {
        contributor-id: contributor-id,
        hub-id: hub-id,
        waste-type: waste-type,
        weight-kg: weight-kg,
        quality-score: quality-score,
        verified: true,
        contribution-date: block-height,
        carbon-credits: (calculate-carbon-credits weight-kg)
      })
    
    ;; Update hub load
    (map-set composting-hubs
      { hub-id: hub-id }
      (merge hub-data {
        current-load-kg: (+ (get current-load-kg hub-data) weight-kg),
        total-processed: (+ (get total-processed hub-data) weight-kg)
      }))
    
    ;; Update contributor stats
    (update-contributor-stats contributor-id weight-kg)
    
    ;; Generate carbon credits
    (let ((credits-earned (generate-carbon-credits contributor-id weight-kg)))
      (let ((updated-contributor (unwrap! (get-contributor contributor-id) ERR-CONTRIBUTOR-NOT-FOUND)))
        (map-set contributors
          { contributor-id: contributor-id }
          (merge updated-contributor {
            carbon-credits-earned: (+ (get carbon-credits-earned updated-contributor) credits-earned)
          }))))
    
    (var-set next-contribution-id (+ contribution-id u1))
    (var-set total-waste-processed (+ (var-get total-waste-processed) weight-kg))
    (ok contribution-id)))

(define-public (start-composting-batch (hub-id uint))
  (let ((hub-data (unwrap! (get-composting-hub hub-id) ERR-HUB-NOT-FOUND))
        (batch-id (var-get next-batch-id)))
    
    (asserts! (is-eq tx-sender (get coordinator hub-data)) ERR-NOT-AUTHORIZED)
    (asserts! (> (get current-load-kg hub-data) u0) ERR-INVALID-CONTRIBUTION)
    
    (let ((input-weight (get current-load-kg hub-data))
          (expected-compost (/ (* input-weight u60) u100))) ;; 60% compost yield
      
      (map-set composting-batches
        { batch-id: batch-id }
        {
          hub-id: hub-id,
          coordinator: tx-sender,
          input-weight-kg: input-weight,
          current-stage: STAGE-COMPOSTING,
          stage-updated: block-height,
          expected-compost-kg: expected-compost,
          actual-compost-kg: u0,
          quality-rating: u0,
          completion-date: none
        })
      
      ;; Reset hub load
      (map-set composting-hubs
        { hub-id: hub-id }
        (merge hub-data { current-load-kg: u0 })))
    
    (var-set next-batch-id (+ batch-id u1))
    (ok batch-id)))

(define-public (update-batch-stage (batch-id uint) (new-stage uint) (quality-rating uint))
  (let ((batch-data (unwrap! (get-composting-batch batch-id) (err u404))))
    (asserts! (is-eq tx-sender (get coordinator batch-data)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-stage STAGE-READY) (err u405))
    (asserts! (and (>= quality-rating u1) (<= quality-rating u10)) (err u406))
    
    (let ((updated-batch (merge batch-data {
            current-stage: new-stage,
            stage-updated: block-height,
            quality-rating: quality-rating
          })))
      
      ;; If completed, record actual compost production
      (if (is-eq new-stage STAGE-READY)
        (let ((actual-compost (get expected-compost-kg batch-data)))
          (map-set composting-batches
            { batch-id: batch-id }
            (merge updated-batch {
              actual-compost-kg: actual-compost,
              completion-date: (some block-height)
            }))
          
          ;; Update hub compost production
          (let ((hub-data (unwrap! (get-composting-hub (get hub-id batch-data)) ERR-HUB-NOT-FOUND)))
            (map-set composting-hubs
              { hub-id: (get hub-id batch-data) }
              (merge hub-data {
                compost-produced: (+ (get compost-produced hub-data) actual-compost)
              })))
          
          (var-set total-compost-produced (+ (var-get total-compost-produced) actual-compost)))
        (map-set composting-batches
          { batch-id: batch-id }
          updated-batch)))
    
    (ok true)))

(define-public (deposit-funds (amount uint))
  (let ((current-balance (get balance (get-user-balance tx-sender))))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set user-balances
      { user: tx-sender }
      { balance: (+ current-balance amount) })
    (ok true)))

(define-public (create-compost-offer
  (hub-id uint)
  (batch-id uint)
  (compost-kg uint)
  (price-per-kg uint)
  (quality-certification (string-ascii 100))
  (expiry-blocks uint))
  (let ((offer-id (var-get next-offer-id))
        (hub-data (unwrap! (get-composting-hub hub-id) ERR-HUB-NOT-FOUND))
        (batch-data (unwrap! (get-composting-batch batch-id) (err u407)))
        (total-price (* compost-kg price-per-kg)))
    
    (asserts! (is-eq tx-sender (get coordinator hub-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get current-stage batch-data) STAGE-READY) (err u408))
    (asserts! (>= (get actual-compost-kg batch-data) compost-kg) ERR-INSUFFICIENT-COMPOST)
    (asserts! (> compost-kg u0) ERR-INVALID-OFFER)
    (asserts! (> price-per-kg u0) ERR-INVALID-OFFER)
    
    (map-set compost-offers
      { offer-id: offer-id }
      {
        seller: tx-sender,
        hub-id: hub-id,
        batch-id: batch-id,
        compost-kg: compost-kg,
        price-per-kg: price-per-kg,
        total-price: total-price,
        quality-certification: quality-certification,
        expiry-block: (+ block-height expiry-blocks),
        status: "active"
      })
    
    (var-set next-offer-id (+ offer-id u1))
    (ok offer-id)))

(define-public (purchase-compost (offer-id uint))
  (let ((offer-data (unwrap! (get-compost-offer offer-id) ERR-OFFER-NOT-FOUND))
        (user-balance (get balance (get-user-balance tx-sender)))
        (total-cost (+ (get total-price offer-data) 
                       (/ (* (get total-price offer-data) PLATFORM-FEE-RATE) BASIS-POINTS))))
    
    (asserts! (not (is-eq tx-sender (get seller offer-data))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status offer-data) "active") ERR-INVALID-OFFER)
    (asserts! (< block-height (get expiry-block offer-data)) (err u409))
    (asserts! (>= user-balance total-cost) ERR-INSUFFICIENT-BALANCE)
    
    (let ((platform-fee (/ (* (get total-price offer-data) PLATFORM-FEE-RATE) BASIS-POINTS))
          (seller-amount (get total-price offer-data))
          (seller-balance (get balance (get-user-balance (get seller offer-data)))))
      
      ;; Process payment
      (map-set user-balances
        { user: tx-sender }
        { balance: (- user-balance total-cost) })
      
      (map-set user-balances
        { user: (get seller offer-data) }
        { balance: (+ seller-balance seller-amount) })
      
      (var-set platform-revenue (+ (var-get platform-revenue) platform-fee)))
    
    ;; Update offer status
    (map-set compost-offers
      { offer-id: offer-id }
      (merge offer-data { status: "sold" }))
    
    (ok true)))

(define-public (get-contributor-count)
  (ok (var-get next-contributor-id)))

(define-public (get-hub-count)
  (ok (var-get next-hub-id)))

(define-public (get-total-waste-processed)
  (ok (var-get total-waste-processed)))

(define-private (generate-carbon-credits (contributor-id uint) (weight-kg uint))
  (let ((credits (calculate-carbon-credits weight-kg))
        (credit-id (var-get next-credit-id)))
    (match (get-contributor contributor-id)
      contributor-data (begin
        (map-set carbon-credits
          { credit-id: credit-id }
          {
            owner: (get wallet contributor-data),
            amount: credits,
            generated-from: "organic-waste-composting",
            verification-hash: "verified-blockchain-hash",
            issue-date: block-height,
            retired: false
          })
        (var-set next-credit-id (+ credit-id u1))
        (var-set total-carbon-credits (+ (var-get total-carbon-credits) credits))
        credits)
      u0)))

