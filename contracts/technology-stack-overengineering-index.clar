;; title: technology-stack-overengineering-index
;; version: 1.0.0
;; summary: Measures technology stack complexity and overengineering tendencies
;; description: This smart contract tracks the number of buzzword technologies added to projects
;;              and calculates an overengineering index. It quantifies how many trendy technologies
;;              (GraphQL, Redis, Kafka, ML, edge computing, etc.) developers cram into simple projects.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-project-not-found (err u201))
(define-constant err-project-already-exists (err u202))
(define-constant err-technology-not-found (err u203))
(define-constant err-technology-already-added (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-input (err u206))
(define-constant err-invalid-complexity (err u207))

;; Complexity score categories
(define-constant complexity-essential u1)      ;; Truly necessary (HTML, CSS, basic DB)
(define-constant complexity-reasonable u3)     ;; Makes sense for the scope
(define-constant complexity-questionable u5)   ;; Starting to get fancy
(define-constant complexity-excessive u8)      ;; Probably overkill
(define-constant complexity-ridiculous u10)    ;; Why would you even...

;; data vars
;;
(define-data-var total-tech-projects uint u0)
(define-data-var total-technologies-tracked uint u0)
(define-data-var highest-overengineering-score uint u0)

;; data maps
;;

;; Tech project tracking
(define-map tech-projects
  { project-id: uint }
  {
    project-name: (string-ascii 100),
    owner: principal,
    description: (string-ascii 200),
    technology-count: uint,
    total-complexity-score: uint,
    overengineering-index: uint,
    created-at: uint,
    last-updated: uint,
    is-active: bool
  }
)

;; Project name to ID mapping
(define-map tech-project-name-to-id
  { project-name: (string-ascii 100) }
  { project-id: uint }
)

;; Technology entries for each project
(define-map project-technologies
  { project-id: uint, tech-id: uint }
  {
    technology-name: (string-ascii 50),
    category: (string-ascii 30),
    complexity-score: uint,
    justification: (string-ascii 200),
    added-at: uint
  }
)

;; Track which technologies are added to prevent duplicates
(define-map technology-exists
  { project-id: uint, technology-name: (string-ascii 50) }
  { exists: bool, tech-id: uint }
)

;; Project leaderboard data
(define-map project-rankings
  { project-id: uint }
  {
    rank: uint,
    score: uint,
    buzzword-count: uint
  }
)

;; User's tech project tracking
(define-map user-tech-projects
  { owner: principal, index: uint }
  { project-id: uint }
)

(define-map user-tech-project-count
  { owner: principal }
  { count: uint }
)

;; Technology category statistics
(define-map category-stats
  { category: (string-ascii 30) }
  {
    usage-count: uint,
    average-complexity: uint
  }
)

;; public functions
;;

;; Register a new technology project
(define-public (register-tech-project (project-name (string-ascii 100)) (description (string-ascii 200)))
  (let
    (
      (project-id (+ (var-get total-tech-projects) u1))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len project-name) u0) err-invalid-input)
    (asserts! (is-none (map-get? tech-project-name-to-id { project-name: project-name })) err-project-already-exists)
    
    ;; Create project record
    (map-set tech-projects
      { project-id: project-id }
      {
        project-name: project-name,
        owner: caller,
        description: description,
        technology-count: u0,
        total-complexity-score: u0,
        overengineering-index: u0,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Create name-to-id mapping
    (map-set tech-project-name-to-id
      { project-name: project-name }
      { project-id: project-id }
    )
    
    ;; Initialize rankings
    (map-set project-rankings
      { project-id: project-id }
      {
        rank: u0,
        score: u0,
        buzzword-count: u0
      }
    )
    
    ;; Update user project tracking
    (let
      ((user-count (default-to { count: u0 } (map-get? user-tech-project-count { owner: caller }))))
      (map-set user-tech-projects
        { owner: caller, index: (get count user-count) }
        { project-id: project-id }
      )
      (map-set user-tech-project-count
        { owner: caller }
        { count: (+ (get count user-count) u1) }
      )
    )
    
    ;; Update global counter
    (var-set total-tech-projects project-id)
    
    (ok project-id)
  )
)

;; Add a technology to the project's stack
(define-public (add-technology 
                 (project-id uint) 
                 (technology-name (string-ascii 50))
                 (category (string-ascii 30))
                 (complexity-score uint)
                 (justification (string-ascii 200)))
  (let
    (
      (project (unwrap! (map-get? tech-projects { project-id: project-id }) err-project-not-found))
      (caller tx-sender)
      (tech-id (+ (get technology-count project) u1))
      (new-total-complexity (+ (get total-complexity-score project) complexity-score))
      (new-tech-count (+ (get technology-count project) u1))
    )
    ;; Validate
    (asserts! (is-eq caller (get owner project)) err-unauthorized)
    (asserts! (get is-active project) err-invalid-input)
    (asserts! (> (len technology-name) u0) err-invalid-input)
    (asserts! (and (>= complexity-score u1) (<= complexity-score u10)) err-invalid-complexity)
    (asserts! (is-none (map-get? technology-exists { project-id: project-id, technology-name: technology-name })) 
              err-technology-already-added)
    
    ;; Add technology entry
    (map-set project-technologies
      { project-id: project-id, tech-id: tech-id }
      {
        technology-name: technology-name,
        category: category,
        complexity-score: complexity-score,
        justification: justification,
        added-at: stacks-block-height
      }
    )
    
    ;; Mark technology as existing for this project
    (map-set technology-exists
      { project-id: project-id, technology-name: technology-name }
      { exists: true, tech-id: tech-id }
    )
    
    ;; Calculate new overengineering index
    (let
      (
        (new-index (calculate-overengineering-index new-tech-count new-total-complexity))
      )
      ;; Update project
      (map-set tech-projects
        { project-id: project-id }
        (merge project {
          technology-count: new-tech-count,
          total-complexity-score: new-total-complexity,
          overengineering-index: new-index,
          last-updated: stacks-block-height
        })
      )
      
      ;; Update rankings
      (map-set project-rankings
        { project-id: project-id }
        {
          rank: u0,
          score: new-index,
          buzzword-count: new-tech-count
        }
      )
      
      ;; Update global highest score
      (if (> new-index (var-get highest-overengineering-score))
        (var-set highest-overengineering-score new-index)
        true
      )
      
      ;; Update category statistics
      (update-category-stats category complexity-score)
    )
    
    ;; Update global tech counter
    (var-set total-technologies-tracked (+ (var-get total-technologies-tracked) u1))
    
    (ok tech-id)
  )
)

;; Remove a technology from the stack (if you come to your senses)
(define-public (remove-technology (project-id uint) (technology-name (string-ascii 50)))
  (let
    (
      (project (unwrap! (map-get? tech-projects { project-id: project-id }) err-project-not-found))
      (caller tx-sender)
      (tech-entry (unwrap! (map-get? technology-exists { project-id: project-id, technology-name: technology-name })
                           err-technology-not-found))
      (tech-id (get tech-id tech-entry))
      (tech-data (unwrap! (map-get? project-technologies { project-id: project-id, tech-id: tech-id })
                          err-technology-not-found))
      (new-total-complexity (- (get total-complexity-score project) (get complexity-score tech-data)))
      (new-tech-count (- (get technology-count project) u1))
    )
    ;; Validate
    (asserts! (is-eq caller (get owner project)) err-unauthorized)
    (asserts! (get exists tech-entry) err-technology-not-found)
    
    ;; Remove technology existence marker
    (map-delete technology-exists { project-id: project-id, technology-name: technology-name })
    
    ;; Recalculate overengineering index
    (let
      (
        (new-index (if (is-eq new-tech-count u0)
                      u0
                      (calculate-overengineering-index new-tech-count new-total-complexity)))
      )
      ;; Update project
      (map-set tech-projects
        { project-id: project-id }
        (merge project {
          technology-count: new-tech-count,
          total-complexity-score: new-total-complexity,
          overengineering-index: new-index,
          last-updated: stacks-block-height
        })
      )
    )
    
    (ok true)
  )
)

;; Finalize the tech stack (mark project as complete)
(define-public (finalize-tech-stack (project-id uint))
  (let
    (
      (project (unwrap! (map-get? tech-projects { project-id: project-id }) err-project-not-found))
      (caller tx-sender)
    )
    ;; Validate
    (asserts! (is-eq caller (get owner project)) err-unauthorized)
    (asserts! (get is-active project) err-invalid-input)
    
    ;; Deactivate project
    (map-set tech-projects
      { project-id: project-id }
      (merge project { is-active: false })
    )
    
    (ok (get overengineering-index project))
  )
)

;; read only functions
;;

;; Get tech project details
(define-read-only (get-tech-project (project-id uint))
  (map-get? tech-projects { project-id: project-id })
)

;; Get project ID by name
(define-read-only (get-tech-project-id-by-name (project-name (string-ascii 100)))
  (map-get? tech-project-name-to-id { project-name: project-name })
)

;; Get specific technology details
(define-read-only (get-technology (project-id uint) (tech-id uint))
  (map-get? project-technologies { project-id: project-id, tech-id: tech-id })
)

;; Get technology by name
(define-read-only (get-technology-by-name (project-id uint) (technology-name (string-ascii 50)))
  (match (map-get? technology-exists { project-id: project-id, technology-name: technology-name })
    entry (if (get exists entry)
            (map-get? project-technologies { project-id: project-id, tech-id: (get tech-id entry) })
            none)
    none
  )
)

;; Get project rankings
(define-read-only (get-project-ranking (project-id uint))
  (map-get? project-rankings { project-id: project-id })
)

;; Get overengineering index for a project
(define-read-only (get-overengineering-index (project-id uint))
  (match (map-get? tech-projects { project-id: project-id })
    project (ok (get overengineering-index project))
    err-project-not-found
  )
)

;; Get total tech projects
(define-read-only (get-total-tech-projects)
  (ok (var-get total-tech-projects))
)

;; Get total technologies tracked
(define-read-only (get-total-technologies-tracked)
  (ok (var-get total-technologies-tracked))
)

;; Get highest overengineering score
(define-read-only (get-highest-overengineering-score)
  (ok (var-get highest-overengineering-score))
)

;; Get user's tech project count
(define-read-only (get-user-tech-project-count (owner principal))
  (default-to { count: u0 } (map-get? user-tech-project-count { owner: owner }))
)

;; Get user's tech project by index
(define-read-only (get-user-tech-project (owner principal) (index uint))
  (map-get? user-tech-projects { owner: owner, index: index })
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 30)))
  (map-get? category-stats { category: category })
)

;; Check if technology exists in project
(define-read-only (is-technology-added (project-id uint) (technology-name (string-ascii 50)))
  (match (map-get? technology-exists { project-id: project-id, technology-name: technology-name })
    entry (ok (get exists entry))
    (ok false)
  )
)

;; private functions
;;

;; Calculate overengineering index based on tech count and complexity
;; Higher score = more overengineered
;; Formula: (average_complexity * tech_count) * complexity_multiplier
(define-private (calculate-overengineering-index (tech-count uint) (total-complexity uint))
  (if (is-eq tech-count u0)
    u0
    (let
      (
        (average-complexity (/ total-complexity tech-count))
        ;; Apply multiplier based on tech count (more techs = exponentially worse)
        (count-multiplier (+ u100 (* tech-count u10)))
      )
      (/ (* average-complexity count-multiplier) u10)
    )
  )
)

;; Update category statistics
(define-private (update-category-stats (category (string-ascii 30)) (complexity uint))
  (let
    (
      (current-stats (default-to { usage-count: u0, average-complexity: u0 } 
                                 (map-get? category-stats { category: category })))
      (new-usage-count (+ (get usage-count current-stats) u1))
      (new-average (/ (+ (* (get average-complexity current-stats) (get usage-count current-stats)) complexity)
                      new-usage-count))
    )
    (map-set category-stats
      { category: category }
      {
        usage-count: new-usage-count,
        average-complexity: new-average
      }
    )
    true
  )
)

