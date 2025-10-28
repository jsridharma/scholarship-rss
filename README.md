# Scholarship RSS Feed Service

A dynamic RSS feed service for scholarship information, hosted on Vercel with Next.js 14+ and TypeScript. Features automated updates via Zapier integration and secure API endpoints.

## Quick Links

- **[Quick Start Guide](./QUICKSTART.md)** - Get up and running in 5 minutes
- **[Complete Documentation](./docs/)** - All guides and references
- **[API Reference](./docs/api-reference.md)** - Complete API documentation
- **[Local Development](./docs/local-development.md)** - Test locally without Vercel KV
- **[Deployment Guide](./docs/deployment.md)** - Deploy to Vercel
- **[Zapier Setup](./docs/zapier-setup.md)** - Automate with Zapier

## Features

- **Dynamic RSS Feed**: Machine-readable RSS feed at `/rss.xml` with scholarship details
- **Secure API Endpoint**: Protected POST endpoint for Zapier to add scholarships
- **Vercel KV Storage**: Persistent serverless database for scholarship data
- **Image Support**: RSS feed includes scholarship images via enclosure tags
- **Fully Typed**: Complete TypeScript implementation for type safety
- **Production Ready**: Configured for Vercel deployment with proper caching

## Architecture

```
scholarship-rss/
├── src/
│   ├── app/
│   │   ├── api/
│   │   │   └── scholarships/
│   │   │       └── route.ts       # POST endpoint for Zapier
│   │   └── rss.xml/
│   │       └── route.ts           # RSS feed generation
│   └── lib/
│       ├── types.ts               # TypeScript interfaces
│       ├── data.ts                # Vercel KV operations
│       └── auth.ts                # API key validation
├── .env.local                     # Local environment variables
├── .env.example                   # Environment template
└── vercel.json                    # Vercel configuration
```

## Setup Instructions

### 1. Clone and Install

```bash
git clone <repository-url>
cd scholarship-rss
npm install
```

### 2. Set Up Vercel KV

1. Create a Vercel account at [vercel.com](https://vercel.com)
2. Create a new project and import this repository
3. Go to the **Storage** tab in your Vercel project
4. Create a new **KV Database**
5. Copy the environment variables provided by Vercel

### 3. Configure Environment Variables

Copy the example environment file:

```bash
cp .env.example .env.local
```

Update `.env.local` with your values:

```env
# Upstash Redis (from Upstash console)
SCHOLARSHIP_RSS_KV_URL=your-redis-url
SCHOLARSHIP_RSS_KV_REST_API_URL=your-redis-rest-url
SCHOLARSHIP_RSS_KV_REST_API_TOKEN=your-redis-rest-token
SCHOLARSHIP_RSS_KV_REST_API_READ_ONLY_TOKEN=your-redis-read-only-token

# Generate a secure API key
SCHOLARSHIP_RSS_API_KEY=your-secret-api-key-here

# Your site URL
SCHOLARSHIP_RSS_SITE_URL=http://localhost:3000

# Max scholarships (optional, defaults to 100)
SCHOLARSHIP_RSS_MAX_SCHOLARSHIPS=100
```

**Generate a secure API key:**

```bash
openssl rand -base64 32
```

### 4. Add Environment Variables to Vercel

In your Vercel project dashboard:

1. Go to **Settings** → **Environment Variables**
2. Add all the KV variables (automatically added when you connect KV)
3. Add `SCHOLARSHIP_RSS_API_KEY` with your generated key
4. Add `SCHOLARSHIP_RSS_SITE_URL` with your production URL
5. Add Upstash Redis environment variables from your Upstash dashboard

### 5. Deploy to Vercel

```bash
# Using Vercel CLI
npm i -g vercel
vercel deploy --prod

# Or push to GitHub and Vercel will auto-deploy
git push origin main
```

## API Endpoints

### POST /api/scholarships

Create a new scholarship entry (requires authentication).

**Authentication:**
Include API key in request headers using one of:
- `Authorization: Bearer YOUR_API_KEY`
- `X-API-Key: YOUR_API_KEY`

**Request Body:**

```json
{
  "name": "Example Scholarship",
  "deadline": "2025-12-31",
  "reward": "$5,000",
  "link": "https://example.com/apply",
  "image_url": "https://example.com/scholarship-image.jpg",
  "description": "Optional description of the scholarship"
}
```

**Response (Success):**

```json
{
  "success": true,
  "message": "Scholarship created successfully",
  "data": {
    "id": "1730000000000-abc123",
    "name": "Example Scholarship",
    "deadline": "2025-12-31",
    "reward": "$5,000",
    "link": "https://example.com/apply",
    "image_url": "https://example.com/scholarship-image.jpg",
    "description": "Optional description",
    "createdAt": "2025-10-25T00:00:00.000Z"
  }
}
```

### GET /api/scholarships

Retrieve all scholarships (public endpoint).

**Response:**

```json
{
  "success": true,
  "data": [...],
  "count": 10
}
```

### DELETE /api/scholarships/:id

Delete a single scholarship by ID (requires authentication).

**Authentication:**
Include API key in request headers using one of:
- `Authorization: Bearer YOUR_API_KEY`
- `X-API-Key: YOUR_API_KEY`

**Example:**

```bash
curl -X DELETE https://your-app.vercel.app/api/scholarships/1730000000000-abc123 \
  -H "X-API-Key: YOUR_API_KEY"
```

**Response (Success):**

```json
{
  "success": true,
  "message": "Scholarship 'Example Scholarship' deleted successfully"
}
```

**Response (Not Found):**

```json
{
  "success": false,
  "error": "Scholarship with ID '...' not found"
}
```

### DELETE /api/scholarships

Delete all scholarships (requires authentication + confirmation).

**Authentication:**
Include both headers:
- `X-API-Key: YOUR_API_KEY`
- `X-Confirm-Delete: all` (safety confirmation)

**Example:**

```bash
curl -X DELETE https://your-app.vercel.app/api/scholarships \
  -H "X-API-Key: YOUR_API_KEY" \
  -H "X-Confirm-Delete: all"
```

**Response:**

```json
{
  "success": true,
  "message": "Successfully deleted all scholarships (10 total)",
  "count": 10
}
```

**Note:** The confirmation header prevents accidental deletion. This is useful for clearing test data.

### GET /rss.xml

Dynamic RSS feed of all scholarships (public endpoint).

**Example RSS Item:**

```xml
<item>
  <title>Example Scholarship</title>
  <link>https://example.com/apply</link>
  <description>
    <![CDATA[
      <p><strong>Deadline:</strong> 2025-12-31</p>
      <p><strong>Reward:</strong> $5,000</p>
      <p><a href="https://example.com/apply">Apply or Learn More</a></p>
    ]]>
  </description>
  <guid>1730000000000-abc123</guid>
  <pubDate>Mon, 25 Oct 2025 00:00:00 GMT</pubDate>
  <enclosure url="https://example.com/image.jpg" type="image/jpeg" />
</item>
```

## Zapier Integration

### Setting Up Zapier to Add Scholarships

1. Create a new Zap in Zapier
2. Choose your trigger (e.g., new row in Google Sheets, new Airtable record, etc.)
3. Add an action: **Webhooks by Zapier** → **POST**
4. Configure the webhook:

   **URL:** `https://your-site.vercel.app/api/scholarships`

   **Payload Type:** JSON

   **Data:**
   ```json
   {
     "name": "{{scholarship_name}}",
     "deadline": "{{deadline}}",
     "reward": "{{reward_amount}}",
     "link": "{{application_url}}",
     "image_url": "{{placid_image_url}}",
     "description": "{{description}}"
   }
   ```

   **Headers:**
   ```
   Content-Type: application/json
   X-API-Key: YOUR_SCHOLARSHIP_RSS_API_KEY
   ```

5. Test the Zap and activate it

## Development

### Local Development

The project automatically uses in-memory mock storage when running locally (no Redis/KV setup required)!

**Start development server:**

```bash
npm run dev
```

Visit:
- Main site: http://localhost:3000
- RSS feed: http://localhost:3000/rss.xml
- API endpoint: http://localhost:3000/api/scholarships

**How it works:**
- In development (`NODE_ENV === 'development'`), the app uses `src/lib/data.dev.ts` with in-memory storage
- Data persists while the server is running but resets on restart (perfect for testing)
- No Upstash Redis configuration needed locally
- Same interface as production - seamless transition when deploying

**Environment Variables for Local Development:**

You only need to set:
```env
SCHOLARSHIP_RSS_API_KEY=test-api-key-for-local-dev
SCHOLARSHIP_RSS_SITE_URL=http://localhost:3000
```

Redis/KV variables are not required locally!

### Testing with Production Database Locally

If you want to test with your production Upstash Redis database locally:

1. **Create `.env.prod`** with your production credentials:
   ```env
   SCHOLARSHIP_RSS_KV_URL=your-production-kv-url
   SCHOLARSHIP_RSS_KV_REST_API_URL=your-production-kv-rest-url
   SCHOLARSHIP_RSS_KV_REST_API_TOKEN=your-production-token
   SCHOLARSHIP_RSS_API_KEY=your-production-api-key
   SCHOLARSHIP_RSS_SITE_URL=http://localhost:3000
   ```

2. **Run the dev:prod script:**
   ```bash
   npm run dev:prod
   ```

This runs the development server but connects to your production Upstash Redis database. Perfect for testing production data locally without deploying.

**Warning:** Be careful when using `dev:prod` as you'll be reading/writing to your production database!

### Testing the API Locally

**Create a scholarship:**

```bash
curl -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your-secret-api-key-here" \
  -d '{
    "name": "Test Scholarship",
    "deadline": "2025-12-31",
    "reward": "$10,000",
    "link": "https://example.com",
    "image_url": "https://via.placeholder.com/400x300"
  }'
```

**Get all scholarships:**

```bash
curl http://localhost:3000/api/scholarships
```

**View RSS feed:**

```bash
curl http://localhost:3000/rss.xml
```

**Delete a single scholarship:**

```bash
# First, get the scholarship ID from the list
curl http://localhost:3000/api/scholarships

# Then delete by ID
curl -X DELETE http://localhost:3000/api/scholarships/SCHOLARSHIP_ID \
  -H "X-API-Key: your-secret-api-key-here"
```

**Clear all test data:**

```bash
curl -X DELETE http://localhost:3000/api/scholarships \
  -H "X-API-Key: your-secret-api-key-here" \
  -H "X-Confirm-Delete: all"
```

## Data Model

### Scholarship Object

```typescript
interface Scholarship {
  id: string;              // Auto-generated unique ID
  name: string;            // Scholarship name
  deadline: string;        // Application deadline
  reward: string;          // Award amount/description
  link: string;            // Application URL
  image_url: string;       // Image URL (from Placid, etc.)
  createdAt: string;       // ISO timestamp
  description?: string;    // Optional description
}
```

## Security

- **API Authentication**: All write operations require API key
- **Public RSS Feed**: Read-only, no authentication needed (standard practice)
- **Environment Variables**: All secrets stored in environment variables
- **Input Validation**: URL format and required fields validated
- **Rate Limiting**: Handled by Vercel's edge network

## Caching

- RSS feed cached for 1 hour (`s-maxage=3600`)
- Stale-while-revalidate for 5 hours
- Optimized for Vercel's edge network

## Troubleshooting

### "Unauthorized: Invalid or missing API key"

- Ensure `SCHOLARSHIP_RSS_API_KEY` is set in environment variables
- Check that the API key in your request matches the environment variable
- Verify the header name is `Authorization: Bearer KEY` or `X-API-Key: KEY`

### "Missing required fields"

- Ensure all required fields are included: `name`, `deadline`, `reward`, `link`, `image_url`
- Check that field values are not empty strings

### "Invalid URL format"

- Verify that `link` and `image_url` are valid URLs starting with `http://` or `https://`

### RSS Feed Not Updating

- Check the cache TTL (default 1 hour)
- Clear your RSS reader's cache
- Verify scholarships exist: `curl https://your-site.vercel.app/api/scholarships`

## Tech Stack

- **Framework**: Next.js 14+ (App Router)
- **Language**: TypeScript
- **Database**: Vercel KV (Redis)
- **Deployment**: Vercel
- **RSS Library**: rss
- **Integration**: Zapier webhooks

## Documentation

### Getting Started
- **[Quick Start Guide](./QUICKSTART.md)** - Get up and running in 5 minutes
- **[Setup Instructions](#setup-instructions)** - Detailed setup (see above)

### Development & Testing
- **[Local Development Guide](./docs/local-development.md)** - Test locally with mock storage
- **[Architecture Documentation](./docs/architecture.md)** - Technical details and design

### Deployment & Integration
- **[Deployment Guide](./docs/deployment.md)** - Deploy to Vercel step-by-step
- **[Zapier Setup Guide](./docs/zapier-setup.md)** - Automate scholarship additions

### API & Reference
- **[API Reference](./docs/api-reference.md)** - Complete API documentation
- **[Implementation Summary](./docs/implementation-summary.md)** - Recent features
- **[Project Summary](./docs/project-summary.md)** - Project overview

### Browse All Docs
- **[Documentation Index](./docs/)** - Browse all documentation

## License

MIT

## Support

For issues or questions:
1. Check the [troubleshooting section](#troubleshooting) above
2. Review relevant documentation in [docs/](./docs/)
3. Check Vercel logs in the dashboard
4. Verify environment variables are set correctly
5. Ensure Vercel KV is properly connected

---

Built with Next.js and deployed on Vercel
