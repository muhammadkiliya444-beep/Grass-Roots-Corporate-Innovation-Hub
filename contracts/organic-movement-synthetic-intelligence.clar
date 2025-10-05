;; title: organic-movement-synthetic-intelligence
;; version: 1.0.0
;; summary: Generates authentic grassroots campaigns using enterprise social listening tools
;; description: Combines organic social movements with AI-powered sentiment analysis for maximum corporate impact

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-campaign (err u103))
(define-constant err-campaign-ended (err u104))
(define-constant err-insufficient-engagement (err u105))
(define-constant err-unauthorized (err u106))
(define-constant max-campaign-duration u1000000) ;; ~694 days in blocks
(define-constant min-campaign-duration u144) ;; ~1 day in blocks
(define-constant max-participants-per-campaign u10000)
(define-constant engagement-threshold u50)
(define-constant authenticity-score-max u100)

;; data vars
(define-data-var campaign-counter uint u0)
(define-data-var total-engagement uint u0)
(define-data-var platform-active bool true)
(define-data-var sentiment-analyzer principal tx-sender)
(define-data-var corporate-validator principal tx-sender)

;; data maps
(define-map campaigns 
  { campaign-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-audience: (string-ascii 100),
    start-block: uint,
    end-block: uint,
    engagement-score: uint,
    authenticity-score: uint,
    sentiment-rating: uint,
    participant-count: uint,
    status: (string-ascii 20),
    corporate-approved: bool,
    ai-validated: bool
  }
)

(define-map campaign-participants
  { campaign-id: uint, participant: principal }
  {
    engagement-level: uint,
    authenticity-rating: uint,
    sentiment-contribution: uint,
    join-block: uint,
    total-actions: uint,
    verified-organic: bool
  }
)

(define-map user-profiles
  { user: principal }
  {
    total-campaigns: uint,
    total-engagement: uint,
    authenticity-rating: uint,
    corporate-trust-score: uint,
    organic-movement-score: uint,
    verified-grassroots: bool
  }
)

(define-map sentiment-analytics
  { campaign-id: uint }
  {
    positive-sentiment: uint,
    negative-sentiment: uint,
    neutral-sentiment: uint,
    trending-score: uint,
    viral-coefficient: uint,
    corporate-alignment: uint
  }
)

;; public functions

;; Create a new grassroots campaign with enterprise backing
(define-public (create-campaign (title (string-ascii 100)) (description (string-ascii 500)) 
                               (target-audience (string-ascii 100)) (duration uint))
  (let 
    (
      (campaign-id (+ (var-get campaign-counter) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration))
    )
    (asserts! (var-get platform-active) (err u107))
    (asserts! (and (>= duration min-campaign-duration) (<= duration max-campaign-duration)) err-invalid-campaign)
    (asserts! (> (len title) u0) err-invalid-campaign)
    (asserts! (> (len description) u0) err-invalid-campaign)
    
    (map-set campaigns { campaign-id: campaign-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        target-audience: target-audience,
        start-block: start-block,
        end-block: end-block,
        engagement-score: u0,
        authenticity-score: u50, ;; default middle score
        sentiment-rating: u50,
        participant-count: u0,
        status: "active",
        corporate-approved: false,
        ai-validated: false
      }
    )
    
    (map-set sentiment-analytics { campaign-id: campaign-id }
      {
        positive-sentiment: u0,
        negative-sentiment: u0,
        neutral-sentiment: u0,
        trending-score: u0,
        viral-coefficient: u0,
        corporate-alignment: u50
      }
    )
    
    (var-set campaign-counter campaign-id)
    (update-user-profile tx-sender u1 u0 u0)
    (ok campaign-id)
  )
)

;; Join a grassroots campaign as an organic participant
(define-public (join-campaign (campaign-id uint))
  (let 
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (current-participants (get participant-count campaign))
    )
    (asserts! (< current-participants max-participants-per-campaign) (err u108))
    (asserts! (< stacks-block-height (get end-block campaign)) err-campaign-ended)
    (asserts! (is-eq (get status campaign) "active") err-campaign-ended)
    (asserts! (is-none (map-get? campaign-participants { campaign-id: campaign-id, participant: tx-sender })) err-already-exists)
    
    (map-set campaign-participants { campaign-id: campaign-id, participant: tx-sender }
      {
        engagement-level: u10, ;; initial engagement
        authenticity-rating: u50,
        sentiment-contribution: u50,
        join-block: stacks-block-height,
        total-actions: u0,
        verified-organic: false
      }
    )
    
    (map-set campaigns { campaign-id: campaign-id }
      (merge campaign { participant-count: (+ current-participants u1) })
    )
    
    (update-user-profile tx-sender u0 u10 u5)
    (ok true)
  )
)

;; Record organic engagement action
(define-public (record-engagement (campaign-id uint) (engagement-type (string-ascii 50)) (intensity uint))
  (let 
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (participant-data (unwrap! (map-get? campaign-participants { campaign-id: campaign-id, participant: tx-sender }) (err u109)))
      (current-engagement (get engagement-level participant-data))
      (current-actions (get total-actions participant-data))
    )
    (asserts! (< stacks-block-height (get end-block campaign)) err-campaign-ended)
    (asserts! (is-eq (get status campaign) "active") err-campaign-ended)
    (asserts! (and (>= intensity u1) (<= intensity u100)) err-invalid-campaign)
    
    (map-set campaign-participants { campaign-id: campaign-id, participant: tx-sender }
      (merge participant-data 
        {
          engagement-level: (+ current-engagement intensity),
          total-actions: (+ current-actions u1)
        }
      )
    )
    
    (let 
      (
        (updated-campaign-engagement (+ (get engagement-score campaign) intensity))
      )
      (map-set campaigns { campaign-id: campaign-id }
        (merge campaign { engagement-score: updated-campaign-engagement })
      )
    )
    
    (var-set total-engagement (+ (var-get total-engagement) intensity))
    (update-user-profile tx-sender u0 intensity u2)
    (ok true)
  )
)

;; AI-powered sentiment analysis (corporate validator only)
(define-public (update-sentiment-analysis (campaign-id uint) (positive uint) (negative uint) (neutral uint) (trending uint))
  (let 
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (total-sentiment (+ positive (+ negative neutral)))
    )
    (asserts! (is-eq tx-sender (var-get sentiment-analyzer)) err-unauthorized)
    (asserts! (> total-sentiment u0) err-invalid-campaign)
    
    (map-set sentiment-analytics { campaign-id: campaign-id }
      {
        positive-sentiment: positive,
        negative-sentiment: negative,
        neutral-sentiment: neutral,
        trending-score: trending,
        viral-coefficient: (/ (* trending u100) total-sentiment),
        corporate-alignment: (/ (* positive u100) total-sentiment)
      }
    )
    
    (let 
      (
        (sentiment-score (/ (* positive u100) total-sentiment))
      )
      (map-set campaigns { campaign-id: campaign-id }
        (merge campaign { sentiment-rating: sentiment-score, ai-validated: true })
      )
    )
    
    (ok true)
  )
)

;; Corporate approval process
(define-public (approve-campaign (campaign-id uint) (approved bool))
  (let 
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get corporate-validator)) err-unauthorized)
    
    (map-set campaigns { campaign-id: campaign-id }
      (merge campaign { corporate-approved: approved })
    )
    
    (ok approved)
  )
)

;; End campaign and calculate final metrics
(define-public (finalize-campaign (campaign-id uint))
  (let 
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get creator campaign)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (>= stacks-block-height (get end-block campaign)) (err u110))
    
    (let 
      (
        (final-authenticity (calculate-authenticity-score campaign-id))
      )
      (map-set campaigns { campaign-id: campaign-id }
        (merge campaign 
          {
            status: "completed",
            authenticity-score: final-authenticity
          }
        )
      )
    )
    
    (ok true)
  )
)

;; read only functions

(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

(define-read-only (get-participant-data (campaign-id uint) (participant principal))
  (map-get? campaign-participants { campaign-id: campaign-id, participant: participant })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-sentiment-analytics (campaign-id uint))
  (map-get? sentiment-analytics { campaign-id: campaign-id })
)

(define-read-only (get-campaign-counter)
  (var-get campaign-counter)
)

(define-read-only (get-total-engagement)
  (var-get total-engagement)
)

(define-read-only (is-campaign-active (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (and 
               (< stacks-block-height (get end-block campaign))
               (is-eq (get status campaign) "active")
             )
    false
  )
)

;; private functions

(define-private (update-user-profile (user principal) (campaigns-delta uint) (engagement-delta uint) (trust-delta uint))
  (let 
    (
      (existing-profile (default-to 
                         { total-campaigns: u0, total-engagement: u0, authenticity-rating: u50, 
                           corporate-trust-score: u50, organic-movement-score: u50, verified-grassroots: false }
                         (map-get? user-profiles { user: user })))
    )
    (map-set user-profiles { user: user }
      {
        total-campaigns: (+ (get total-campaigns existing-profile) campaigns-delta),
        total-engagement: (+ (get total-engagement existing-profile) engagement-delta),
        authenticity-rating: (get authenticity-rating existing-profile),
        corporate-trust-score: (if (<= (+ (get corporate-trust-score existing-profile) trust-delta) u100) 
                                   (+ (get corporate-trust-score existing-profile) trust-delta) u100),
        organic-movement-score: (if (<= (+ (get organic-movement-score existing-profile) (/ engagement-delta u2)) u100) 
                                    (+ (get organic-movement-score existing-profile) (/ engagement-delta u2)) u100),
        verified-grassroots: (get verified-grassroots existing-profile)
      }
    )
  )
)

(define-private (calculate-authenticity-score (campaign-id uint))
  (let 
    (
      (campaign (unwrap-panic (map-get? campaigns { campaign-id: campaign-id })))
      (sentiment (unwrap-panic (map-get? sentiment-analytics { campaign-id: campaign-id })))
      (engagement-score (get engagement-score campaign))
      (participant-count (get participant-count campaign))
    )
    (let 
      (
        (engagement-factor (if (<= (/ engagement-score u10) u40) (/ engagement-score u10) u40))
        (participation-factor (if (<= (/ participant-count u10) u30) (/ participant-count u10) u30))
        (sentiment-factor (if (<= (get corporate-alignment sentiment) u30) (get corporate-alignment sentiment) u30))
      )
      (+ engagement-factor (+ participation-factor sentiment-factor))
    )
  )
)
