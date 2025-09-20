
;; title: CreativeChoice
;; version: 1.0.0
;; summary: A collaborative system for performance bookings and artistic collaboration decisions
;; description: This contract enables artists and venues to create bookings, vote on collaborations, and manage artistic decisions collectively

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-closed (err u106))

;; data vars
(define-data-var next-booking-id uint u1)
(define-data-var next-collaboration-id uint u1)
(define-data-var next-proposal-id uint u1)

;; data maps
;; Store booking information
(define-map bookings
  { booking-id: uint }
  {
    artist: principal,
    venue: principal,
    performance-date: uint,
    compensation: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Store collaboration information
(define-map collaborations
  { collaboration-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    participants: (list 10 principal),
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Store artistic decision proposals
(define-map proposals
  { proposal-id: uint }
  {
    creator: principal,
    collaboration-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    voting-end: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Track votes on proposals
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Track user profiles
(define-map user-profiles
  { user: principal }
  {
    name: (string-ascii 50),
    user-type: (string-ascii 20), ;; "artist", "venue", "both"
    reputation: uint,
    created-at: uint
  }
)

;; public functions

;; Create a user profile
(define-public (create-profile (name (string-ascii 50)) (user-type (string-ascii 20)))
  (let ((user tx-sender))
    (asserts! (is-none (map-get? user-profiles { user: user })) err-already-exists)
    (asserts! (or (is-eq user-type "artist") (is-eq user-type "venue") (is-eq user-type "both")) err-invalid-input)
    (map-set user-profiles
      { user: user }
      {
        name: name,
        user-type: user-type,
        reputation: u0,
        created-at: block-height
      }
    )
    (ok true)
  )
)

;; Create a booking
(define-public (create-booking (venue principal) (performance-date uint) (compensation uint))
  (let (
    (booking-id (var-get next-booking-id))
    (artist tx-sender)
  )
    (asserts! (is-some (map-get? user-profiles { user: artist })) err-unauthorized)
    (asserts! (is-some (map-get? user-profiles { user: venue })) err-not-found)
    (asserts! (> performance-date block-height) err-invalid-input)

    (map-set bookings
      { booking-id: booking-id }
      {
        artist: artist,
        venue: venue,
        performance-date: performance-date,
        compensation: compensation,
        status: "pending",
        created-at: block-height
      }
    )
    (var-set next-booking-id (+ booking-id u1))
    (ok booking-id)
  )
)

;; Venue can accept or reject a booking
(define-public (update-booking-status (booking-id uint) (new-status (string-ascii 20)))
  (let ((booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get venue booking)) err-unauthorized)
    (asserts! (or (is-eq new-status "accepted") (is-eq new-status "rejected")) err-invalid-input)

    (map-set bookings
      { booking-id: booking-id }
      (merge booking { status: new-status })
    )
    (ok true)
  )
)

;; Create a collaboration
(define-public (create-collaboration (title (string-ascii 100)) (description (string-ascii 500)))
  (let (
    (collaboration-id (var-get next-collaboration-id))
    (creator tx-sender)
  )
    (asserts! (is-some (map-get? user-profiles { user: creator })) err-unauthorized)

    (map-set collaborations
      { collaboration-id: collaboration-id }
      {
        creator: creator,
        title: title,
        description: description,
        participants: (list creator),
        status: "open",
        created-at: block-height
      }
    )
    (var-set next-collaboration-id (+ collaboration-id u1))
    (ok collaboration-id)
  )
)

;; Join a collaboration
(define-public (join-collaboration (collaboration-id uint))
  (let (
    (collaboration (unwrap! (map-get? collaborations { collaboration-id: collaboration-id }) err-not-found))
    (participant tx-sender)
    (current-participants (get participants collaboration))
  )
    (asserts! (is-some (map-get? user-profiles { user: participant })) err-unauthorized)
    (asserts! (is-eq (get status collaboration) "open") err-invalid-input)
    (asserts! (is-none (index-of current-participants participant)) err-already-exists)

    (map-set collaborations
      { collaboration-id: collaboration-id }
      (merge collaboration {
        participants: (unwrap! (as-max-len? (append current-participants participant) u10) err-invalid-input)
      })
    )
    (ok true)
  )
)

;; Create a proposal for artistic decisions
(define-public (create-proposal (collaboration-id uint) (title (string-ascii 100)) (description (string-ascii 500)) (voting-duration uint))
  (let (
    (proposal-id (var-get next-proposal-id))
    (creator tx-sender)
    (collaboration (unwrap! (map-get? collaborations { collaboration-id: collaboration-id }) err-not-found))
  )
    (asserts! (is-some (index-of (get participants collaboration) creator)) err-unauthorized)
    (asserts! (> voting-duration u0) err-invalid-input)

    (map-set proposals
      { proposal-id: proposal-id }
      {
        creator: creator,
        collaboration-id: collaboration-id,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        voting-end: (+ block-height voting-duration),
        status: "active",
        created-at: block-height
      }
    )
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    (voter tx-sender)
    (collaboration (unwrap! (map-get? collaborations { collaboration-id: (get collaboration-id proposal) }) err-not-found))
  )
    (asserts! (is-some (index-of (get participants collaboration) voter)) err-unauthorized)
    (asserts! (< block-height (get voting-end proposal)) err-voting-closed)
    (asserts! (is-eq (get status proposal) "active") err-voting-closed)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })) err-already-voted)

    ;; Record the vote
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: voter }
      { vote: vote-for, voted-at: block-height }
    )

    ;; Update vote counts
    (if vote-for
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) u1) })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) u1) })
      )
    )
    (ok true)
  )
)

;; Finalize a proposal (can be called by anyone after voting period ends)
(define-public (finalize-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found)))
    (asserts! (>= block-height (get voting-end proposal)) err-voting-closed)
    (asserts! (is-eq (get status proposal) "active") err-invalid-input)

    (let ((final-status (if (> (get votes-for proposal) (get votes-against proposal)) "passed" "rejected")))
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: final-status })
      )
      (ok final-status)
    )
  )
)

;; read only functions

;; Get booking details
(define-read-only (get-booking (booking-id uint))
  (map-get? bookings { booking-id: booking-id })
)

;; Get collaboration details
(define-read-only (get-collaboration (collaboration-id uint))
  (map-get? collaborations { collaboration-id: collaboration-id })
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

;; Check if user voted on proposal
(define-read-only (get-user-vote (proposal-id uint) (user principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: user })
)

;; Get next IDs for reference
(define-read-only (get-next-booking-id)
  (var-get next-booking-id)
)

(define-read-only (get-next-collaboration-id)
  (var-get next-collaboration-id)
)

(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; private functions

;; Helper function to check if user is in collaboration
(define-private (is-collaboration-participant (collaboration-id uint) (user principal))
  (match (map-get? collaborations { collaboration-id: collaboration-id })
    collaboration (is-some (index-of (get participants collaboration) user))
    false
  )
)
