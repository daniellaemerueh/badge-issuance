;; Contribution Badge Issuance
;; Recognition system for community achievements

(define-constant issuer tx-sender)
(define-constant err-issuer-required (err u500))
(define-constant err-system-inactive (err u501))
(define-constant err-system-active (err u502))
(define-constant err-badge-not-found (err u503))
(define-constant err-holder-exists (err u504))
(define-constant err-invalid-holder (err u505))
(define-constant err-empty-title (err u506))
(define-constant err-invalid-points (err u507))
(define-constant err-tier-error (err u508))
(define-constant err-invalid-badge-id (err u509))
(define-constant err-revoke-error (err u510))
(define-constant err-verifier-required (err u511))
(define-constant err-self-issue (err u512))

(define-data-var active bool false)
(define-data-var badge-counter uint u0)
(define-data-var achievement-counter uint u0)

(define-map badge-definitions
  { badge-id: uint }
  {
    badge-title: (string-ascii 50),
    points-required: uint,
    tier-level: uint,
    holders: (list 200 principal),
    verifier: principal,
    expires-after: uint,
    defined-at: uint
  }
)

(define-map earned-badges
  { achievement-id: uint }
  {
    badge-id: uint,
    holder: principal,
    earned-points: uint,
    status: (string-ascii 20),
    issued-at: uint
  }
)

(define-map activity-log
  { log-id: uint }
  {
    action: (string-ascii 20),
    badge-id: (optional uint),
    achievement-id: (optional uint),
    actor: (optional principal),
    points: (optional uint)
  }
)

(define-data-var log-counter uint u0)

(define-private (log-action (action (string-ascii 20)) (badge-id (optional uint)) (achievement-id (optional uint)) (actor (optional principal)) (points (optional uint)))
  (let ((log-id (+ (var-get log-counter) u1)))
    (var-set log-counter log-id)
    (map-set activity-log { log-id: log-id } 
      { action: action, badge-id: badge-id, achievement-id: achievement-id, actor: actor, points: points })
    log-id
  )
)

(define-public (activate-system)
  (begin
    (asserts! (is-eq tx-sender issuer) err-issuer-required)
    (asserts! (not (var-get active)) err-system-active)
    (var-set active true)
    (log-action "activated" none none none none)
    (ok true)
  )
)

(define-public (define-badge (badge-title (string-ascii 50)) (points-required uint) (tier-level uint) (verifier principal) (expires-after uint))
  (begin
    (asserts! (var-get active) err-system-inactive)
    (asserts! (> (len badge-title) u0) err-empty-title)
    (asserts! (> points-required u0) err-invalid-points)
    (asserts! (> tier-level u0) err-tier-error)
    (asserts! (not (is-eq verifier tx-sender)) err-self-issue)
    (asserts! (> expires-after u0) err-tier-error)
    (let ((badge-id (+ (var-get badge-counter) u1)))
      (map-set badge-definitions { badge-id: badge-id } 
        { badge-title: badge-title, points-required: points-required, tier-level: tier-level, 
          holders: (list), verifier: verifier, expires-after: expires-after, defined-at: block-height })
      (var-set badge-counter badge-id)
      (log-action "badge-defined" (some badge-id) none (some verifier) none)
      (ok badge-id)
    )
  )
)

(define-public (award-badge (badge-id uint) (holder principal) (earned-points uint))
  (begin
    (asserts! (var-get active) err-system-inactive)
    (asserts! (<= badge-id (var-get badge-counter)) err-badge-not-found)
    (let ((badge (unwrap! (map-get? badge-definitions { badge-id: badge-id }) err-badge-not-found))
          (achievement-id (+ (var-get achievement-counter) u1)))
      (asserts! (is-eq tx-sender (get verifier badge)) err-verifier-required)
      (asserts! (>= earned-points (get points-required badge)) err-invalid-points)
      (asserts! (<= block-height (+ (get defined-at badge) (get expires-after badge))) err-tier-error)
      (map-set badge-definitions { badge-id: badge-id } 
        (merge badge { holders: (unwrap! (as-max-len? (append (get holders badge) holder) u200) err-badge-not-found) }))
      (map-set earned-badges { achievement-id: achievement-id } 
        { badge-id: badge-id, holder: holder, earned-points: earned-points, status: "active", issued-at: block-height })
      (var-set achievement-counter achievement-id)
      (log-action "awarded" (some badge-id) (some achievement-id) (some holder) (some earned-points))
      (ok achievement-id)
    )
  )
)

(define-public (revoke-badge (achievement-id uint))
  (begin
    (asserts! (var-get active) err-system-inactive)
    (asserts! (<= achievement-id (var-get achievement-counter)) err-revoke-error)
    (let ((achievement (unwrap! (map-get? earned-badges { achievement-id: achievement-id }) err-revoke-error))
          (badge (unwrap! (map-get? badge-definitions { badge-id: (get badge-id achievement) }) err-badge-not-found)))
      (asserts! (is-eq tx-sender (get verifier badge)) err-verifier-required)
      (map-set earned-badges { achievement-id: achievement-id } 
        (merge achievement { status: "revoked" }))
      (log-action "revoked" (some (get badge-id achievement)) (some achievement-id) (some (get holder achievement)) none)
      (ok true)
    )
  )
)

(define-public (transfer-verifier (badge-id uint) (new-verifier principal))
  (begin
    (asserts! (var-get active) err-system-inactive)
    (asserts! (<= badge-id (var-get badge-counter)) err-badge-not-found)
    (asserts! (not (is-eq new-verifier tx-sender)) err-self-issue)
    (let ((badge (unwrap! (map-get? badge-definitions { badge-id: badge-id }) err-badge-not-found)))
      (asserts! (is-eq tx-sender (get verifier badge)) err-verifier-required)
      (map-set badge-definitions { badge-id: badge-id } 
        (merge badge { verifier: new-verifier }))
      (log-action "verifier-changed" (some badge-id) none (some new-verifier) none)
      (ok true)
    )
  )
)

(define-read-only (get-badge (badge-id uint))
  (ok (unwrap! (map-get? badge-definitions { badge-id: badge-id }) err-badge-not-found))
)

(define-read-only (get-achievement (achievement-id uint))
  (ok (unwrap! (map-get? earned-badges { achievement-id: achievement-id }) err-revoke-error))
)

(define-read-only (check-holder (badge-id uint) (holder principal))
  (let ((badge (unwrap! (map-get? badge-definitions { badge-id: badge-id }) err-badge-not-found)))
    (ok (is-some (index-of (get holders badge) holder)))
  )
)

(define-read-only (get-log (log-id uint))
  (ok (unwrap! (map-get? activity-log { log-id: log-id }) err-invalid-badge-id))
)

(define-read-only (total-logs)
  (ok (var-get log-counter))
)