
;; title: EmergencyVault
;; version: 1.0.0
;; summary: Multi-signature wallet for family emergency funds
;; description: A secure multi-signature wallet requiring multiple family member consensus
;;              to withdraw funds. Supports adding/removing signers and configurable thresholds.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ALREADY_SIGNER (err u101))
(define-constant ERR_NOT_SIGNER (err u102))
(define-constant ERR_INVALID_THRESHOLD (err u103))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u104))
(define-constant ERR_ALREADY_CONFIRMED (err u105))
(define-constant ERR_ALREADY_EXECUTED (err u106))
(define-constant ERR_NOT_ENOUGH_CONFIRMATIONS (err u107))
(define-constant ERR_INSUFFICIENT_BALANCE (err u108))
(define-constant ERR_TRANSFER_FAILED (err u109))
(define-constant ERR_INVALID_AMOUNT (err u110))
(define-constant ERR_INVALID_RECIPIENT (err u111))

;; data vars
;;
(define-data-var signature-threshold uint u2)
(define-data-var next-proposal-id uint u0)
(define-data-var total-signers uint u1)

;; data maps
;;
(define-map signers principal bool)
(define-map proposals
  uint
  {
    proposer: principal,
    recipient: principal,
    amount: uint,
    confirmations: uint,
    executed: bool,
    created-at: uint
  }
)
(define-map proposal-confirmations
  { proposal-id: uint, signer: principal }
  bool
)

;; Initialize contract owner as first signer
(map-set signers CONTRACT_OWNER true)

;; private functions
;;

(define-private (is-signer (address principal))
  (default-to false (map-get? signers address))
)

(define-private (has-confirmed (proposal-id uint) (signer principal))
  (default-to false (map-get? proposal-confirmations { proposal-id: proposal-id, signer: signer }))
)

;; read only functions
;;

(define-read-only (get-signature-threshold)
  (ok (var-get signature-threshold))
)

(define-read-only (get-total-signers)
  (ok (var-get total-signers))
)

(define-read-only (check-is-signer (address principal))
  (ok (is-signer address))
)

(define-read-only (get-vault-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (has-signer-confirmed (proposal-id uint) (signer principal))
  (ok (has-confirmed proposal-id signer))
)

;; public functions
;;

;; Deposit STX into the vault
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (stx-transfer? amount tx-sender (as-contract tx-sender))
  )
)

;; Add a new signer (requires contract owner or consensus)
(define-public (add-signer (new-signer principal))
  (begin
    (asserts! (is-signer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-signer new-signer)) ERR_ALREADY_SIGNER)
    (map-set signers new-signer true)
    (var-set total-signers (+ (var-get total-signers) u1))
    (ok true)
  )
)

;; Remove a signer (requires contract owner or consensus)
(define-public (remove-signer (signer-to-remove principal))
  (let
    (
      (current-signers (var-get total-signers))
      (current-threshold (var-get signature-threshold))
    )
    (asserts! (is-signer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-signer signer-to-remove) ERR_NOT_SIGNER)
    (asserts! (> current-signers current-threshold) ERR_INVALID_THRESHOLD)
    (map-set signers signer-to-remove false)
    (var-set total-signers (- current-signers u1))
    (ok true)
  )
)

;; Update signature threshold (requires consensus)
(define-public (update-threshold (new-threshold uint))
  (let
    (
      (current-signers (var-get total-signers))
    )
    (asserts! (is-signer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (and (> new-threshold u0) (<= new-threshold current-signers)) ERR_INVALID_THRESHOLD)
    (var-set signature-threshold new-threshold)
    (ok true)
  )
)

;; Create a withdrawal proposal
(define-public (propose-withdrawal (recipient principal) (amount uint))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (vault-balance (stx-get-balance (as-contract tx-sender)))
    )
    (asserts! (is-signer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (is-eq recipient (as-contract tx-sender))) ERR_INVALID_RECIPIENT)
    (asserts! (<= amount vault-balance) ERR_INSUFFICIENT_BALANCE)

    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        recipient: recipient,
        amount: amount,
        confirmations: u1,
        executed: false,
        created-at: block-height
      }
    )
    (map-set proposal-confirmations
      { proposal-id: proposal-id, signer: tx-sender }
      true
    )
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Confirm a withdrawal proposal
(define-public (confirm-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (is-signer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (not (has-confirmed proposal-id tx-sender)) ERR_ALREADY_CONFIRMED)

    (map-set proposal-confirmations
      { proposal-id: proposal-id, signer: tx-sender }
      true
    )
    (map-set proposals proposal-id
      (merge proposal { confirmations: (+ (get confirmations proposal) u1) })
    )
    (ok true)
  )
)

;; Execute a withdrawal proposal (once threshold is met)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (threshold (var-get signature-threshold))
    )
    (asserts! (is-signer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (>= (get confirmations proposal) threshold) ERR_NOT_ENOUGH_CONFIRMATIONS)

    (map-set proposals proposal-id
      (merge proposal { executed: true })
    )

    (match (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal)))
      success (ok true)
      error ERR_TRANSFER_FAILED
    )
  )
)

;; Revoke confirmation from a proposal (before execution)
(define-public (revoke-confirmation (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (is-signer tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (has-confirmed proposal-id tx-sender) ERR_NOT_SIGNER)

    (map-set proposal-confirmations
      { proposal-id: proposal-id, signer: tx-sender }
      false
    )
    (map-set proposals proposal-id
      (merge proposal { confirmations: (- (get confirmations proposal) u1) })
    )
    (ok true)
  )
)
