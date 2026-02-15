;; title: ScheduleDAO
;; version: 1.0.0
;; summary: Collaborative event planning voting platform
;; description: Enables session prioritization and schedule coordination through
;; multi-round voting and escrow-based program commitment

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-voting-closed (err u107))
(define-constant err-voting-active (err u108))
(define-constant err-invalid-round (err u109))

;; Event status constants
(define-constant STATUS-PROPOSED u0)
(define-constant STATUS-VOTING u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-FINALIZED u4)

;; data vars
;;
(define-data-var event-nonce uint u0)
(define-data-var session-nonce uint u0)
(define-data-var voting-round-nonce uint u0)
(define-data-var min-quorum uint u3) ;; minimum votes required
(define-data-var voting-period uint u144) ;; blocks (~24 hours)

;; data maps
;;

;; Events: Main event container
(define-map events
    uint ;; event-id
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        start-block: uint,
        end-block: uint,
        status: uint,
        total-escrow: uint,
        created-at: uint
    }
)

;; Sessions: Individual sessions/talks within events
(define-map sessions
    uint ;; session-id
    {
        event-id: uint,
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        vote-count: uint,
        priority-score: uint,
        status: uint,
        created-at: uint
    }
)

;; Voting rounds: Multi-round voting mechanism
(define-map voting-rounds
    uint ;; round-id
    {
        event-id: uint,
        round-number: uint,
        start-block: uint,
        end-block: uint,
        is-active: bool,
        total-votes: uint
    }
)

;; Session votes: Track votes per session per round
(define-map session-votes
    {session-id: uint, round-id: uint}
    {
        vote-count: uint,
        weighted-score: uint
    }
)

;; User votes: Track individual user votes
(define-map user-votes
    {voter: principal, round-id: uint, session-id: uint}
    {
        vote-weight: uint,
        voted-at: uint
    }
)

;; Escrow deposits: Track user commitments
(define-map escrow-deposits
    {user: principal, event-id: uint}
    {
        amount: uint,
        locked: bool,
        deposited-at: uint
    }
)

;; Event participants: Track who joined which event
(define-map event-participants
    {event-id: uint, participant: principal}
    bool
)

;; public functions
;;

;; Create a new event
(define-public (create-event (title (string-ascii 100)) (description (string-ascii 500)) (duration uint))
    (let
        (
            (event-id (+ (var-get event-nonce) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration))
        )
        (map-set events event-id {
            creator: tx-sender,
            title: title,
            description: description,
            start-block: start-block,
            end-block: end-block,
            status: STATUS-PROPOSED,
            total-escrow: u0,
            created-at: stacks-block-height
        })
        (var-set event-nonce event-id)
        (ok event-id)
    )
)

;; Propose a session for an event
(define-public (propose-session (event-id uint) (title (string-ascii 100)) (description (string-ascii 500)))
    (let
        (
            (session-id (+ (var-get session-nonce) u1))
            (event (unwrap! (map-get? events event-id) err-not-found))
        )
        (asserts! (< stacks-block-height (get end-block event)) err-voting-closed)
        (map-set sessions session-id {
            event-id: event-id,
            proposer: tx-sender,
            title: title,
            description: description,
            vote-count: u0,
            priority-score: u0,
            status: STATUS-PROPOSED,
            created-at: stacks-block-height
        })
        (var-set session-nonce session-id)
        (ok session-id)
    )
)

;; Start a new voting round
(define-public (start-voting-round (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
            (round-id (+ (var-get voting-round-nonce) u1))
            (round-number (+ (get count (get-event-round-count event-id)) u1))
        )
        (asserts! (is-eq tx-sender (get creator event)) err-unauthorized)
        (asserts! (< stacks-block-height (get end-block event)) err-voting-closed)
        (map-set voting-rounds round-id {
            event-id: event-id,
            round-number: round-number,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height (var-get voting-period)),
            is-active: true,
            total-votes: u0
        })
        (var-set voting-round-nonce round-id)
        (ok round-id)
    )
)

;; Vote for a session in a voting round
(define-public (vote-for-session (session-id uint) (round-id uint) (weight uint))
    (let
        (
            (session (unwrap! (map-get? sessions session-id) err-not-found))
            (round (unwrap! (map-get? voting-rounds round-id) err-not-found))
            (event-id (get event-id session))
        )
        (asserts! (is-eq event-id (get event-id round)) err-invalid-round)
        (asserts! (get is-active round) err-voting-closed)
        (asserts! (< stacks-block-height (get end-block round)) err-voting-closed)
        (asserts! (is-none (map-get? user-votes {voter: tx-sender, round-id: round-id, session-id: session-id}))
            err-already-voted)

        ;; Record user vote
        (map-set user-votes
            {voter: tx-sender, round-id: round-id, session-id: session-id}
            {vote-weight: weight, voted-at: stacks-block-height}
        )

        ;; Update session votes
        (let
            (
                (current-votes (default-to {vote-count: u0, weighted-score: u0}
                    (map-get? session-votes {session-id: session-id, round-id: round-id})))
            )
            (map-set session-votes
                {session-id: session-id, round-id: round-id}
                {
                    vote-count: (+ (get vote-count current-votes) u1),
                    weighted-score: (+ (get weighted-score current-votes) weight)
                }
            )
        )

        ;; Update session
        (map-set sessions session-id
            (merge session {
                vote-count: (+ (get vote-count session) u1),
                priority-score: (+ (get priority-score session) weight)
            })
        )

        ;; Update round
        (map-set voting-rounds round-id
            (merge round {total-votes: (+ (get total-votes round) u1)})
        )

        (ok true)
    )
)

;; Deposit escrow for event commitment
(define-public (deposit-escrow (event-id uint) (amount uint))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
            (current-deposit (default-to {amount: u0, locked: false, deposited-at: u0}
                (map-get? escrow-deposits {user: tx-sender, event-id: event-id})))
        )
        (asserts! (< stacks-block-height (get end-block event)) err-voting-closed)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        (map-set escrow-deposits
            {user: tx-sender, event-id: event-id}
            {
                amount: (+ (get amount current-deposit) amount),
                locked: true,
                deposited-at: stacks-block-height
            }
        )

        (map-set events event-id
            (merge event {total-escrow: (+ (get total-escrow event) amount)})
        )

        (map-set event-participants
            {event-id: event-id, participant: tx-sender}
            true
        )

        (ok true)
    )
)

;; Withdraw escrow after event completion
(define-public (withdraw-escrow (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
            (deposit (unwrap! (map-get? escrow-deposits {user: tx-sender, event-id: event-id})
                err-not-found))
        )
        (asserts! (is-eq (get status event) STATUS-FINALIZED) err-invalid-status)
        (asserts! (>= stacks-block-height (get end-block event)) err-voting-active)

        (try! (as-contract (stx-transfer? (get amount deposit) tx-sender contract-caller)))

        (map-delete escrow-deposits {user: tx-sender, event-id: event-id})

        (ok true)
    )
)

;; End voting round
(define-public (end-voting-round (round-id uint))
    (let
        (
            (round (unwrap! (map-get? voting-rounds round-id) err-not-found))
            (event (unwrap! (map-get? events (get event-id round)) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator event)) err-unauthorized)
        (asserts! (get is-active round) err-voting-closed)

        (map-set voting-rounds round-id
            (merge round {is-active: false})
        )

        (ok true)
    )
)

;; Finalize event
(define-public (finalize-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creator event)) err-unauthorized)
        (asserts! (>= stacks-block-height (get end-block event)) err-voting-active)

        (map-set events event-id
            (merge event {status: STATUS-FINALIZED})
        )

        (ok true)
    )
)

;; Update minimum quorum (owner only)
(define-public (set-min-quorum (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-quorum new-quorum)
        (ok true)
    )
)

;; Update voting period (owner only)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set voting-period new-period)
        (ok true)
    )
)

;; read only functions
;;

;; Get event details
(define-read-only (get-event (event-id uint))
    (ok (unwrap! (map-get? events event-id) err-not-found))
)

;; Get session details
(define-read-only (get-session (session-id uint))
    (ok (unwrap! (map-get? sessions session-id) err-not-found))
)

;; Get voting round details
(define-read-only (get-voting-round (round-id uint))
    (ok (unwrap! (map-get? voting-rounds round-id) err-not-found))
)

;; Get session votes for a round
(define-read-only (get-session-votes (session-id uint) (round-id uint))
    (ok (default-to {vote-count: u0, weighted-score: u0}
        (map-get? session-votes {session-id: session-id, round-id: round-id})))
)

;; Check if user voted
(define-read-only (has-voted (voter principal) (round-id uint) (session-id uint))
    (ok (is-some (map-get? user-votes {voter: voter, round-id: round-id, session-id: session-id})))
)

;; Get user's escrow deposit
(define-read-only (get-escrow-deposit (user principal) (event-id uint))
    (ok (map-get? escrow-deposits {user: user, event-id: event-id}))
)

;; Check if user is participant
(define-read-only (is-participant (event-id uint) (participant principal))
    (ok (default-to false (map-get? event-participants {event-id: event-id, participant: participant})))
)

;; Get contract stats
(define-read-only (get-contract-stats)
    (ok {
        total-events: (var-get event-nonce),
        total-sessions: (var-get session-nonce),
        total-rounds: (var-get voting-round-nonce),
        min-quorum: (var-get min-quorum),
        voting-period: (var-get voting-period)
    })
)

;; private functions
;;

;; Helper to count rounds for an event
(define-private (get-event-round-count (event-id uint))
    (let
        (
            (total-rounds (var-get voting-round-nonce))
        )
        (fold count-event-rounds (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10)
            {event-id: event-id, count: u0})
    )
)

;; Fold helper for counting rounds
(define-private (count-event-rounds (round-id uint) (acc {event-id: uint, count: uint}))
    (let
        (
            (round (map-get? voting-rounds round-id))
        )
        (if (and (is-some round) (is-eq (get event-id (unwrap-panic round)) (get event-id acc)))
            {event-id: (get event-id acc), count: (+ (get count acc) u1)}
            acc
        )
    )
)
