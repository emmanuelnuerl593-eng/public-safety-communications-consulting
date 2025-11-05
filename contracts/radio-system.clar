(define-map projects
  { project-id: uint }
  {
    jurisdiction: (string-ascii 100),
    project-manager: principal,
    start-date: uint,
    status: (string-ascii 20)
  }
)

(define-map needs-assessments
  { project-id: uint }
  {
    current-system: (string-ascii 200),
    coverage-gaps: (string-ascii 200),
    user-count: uint,
    priority-score: uint,
    assessment-complete: bool
  }
)

(define-map system-designs
  { project-id: uint }
  {
    technology-type: (string-ascii 50),
    coverage-area: (string-ascii 100),
    capacity: uint,
    estimated-cost: uint,
    design-approved: bool
  }
)

(define-map interoperability-plans
  { project-id: uint, agency-id: uint }
  {
    agency-name: (string-ascii 100),
    radio-type: (string-ascii 50),
    frequency-band: (string-ascii 20),
    integration-status: (string-ascii 20)
  }
)

(define-map implementations
  { project-id: uint }
  {
    contractor: (string-ascii 100),
    phase: (string-ascii 50),
    completion-percentage: uint,
    testing-complete: bool,
    operational-date: uint
  }
)

(define-data-var project-counter uint u0)
(define-data-var agency-counter uint u0)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-value (err u103))

(define-public (create-project (jurisdiction (string-ascii 100)))
  (let
    (
      (project-id (+ (var-get project-counter) u1))
    )
    (map-set projects
      { project-id: project-id }
      {
        jurisdiction: jurisdiction,
        project-manager: tx-sender,
        start-date: stacks-block-height,
        status: "planning"
      }
    )
    (var-set project-counter project-id)
    (ok project-id)
  )
)

(define-public (conduct-needs-assessment
  (project-id uint)
  (current-system (string-ascii 200))
  (coverage-gaps (string-ascii 200))
  (user-count uint)
  (priority-score uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get project-manager project)) err-unauthorized)
    (asserts! (<= priority-score u100) err-invalid-value)
    (map-set needs-assessments
      { project-id: project-id }
      {
        current-system: current-system,
        coverage-gaps: coverage-gaps,
        user-count: user-count,
        priority-score: priority-score,
        assessment-complete: true
      }
    )
    (ok true)
  )
)

(define-public (design-system
  (project-id uint)
  (technology-type (string-ascii 50))
  (coverage-area (string-ascii 100))
  (capacity uint)
  (estimated-cost uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get project-manager project)) err-unauthorized)
    (map-set system-designs
      { project-id: project-id }
      {
        technology-type: technology-type,
        coverage-area: coverage-area,
        capacity: capacity,
        estimated-cost: estimated-cost,
        design-approved: false
      }
    )
    (map-set projects
      { project-id: project-id }
      (merge project { status: "design" })
    )
    (ok true)
  )
)

(define-public (plan-interoperability
  (project-id uint)
  (agency-name (string-ascii 100))
  (radio-type (string-ascii 50))
  (frequency-band (string-ascii 20)))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (agency-id (+ (var-get agency-counter) u1))
    )
    (asserts! (is-eq tx-sender (get project-manager project)) err-unauthorized)
    (map-set interoperability-plans
      { project-id: project-id, agency-id: agency-id }
      {
        agency-name: agency-name,
        radio-type: radio-type,
        frequency-band: frequency-band,
        integration-status: "planned"
      }
    )
    (var-set agency-counter agency-id)
    (ok agency-id)
  )
)

(define-public (start-implementation
  (project-id uint)
  (contractor (string-ascii 100))
  (phase (string-ascii 50)))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get project-manager project)) err-unauthorized)
    (map-set implementations
      { project-id: project-id }
      {
        contractor: contractor,
        phase: phase,
        completion-percentage: u0,
        testing-complete: false,
        operational-date: u0
      }
    )
    (map-set projects
      { project-id: project-id }
      (merge project { status: "implementation" })
    )
    (ok true)
  )
)

(define-public (update-implementation-progress (project-id uint) (completion-percentage uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (implementation (unwrap! (map-get? implementations { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get project-manager project)) err-unauthorized)
    (asserts! (<= completion-percentage u100) err-invalid-value)
    (map-set implementations
      { project-id: project-id }
      (merge implementation { completion-percentage: completion-percentage })
    )
    (ok true)
  )
)

(define-public (complete-implementation (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (implementation (unwrap! (map-get? implementations { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get project-manager project)) err-unauthorized)
    (map-set implementations
      { project-id: project-id }
      (merge implementation { testing-complete: true, operational-date: stacks-block-height })
    )
    (map-set projects
      { project-id: project-id }
      (merge project { status: "operational" })
    )
    (ok true)
  )
)

(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-needs-assessment (project-id uint))
  (map-get? needs-assessments { project-id: project-id })
)

(define-read-only (get-system-design (project-id uint))
  (map-get? system-designs { project-id: project-id })
)

(define-read-only (get-interoperability-plan (project-id uint) (agency-id uint))
  (map-get? interoperability-plans { project-id: project-id, agency-id: agency-id })
)

(define-read-only (get-implementation (project-id uint))
  (map-get? implementations { project-id: project-id })
)

