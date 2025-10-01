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

;; Create a new service offering on the marketplace
;; @param title - Service name (max 100 chars)
;; @param description - Detailed service description (max 500 chars)
;; @param time-required - Hours needed to complete service
;; @param category - Service classification for discovery
;; @returns (response uint uint) - Service ID or error code
(define-public (create-service 
    (title (string-ascii 100)) 
    (description (string-ascii 500)) 
    (time-required uint) 
    (category (string-ascii 50))
)
    (let (
        (service-id (var-get next-service-id))
        (user-data (unwrap! (map-get? users tx-sender) ERR-USER-NOT-FOUND))
    )
        (asserts! (> time-required u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len title) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len description) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len category) u0) ERR-INVALID-AMOUNT)
        (asserts! (get is-active user-data) ERR-NOT-AUTHORIZED)
        
        (map-set services service-id {
            provider: tx-sender,
            requester: none,
            title: title,
            description: description,
            time-required: time-required,
            category: category,
            is-completed: false,
            is-active: true,
            created-at: stacks-block-height,
            completed-at: none
        })
        
        (var-set next-service-id (+ service-id u1))
        (ok service-id)
    )
)

;; Request an available service from the marketplace
;; @param service-id - Unique identifier of the service
;; @returns (response bool uint) - Success confirmation or error code
(define-public (request-service (service-id uint))
    (let (
        (service-data (unwrap! (map-get? services service-id) ERR-SERVICE-NOT-FOUND))
        (requester-data (unwrap! (map-get? users tx-sender) ERR-USER-NOT-FOUND))
    )
        (asserts! (get is-active service-data) ERR-SERVICE-NOT-FOUND)
        (asserts! (is-none (get requester service-data)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq tx-sender (get provider service-data))) ERR-CANNOT-COMPLETE-OWN-SERVICE)
        (asserts! (>= (get time-balance requester-data) (get time-required service-data)) ERR-INSUFFICIENT-BALANCE)
        (asserts! (get is-active requester-data) ERR-NOT-AUTHORIZED)
        
        (map-set services service-id (merge service-data {
            requester: (some tx-sender)
        }))
        
        (map-set users tx-sender (merge requester-data {
            total-services-requested: (+ (get total-services-requested requester-data) u1)
        }))
        
        (ok true)
    )
)

;; Mark service as completed and transfer time credits
;; @param service-id - Unique identifier of the service
;; @returns (response bool uint) - Success confirmation or error code
(define-public (complete-service (service-id uint))
    (let (
        (service-data (unwrap! (map-get? services service-id) ERR-SERVICE-NOT-FOUND))
        (provider-data (unwrap! (map-get? users (get provider service-data)) ERR-USER-NOT-FOUND))
        (requester-principal (unwrap! (get requester service-data) ERR-NOT-AUTHORIZED))
        (requester-data (unwrap! (map-get? users requester-principal) ERR-USER-NOT-FOUND))
        (time-amount (get time-required service-data))
        (transaction-id (var-get next-transaction-id))
    )
        (asserts! (is-eq tx-sender (get provider service-data)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-completed service-data)) ERR-NOT-AUTHORIZED)
        (asserts! (>= (get time-balance requester-data) time-amount) ERR-INSUFFICIENT-BALANCE)
        
        (map-set users requester-principal (merge requester-data {
            time-balance: (- (get time-balance requester-data) time-amount)
        }))
        
        (map-set users (get provider service-data) (merge provider-data {
            time-balance: (+ (get time-balance provider-data) time-amount),
            total-services-completed: (+ (get total-services-completed provider-data) u1)
        }))
        
        (map-set services service-id (merge service-data {
            is-completed: true,
            is-active: false,
            completed-at: (some stacks-block-height)
        }))
        
        (map-set transactions transaction-id {
            from: requester-principal,
            to: (get provider service-data),
            amount: time-amount,
            service-id: (some service-id),
            transaction-type: "service-payment",
            timestamp: stacks-block-height
        })
        
        (var-set next-transaction-id (+ transaction-id u1))
        (ok true)
    )
)

;; Submit rating and feedback for completed service
;; @param service-id - Unique identifier of the service
;; @param rating - Quality score from 1-5
;; @param feedback - Written review (max 200 chars)
;; @returns (response bool uint) - Success confirmation or error code
(define-public (rate-service 
    (service-id uint) 
    (rating uint) 
    (feedback (string-ascii 200))
)
    (let (
        (service-data (unwrap! (map-get? services service-id) ERR-SERVICE-NOT-FOUND))
        (existing-rating (default-to {
            provider-rating: none,
            requester-rating: none,
            provider-feedback: none,
            requester-feedback: none
        } (map-get? service-ratings service-id)))
        (is-provider (is-eq tx-sender (get provider service-data)))
        (is-requester (is-eq tx-sender (unwrap! (get requester service-data) ERR-NOT-AUTHORIZED)))
    )
        (asserts! (get is-completed service-data) ERR-SERVICE-NOT-COMPLETED)
        (asserts! (and (<= rating u5) (>= rating u1)) ERR-INVALID-RATING)
        (asserts! (or is-provider is-requester) ERR-NOT-AUTHORIZED)
        
        (if is-provider
            (begin
                (asserts! (is-none (get provider-rating existing-rating)) ERR-ALREADY-RATED)
                (map-set service-ratings service-id (merge existing-rating {
                    provider-rating: (some rating),
                    provider-feedback: (some feedback)
                }))
                (try! (update-reputation (unwrap! (get requester service-data) ERR-NOT-AUTHORIZED) rating))
            )
            (begin
                (asserts! (is-none (get requester-rating existing-rating)) ERR-ALREADY-RATED)
                (map-set service-ratings service-id (merge existing-rating {
                    requester-rating: (some rating),
                    requester-feedback: (some feedback)
                }))
                (try! (update-reputation (get provider service-data) rating))
            )
        )
        
        (ok true)
    )
)

;; Grant time credits to user account (admin only)
;; @param amount - Number of time credits to add
;; @returns (response bool uint) - Success confirmation or error code
(define-public (add-time-credits (amount uint))
    (let (
        (user-data (unwrap! (map-get? users tx-sender) ERR-USER-NOT-FOUND))
        (transaction-id (var-get next-transaction-id))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        
        (map-set users tx-sender (merge user-data {
            time-balance: (+ (get time-balance user-data) amount)
        }))
        
        (map-set transactions transaction-id {
            from: tx-sender,
            to: tx-sender,
            amount: amount,
            service-id: none,
            transaction-type: "credit-addition",
            timestamp: stacks-block-height
        })
        
        (var-set next-transaction-id (+ transaction-id u1))
        (ok true)
    )
)

;; Private Functions

;; Calculate and update user reputation based on new rating
;; @param user - Principal address of user being rated
;; @param new-rating - Most recent rating received (1-5)
;; @returns (response bool uint) - Success confirmation or error code
(define-private (update-reputation (user principal) (new-rating uint))
    (let (
        (user-data (unwrap! (map-get? users user) ERR-USER-NOT-FOUND))
        (current-reputation (get reputation-score user-data))
        (total-services (+ (get total-services-completed user-data) (get total-services-requested user-data)))
    )
        (if (> total-services u0)
            (let ((weighted-reputation (/ (+ (* current-reputation total-services) (* new-rating u20)) (+ total-services u1))))
                (map-set users user (merge user-data {
                    reputation-score: weighted-reputation
                }))
                (ok true)
            )
            (ok true)
        )
    )
)

;; Read-Only Functions

;; Retrieve complete user profile information
;; @param user - Principal address of user
;; @returns (optional user-data) - User profile or none
(define-read-only (get-user (user principal))
    (map-get? users user)
)

;; Retrieve complete service listing details
;; @param service-id - Unique identifier of service
;; @returns (optional service-data) - Service details or none
(define-read-only (get-service (service-id uint))
    (map-get? services service-id)
)

;; Retrieve rating and feedback for service
;; @param service-id - Unique identifier of service
;; @returns (optional rating-data) - Rating details or none
(define-read-only (get-service-rating (service-id uint))
    (map-get? service-ratings service-id)
)

;; Get user's current time credit balance
;; @param user - Principal address of user
;; @returns (response uint uint) - Balance or error code
(define-read-only (get-time-balance (user principal))
    (match (map-get? users user)
        user-data (ok (get time-balance user-data))
        ERR-USER-NOT-FOUND
    )
)

;; Get user's reputation score (1-100)
;; @param user - Principal address of user
;; @returns (response uint uint) - Reputation score or error code
(define-read-only (get-reputation (user principal))
    (match (map-get? users user)
        user-data (ok (get reputation-score user-data))
        ERR-USER-NOT-FOUND
    )
)

;; Check if user is registered in the system
;; @param user - Principal address of user
;; @returns bool - True if user exists
(define-read-only (user-exists (user principal))
    (is-some (map-get? users user))
)

;; Get contract owner's principal address
;; @returns principal - Owner address
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Get next available service ID
;; @returns uint - Next service ID
(define-read-only (get-next-service-id)
    (var-get next-service-id)
)

;; Retrieve transaction details by ID
;; @param transaction-id - Unique identifier of transaction
;; @returns (optional transaction-data) - Transaction details or none
(define-read-only (get-transaction (transaction-id uint))
    (map-get? transactions transaction-id)
)