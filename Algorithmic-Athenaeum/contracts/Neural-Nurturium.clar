;; Cyber Academy Training Smart Contract

;; Error codes
(define-constant ERR-HEADMASTER-ONLY (err u100))
(define-constant ERR-CADET-EXISTS (err u101))
(define-constant ERR-CADET-NOT-FOUND (err u102))
(define-constant ERR-INVALID-TARGET (err u103))
(define-constant ERR-SCHOLARSHIP-EMPTY (err u104))
(define-constant ERR-INVALID-DEPOSIT (err u105))
(define-constant ERR-INVALID-SUBMISSION (err u106))
(define-constant ERR-INVALID-COURSE (err u107))

;; Data variables
(define-data-var academy-headmaster principal tx-sender)
(define-data-var scholarship-pool uint u0)
(define-data-var cadet-enrollment uint u0)

;; Data maps
(define-map academy-cadets
    principal
    {
        knowledge-points: uint,
        study-sessions: uint,
        scholar-rank: uint,
        last-study-time: uint,
        withdrawn-stipends: uint,
        enrolled-courses: uint
    }
)

(define-map training-courses
    {cadet: principal, course-id: uint}
    {
        lesson-target: uint,
        lessons-completed: uint,
        course-deadline: uint,
        course-passed: bool,
        stipend-value: uint,
        discipline-name: (string-ascii 20)
    }
)

(define-map scholar-certifications
    principal
    (list 10 (string-ascii 30))
)

;; Public functions

;; Cadet registration
(define-public (enroll-as-cadet)
    (let
        ((new-cadet tx-sender))
        (asserts! (is-none (map-get? academy-cadets new-cadet)) ERR-CADET-EXISTS)
        (map-set academy-cadets
            new-cadet
            {
                knowledge-points: u0,
                study-sessions: u0,
                scholar-rank: u1,
                last-study-time: (unwrap-panic (get-block-info? time u0)),
                withdrawn-stipends: u0,
                enrolled-courses: u0
            }
        )
        (var-set cadet-enrollment (+ (var-get cadet-enrollment) u1))
        (ok true)
    )
)

;; Start training course
(define-public (start-training-course (lesson-goal uint) (deadline uint) (discipline (string-ascii 20)))
    (let
        ((cadet tx-sender)
         (cadet-data (unwrap! (map-get? academy-cadets cadet) ERR-CADET-NOT-FOUND))
         (course-id (+ (get enrolled-courses cadet-data) u1)))
        
        (asserts! (> lesson-goal u0) ERR-INVALID-TARGET)
        (asserts! (> deadline (unwrap-panic (get-block-info? time u0))) ERR-INVALID-TARGET)
        (asserts! (<= (len discipline) u20) ERR-INVALID-TARGET)
        
        (map-set training-courses
            {cadet: cadet, course-id: course-id}
            {
                lesson-target: lesson-goal,
                lessons-completed: u0,
                course-deadline: deadline,
                course-passed: false,
                stipend-value: (compute-course-stipend lesson-goal),
                discipline-name: discipline
            }
        )
        
        (map-set academy-cadets
            cadet
            (merge cadet-data {enrolled-courses: course-id})
        )
        (ok course-id)
    )
)

;; Log study progress
(define-public (submit-lesson-progress (course-id uint) (lessons-done uint))
    (let
        ((cadet tx-sender)
         (cadet-data (unwrap! (map-get? academy-cadets cadet) ERR-CADET-NOT-FOUND)))
        
        (asserts! (> lessons-done u0) ERR-INVALID-SUBMISSION)
        (asserts! (<= course-id (get enrolled-courses cadet-data)) ERR-INVALID-COURSE)
        
        (let
            ((course-data (unwrap! (map-get? training-courses {cadet: cadet, course-id: course-id}) ERR-INVALID-COURSE))
             (timestamp (unwrap-panic (get-block-info? time u0))))
            
            (asserts! (not (get course-passed course-data)) ERR-INVALID-TARGET)
            (asserts! (<= timestamp (get course-deadline course-data)) ERR-INVALID-TARGET)
            
            (let
                ((total-lessons (+ (get lessons-completed course-data) lessons-done))
                 (target-reached (>= total-lessons (get lesson-target course-data)))
                 (points-earned (compute-knowledge-points lessons-done))
                 (updated-points (+ (get knowledge-points cadet-data) points-earned)))
                
                ;; Update course
                (map-set training-courses
                    {cadet: cadet, course-id: course-id}
                    (merge course-data {
                        lessons-completed: total-lessons,
                        course-passed: target-reached
                    })
                )
                
                ;; Update cadet
                (map-set academy-cadets
                    cadet
                    (merge cadet-data {
                        knowledge-points: updated-points,
                        study-sessions: (+ (get study-sessions cadet-data) u1),
                        last-study-time: timestamp,
                        scholar-rank: (compute-scholar-rank updated-points)
                    })
                )
                
                ;; Award certification if target reached
                (begin
                    (if target-reached
                        (issue-scholar-certification cadet (get discipline-name course-data))
                        true
                    )
                    
                    (ok {
                        completed: total-lessons,
                        passed: target-reached,
                        points: updated-points
                    })
                )
            )
        )
    )
)

;; Claim course stipend
(define-public (withdraw-course-stipend (course-id uint))
    (let
        ((cadet tx-sender)
         (cadet-data (unwrap! (map-get? academy-cadets cadet) ERR-CADET-NOT-FOUND)))
        
        (asserts! (<= course-id (get enrolled-courses cadet-data)) ERR-INVALID-COURSE)
        
        (let
            ((course-data (unwrap! (map-get? training-courses {cadet: cadet, course-id: course-id}) ERR-INVALID-COURSE)))
            
            (asserts! (get course-passed course-data) ERR-INVALID-TARGET)
            (asserts! (>= (var-get scholarship-pool) (get stipend-value course-data)) ERR-SCHOLARSHIP-EMPTY)
            
            ;; Transfer stipend
            (var-set scholarship-pool (- (var-get scholarship-pool) (get stipend-value course-data)))
            (map-set academy-cadets
                cadet
                (merge cadet-data {
                    withdrawn-stipends: (+ (get withdrawn-stipends cadet-data) (get stipend-value course-data))
                })
            )
            
            (ok (get stipend-value course-data))
        )
    )
)

;; Private functions

(define-private (compute-course-stipend (lesson-goal uint))
    (let
        ((stipend-multiplier u100))
        (* stipend-multiplier (/ lesson-goal u100))
    )
)

(define-private (compute-knowledge-points (lessons-done uint))
    (* lessons-done u10)
)

(define-private (compute-scholar-rank (total-points uint))
    (+ u1 (/ total-points u1000))
)

(define-private (issue-scholar-certification (cadet principal) (cert-name (string-ascii 30)))
    (let
        ((current-certs (default-to (list) (map-get? scholar-certifications cadet))))
        (map-set scholar-certifications
            cadet
            (unwrap-panic (as-max-len? (append current-certs cert-name) u10))
        )
    )
)

;; Read-only functions

(define-read-only (get-cadet-profile (cadet principal))
    (map-get? academy-cadets cadet)
)

(define-read-only (get-course-progress (cadet principal) (course-id uint))
    (map-get? training-courses {cadet: cadet, course-id: course-id})
)

(define-read-only (get-cadet-certifications (cadet principal))
    (map-get? scholar-certifications cadet)
)

(define-read-only (get-academy-statistics)
    {
        total-cadets: (var-get cadet-enrollment),
        scholarship-balance: (var-get scholarship-pool)
    }
)

;; Administrative functions

(define-public (fund-scholarship-pool (amount uint))
    (begin
        (asserts! (is-eq tx-sender (var-get academy-headmaster)) ERR-HEADMASTER-ONLY)
        (asserts! (> amount u0) ERR-INVALID-DEPOSIT)
        (var-set scholarship-pool (+ (var-get scholarship-pool) amount))
        (ok true)
    )
)

(define-public (appoint-new-headmaster (new-headmaster principal))
    (begin
        (asserts! (is-eq tx-sender (var-get academy-headmaster)) ERR-HEADMASTER-ONLY)
        (asserts! (not (is-eq new-headmaster (var-get academy-headmaster))) ERR-HEADMASTER-ONLY)
        (var-set academy-headmaster new-headmaster)
        (ok true)
    )
)