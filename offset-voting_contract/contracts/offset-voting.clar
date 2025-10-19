;; title: offset-voting
;; version: 1.0.0
;; summary: Carbon credit voting system for environmental project funding
;; description: This contract enables carbon credit holders to propose and vote on
;; environmental projects. Voting power is proportional to carbon credits held.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-CONCLUDED (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-CREDITS (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-PROPOSAL-ACTIVE (err u107))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Constants for proposal parameters
(define-constant MIN-CARBON-CREDITS-TO-PROPOSE u100)
(define-constant PROPOSAL-DURATION u1440) ;; ~10 days in blocks (assuming ~10 min blocks)

;; Data variables
(define-data-var proposal-counter uint u0)

;; Data maps

;; Map to store carbon credit balances
(define-map carbon-credits principal uint)

;; Map to store proposal details
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    concluded: bool,
    approved: bool
  }
)

;; Map to track votes per proposal per user
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-for: bool,
    voting-power: uint
  }
)

;; Private functions

;; Check if a proposal is active
(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (and
      (>= stacks-block-height (get start-block proposal))
      (<= stacks-block-height (get end-block proposal))
      (not (get concluded proposal))
    )
    false
  )
)

;; Public functions

;; Register carbon credits for a user (simulating credit ownership)
;; In production, this might integrate with an actual carbon credit token
(define-public (register-carbon-credits (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (ok (map-set carbon-credits tx-sender amount))
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-amount uint))
  (let
    (
      (proposer-credits (default-to u0 (map-get? carbon-credits tx-sender)))
      (proposal-id (+ (var-get proposal-counter) u1))
    )
    ;; Check if proposer has sufficient carbon credits
    (asserts! (>= proposer-credits MIN-CARBON-CREDITS-TO-PROPOSE) ERR-INSUFFICIENT-CREDITS)
    (asserts! (> funding-amount u0) ERR-INVALID-AMOUNT)

    ;; Create the proposal
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        funding-amount: funding-amount,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height PROPOSAL-DURATION),
        votes-for: u0,
        votes-against: u0,
        concluded: false,
        approved: false
      }
    )

    ;; Increment counter
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (voter-credits (default-to u0 (map-get? carbon-credits tx-sender)))
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    ;; Validate proposal is active
    (asserts! (is-proposal-active proposal-id) ERR-PROPOSAL-EXPIRED)

    ;; Check voter hasn't already voted
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

    ;; Check voter has credits
    (asserts! (> voter-credits u0) ERR-INSUFFICIENT-CREDITS)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote-for: vote-for, voting-power: voter-credits }
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-credits) })
      )
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-credits) })
      )
    )

    (ok true)
  )
)

;; Conclude a proposal after voting period ends
(define-public (conclude-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Check voting period has ended
    (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-ACTIVE)

    ;; Check not already concluded
    (asserts! (not (get concluded proposal)) ERR-PROPOSAL-CONCLUDED)

    ;; Determine if proposal passed (simple majority)
    (let
      ((approved (> (get votes-for proposal) (get votes-against proposal))))

      (map-set proposals proposal-id
        (merge proposal { concluded: true, approved: approved })
      )

      (ok approved)
    )
  )
)

;; Read-only functions

;; Get carbon credit balance for a principal
(define-read-only (get-carbon-credits (user principal))
  (ok (default-to u0 (map-get? carbon-credits user)))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get vote details for a user on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

;; Check if proposal is currently active
(define-read-only (check-proposal-active (proposal-id uint))
  (ok (is-proposal-active proposal-id))
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (ok {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      concluded: (get concluded proposal),
      approved: (get approved proposal)
    })
    ERR-PROPOSAL-NOT-FOUND
  )
)
