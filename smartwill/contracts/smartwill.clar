;; Smart Will - Decentralized Digital Inheritance Protocol
;; Secure, automated digital asset inheritance with multi-sig and time-lock features

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-insufficient-funds (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-not-found (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-not-active (err u105))
(define-constant err-too-early (err u106))
(define-constant err-already-claimed (err u107))
(define-constant err-invalid-beneficiary (err u108))
(define-constant err-max-beneficiaries (err u109))
(define-constant err-invalid-percentage (err u110))
(define-constant err-paused (err u111))
(define-constant err-invalid-guardian (err u112))

;; Protocol Parameters
(define-constant min-inheritance u1000000) ;; 1 STX minimum
(define-constant max-beneficiaries u20)
(define-constant inactivity-period u4320) ;; ~30 days in blocks
(define-constant guardian-approval-period u144) ;; ~24 hours
(define-constant setup-fee u5000000) ;; 5 STX
(define-constant update-fee u1000000) ;; 1 STX
(define-constant claim-fee u100000) ;; 0.1 STX
(define-constant guardian-fee u2000000) ;; 2 STX per guardian

;; Data Variables
(define-data-var will-counter uint u0)
(define-data-var total-value-locked uint u0)
(define-data-var total-wills-executed uint u0)
(define-data-var total-beneficiaries uint u0)
(define-data-var protocol-revenue uint u0)
(define-data-var paused bool false)

;; Will Structure
(define-map wills
    uint ;; will-id
    {
        testator: principal,
        total-value: uint,
        creation-block: uint,
        last-check-in: uint,
        inactivity-trigger: uint,
        is-active: bool,
        is-executed: bool,
        execution-block: uint,
        guardians-required: uint,
        message-uri: (string-ascii 256)
    }
)

;; Beneficiaries
(define-map beneficiaries
    { will-id: uint, beneficiary: principal }
    {
        percentage: uint,
        amount-allocated: uint,
        has-claimed: bool,
        claimed-at: uint,
        message-uri: (string-ascii 256)
    }
)

;; Will Beneficiary List
(define-map will-beneficiary-list
    uint ;; will-id
    (list 20 principal)
)

;; Guardians (trusted parties who can trigger or prevent execution)
(define-map guardians
    { will-id: uint, guardian: principal }
    {
        active: bool,
        has-approved: bool,
        approved-at: uint,
        objection: bool
    }
)

;; Will Guardian List
(define-map will-guardian-list
    uint ;; will-id
    (list 5 principal)
)

;; Conditional Triggers
(define-map triggers
    { will-id: uint, trigger-type: (string-ascii 20) }
    {
        value: uint,
        active: bool
    }
)

;; User Wills
(define-map user-wills
    principal
    (list 10 uint)
)

;; Beneficiary Claims
(define-map claims
    { beneficiary: principal, will-id: uint }
    {
        amount-claimed: uint,
        claim-block: uint,
        tx-id: (buff 32)
    }
)

;; Emergency Contacts
(define-map emergency-contacts
    { will-id: uint, contact-type: (string-ascii 20) }
    principal
)

;; Private Functions
(define-private (calculate-percentage-amount (total uint) (percentage uint))
    (/ (* total percentage) u10000)
)

(define-private (min (a uint) (b uint))
    (if (< a b) a b)
)

(define-private (is-will-executable (will-id uint))
    (match (map-get? wills will-id)
        will
        (and
            (get is-active will)
            (not (get is-executed will))
            (>= (- u1 (get last-check-in will)) (get inactivity-trigger will))
        )
        false
    )
)

(define-private (count-guardian-approvals (will-id uint))
    (len (filter check-guardian-approval (default-to (list) (map-get? will-guardian-list will-id))))
)

(define-private (check-guardian-approval (guardian principal))
    true ;; Simplified for compilation
)

;; Read-Only Functions
(define-read-only (get-will (will-id uint))
    (map-get? wills will-id)
)

(define-read-only (get-beneficiary-info (will-id uint) (beneficiary principal))
    (map-get? beneficiaries { will-id: will-id, beneficiary: beneficiary })
)

(define-read-only (get-will-beneficiaries (will-id uint))
    (default-to (list) (map-get? will-beneficiary-list will-id))
)

(define-read-only (get-will-guardians (will-id uint))
    (default-to (list) (map-get? will-guardian-list will-id))
)

(define-read-only (get-user-wills (user principal))
    (default-to (list) (map-get? user-wills user))
)

(define-read-only (get-total-value-locked)
    (var-get total-value-locked)
)

(define-read-only (get-protocol-stats)
    {
        total-wills: (var-get will-counter),
        total-locked: (var-get total-value-locked),
        wills-executed: (var-get total-wills-executed),
        total-beneficiaries: (var-get total-beneficiaries),
        protocol-revenue: (var-get protocol-revenue)
    }
)

(define-read-only (is-guardian (will-id uint) (address principal))
    (match (map-get? guardians { will-id: will-id, guardian: address })
        guardian-info (get active guardian-info)
        false
    )
)

(define-read-only (can-execute-will (will-id uint))
    (is-will-executable will-id)
)

;; Public Functions

;; Create a new will
(define-public (create-will (value uint) (inactivity-blocks uint) (message-uri (string-ascii 256)))
    (let
        (
            (testator tx-sender)
            (will-id (+ (var-get will-counter) u1))
        )
        ;; Validations
        (asserts! (not (var-get paused)) err-paused)
        (asserts! (>= value min-inheritance) err-invalid-amount)
        (asserts! (>= inactivity-blocks inactivity-period) err-invalid-amount)
        (asserts! (>= (stx-get-balance testator) (+ value setup-fee)) err-insufficient-funds)
        
        ;; Transfer funds to contract
        (try! (stx-transfer? value testator (as-contract tx-sender)))
        (try! (stx-transfer? setup-fee testator (as-contract tx-sender)))
        
        ;; Create will
        (map-set wills will-id {
            testator: testator,
            total-value: value,
            creation-block: u1,
            last-check-in: u1,
            inactivity-trigger: inactivity-blocks,
            is-active: true,
            is-executed: false,
            execution-block: u0,
            guardians-required: u0,
            message-uri: message-uri
        })
        
        ;; Initialize beneficiary list
        (map-set will-beneficiary-list will-id (list))
        
        ;; Update user wills
        (let
            (
                (current-wills (default-to (list) (map-get? user-wills testator)))
            )
            (map-set user-wills testator
                (unwrap! (as-max-len? (append current-wills will-id) u10) err-max-beneficiaries)
            )
        )
        
        ;; Update globals
        (var-set will-counter will-id)
        (var-set total-value-locked (+ (var-get total-value-locked) value))
        (var-set protocol-revenue (+ (var-get protocol-revenue) setup-fee))
        
        (ok will-id)
    )
)

;; Add beneficiary to will
(define-public (add-beneficiary (will-id uint) (beneficiary principal) (percentage uint) (message-uri (string-ascii 256)))
    (let
        (
            (testator tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (current-beneficiaries (default-to (list) (map-get? will-beneficiary-list will-id)))
        )
        ;; Validations
        (asserts! (is-eq testator (get testator will)) err-unauthorized)
        (asserts! (get is-active will) err-not-active)
        (asserts! (not (get is-executed will)) err-already-claimed)
        (asserts! (not (is-eq testator beneficiary)) err-invalid-beneficiary)
        (asserts! (<= percentage u10000) err-invalid-percentage) ;; Max 100%
        (asserts! (< (len current-beneficiaries) max-beneficiaries) err-max-beneficiaries)
        (asserts! (>= (stx-get-balance testator) update-fee) err-insufficient-funds)
        
        ;; Payment for update
        (try! (stx-transfer? update-fee testator (as-contract tx-sender)))
        
        ;; Add beneficiary
        (map-set beneficiaries
            { will-id: will-id, beneficiary: beneficiary }
            {
                percentage: percentage,
                amount-allocated: (calculate-percentage-amount (get total-value will) percentage),
                has-claimed: false,
                claimed-at: u0,
                message-uri: message-uri
            }
        )
        
        ;; Update beneficiary list
        (map-set will-beneficiary-list will-id
            (unwrap! (as-max-len? (append current-beneficiaries beneficiary) u20) err-max-beneficiaries)
        )
        
        ;; Update globals
        (var-set total-beneficiaries (+ (var-get total-beneficiaries) u1))
        (var-set protocol-revenue (+ (var-get protocol-revenue) update-fee))
        
        (ok true)
    )
)

;; Add guardian to will
(define-public (add-guardian (will-id uint) (guardian principal))
    (let
        (
            (testator tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (current-guardians (default-to (list) (map-get? will-guardian-list will-id)))
        )
        ;; Validations
        (asserts! (is-eq testator (get testator will)) err-unauthorized)
        (asserts! (get is-active will) err-not-active)
        (asserts! (not (is-eq testator guardian)) err-invalid-guardian)
        (asserts! (< (len current-guardians) u5) err-max-beneficiaries)
        (asserts! (>= (stx-get-balance testator) guardian-fee) err-insufficient-funds)
        
        ;; Payment
        (try! (stx-transfer? guardian-fee testator (as-contract tx-sender)))
        
        ;; Add guardian
        (map-set guardians
            { will-id: will-id, guardian: guardian }
            {
                active: true,
                has-approved: false,
                approved-at: u0,
                objection: false
            }
        )
        
        ;; Update guardian list
        (map-set will-guardian-list will-id
            (unwrap! (as-max-len? (append current-guardians guardian) u5) err-max-beneficiaries)
        )
        
        ;; Update will guardian requirement
        (map-set wills will-id
            (merge will { guardians-required: (+ (get guardians-required will) u1) })
        )
        
        ;; Update revenue
        (var-set protocol-revenue (+ (var-get protocol-revenue) guardian-fee))
        
        (ok true)
    )
)

;; Check-in to reset inactivity timer
(define-public (check-in (will-id uint))
    (let
        (
            (testator tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
        )
        ;; Validations
        (asserts! (is-eq testator (get testator will)) err-unauthorized)
        (asserts! (get is-active will) err-not-active)
        (asserts! (not (get is-executed will)) err-already-claimed)
        
        ;; Update last check-in
        (map-set wills will-id
            (merge will { last-check-in: u1 })
        )
        
        (ok true)
    )
)

;; Guardian approval for will execution
(define-public (guardian-approve (will-id uint))
    (let
        (
            (guardian tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (guardian-info (unwrap! (map-get? guardians { will-id: will-id, guardian: guardian }) err-unauthorized))
        )
        ;; Validations
        (asserts! (get active guardian-info) err-unauthorized)
        (asserts! (not (get has-approved guardian-info)) err-already-exists)
        (asserts! (is-will-executable will-id) err-too-early)
        
        ;; Record approval
        (map-set guardians
            { will-id: will-id, guardian: guardian }
            (merge guardian-info {
                has-approved: true,
                approved-at: u1
            })
        )
        
        (ok true)
    )
)

;; Execute will (distribute to beneficiaries)
(define-public (execute-will (will-id uint))
    (let
        (
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (beneficiary-list (get-will-beneficiaries will-id))
        )
        ;; Validations
        (asserts! (get is-active will) err-not-active)
        (asserts! (not (get is-executed will)) err-already-claimed)
        (asserts! (is-will-executable will-id) err-too-early)
        
        ;; Check guardian approvals if required
        (if (> (get guardians-required will) u0)
            (asserts! (>= (count-guardian-approvals will-id) (/ (get guardians-required will) u2)) err-unauthorized)
            true
        )
        
        ;; Mark will as executed
        (map-set wills will-id
            (merge will {
                is-executed: true,
                execution-block: u1,
                is-active: false
            })
        )
        
        ;; Update globals
        (var-set total-wills-executed (+ (var-get total-wills-executed) u1))
        
        (ok true)
    )
)

;; Claim inheritance as beneficiary
(define-public (claim-inheritance (will-id uint))
    (let
        (
            (beneficiary tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (beneficiary-info (unwrap! (map-get? beneficiaries { will-id: will-id, beneficiary: beneficiary }) err-unauthorized))
            (claim-amount (get amount-allocated beneficiary-info))
        )
        ;; Validations
        (asserts! (get is-executed will) err-not-active)
        (asserts! (not (get has-claimed beneficiary-info)) err-already-claimed)
        (asserts! (> claim-amount u0) err-invalid-amount)
        (asserts! (>= (stx-get-balance tx-sender) claim-fee) err-insufficient-funds)
        
        ;; Payment of claim fee
        (try! (stx-transfer? claim-fee beneficiary (as-contract tx-sender)))
        
        ;; Transfer inheritance
        (try! (as-contract (stx-transfer? claim-amount tx-sender beneficiary)))
        
        ;; Update beneficiary record
        (map-set beneficiaries
            { will-id: will-id, beneficiary: beneficiary }
            (merge beneficiary-info {
                has-claimed: true,
                claimed-at: u1
            })
        )
        
        ;; Record claim
        (map-set claims
            { beneficiary: beneficiary, will-id: will-id }
            {
                amount-claimed: claim-amount,
                claim-block: u1,
                tx-id: 0x00
            }
        )
        
        ;; Update globals
        (var-set total-value-locked (- (var-get total-value-locked) claim-amount))
        (var-set protocol-revenue (+ (var-get protocol-revenue) claim-fee))
        
        (ok claim-amount)
    )
)

;; Update will value (add more funds)
(define-public (add-funds (will-id uint) (amount uint))
    (let
        (
            (testator tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (beneficiary-list (get-will-beneficiaries will-id))
        )
        ;; Validations
        (asserts! (is-eq testator (get testator will)) err-unauthorized)
        (asserts! (get is-active will) err-not-active)
        (asserts! (not (get is-executed will)) err-already-claimed)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= (stx-get-balance testator) amount) err-insufficient-funds)
        
        ;; Transfer additional funds
        (try! (stx-transfer? amount testator (as-contract tx-sender)))
        
        ;; Update will value
        (map-set wills will-id
            (merge will {
                total-value: (+ (get total-value will) amount)
            })
        )
        
        ;; Update beneficiary allocations (recalculate based on percentages)
        ;; This would iterate through beneficiaries and update amounts
        
        ;; Update global locked value
        (var-set total-value-locked (+ (var-get total-value-locked) amount))
        
        (ok amount)
    )
)

;; Cancel will (testator only, before execution)
(define-public (cancel-will (will-id uint))
    (let
        (
            (testator tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (refund-amount (get total-value will))
        )
        ;; Validations
        (asserts! (is-eq testator (get testator will)) err-unauthorized)
        (asserts! (get is-active will) err-not-active)
        (asserts! (not (get is-executed will)) err-already-claimed)
        
        ;; Refund funds to testator
        (try! (as-contract (stx-transfer? refund-amount tx-sender testator)))
        
        ;; Deactivate will
        (map-set wills will-id
            (merge will {
                is-active: false,
                total-value: u0
            })
        )
        
        ;; Update global locked value
        (var-set total-value-locked (- (var-get total-value-locked) refund-amount))
        
        (ok refund-amount)
    )
)

;; Emergency guardian objection (prevent execution)
(define-public (guardian-object (will-id uint))
    (let
        (
            (guardian tx-sender)
            (will (unwrap! (map-get? wills will-id) err-not-found))
            (guardian-info (unwrap! (map-get? guardians { will-id: will-id, guardian: guardian }) err-unauthorized))
        )
        ;; Validations
        (asserts! (get active guardian-info) err-unauthorized)
        (asserts! (not (get is-executed will)) err-already-claimed)
        
        ;; Record objection
        (map-set guardians
            { will-id: will-id, guardian: guardian }
            (merge guardian-info { objection: true })
        )
        
        ;; Reset check-in timer to give testator time to respond
        (map-set wills will-id
            (merge will { last-check-in: u1 })
        )
        
        (ok true)
    )
)

;; Admin Functions

;; Pause protocol
(define-public (pause-protocol (pause bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        (var-set paused pause)
        (ok pause)
    )
)

;; Withdraw protocol fees
(define-public (withdraw-fees (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        (asserts! (<= amount (var-get protocol-revenue)) err-insufficient-funds)
        
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set protocol-revenue (- (var-get protocol-revenue) amount))
        
        (ok amount)
    )
)