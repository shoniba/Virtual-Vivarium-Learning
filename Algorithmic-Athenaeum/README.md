# Cyber Academy Training Smart Contract

A blockchain-based educational platform built on Clarity that enables cadets to enroll in training courses, track progress, earn knowledge points, and receive stipends upon course completion.

## Overview

The Cyber Academy smart contract provides a decentralized learning management system where students (cadets) can participate in structured training programs. The contract manages enrollment, course progression, certification issuance, and financial rewards through a scholarship pool.

## Features

### Cadet Management
- Register as a new cadet in the academy
- Track individual knowledge points and study sessions
- Monitor scholar rank progression
- View complete cadet profiles and statistics

### Course System
- Start training courses with customizable lesson targets
- Set course deadlines and discipline names
- Submit lesson progress incrementally
- Automatic course completion detection
- Track multiple courses per cadet

### Certification & Rewards
- Automatic certification issuance upon course completion
- Stipend calculation based on course difficulty
- Withdraw earned stipends from scholarship pool
- Support for up to 10 certifications per cadet

### Administrative Functions
- Fund the scholarship pool
- Transfer headmaster authority
- View academy-wide statistics

## Contract Structure

### Data Variables
- `academy-headmaster`: Principal address of the academy administrator
- `scholarship-pool`: Total funds available for stipends
- `cadet-enrollment`: Total number of enrolled cadets

### Data Maps
- `academy-cadets`: Stores cadet profiles and statistics
- `training-courses`: Tracks course details and progress
- `scholar-certifications`: Maintains certification records

## Public Functions

### enroll-as-cadet
Registers a new cadet in the academy system.

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-CADET-EXISTS`: Cadet already enrolled

### start-training-course
Creates a new training course for the calling cadet.

**Parameters:**
- `lesson-goal` (uint): Target number of lessons
- `deadline` (uint): Course deadline timestamp
- `discipline` (string-ascii 20): Course discipline name

**Returns:** Course ID on success

**Errors:**
- `ERR-CADET-NOT-FOUND`: Cadet not enrolled
- `ERR-INVALID-TARGET`: Invalid parameters

### submit-lesson-progress
Records lesson completions and updates cadet statistics.

**Parameters:**
- `course-id` (uint): Target course identifier
- `lessons-done` (uint): Number of lessons completed

**Returns:** Object containing completion status and points

**Errors:**
- `ERR-CADET-NOT-FOUND`: Cadet not enrolled
- `ERR-INVALID-SUBMISSION`: Invalid lesson count
- `ERR-INVALID-COURSE`: Course not found
- `ERR-INVALID-TARGET`: Course already passed or deadline exceeded

### withdraw-course-stipend
Allows cadets to claim stipends for completed courses.

**Parameters:**
- `course-id` (uint): Completed course identifier

**Returns:** Stipend amount withdrawn

**Errors:**
- `ERR-CADET-NOT-FOUND`: Cadet not enrolled
- `ERR-INVALID-COURSE`: Course not found
- `ERR-INVALID-TARGET`: Course not passed
- `ERR-SCHOLARSHIP-EMPTY`: Insufficient scholarship funds

### fund-scholarship-pool
Adds funds to the scholarship pool (headmaster only).

**Parameters:**
- `amount` (uint): Amount to add

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-HEADMASTER-ONLY`: Caller not headmaster
- `ERR-INVALID-DEPOSIT`: Invalid amount

### appoint-new-headmaster
Transfers headmaster authority (headmaster only).

**Parameters:**
- `new-headmaster` (principal): New headmaster address

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-HEADMASTER-ONLY`: Caller not headmaster or same as current

## Read-Only Functions

### get-cadet-profile
Retrieves complete profile for a cadet.

**Parameters:**
- `cadet` (principal): Cadet address

**Returns:** Cadet profile object or none

### get-course-progress
Retrieves course details and progress.

**Parameters:**
- `cadet` (principal): Cadet address
- `course-id` (uint): Course identifier

**Returns:** Course data object or none

### get-cadet-certifications
Retrieves all certifications for a cadet.

**Parameters:**
- `cadet` (principal): Cadet address

**Returns:** List of certifications or none

### get-academy-statistics
Retrieves academy-wide statistics.

**Returns:** Object containing total cadets and scholarship balance

## Calculation Formulas

### Knowledge Points
Points earned per submission: `lessons-done * 10`

### Scholar Rank
Rank calculation: `1 + (total-points / 1000)`

### Course Stipend
Stipend calculation: `100 * (lesson-goal / 100)`

## Error Codes

- `u100`: ERR-HEADMASTER-ONLY
- `u101`: ERR-CADET-EXISTS
- `u102`: ERR-CADET-NOT-FOUND
- `u103`: ERR-INVALID-TARGET
- `u104`: ERR-SCHOLARSHIP-EMPTY
- `u105`: ERR-INVALID-DEPOSIT
- `u106`: ERR-INVALID-SUBMISSION
- `u107`: ERR-INVALID-COURSE

## Limitations

- Maximum 10 certifications per cadet
- Discipline names limited to 20 ASCII characters
- Certification names limited to 30 ASCII characters
- Courses must have future deadlines
- Progress cannot be submitted after deadline
- Stipends can only be withdrawn once per course

## Usage Example

```clarity
;; Enroll as a cadet
(contract-call? .cyber-academy enroll-as-cadet)

;; Start a new course
(contract-call? .cyber-academy start-training-course u100 u1735689600 "Blockchain Dev")

;; Submit progress
(contract-call? .cyber-academy submit-lesson-progress u1 u25)

;; Withdraw stipend after completion
(contract-call? .cyber-academy withdraw-course-stipend u1)
```
