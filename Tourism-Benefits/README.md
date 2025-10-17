# Tourism Experience Management & Analytics Smart Contract

## Overview

This blockchain-based smart contract provides a comprehensive platform for tourism businesses to manage visitor experiences, track real-time analytics, monitor capacity, process ratings, manage loyalty programs, and generate business intelligence reports for data-driven decision making.

## Features

### Core Functionality
- Destination management with operational metrics
- Real-time visitor tracking and capacity monitoring
- Rating and review system
- Loyalty points program with tier-based rewards
- Daily and monthly analytics aggregation
- Business intelligence reporting
- Emergency shutdown capabilities

### Key Capabilities
- Create and manage tourism destinations
- Record visitor check-ins with ratings and reviews
- Track occupancy and capacity limits
- Calculate popularity scores and occupancy rates
- Generate comprehensive business reports
- Verify visitor accounts
- Manage destination operational status

## Constants

### Error Codes
- `ERR-UNAUTHORIZED-ACCESS (u100)` - Unauthorized operation attempt
- `ERR-INVALID-DESTINATION-DATA (u101)` - Invalid destination information
- `ERR-INVALID-VISITOR-DATA (u102)` - Invalid visitor information
- `ERR-RATING-OUT-OF-RANGE (u103)` - Rating not between 1-5
- `ERR-DUPLICATE-ENTRY (u104)` - Duplicate entry detected
- `ERR-NOT-FOUND (u105)` - Resource not found
- `ERR-INVALID-NUMBER (u106)` - Invalid numerical value
- `ERR-CAPACITY-EXCEEDED (u107)` - Maximum capacity reached

### Platform Configuration
- Maximum destinations: 100
- Maximum entry fee: 1,000,000
- Maximum visit duration: 86,400 blocks
- Loyalty points for high ratings (4-5 stars): 10 points
- Loyalty points for base ratings (1-3 stars): 5 points
- Blocks per day: 144
- Minimum rating threshold: 3

## Data Structures

### Destinations Map
Stores complete destination information including:
- Name, category, and location
- Entry fee and capacity limits
- Current occupancy and total visits
- Revenue and rating statistics
- Active status and creation timestamp

### Visitor Profiles Map
Tracks visitor information including:
- Visit count and total spending
- Preferred categories
- Last visit timestamp
- Loyalty points and verification status

### Visit Records Map
Records individual visit details:
- Visitor address and destination ID
- Check-in time and duration
- Amount paid and rating
- Optional review text

### Analytics Maps
- Daily analytics per destination
- Monthly business intelligence reports

## Public Functions

### Administrative Functions (Owner Only)

#### create-destination
Creates a new tourism destination.

Parameters:
- `name` (string-ascii 100) - Destination name
- `category` (string-ascii 50) - Category classification
- `location` (string-ascii 100) - Physical location
- `entry-fee` (uint) - Admission cost
- `max-capacity` (uint) - Maximum visitor capacity

Returns: Destination ID

#### set-destination-status
Toggles destination operational status.

Parameters:
- `destination-id` (uint) - Target destination
- `status` (bool) - Active status

Returns: Success boolean

#### verify-visitor
Verifies a visitor account.

Parameters:
- `visitor-address` (principal) - Visitor to verify

Returns: Success boolean

#### shutdown-all-destinations
Emergency shutdown of all active destinations.

Returns: Success boolean

#### reactivate-all-destinations
Reactivates all destinations after shutdown.

Returns: Success boolean

### Visitor Functions

#### record-visit
Records a visitor experience with ratings and reviews.

Parameters:
- `destination-id` (uint) - Target destination
- `duration` (uint) - Visit duration in blocks
- `rating` (uint) - Rating from 1-5
- `review` (optional string-ascii 500) - Optional review text

Returns: Visit ID

Automatically:
- Charges entry fee
- Updates destination statistics
- Awards loyalty points
- Updates daily analytics
- Increments occupancy

#### checkout-visitor
Processes visitor checkout and decrements occupancy.

Parameters:
- `destination-id` (uint) - Destination to check out from

Returns: Success boolean

## Read-Only Functions

### get-destination
Retrieves complete destination information.

Parameters:
- `destination-id` (uint)

Returns: Destination data or none

### get-visitor-profile
Retrieves visitor profile data.

Parameters:
- `visitor-address` (principal)

Returns: Visitor profile or none

### get-visit-record
Retrieves specific visit record.

Parameters:
- `visit-id` (uint)

Returns: Visit record or none

### get-daily-metrics
Retrieves daily performance metrics.

Parameters:
- `date` (uint) - Day number
- `destination-id` (uint)

Returns: Daily analytics data

### get-monthly-report
Retrieves monthly business report.

Parameters:
- `year` (uint)
- `month` (uint)
- `destination-id` (uint)

Returns: Monthly report data

### get-platform-stats
Returns platform-wide statistics including:
- Total visitors
- Total destinations
- Platform revenue
- Next visit and destination IDs

### get-occupancy-rate
Calculates destination occupancy percentage.

Parameters:
- `destination-id` (uint)

Returns: Occupancy rate (0-100)

### get-loyalty-tier
Determines visitor loyalty tier based on points.

Parameters:
- `visitor-address` (principal)

Returns: Tier name (bronze/silver/gold/platinum)

Tier Thresholds:
- Bronze: 0-19 points
- Silver: 20-49 points
- Gold: 50-99 points
- Platinum: 100+ points

### get-popularity-score
Computes weighted popularity score for destination.

Parameters:
- `destination-id` (uint)

Returns: Popularity score

Formula: (visits × 3) + (rating × 2) + (revenue / 1000)

### get-visit-count
Returns total visit count for destination.

Parameters:
- `destination-id` (uint)

Returns: Visit count

### get-business-report
Generates comprehensive business intelligence report.

Parameters:
- `destination-id` (uint)

Returns: Complete business report including:
- Full destination data
- Occupancy rate
- Popularity score
- Average revenue per visit

## Usage Examples

### Creating a Destination
```clarity
(contract-call? .tourism-contract create-destination
  "Beach Paradise"
  "Beach Resort"
  "Coastal Region"
  u50000
  u200
)
```

### Recording a Visit
```clarity
(contract-call? .tourism-contract record-visit
  u1
  u1440
  u5
  (some "Amazing experience!")
)
```

### Checking Out
```clarity
(contract-call? .tourism-contract checkout-visitor u1)
```

### Viewing Platform Statistics
```clarity
(contract-call? .tourism-contract get-platform-stats)
```

## Security Considerations

- Only contract owner can create destinations and verify visitors
- Capacity limits prevent overcrowding
- Input validation on all user-provided data
- Protected against zero-division errors
- Occupancy tracking prevents negative values

## Analytics and Reporting

The contract provides multiple levels of analytics:

1. Real-time metrics: Current occupancy, instant ratings
2. Daily aggregation: Visitor counts, revenue, average duration and ratings
3. Monthly reports: Comprehensive business intelligence
4. Platform-wide statistics: Total visitors, destinations, and revenue
5. Calculated metrics: Popularity scores, occupancy rates, loyalty tiers

## Loyalty Program

Visitors earn points based on ratings:
- Ratings 1-3: 5 points per visit
- Ratings 4-5: 10 points per visit

Points determine loyalty tier, which can be used for special privileges or discounts in extended implementations.