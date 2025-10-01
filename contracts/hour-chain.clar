;; Title: HourChain Protocol
;; 
;; Summary:
;; A peer-to-peer marketplace where Bitcoin's immutability meets human potential
;; exchange skills and services using time as currency, building economic sovereignty
;; one hour at a time on Bitcoin's Layer 2.
;;
;; Description:
;; HourChain transforms the ancient concept of mutual aid into a Bitcoin-native protocol.
;; Every hour holds equal value, democratizing access to services while fostering community
;; resilience. Service providers earn time credits validated on-chain through Stacks,
;; creating a parallel economy where your expertise-not your capital-determines your wealth.
;; Built on Bitcoin's security foundation, HourChain enables trustless time-banking with
;; reputation scoring, dispute-resistant service completion verification, and transparent
;; transaction history. Whether you're teaching guitar, fixing computers, or providing
;; legal advice, your time has inherent worth. No intermediaries. No gatekeepers.
;; Just direct value exchange secured by the world's most robust blockchain.

;; Constants - Error Codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-USER-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-SERVICE-NOT-FOUND (err u104))
(define-constant ERR-CANNOT-COMPLETE-OWN-SERVICE (err u105))
(define-constant ERR-INVALID-RATING (err u106))
(define-constant ERR-ALREADY-RATED (err u107))
(define-constant ERR-SERVICE-NOT-COMPLETED (err u108))

;; Data Variables
(define-data-var next-service-id uint u1)
(define-data-var contract-owner principal tx-sender)
(define-data-var next-transaction-id uint u1)

;; Data Maps

;; User profile tracking reputation, balance, and activity metrics
(define-map users 
    principal 
    {
        time-balance: uint,
        reputation-score: uint,
        total-services-completed: uint,
        total-services-requested: uint,
        is-active: bool,
        joined-at: uint
    }
)

;; Service listing registry with provider, requester, and completion data
(define-map services 
    uint 
    {
        provider: principal,
        requester: (optional principal),
        title: (string-ascii 100),
        description: (string-ascii 500),
        time-required: uint,
        category: (string-ascii 50),
        is-completed: bool,
        is-active: bool,
        created-at: uint,
        completed-at: (optional uint)
    }
)

;; Bilateral rating system for quality assurance
(define-map service-ratings 
    uint 
    {
        provider-rating: (optional uint),
        requester-rating: (optional uint),
        provider-feedback: (optional (string-ascii 200)),
        requester-feedback: (optional (string-ascii 200))
    }
)

;; Immutable transaction ledger for full transparency
(define-map transactions 
    uint 
    {
        from: principal,
        to: principal,
        amount: uint,
        service-id: (optional uint),
        transaction-type: (string-ascii 20),
        timestamp: uint
    }
)

;; Public Functions

;; Register a new user to the HourChain network
;; @returns (response bool uint) - Success confirmation or error code
(define-public (register-user)
    (let ((user-exists (is-some (map-get? users tx-sender))))
        (asserts! (not user-exists) ERR-NOT-AUTHORIZED)
        (map-set users tx-sender {
            time-balance: u0,
            reputation-score: u100,
            total-services-completed: u0,
            total-services-requested: u0,
            is-active: true,
            joined-at: stacks-block-height
        })
        (ok true)
    )
)