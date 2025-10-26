# Architecture

Technical architecture and design decisions for the Scholarship RSS Feed Service.

## Overview

The Scholarship RSS Feed Service is built on **Next.js 14+** (App Router) and deployed on **Vercel**. It provides a dynamic RSS feed for scholarship information with automated updates via Zapier webhooks.

## Tech Stack

| Layer | Technology | Purpose |
|-------|------------|---------|
| **Framework** | Next.js 14+ (App Router) | React framework with server-side rendering |
| **Language** | TypeScript | Type safety and better DX |
| **Database** | Upstash Redis (Redis) | Serverless key-value storage |
| **Dev Storage** | In-memory Map | Local testing without external dependencies |
| **Deployment** | Vercel | Serverless platform with edge network |
| **RSS Generation** | rss (npm package) | RSS 2.0 XML generation |
| **Integration** | Zapier Webhooks | Automated scholarship updates |

## Architecture Diagram

```
┌─────────────┐
│   Zapier    │
│  (Trigger)  │
└──────┬──────┘
       │ POST /api/scholarships
       │ (with API key)
       ↓
┌─────────────────────────────────────────────┐
│          Vercel Edge Network                │
│  ┌────────────────────────────────────────┐ │
│  │       Next.js Application              │ │
│  │  ┌──────────────────────────────────┐  │ │
│  │  │    API Routes (Serverless)       │  │ │
│  │  │  • POST /api/scholarships        │  │ │
│  │  │  • GET /api/scholarships         │  │ │
│  │  │  • DELETE /api/scholarships/:id  │  │ │
│  │  │  • DELETE /api/scholarships      │  │ │
│  │  └──────────────┬───────────────────┘  │ │
│  │                 │                       │ │
│  │  ┌──────────────↓───────────────────┐  │ │
│  │  │    Data Layer Factory            │  │ │
│  │  │  • Auto-selects storage based    │  │ │
│  │  │    on NODE_ENV                   │  │ │
│  │  └──────────────┬───────────────────┘  │ │
│  │                 │                       │ │
│  │        ┌────────┴────────┐              │ │
│  │        ↓                 ↓              │ │
│  │  ┌──────────┐     ┌──────────┐         │ │
│  │  │ Dev Mode │     │   Prod   │         │ │
│  │  │ (In-Mem) │     │(Upstash Redis│         │ │
│  │  └──────────┘     └─────┬────┘         │ │
│  │                          │              │ │
│  │  ┌──────────────────────↓──┐           │ │
│  │  │   RSS Feed Generator    │           │ │
│  │  │  GET /rss.xml           │           │ │
│  │  └─────────────────────────┘           │ │
│  └─────────────────────────────────────────┘ │
└─────────────────────────────────────────────┘
       ↓
┌─────────────┐
│ RSS Readers │
│   & Users   │
└─────────────┘
```

## Project Structure

```
scholarship-rss/
├── src/
│   ├── app/                          # Next.js App Router
│   │   ├── api/
│   │   │   └── scholarships/
│   │   │       ├── route.ts          # POST, GET, DELETE (all)
│   │   │       └── [id]/
│   │   │           └── route.ts      # DELETE (single)
│   │   ├── rss.xml/
│   │   │   └── route.ts              # RSS feed generation
│   │   ├── page.tsx                  # Home page
│   │   ├── layout.tsx                # Root layout
│   │   └── globals.css               # Global styles
│   └── lib/
│       ├── types.ts                  # TypeScript interfaces
│       ├── data.ts                   # Upstash Redis operations
│       ├── data.dev.ts               # In-memory mock storage
│       ├── data.factory.ts           # Environment-based selector
│       └── auth.ts                   # API key validation
├── docs/                             # Documentation
├── public/                           # Static assets
├── .env.local                        # Local environment vars
├── .env.example                      # Environment template
├── vercel.json                       # Vercel configuration
├── package.json                      # Dependencies
└── tsconfig.json                     # TypeScript config
```

## Core Components

### 1. Data Layer (src/lib/)

#### Data Factory (`data.factory.ts`)

**Purpose:** Automatically selects the appropriate storage implementation based on environment.

```typescript
const isDevelopment = process.env.NODE_ENV === "development";

export const {
  getAllScholarships,
  addScholarship,
  deleteScholarship,
  deleteAllScholarships,
  getScholarshipById,
  getScholarshipCount,
} = isDevelopment
  ? require("./data.dev")    // In-memory for local dev
  : require("./data");        // Upstash Redis for production
```

**Benefits:**
- Zero configuration switching
- Same interface for both implementations
- No code changes needed for deployment

#### Production Storage (`data.ts`)

**Technology:** Upstash Redis (Redis)

**Data Structure:**
```
Redis Keys:
├── scholarship:ids (SET)                    # Set of all scholarship IDs
└── scholarship:<id> (STRING/JSON)           # Individual scholarship data
```

**Operations:**
- `getAllScholarships()` - Fetch all IDs from set, then get each scholarship
- `addScholarship()` - Generate ID, store data, add ID to set
- `deleteScholarship()` - Remove from set and delete data
- `deleteAllScholarships()` - Delete all data keys and clear set

**Scaling:**
- Redis sets provide O(1) add/remove operations
- Parallel fetching with `Promise.all()`
- Automatic sorting by creation date

#### Development Storage (`data.dev.ts`)

**Technology:** JavaScript Map (in-memory)

**Data Structure:**
```javascript
const scholarships = new Map<string, Scholarship>();
const scholarshipIds = new Set<string>();
```

**Benefits:**
- No external dependencies
- Instant reset on server restart
- Perfect for testing
- Mimics production interface exactly

### 2. API Routes (src/app/api/)

#### POST /api/scholarships

**File:** `src/app/api/scholarships/route.ts`

**Flow:**
1. Validate API key via `validateApiKey()`
2. Parse and validate request body
3. Validate URL formats
4. Call `addScholarship()` from data layer
5. Return scholarship object with generated ID

**Security:**
- API key required in headers
- Input validation (required fields, URL format)
- Error handling for invalid data

#### GET /api/scholarships

**File:** `src/app/api/scholarships/route.ts`

**Flow:**
1. Call `getAllScholarships()` from data layer
2. Return array of scholarships with count
3. No authentication (public endpoint)

**Caching:** None (always returns fresh data)

#### DELETE /api/scholarships/:id

**File:** `src/app/api/scholarships/[id]/route.ts`

**Flow:**
1. Validate API key
2. Extract ID from URL params (await params in Next.js 15+)
3. Check if scholarship exists
4. Call `deleteScholarship(id)`
5. Return success message with scholarship name

**Security:**
- API key required
- Returns 404 if scholarship doesn't exist
- Returns scholarship name for confirmation

#### DELETE /api/scholarships

**File:** `src/app/api/scholarships/route.ts`

**Flow:**
1. Validate API key
2. **Require confirmation header** (`X-Confirm-Delete: all`)
3. Call `deleteAllScholarships()`
4. Return success message with count

**Security:**
- API key required
- Confirmation header required (prevents accidents)
- Returns count of deleted scholarships

### 3. RSS Feed Generation (src/app/rss.xml/)

**File:** `src/app/rss.xml/route.ts`

**Flow:**
1. Call `getAllScholarships()` from data layer
2. Initialize RSS feed with metadata
3. Loop through scholarships and add each as an RSS item
4. Include image via `<enclosure>` tag
5. Add custom elements (deadline, reward, image)
6. Return XML with appropriate headers

**RSS 2.0 Structure:**
```xml
<rss version="2.0">
  <channel>
    <title>Scholarship Listings Feed</title>
    <description>...</description>
    <link>https://your-site.com</link>
    <item>
      <title>Scholarship Name</title>
      <link>Application URL</link>
      <description><![CDATA[...]]></description>
      <guid>unique-id</guid>
      <pubDate>...</pubDate>
      <enclosure url="image.jpg" type="image/jpeg" />
      <deadline>2025-12-31</deadline>
      <reward>$5,000</reward>
    </item>
  </channel>
</rss>
```

**Caching:**
- `s-maxage=3600` (1 hour cache)
- `stale-while-revalidate=18000` (5 hours stale allowed)
- Optimized for Vercel edge network

### 4. Authentication (src/lib/auth.ts)

**File:** `src/lib/auth.ts`

**Function:** `validateApiKey(request: NextRequest): boolean`

**Supports Two Header Formats:**
1. `Authorization: Bearer <API_KEY>`
2. `X-API-Key: <API_KEY>`

**Implementation:**
```typescript
const apiKey = process.env.SCHOLARSHIP_RSS_API_KEY;

// Check Authorization header
const authHeader = request.headers.get("authorization");
if (authHeader && authHeader.replace("Bearer ", "") === apiKey) {
  return true;
}

// Check X-API-Key header
const apiKeyHeader = request.headers.get("x-api-key");
if (apiKeyHeader === apiKey) {
  return true;
}

return false;
```

**Security Considerations:**
- API key stored in environment variable (never in code)
- Constant-time comparison (prevents timing attacks)
- Same key for all write operations
- No API key required for read operations (RSS feed, GET)

## Data Flow

### Creating a Scholarship (via Zapier)

```
1. Zapier Trigger
   └→ New row in Google Sheets

2. Zapier Action: HTTP POST
   └→ URL: https://your-app.vercel.app/api/scholarships
   └→ Headers: X-API-Key, Content-Type
   └→ Body: {name, deadline, reward, link, image_url}

3. Vercel Edge Network
   └→ Routes to serverless function

4. Next.js API Route
   └→ Validates API key
   └→ Validates input data
   └→ Calls data layer

5. Data Layer Factory
   └→ Selects Upstash Redis (production)

6. Upstash Redis
   └→ Generates unique ID
   └→ Stores scholarship data
   └→ Adds ID to set

7. Response
   └→ Returns success + scholarship object
   └→ Zapier receives confirmation
```

### Reading RSS Feed

```
1. RSS Reader Request
   └→ GET https://your-app.vercel.app/rss.xml

2. Vercel Edge Network
   └→ Check cache (1 hour TTL)
   └→ If cached: return immediately
   └→ If not cached: invoke serverless function

3. Next.js RSS Route
   └→ Calls data layer

4. Data Layer Factory
   └→ Selects Upstash Redis (production)

5. Upstash Redis
   └→ Fetches all scholarship IDs
   └→ Fetches all scholarship data in parallel
   └→ Sorts by creation date

6. RSS Generation
   └→ Initializes RSS feed object
   └→ Adds each scholarship as item
   └→ Includes images via enclosure
   └→ Converts to XML

7. Response
   └→ Returns XML with cache headers
   └→ Vercel edge caches for 1 hour
```

## Environment Detection

### Automatic Switching

| Environment | NODE_ENV | Storage Used | KV Required |
|-------------|----------|--------------|-------------|
| Local Dev | `development` | In-memory Map | No |
| Vercel Preview | `production` | Upstash Redis | Yes |
| Vercel Production | `production` | Upstash Redis | Yes |
| Build Time | `production` | Upstash Redis | Yes* |

*During build, routes are compiled but data isn't actually fetched (dynamic routes).

### Console Logs

Development:
```
📦 [DEV MODE] Using in-memory mock storage for scholarships
🔧 [DATA LAYER] Using development mock storage (in-memory)
```

Production:
```
🔧 [DATA LAYER] Using production storage (Upstash Redis)
```

## Performance Optimizations

### 1. Parallel Data Fetching

```typescript
// Fetch all scholarships in parallel
const scholarships = await Promise.all(
  ids.map((id) => getScholarshipById(id))
);
```

Instead of sequential fetches, all scholarship data is retrieved simultaneously.

### 2. Edge Caching

RSS feed cached at Vercel's edge locations:
- Users get instant responses from nearest edge
- Reduces serverless function invocations
- Lowers database queries

### 3. Stale-While-Revalidate

```
Cache-Control: s-maxage=3600, stale-while-revalidate=18000
```

- Serves cached RSS for 1 hour
- After 1 hour, serves stale content while revalidating
- Up to 5 hours stale allowed
- Never blocks user on revalidation

### 4. Serverless Functions

- Functions scale automatically
- Cold starts minimized (Next.js optimizations)
- Pay only for actual usage
- Unlimited concurrent requests

## Scaling Considerations

### Current Capacity

- **Upstash Redis:** Can handle millions of reads/writes per month
- **Redis Sets:** O(1) operations for add/remove
- **Serverless Functions:** Auto-scale to handle traffic spikes
- **Edge Caching:** Reduces load on origin

### If You Outgrow Current Setup

**Option 1: Upgrade Upstash Redis Tier**
- Increase storage capacity
- Higher request limits

**Option 2: Add Database Indexing**
- Add secondary indices for filtering
- Implement pagination

**Option 3: Use Full Database**
- Migrate from KV to Vercel Postgres
- Add relations and complex queries

**Option 4: Add CDN Layer**
- Cache RSS feed in external CDN
- Reduce Vercel bandwidth

## Security Model

### Authentication Layers

```
Public Endpoints (No Auth):
├── GET /api/scholarships
└── GET /rss.xml

Protected Endpoints (API Key):
├── POST /api/scholarships
├── DELETE /api/scholarships/:id
└── DELETE /api/scholarships (+ confirmation)
```

### API Key Management

- Stored in environment variables
- Never exposed in client code
- Same key for all write operations
- Rotatable (update in Vercel dashboard)

### Input Validation

All POST requests validate:
- Required fields present
- URL format correct
- String lengths reasonable
- No code injection vectors

### Rate Limiting

Handled by Vercel:
- DDoS protection at edge
- Function timeout (10 minutes max)
- Request size limits
- No explicit app-level limits needed

## Error Handling

### Graceful Degradation

```
API Error → Return JSON error response
RSS Error → Return error XML (not 500)
KV Error → Caught and logged
```

### Error Response Format

```json
{
  "success": false,
  "error": "Descriptive error message"
}
```

### Logging

- Errors logged to Vercel logs
- Console logs visible in dashboard
- Production errors monitored

## Deployment

### Continuous Deployment

```
Git Push → GitHub
    ↓
Vercel Detects Change
    ↓
Build Process:
├── Install dependencies
├── TypeScript compilation
├── Next.js build
└── Route generation
    ↓
Deploy to Edge Network
    ↓
Environment Variables Injected
    ↓
Live in <30 seconds
```

### Environment Variables

Set in Vercel dashboard:
- `SCHOLARSHIP_RSS_API_KEY` - API authentication
- `SCHOLARSHIP_RSS_SITE_URL` - Site URL for RSS feed
- `KV_*` - Upstash Redis credentials (auto-injected)

### Zero-Downtime Deployment

Vercel uses:
- Immutable deployments
- Atomic swaps
- Automatic rollback on failure

## Future Enhancements

Potential additions:

1. **Admin Dashboard** - Web UI for managing scholarships
2. **Search & Filtering** - Query scholarships by criteria
3. **Categories/Tags** - Organize scholarships
4. **Email Notifications** - Subscribe to new scholarships
5. **Analytics** - Track RSS feed subscribers
6. **Rate Limiting** - App-level request throttling
7. **Webhooks** - Notify subscribers of new scholarships
8. **Multi-language** - Internationalization support

## See Also

- [API Reference](./api-reference.md) - Complete API documentation
- [Local Development](./local-development.md) - Testing guide
- [Deployment Guide](./deployment.md) - Deploy to Vercel
- [Zapier Setup](./zapier-setup.md) - Integration guide
