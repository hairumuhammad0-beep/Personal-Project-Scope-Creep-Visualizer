;; title: mvp-feature-list-inflation-rate
;; version: 1.0.0
;; summary: Tracks MVP feature list inflation to quantify scope creep
;; description: This smart contract monitors how "minimum" viable product feature lists
;;              grow exponentially before writing the first line of code. It calculates
;;              inflation rates and provides historical tracking for project planning analysis.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-project-not-found (err u101))
(define-constant err-project-already-exists (err u102))
(define-constant err-invalid-feature-count (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-input (err u105))
(define-constant err-calculation-error (err u106))

;; data vars
;;
(define-data-var total-projects uint u0)
(define-data-var total-inflation-events uint u0)

;; data maps
;;

;; Project tracking map - stores core project data
(define-map projects
  { project-id: uint }
  {
    project-name: (string-ascii 100),
    owner: principal,
    initial-features: uint,
    current-features: uint,
    created-at: uint,
    last-updated: uint,
    is-active: bool
  }
)

;; Project name to ID mapping for easy lookup
(define-map project-name-to-id
  { project-name: (string-ascii 100) }
  { project-id: uint }
)

;; Feature change history - tracks each feature addition/modification
(define-map feature-history
  { project-id: uint, event-id: uint }
  {
    features-added: uint,
    features-before: uint,
    features-after: uint,
    timestamp: uint,
    note: (string-ascii 200)
  }
)

;; Project statistics
(define-map project-stats
  { project-id: uint }
  {
    total-events: uint,
    max-inflation-rate: uint,
    average-feature-adds: uint,
    days-until-first-commit: uint
  }
)

;; User project tracking
(define-map user-projects
  { owner: principal, index: uint }
  { project-id: uint }
)

(define-map user-project-count
  { owner: principal }
  { count: uint }
)

;; public functions
;;

;; Register a new project with initial feature count
(define-public (register-project (project-name (string-ascii 100)) (initial-features uint))
  (let
    (
      (project-id (+ (var-get total-projects) u1))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len project-name) u0) err-invalid-input)
    (asserts! (> initial-features u0) err-invalid-feature-count)
    (asserts! (is-none (map-get? project-name-to-id { project-name: project-name })) err-project-already-exists)
    
    ;; Create project record
    (map-set projects
      { project-id: project-id }
      {
        project-name: project-name,
        owner: caller,
        initial-features: initial-features,
        current-features: initial-features,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Create name-to-id mapping
    (map-set project-name-to-id
      { project-name: project-name }
      { project-id: project-id }
    )
    
    ;; Initialize project statistics
    (map-set project-stats
      { project-id: project-id }
      {
        total-events: u0,
        max-inflation-rate: u0,
        average-feature-adds: u0,
        days-until-first-commit: u0
      }
    )
    
    ;; Update user project tracking
    (let
      ((user-count (default-to { count: u0 } (map-get? user-project-count { owner: caller }))))
      (map-set user-projects
        { owner: caller, index: (get count user-count) }
        { project-id: project-id }
      )
      (map-set user-project-count
        { owner: caller }
        { count: (+ (get count user-count) u1) }
      )
    )
    
    ;; Update global counter
    (var-set total-projects project-id)
    
    (ok project-id)
  )
)

;; Add features to an existing project and track the change
(define-public (add-features (project-id uint) (features-to-add uint) (note (string-ascii 200)))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (caller tx-sender)
      (stats (unwrap! (map-get? project-stats { project-id: project-id }) err-project-not-found))
      (event-id (+ (get total-events stats) u1))
      (new-feature-count (+ (get current-features project) features-to-add))
    )
    ;; Validate
    (asserts! (is-eq caller (get owner project)) err-unauthorized)
    (asserts! (get is-active project) err-invalid-input)
    (asserts! (> features-to-add u0) err-invalid-feature-count)
    
    ;; Record feature history
    (map-set feature-history
      { project-id: project-id, event-id: event-id }
      {
        features-added: features-to-add,
        features-before: (get current-features project),
        features-after: new-feature-count,
        timestamp: stacks-block-height,
        note: note
      }
    )
    
    ;; Update project
    (map-set projects
      { project-id: project-id }
      (merge project {
        current-features: new-feature-count,
        last-updated: stacks-block-height
      })
    )
    
    ;; Calculate and update statistics
    (let
      (
        (inflation-rate (calculate-inflation-rate (get initial-features project) new-feature-count))
      )
      (map-set project-stats
        { project-id: project-id }
        {
          total-events: event-id,
          max-inflation-rate: (if (> inflation-rate (get max-inflation-rate stats))
                                  inflation-rate
                                  (get max-inflation-rate stats)),
          average-feature-adds: (/ (+ (* (get average-feature-adds stats) (get total-events stats)) features-to-add) event-id),
          days-until-first-commit: (get days-until-first-commit stats)
        }
      )
    )
    
    ;; Update global event counter
    (var-set total-inflation-events (+ (var-get total-inflation-events) u1))
    
    (ok event-id)
  )
)

;; Mark project as having first commit (stops tracking inflation)
(define-public (mark-first-commit (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (caller tx-sender)
      (stats (unwrap! (map-get? project-stats { project-id: project-id }) err-project-not-found))
      (days-elapsed (- stacks-block-height (get created-at project)))
    )
    ;; Validate
    (asserts! (is-eq caller (get owner project)) err-unauthorized)
    (asserts! (get is-active project) err-invalid-input)
    
    ;; Update project status
    (map-set projects
      { project-id: project-id }
      (merge project { is-active: false })
    )
    
    ;; Record days until first commit
    (map-set project-stats
      { project-id: project-id }
      (merge stats { days-until-first-commit: days-elapsed })
    )
    
    (ok days-elapsed)
  )
)

;; read only functions
;;

;; Get project details by ID
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Get project ID by name
(define-read-only (get-project-id-by-name (project-name (string-ascii 100)))
  (map-get? project-name-to-id { project-name: project-name })
)

;; Get current inflation rate for a project
(define-read-only (get-inflation-rate (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (calculate-inflation-rate (get initial-features project) (get current-features project)))
    err-project-not-found
  )
)

;; Get project statistics
(define-read-only (get-project-stats (project-id uint))
  (map-get? project-stats { project-id: project-id })
)

;; Get specific feature change event
(define-read-only (get-feature-event (project-id uint) (event-id uint))
  (map-get? feature-history { project-id: project-id, event-id: event-id })
)

;; Get total number of projects
(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; Get total inflation events across all projects
(define-read-only (get-total-inflation-events)
  (ok (var-get total-inflation-events))
)

;; Get user's project count
(define-read-only (get-user-project-count (owner principal))
  (default-to { count: u0 } (map-get? user-project-count { owner: owner }))
)

;; Get user's project by index
(define-read-only (get-user-project (owner principal) (index uint))
  (map-get? user-projects { owner: owner, index: index })
)

;; Check if project name is available
(define-read-only (is-project-name-available (project-name (string-ascii 100)))
  (ok (is-none (map-get? project-name-to-id { project-name: project-name })))
)

;; private functions
;;

;; Calculate inflation rate as a percentage (multiplied by 100 to avoid decimals)
(define-private (calculate-inflation-rate (initial uint) (current uint))
  (if (is-eq initial u0)
    u0
    (/ (* (- current initial) u10000) initial)
  )
)

