;; Fractal Knowledge Sphere
;; Distributed ledger for recording and managing quantum research discoveries
;; across multiple dimensional knowledge frameworks

;; =========================================
;; Error Response Configuration
;; =========================================
(define-constant ERR-DISCOVERY-ALREADY-REGISTERED (err u302))
(define-constant ERR-QUANTUM-SCALE-OUT-OF-BOUNDS (err u304))
(define-constant ERR-DISCOVERY-RECORD-NOT-FOUND (err u301))
(define-constant ERR-RESEARCH-TITLE-INVALID-FORMAT (err u303))
(define-constant ERR-INSUFFICIENT-ACCESS-PRIVILEGES (err u308))
(define-constant ERR-RESEARCHER-AUTHORIZATION-FAILED (err u305))
(define-constant ERR-INVALID-KNOWLEDGE-TRANSFER-TARGET (err u306))
(define-constant ERR-RESTRICTED-TO-NEXUS-ADMINISTRATOR (err u307))

;; =========================================
;; Core System Configuration
;; =========================================
(define-constant NEXUS-ADMINISTRATOR tx-sender)

;; =========================================
;; Data Structure Definitions
;; =========================================
;; Sequential tracking of registered discoveries
(define-data-var quantum-discovery-sequence uint u0)

;; Primary storage for quantum research records
(define-map quantum-research-registry
  { discovery-id: uint }
  {
    research-title: (string-ascii 64),
    primary-researcher: principal,
    quantum-significance: uint,
    registration-timestamp: uint,
    research-documentation: (string-ascii 128),
    dimensional-categories: (list 10 (string-ascii 32))
  }
)

;; Access control matrix for discovery observations
(define-map research-access-matrix
  { discovery-id: uint, authorized-observer: principal }
  { access-granted: bool }
)

;; =========================================
;; Internal Validation Utilities
;; =========================================
;; Confirms existence of a quantum discovery record
(define-private (quantum-record-exists? (discovery-id uint))
  (is-some (map-get? quantum-research-registry { discovery-id: discovery-id }))
)

;; Validates if caller is the original researcher
(define-private (validate-original-researcher? (discovery-id uint) (researcher principal))
  (match (map-get? quantum-research-registry { discovery-id: discovery-id })
    discovery-data (is-eq (get primary-researcher discovery-data) researcher)
    false
  )
)

;; String length boundary verification
(define-private (check-string-boundaries (input-string (string-ascii 64)) (minimum-chars uint) (maximum-chars uint))
  (and 
    (>= (len input-string) minimum-chars)
    (<= (len input-string) maximum-chars)
  )
)

;; Advances the discovery sequence counter
(define-private (advance-discovery-counter)
  (let ((current-counter (var-get quantum-discovery-sequence)))
    (var-set quantum-discovery-sequence (+ current-counter u1))
    (ok current-counter)
  )
)

;; Extracts quantum significance rating
(define-private (extract-significance-rating (discovery-id uint))
  (default-to u0 
    (get quantum-significance 
      (map-get? quantum-research-registry { discovery-id: discovery-id })
    )
  )
)

;; Validates individual dimensional category format
(define-private (validate-dimensional-category? (category (string-ascii 32)))
  (and 
    (> (len category) u0)
    (< (len category) u33)
  )
)

;; Comprehensive validation for all dimensional categories
(define-private (validate-dimensional-framework? (categories (list 10 (string-ascii 32))))
  (and
    (> (len categories) u0)
    (<= (len categories) u10)
    (is-eq (len (filter validate-dimensional-category? categories)) (len categories))
  )
)

;; =========================================
;; Public Interface Functions
;; =========================================
;; Validates research title formatting standards
(define-public (validate-research-title-format (title (string-ascii 64)))
  (ok (and (> (len title) u0) (<= (len title) u64)))
)

;; Counts dimensional categories for a discovery
(define-public (enumerate-discovery-dimensions (discovery-id uint))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-research-registry { discovery-id: discovery-id }) ERR-DISCOVERY-RECORD-NOT-FOUND))
    )
    (ok (len (get dimensional-categories discovery-data)))
  )
)

;; Verifies observer access permissions
(define-public (validate-observer-permissions (discovery-id uint) (observer principal))
  (let
    (
      (access-record (map-get? research-access-matrix { discovery-id: discovery-id, authorized-observer: observer }))
    )
    (ok (is-some access-record))
  )
)

;; Retrieves research documentation for authorized observers
(define-public (retrieve-research-documentation (discovery-id uint))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-research-registry { discovery-id: discovery-id }) ERR-DISCOVERY-RECORD-NOT-FOUND))
    )
    (ok (get research-documentation discovery-data))
  )
)

;; Registers a new quantum discovery in the nexus
(define-public (register-quantum-discovery (research-title (string-ascii 64)) (quantum-significance uint) (research-documentation (string-ascii 128)) (dimensional-categories (list 10 (string-ascii 32))))
  (let
    (
      (next-discovery-id (+ (var-get quantum-discovery-sequence) u1))
    )
    ;; Input validation protocols
    (asserts! (and (> (len research-title) u0) (< (len research-title) u65)) ERR-RESEARCH-TITLE-INVALID-FORMAT)
    (asserts! (and (> quantum-significance u0) (< quantum-significance u1000000000)) ERR-QUANTUM-SCALE-OUT-OF-BOUNDS)
    (asserts! (and (> (len research-documentation) u0) (< (len research-documentation) u129)) ERR-RESEARCH-TITLE-INVALID-FORMAT)
    (asserts! (validate-dimensional-framework? dimensional-categories) ERR-RESEARCH-TITLE-INVALID-FORMAT)

    ;; Store discovery in the quantum registry
    (map-insert quantum-research-registry
      { discovery-id: next-discovery-id }
      {
        research-title: research-title,
        primary-researcher: tx-sender,
        quantum-significance: quantum-significance,
        registration-timestamp: block-height,
        research-documentation: research-documentation,
        dimensional-categories: dimensional-categories
      }
    )

    ;; Initialize access privileges for the researcher
    (map-insert research-access-matrix
      { discovery-id: next-discovery-id, authorized-observer: tx-sender }
      { access-granted: true }
    )

    ;; Update the sequential discovery counter
    (var-set quantum-discovery-sequence next-discovery-id)
    (ok next-discovery-id)
  )
)

;; Modifies existing discovery record metadata
(define-public (modify-discovery-metadata (discovery-id uint) (updated-title (string-ascii 64)) (updated-significance uint) (updated-documentation (string-ascii 128)) (updated-categories (list 10 (string-ascii 32))))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-research-registry { discovery-id: discovery-id }) ERR-DISCOVERY-RECORD-NOT-FOUND))
    )
    ;; Permission and input validation
    (asserts! (quantum-record-exists? discovery-id) ERR-DISCOVERY-RECORD-NOT-FOUND)
    (asserts! (is-eq (get primary-researcher discovery-data) tx-sender) ERR-RESEARCHER-AUTHORIZATION-FAILED)
    (asserts! (and (> (len updated-title) u0) (< (len updated-title) u65)) ERR-RESEARCH-TITLE-INVALID-FORMAT)
    (asserts! (and (> updated-significance u0) (< updated-significance u1000000000)) ERR-QUANTUM-SCALE-OUT-OF-BOUNDS)
    (asserts! (and (> (len updated-documentation) u0) (< (len updated-documentation) u129)) ERR-RESEARCH-TITLE-INVALID-FORMAT)
    (asserts! (validate-dimensional-framework? updated-categories) ERR-RESEARCH-TITLE-INVALID-FORMAT)

    ;; Apply metadata updates to the discovery record
    (map-set quantum-research-registry
      { discovery-id: discovery-id }
      (merge discovery-data { 
        research-title: updated-title, 
        quantum-significance: updated-significance, 
        research-documentation: updated-documentation, 
        dimensional-categories: updated-categories 
      })
    )
    (ok true)
  )
)

;; Reassigns discovery ownership to different researcher
(define-public (reassign-discovery-ownership (discovery-id uint) (target-researcher principal))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-research-registry { discovery-id: discovery-id }) ERR-DISCOVERY-RECORD-NOT-FOUND))
    )
    (asserts! (quantum-record-exists? discovery-id) ERR-DISCOVERY-RECORD-NOT-FOUND)
    (asserts! (is-eq (get primary-researcher discovery-data) tx-sender) ERR-RESEARCHER-AUTHORIZATION-FAILED)

    ;; Execute ownership transfer
    (map-set quantum-research-registry
      { discovery-id: discovery-id }
      (merge discovery-data { primary-researcher: target-researcher })
    )
    (ok true)
  )
)

;; Permanently removes discovery from quantum registry
(define-public (purge-discovery-record (discovery-id uint))
  (let
    (
      (discovery-data (unwrap! (map-get? quantum-research-registry { discovery-id: discovery-id }) ERR-DISCOVERY-RECORD-NOT-FOUND))
    )
    (asserts! (quantum-record-exists? discovery-id) ERR-DISCOVERY-RECORD-NOT-FOUND)
    (asserts! (is-eq (get primary-researcher discovery-data) tx-sender) ERR-RESEARCHER-AUTHORIZATION-FAILED)

    ;; Execute permanent discovery removal
    (map-delete quantum-research-registry { discovery-id: discovery-id })
    (ok true)
  )
)

