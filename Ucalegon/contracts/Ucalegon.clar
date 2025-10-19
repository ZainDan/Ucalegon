;; Title: Ucalegon - Regulatory Compliance Tracker
;; Author: DeFi Compliance Infrastructure
;; Synopsis: A novel decentralized compliance monitoring and attestation system for DeFi protocols
;; Description: Enables automated regulatory compliance tracking through a decentralized network of 
;; staked attestors who verify and attest to protocol compliance across multiple regulatory frameworks.

;; ========================================
;; CONSTANTS
;; ========================================

(define-constant CONTRACT-OWNER tx-sender)

;; Error Codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PARAMS (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-EXPIRED (err u104))
(define-constant ERR-INVALID-STATUS (err u105))
(define-constant ERR-REVOKED (err u106))
(define-constant ERR-INSUFFICIENT-STAKE (err u107))
(define-constant ERR-COOLDOWN (err u108))
(define-constant ERR-PAUSED (err u109))

;; Frameworks
(define-constant FRAMEWORK-KYC u1)
(define-constant FRAMEWORK-AML u2)
(define-constant FRAMEWORK-ACCREDITED u3)
(define-constant FRAMEWORK-SANCTIONS u4)
(define-constant FRAMEWORK-TAX u5)
(define-constant FRAMEWORK-LICENSING u6)

;; Status
(define-constant STATUS-PENDING u0)
(define-constant STATUS-COMPLIANT u1)
(define-constant STATUS-NON-COMPLIANT u2)
(define-constant STATUS-SUSPENDED u3)

;; Economic Parameters
(define-constant MIN-STAKE u1000000000)
(define-constant SLASH-RATE u20)
(define-constant REPUTATION-PENALTY u20)
(define-constant REPUTATION-BOOST u5)

;; Time Parameters
(define-constant VALIDITY-PERIOD u52560)
(define-constant COOLDOWN-PERIOD u144)

;; ========================================
;; DATA VARIABLES
;; ========================================

(define-data-var paused bool false)
(define-data-var protocol-nonce uint u0)
(define-data-var attestor-nonce uint u0)
(define-data-var attestation-nonce uint u0)
(define-data-var dispute-nonce uint u0)

;; ========================================
;; DATA MAPS
;; ========================================

(define-map protocols
    uint
    {
        owner: principal,
        name: (string-ascii 64),
        risk-score: uint,
        active: bool,
        created-at: uint
    }
)

(define-map protocol-owners principal uint)

(define-map attestors
    uint
    {
        owner: principal,
        name: (string-ascii 64),
        reputation: uint,
        stake: uint,
        active: bool,
        total-attestations: uint,
        successful-attestations: uint,
        last-attestation: uint,
        created-at: uint
    }
)

(define-map attestor-owners principal uint)

(define-map attestor-frameworks
    {attestor-id: uint, framework: uint}
    bool
)

(define-map attestations
    uint
    {
        protocol-id: uint,
        attestor-id: uint,
        framework: uint,
        score: uint,
        evidence: (buff 32),
        created-at: uint,
        expires-at: uint,
        revoked: bool
    }
)

(define-map protocol-attestations
    {protocol-id: uint, framework: uint}
    (list 100 uint)
)

(define-map compliance-configs
    {protocol-id: uint, framework: uint}
    {
        enabled: bool,
        min-attestors: uint,
        threshold: uint,
        last-check: uint
    }
)

(define-map compliance-states
    {protocol-id: uint, framework: uint}
    {
        status: uint,
        score: uint,
        updated-at: uint,
        expires-at: uint,
        violations: uint
    }
)

(define-map disputes
    uint
    {
        attestation-id: uint,
        disputer: principal,
        reason: (string-ascii 256),
        created-at: uint,
        resolved: bool,
        upheld: bool
    }
)

(define-map admins principal bool)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-admin)
    (or (is-owner) (default-to false (map-get? admins tx-sender)))
)

(define-private (check-not-paused)
    (not (var-get paused))
)

(define-private (valid-framework (framework uint))
    (and (>= framework u1) (<= framework u6))
)

(define-private (valid-score (score uint))
    (<= score u100)
)

(define-private (sum (a uint) (b uint))
    (+ a b)
)

(define-private (get-attestation-score (att-id uint))
    (default-to u0 (get score (map-get? attestations att-id)))
)

(define-private (is-attestation-valid (att-id uint))
    (match (map-get? attestations att-id)
        att (and
            (not (get revoked att))
            (< stacks-block-height (get expires-at att))
        )
        false
    )
)

(define-private (filter-valid (att-ids (list 100 uint)))
    (filter is-attestation-valid att-ids)
)

(define-private (calculate-average (values (list 100 uint)))
    (let
        ((total (fold sum values u0))
         (count (len values)))
        (if (> count u0) (/ total count) u0)
    )
)

(define-private (compute-compliance-score (att-ids (list 100 uint)))
    (let
        ((valid-ids (filter-valid att-ids))
         (scores (map get-attestation-score valid-ids)))
        (calculate-average scores)
    )
)

(define-private (calculate-risk (protocol-id uint))
    (let
        ((kyc (default-to u0 (get score (map-get? compliance-states {protocol-id: protocol-id, framework: FRAMEWORK-KYC}))))
         (aml (default-to u0 (get score (map-get? compliance-states {protocol-id: protocol-id, framework: FRAMEWORK-AML}))))
         (sanctions (default-to u0 (get score (map-get? compliance-states {protocol-id: protocol-id, framework: FRAMEWORK-SANCTIONS}))))
         (weighted (/ (+ (+ (* kyc u30) (* aml u40)) (* sanctions u30)) u100)))
        (if (> weighted u0) (- u100 weighted) u100)
    )
)

(define-private (update-risk-score (protocol-id uint))
    (match (map-get? protocols protocol-id)
        protocol
        (begin
            (map-set protocols protocol-id
                (merge protocol {risk-score: (calculate-risk protocol-id)})
            )
            true
        )
        false
    )
)

;; ========================================
;; PUBLIC FUNCTIONS - PROTOCOL
;; ========================================

(define-public (register-protocol (name (string-ascii 64)))
    (let
        ((protocol-id (+ (var-get protocol-nonce) u1))
         (current-block stacks-block-height))
        (asserts! (check-not-paused) ERR-PAUSED)
        (asserts! (is-none (map-get? protocol-owners tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (> (len name) u0) ERR-INVALID-PARAMS)
        
        (map-set protocols protocol-id
            {
                owner: tx-sender,
                name: name,
                risk-score: u100,
                active: true,
                created-at: current-block
            }
        )
        (map-set protocol-owners tx-sender protocol-id)
        (var-set protocol-nonce protocol-id)
        
        (print {event: "protocol-registered", id: protocol-id})
        (ok protocol-id)
    )
)

(define-public (configure-compliance
    (protocol-id uint)
    (framework uint)
    (min-attestors uint)
    (threshold uint))
    (let
        ((protocol (unwrap! (map-get? protocols protocol-id) ERR-NOT-FOUND))
         (current-block stacks-block-height))
        (asserts! (is-eq (get owner protocol) tx-sender) ERR-UNAUTHORIZED)
        (asserts! (valid-framework framework) ERR-INVALID-PARAMS)
        (asserts! (valid-score threshold) ERR-INVALID-PARAMS)
        
        (map-set compliance-configs
            {protocol-id: protocol-id, framework: framework}
            {
                enabled: true,
                min-attestors: min-attestors,
                threshold: threshold,
                last-check: current-block
            }
        )
        
        (print {event: "compliance-configured", protocol: protocol-id, framework: framework})
        (ok true)
    )
)

;; ========================================
;; PUBLIC FUNCTIONS - ATTESTOR
;; ========================================

(define-public (register-attestor (name (string-ascii 64)) (stake uint))
    (let
        ((attestor-id (+ (var-get attestor-nonce) u1))
         (current-block stacks-block-height))
        (asserts! (check-not-paused) ERR-PAUSED)
        (asserts! (is-none (map-get? attestor-owners tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (>= stake MIN-STAKE) ERR-INSUFFICIENT-STAKE)
        
        (map-set attestors attestor-id
            {
                owner: tx-sender,
                name: name,
                reputation: u100,
                stake: stake,
                active: true,
                total-attestations: u0,
                successful-attestations: u0,
                last-attestation: u0,
                created-at: current-block
            }
        )
        (map-set attestor-owners tx-sender attestor-id)
        (var-set attestor-nonce attestor-id)
        
        (print {event: "attestor-registered", id: attestor-id})
        (ok attestor-id)
    )
)

(define-public (add-framework (framework uint))
    (let
        ((attestor-id (unwrap! (map-get? attestor-owners tx-sender) ERR-UNAUTHORIZED)))
        (asserts! (valid-framework framework) ERR-INVALID-PARAMS)
        
        (map-set attestor-frameworks
            {attestor-id: attestor-id, framework: framework}
            true
        )
        
        (print {event: "framework-added", attestor: attestor-id, framework: framework})
        (ok true)
    )
)

;; ========================================
;; PUBLIC FUNCTIONS - ATTESTATION
;; ========================================

(define-public (submit-attestation
    (protocol-id uint)
    (framework uint)
    (score uint)
    (evidence (buff 32)))
    (let
        ((attestor-id (unwrap! (map-get? attestor-owners tx-sender) ERR-UNAUTHORIZED))
         (attestor (unwrap! (map-get? attestors attestor-id) ERR-NOT-FOUND))
         (protocol (unwrap! (map-get? protocols protocol-id) ERR-NOT-FOUND))
         (config (unwrap! (map-get? compliance-configs {protocol-id: protocol-id, framework: framework}) ERR-NOT-FOUND))
         (attestation-id (+ (var-get attestation-nonce) u1))
         (current-attestations (default-to (list) (map-get? protocol-attestations {protocol-id: protocol-id, framework: framework})))
         (current-block stacks-block-height)
         (expiry-block (+ current-block VALIDITY-PERIOD)))
        
        (asserts! (check-not-paused) ERR-PAUSED)
        (asserts! (get active attestor) ERR-INVALID-STATUS)
        (asserts! (get enabled config) ERR-INVALID-STATUS)
        (asserts! (valid-score score) ERR-INVALID-PARAMS)
        (asserts! (default-to false (map-get? attestor-frameworks {attestor-id: attestor-id, framework: framework})) ERR-UNAUTHORIZED)
        (asserts! (>= (- current-block (get last-attestation attestor)) COOLDOWN-PERIOD) ERR-COOLDOWN)
        
        (map-set attestations attestation-id
            {
                protocol-id: protocol-id,
                attestor-id: attestor-id,
                framework: framework,
                score: score,
                evidence: evidence,
                created-at: current-block,
                expires-at: expiry-block,
                revoked: false
            }
        )
        
        (map-set protocol-attestations
            {protocol-id: protocol-id, framework: framework}
            (unwrap! (as-max-len? (append current-attestations attestation-id) u100) ERR-INVALID-PARAMS)
        )
        
        (map-set attestors attestor-id
            (merge attestor {
                total-attestations: (+ (get total-attestations attestor) u1),
                last-attestation: current-block
            })
        )
        
        (var-set attestation-nonce attestation-id)
        (try! (update-compliance protocol-id framework))
        
        (print {event: "attestation-submitted", id: attestation-id})
        (ok attestation-id)
    )
)

;; ========================================
;; PUBLIC FUNCTIONS - COMPLIANCE
;; ========================================

(define-public (update-compliance (protocol-id uint) (framework uint))
    (let
        ((config (unwrap! (map-get? compliance-configs {protocol-id: protocol-id, framework: framework}) ERR-NOT-FOUND))
         (attestation-ids (default-to (list) (map-get? protocol-attestations {protocol-id: protocol-id, framework: framework})))
         (score (compute-compliance-score attestation-ids))
         (status (if (>= score (get threshold config)) STATUS-COMPLIANT STATUS-NON-COMPLIANT))
         (current-block stacks-block-height)
         (expiry-block (+ current-block VALIDITY-PERIOD)))
        
        (asserts! (get enabled config) ERR-INVALID-STATUS)
        
        (map-set compliance-states
            {protocol-id: protocol-id, framework: framework}
            {
                status: status,
                score: score,
                updated-at: current-block,
                expires-at: expiry-block,
                violations: u0
            }
        )
        
        (update-risk-score protocol-id)
        
        (print {event: "compliance-updated", protocol: protocol-id, status: status})
        (ok status)
    )
)

(define-public (flag-violation (protocol-id uint) (framework uint))
    (let
        ((state (unwrap! (map-get? compliance-states {protocol-id: protocol-id, framework: framework}) ERR-NOT-FOUND))
         (current-block stacks-block-height))
        (asserts! (is-admin) ERR-UNAUTHORIZED)
        
        (map-set compliance-states
            {protocol-id: protocol-id, framework: framework}
            (merge state {
                status: STATUS-NON-COMPLIANT,
                violations: (+ (get violations state) u1),
                updated-at: current-block
            })
        )
        
        (update-risk-score protocol-id)
        (print {event: "violation-flagged", protocol: protocol-id})
        (ok true)
    )
)

;; ========================================
;; PUBLIC FUNCTIONS - DISPUTES
;; ========================================

(define-public (file-dispute (attestation-id uint) (reason (string-ascii 256)))
    (let
        ((attestation (unwrap! (map-get? attestations attestation-id) ERR-NOT-FOUND))
         (dispute-id (+ (var-get dispute-nonce) u1))
         (current-block stacks-block-height))
        
        (asserts! (not (get revoked attestation)) ERR-REVOKED)
        (asserts! (< current-block (get expires-at attestation)) ERR-EXPIRED)
        
        (map-set disputes dispute-id
            {
                attestation-id: attestation-id,
                disputer: tx-sender,
                reason: reason,
                created-at: current-block,
                resolved: false,
                upheld: false
            }
        )
        
        (var-set dispute-nonce dispute-id)
        (print {event: "dispute-filed", id: dispute-id})
        (ok dispute-id)
    )
)

(define-public (resolve-dispute (dispute-id uint) (upheld bool))
    (let
        ((dispute (unwrap! (map-get? disputes dispute-id) ERR-NOT-FOUND))
         (attestation (unwrap! (map-get? attestations (get attestation-id dispute)) ERR-NOT-FOUND))
         (attestor (unwrap! (map-get? attestors (get attestor-id attestation)) ERR-NOT-FOUND)))
        
        (asserts! (is-admin) ERR-UNAUTHORIZED)
        (asserts! (not (get resolved dispute)) ERR-INVALID-STATUS)
        
        (map-set disputes dispute-id
            (merge dispute {resolved: true, upheld: upheld})
        )
        
        (if upheld
            (begin
                (map-set attestations (get attestation-id dispute)
                    (merge attestation {revoked: true})
                )
                (map-set attestors (get attestor-id attestation)
                    (merge attestor {
                        reputation: (if (> (get reputation attestor) REPUTATION-PENALTY)
                            (- (get reputation attestor) REPUTATION-PENALTY)
                            u0),
                        stake: (- (get stake attestor) (/ (* (get stake attestor) SLASH-RATE) u100))
                    })
                )
                (try! (update-compliance (get protocol-id attestation) (get framework attestation)))
                true
            )
            (begin
                (map-set attestors (get attestor-id attestation)
                    (merge attestor {
                        reputation: (if (< (get reputation attestor) (- u100 REPUTATION-BOOST))
                            (+ (get reputation attestor) REPUTATION-BOOST)
                            u100),
                        successful-attestations: (+ (get successful-attestations attestor) u1)
                    })
                )
                true
            )
        )
        
        (print {event: "dispute-resolved", id: dispute-id, upheld: upheld})
        (ok upheld)
    )
)

;; ========================================
;; PUBLIC FUNCTIONS - ADMIN
;; ========================================

(define-public (add-admin (admin principal))
    (begin
        (asserts! (is-owner) ERR-UNAUTHORIZED)
        (map-set admins admin true)
        (print {event: "admin-added", admin: admin})
        (ok true)
    )
)

(define-public (pause)
    (begin
        (asserts! (is-owner) ERR-UNAUTHORIZED)
        (var-set paused true)
        (print {event: "paused"})
        (ok true)
    )
)

(define-public (unpause)
    (begin
        (asserts! (is-owner) ERR-UNAUTHORIZED)
        (var-set paused false)
        (print {event: "unpaused"})
        (ok true)
    )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

(define-read-only (get-protocol (protocol-id uint))
    (ok (map-get? protocols protocol-id))
)

(define-read-only (get-attestor (attestor-id uint))
    (ok (map-get? attestors attestor-id))
)

(define-read-only (get-attestation (attestation-id uint))
    (ok (map-get? attestations attestation-id))
)

(define-read-only (get-compliance-state (protocol-id uint) (framework uint))
    (ok (map-get? compliance-states {protocol-id: protocol-id, framework: framework}))
)

(define-read-only (is-compliant (protocol-id uint) (framework uint))
    (match (map-get? compliance-states {protocol-id: protocol-id, framework: framework})
        state (ok (and
            (is-eq (get status state) STATUS-COMPLIANT)
            (< stacks-block-height (get expires-at state))
        ))
        (ok false)
    )
)

(define-read-only (get-protocol-summary (protocol-id uint))
    (match (map-get? protocols protocol-id)
        protocol
        (ok {
            protocol-id: protocol-id,
            name: (get name protocol),
            owner: (get owner protocol),
            risk-score: (get risk-score protocol),
            active: (get active protocol)
        })
        ERR-NOT-FOUND
    )
)

(define-read-only (get-metrics)
    (ok {
        protocols: (var-get protocol-nonce),
        attestors: (var-get attestor-nonce),
        attestations: (var-get attestation-nonce),
        disputes: (var-get dispute-nonce),
        paused: (var-get paused)
    })
)

;; ========================================
;; INITIALIZATION
;; ========================================

(map-set admins CONTRACT-OWNER true)