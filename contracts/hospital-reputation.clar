;; TrustMed Hospital Reputation System
;; A decentralized platform for transparent hospital quality ratings
;;
;; Author: TrustMed Development Team
;; Version: 1.0.0
;; License: MIT

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_RATING (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_HOSPITAL (err u104))
(define-constant ERR_ALREADY_RATED (err u105))
(define-constant ERR_INVALID_INPUT (err u106))
(define-constant ERR_HOSPITAL_NOT_VERIFIED (err u107))

;; Rating bounds
(define-constant MIN_RATING u1)
(define-constant MAX_RATING u5)
(define-constant MAX_COMMENT_LENGTH u500)
(define-constant MAX_NAME_LENGTH u100)
(define-constant MAX_ADDRESS_LENGTH u200)
(define-constant MAX_SPECIALTIES_LENGTH u300)

;; Data Variables
(define-data-var hospital-counter uint u0)
(define-data-var rating-counter uint u0)
(define-data-var contract-active bool true)

;; Hospital Data Structure
(define-map hospitals
  uint
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    specialties: (string-ascii 300),
    registration-date: uint,
    verified: bool,
    owner: principal,
    total-ratings: uint,
    average-rating: uint,
    reputation-score: uint
  }
)

;; Rating Data Structure
(define-map ratings
  uint
  {
    hospital-id: uint,
    patient: principal,
    rating: uint,
    comment: (string-utf8 500),
    timestamp: uint,
    verified: bool
  }
)

;; Hospital Ratings List (for efficient querying)
(define-map hospital-ratings
  uint
  (list 200 uint)
)

;; Patient Rating History
(define-map patient-ratings
  { patient: principal, hospital-id: uint }
  uint
)

;; Verified Hospitals List
(define-map verified-hospitals
  uint
  bool
)

;; Hospital Statistics
(define-map hospital-stats
  uint
  {
    one-star: uint,
    two-star: uint,
    three-star: uint,
    four-star: uint,
    five-star: uint,
    total-score: uint
  }
)

;; Administrative Functions

;; Toggle contract active status
(define-public (set-contract-status (active bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set contract-active active))
  )
)

;; Verify a hospital
(define-public (verify-hospital (hospital-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (match (map-get? hospitals hospital-id)
      hospital
      (begin
        (map-set hospitals hospital-id (merge hospital { verified: true }))
        (map-set verified-hospitals hospital-id true)
        (ok true)
      )
      ERR_NOT_FOUND
    )
  )
)

;; Public Functions

;; Register a new hospital
(define-public (register-hospital 
  (name (string-ascii 100))
  (address (string-ascii 200))
  (specialties (string-ascii 300))
)
  (let
    (
      (hospital-id (+ (var-get hospital-counter) u1))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (asserts! (<= (len name) MAX_NAME_LENGTH) ERR_INVALID_INPUT)
    (asserts! (> (len address) u0) ERR_INVALID_INPUT)
    (asserts! (<= (len address) MAX_ADDRESS_LENGTH) ERR_INVALID_INPUT)
    (asserts! (<= (len specialties) MAX_SPECIALTIES_LENGTH) ERR_INVALID_INPUT)
    
    ;; Create hospital record
    (map-set hospitals hospital-id
      {
        name: name,
        address: address,
        specialties: specialties,
        registration-date: stacks-block-height,
        verified: false,
        owner: tx-sender,
        total-ratings: u0,
        average-rating: u0,
        reputation-score: u0
      }
    )
    
    ;; Initialize hospital statistics
    (map-set hospital-stats hospital-id
      {
        one-star: u0,
        two-star: u0,
        three-star: u0,
        four-star: u0,
        five-star: u0,
        total-score: u0
      }
    )
    
    ;; Initialize empty ratings list
    (map-set hospital-ratings hospital-id (list))
    
    ;; Update counter
    (var-set hospital-counter hospital-id)
    
    (ok hospital-id)
  )
)

;; Submit a patient rating for a hospital
(define-public (submit-rating 
  (hospital-id uint)
  (rating uint)
  (comment (string-utf8 500))
)
  (let
    (
      (rating-id (+ (var-get rating-counter) u1))
      (patient tx-sender)
      (rating-key { patient: patient, hospital-id: hospital-id })
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (>= rating MIN_RATING) ERR_INVALID_RATING)
    (asserts! (<= rating MAX_RATING) ERR_INVALID_RATING)
    (asserts! (<= (len comment) MAX_COMMENT_LENGTH) ERR_INVALID_INPUT)
    (asserts! (is-some (map-get? hospitals hospital-id)) ERR_INVALID_HOSPITAL)
    (asserts! (is-none (map-get? patient-ratings rating-key)) ERR_ALREADY_RATED)
    
    ;; Create rating record
    (map-set ratings rating-id
      {
        hospital-id: hospital-id,
        patient: patient,
        rating: rating,
        comment: comment,
        timestamp: stacks-block-height,
        verified: true
      }
    )
    
    ;; Record patient rating history
    (map-set patient-ratings rating-key rating-id)
    
    ;; Update hospital ratings list
    (match (map-get? hospital-ratings hospital-id)
      current-ratings
      (map-set hospital-ratings hospital-id (unwrap! (as-max-len? (append current-ratings rating-id) u200) ERR_INVALID_INPUT))
      (map-set hospital-ratings hospital-id (list rating-id))
    )
    
    ;; Update rating counter
    (var-set rating-counter rating-id)
    
    ;; Update hospital statistics and reputation
    (try! (update-hospital-statistics hospital-id rating))
    
    (ok rating-id)
  )
)

;; Update hospital information (only by hospital owner)
(define-public (update-hospital-info
  (hospital-id uint)
  (name (string-ascii 100))
  (address (string-ascii 200))
  (specialties (string-ascii 300))
)
  (match (map-get? hospitals hospital-id)
    hospital
    (begin
      (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
      (asserts! (is-eq tx-sender (get owner hospital)) ERR_UNAUTHORIZED)
      (asserts! (> (len name) u0) ERR_INVALID_INPUT)
      (asserts! (<= (len name) MAX_NAME_LENGTH) ERR_INVALID_INPUT)
      (asserts! (> (len address) u0) ERR_INVALID_INPUT)
      (asserts! (<= (len address) MAX_ADDRESS_LENGTH) ERR_INVALID_INPUT)
      (asserts! (<= (len specialties) MAX_SPECIALTIES_LENGTH) ERR_INVALID_INPUT)
      
      (map-set hospitals hospital-id (merge hospital 
        {
          name: name,
          address: address,
          specialties: specialties
        }
      ))
      (ok true)
    )
    ERR_NOT_FOUND
  )
)

;; Private Functions

;; Update hospital statistics and calculate reputation
(define-private (update-hospital-statistics (hospital-id uint) (new-rating uint))
  (match (map-get? hospitals hospital-id)
    hospital
    (match (map-get? hospital-stats hospital-id)
      stats
      (let
        (
          (updated-stats (update-rating-stats stats new-rating))
          (new-total (+ (get total-ratings hospital) u1))
          (new-total-score (+ (get total-score updated-stats) u0))
          (new-average (if (> new-total u0) (/ new-total-score new-total) u0))
          (new-reputation (calculate-reputation-score updated-stats new-total))
        )
        
        ;; Update hospital statistics
        (map-set hospital-stats hospital-id updated-stats)
        
        ;; Update hospital record
        (map-set hospitals hospital-id (merge hospital
          {
            total-ratings: new-total,
            average-rating: new-average,
            reputation-score: new-reputation
          }
        ))
        (ok true)
      )
      ERR_NOT_FOUND
    )
    ERR_NOT_FOUND
  )
)

;; Update rating statistics based on new rating
(define-private (update-rating-stats (stats { one-star: uint, two-star: uint, three-star: uint, four-star: uint, five-star: uint, total-score: uint }) (rating uint))
  (let
    (
      (new-total-score (+ (get total-score stats) rating))
    )
    (if (is-eq rating u1)
      (merge stats { one-star: (+ (get one-star stats) u1), total-score: new-total-score })
      (if (is-eq rating u2)
        (merge stats { two-star: (+ (get two-star stats) u1), total-score: new-total-score })
        (if (is-eq rating u3)
          (merge stats { three-star: (+ (get three-star stats) u1), total-score: new-total-score })
          (if (is-eq rating u4)
            (merge stats { four-star: (+ (get four-star stats) u1), total-score: new-total-score })
            (merge stats { five-star: (+ (get five-star stats) u1), total-score: new-total-score })
          )
        )
      )
    )
  )
)

;; Calculate reputation score (weighted algorithm)
(define-private (calculate-reputation-score (stats { one-star: uint, two-star: uint, three-star: uint, four-star: uint, five-star: uint, total-score: uint }) (total-ratings uint))
  (let
    (
      (five-weight (* (get five-star stats) u100))
      (four-weight (* (get four-star stats) u80))
      (three-weight (* (get three-star stats) u60))
      (two-weight (* (get two-star stats) u40))
      (one-weight (* (get one-star stats) u20))
      (weighted-sum (+ five-weight four-weight three-weight two-weight one-weight))
    )
    (if (> total-ratings u0)
      (/ weighted-sum total-ratings)
      u0
    )
  )
)

;; Read-Only Functions

;; Get hospital information by ID
(define-read-only (get-hospital-info (hospital-id uint))
  (map-get? hospitals hospital-id)
)

;; Get hospital reputation score
(define-read-only (get-reputation-score (hospital-id uint))
  (match (map-get? hospitals hospital-id)
    hospital (some (get reputation-score hospital))
    none
  )
)

;; Get all ratings for a hospital
(define-read-only (get-hospital-ratings (hospital-id uint))
  (map-get? hospital-ratings hospital-id)
)

;; Get specific rating details
(define-read-only (get-rating-info (rating-id uint))
  (map-get? ratings rating-id)
)

;; Get hospital statistics
(define-read-only (get-hospital-stats (hospital-id uint))
  (map-get? hospital-stats hospital-id)
)

;; Get total number of registered hospitals
(define-read-only (get-total-hospitals)
  (var-get hospital-counter)
)

;; Get total number of ratings submitted
(define-read-only (get-total-ratings)
  (var-get rating-counter)
)

;; Check if hospital is verified
(define-read-only (is-hospital-verified (hospital-id uint))
  (match (map-get? hospitals hospital-id)
    hospital (get verified hospital)
    false
  )
)

;; Check if patient has already rated a hospital
(define-read-only (has-patient-rated (patient principal) (hospital-id uint))
  (is-some (map-get? patient-ratings { patient: patient, hospital-id: hospital-id }))
)

;; Get contract status
(define-read-only (get-contract-status)
  (var-get contract-active)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  CONTRACT_OWNER
)

;; title: hospital-reputation
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

