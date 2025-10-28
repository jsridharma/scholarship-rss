# Quick Start Guide

Get your Scholarship RSS Feed Service up and running in 5 minutes!

## Local Development (5 minutes)

### 1. Install Dependencies

```bash
npm install
```

### 2. Configure Environment

```bash
cp .env.example .env.local
```

Edit `.env.local`:
```env
SCHOLARSHIP_RSS_API_KEY=test-api-key-for-local-dev
SCHOLARSHIP_RSS_SITE_URL=http://localhost:3000
```

**Note:**
- You can use any API key for local testing
- **No Upstash Redis setup required locally!** The app automatically uses in-memory storage in development mode
- Data persists while dev server is running, resets on restart (perfect for testing)

### 3. Start Development Server

```bash
npm run dev
```

Your app is now running at:
- http://localhost:3000
- http://localhost:3000/rss.xml (RSS feed)
- http://localhost:3000/api/scholarships (API endpoint)

### 4. Test the API

**Add a test scholarship:**

```bash
curl -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: test-api-key-for-local-dev" \
  -d '{
    "name": "Test Scholarship",
    "deadline": "2025-12-31",
    "reward": "$10,000",
    "link": "https://example.com",
    "image_url": "https://via.placeholder.com/400x300"
  }'
```

**View all scholarships:**

```bash
curl http://localhost:3000/api/scholarships
```

**View RSS feed:**

Open in browser: http://localhost:3000/rss.xml

Or:

```bash
curl http://localhost:3000/rss.xml
```

**Delete a test scholarship:**

```bash
# Get the scholarship ID first
curl http://localhost:3000/api/scholarships

# Delete by ID
curl -X DELETE http://localhost:3000/api/scholarships/SCHOLARSHIP_ID \
  -H "X-API-Key: test-api-key-for-local-dev"
```

**Clear all test data:**

```bash
curl -X DELETE http://localhost:3000/api/scholarships \
  -H "X-API-Key: test-api-key-for-local-dev" \
  -H "X-Confirm-Delete: all"
```

**Tip:** Data automatically resets when you restart the dev server, so manual cleanup is optional!

### Testing with Production Database Locally (Optional)

If you want to test with your production Upstash Redis database:

1. Create `.env.prod` with production credentials
2. Run: `npm run dev:prod`

This connects to production Redis while running locally. **⚠️ Warning:** You'll be modifying production data!

## Deploy to Vercel (10 minutes)

See [Deployment Guide](./docs/deployment.md) for detailed deployment instructions.

**Quick Deploy:**

1. Push to GitHub:
   ```bash
   git add .
   git commit -m "Initial commit"
   git push origin main
   ```

2. Import to Vercel:
   - Go to [vercel.com/new](https://vercel.com/new)
   - Import your repository
   - Deploy!

3. Set up Vercel KV:
   - In Vercel dashboard → Storage → Create KV Database
   - Environment variables auto-populated

4. Add API key:
   - Generate: `openssl rand -base64 32`
   - Add to Vercel: Settings → Environment Variables → `SCHOLARSHIP_RSS_API_KEY`

5. Redeploy and test!

## Set Up Zapier (5 minutes)

See [Zapier Setup Guide](./docs/zapier-setup.md) for detailed Zapier instructions.

**Quick Setup:**

1. Create Zap: [zapier.com/app/editor](https://zapier.com/app/editor)
2. Trigger: Choose your data source (Google Sheets, etc.)
3. Action: Webhooks by Zapier → POST
4. Configure:
   - URL: `https://your-app.vercel.app/api/scholarships`
   - Payload: JSON
   - Headers: `X-API-Key: YOUR_API_KEY`
   - Map fields: name, deadline, reward, link, image_url
5. Test & Activate

## Project Structure

```
scholarship-rss/
├── src/
│   ├── app/
│   │   ├── api/scholarships/route.ts  # POST endpoint
│   │   ├── rss.xml/route.ts           # RSS feed
│   │   ├── page.tsx                   # Home page
│   │   └── layout.tsx                 # App layout
│   └── lib/
│       ├── types.ts                   # TypeScript types
│       ├── data.ts                    # Vercel KV operations
│       └── auth.ts                    # API key validation
├── .env.local                         # Local env vars
├── .env.example                       # Env template
├── README.md                          # Full documentation
├── DEPLOYMENT.md                      # Deployment guide
├── ZAPIER_SETUP.md                    # Zapier guide
└── package.json                       # Dependencies
```

## Key Files

### [src/app/api/scholarships/route.ts](src/app/api/scholarships/route.ts)
API endpoint for creating and retrieving scholarships. Handles:
- POST: Create scholarship (authenticated)
- GET: Retrieve all scholarships (public)

### [src/app/rss.xml/route.ts](src/app/rss.xml/route.ts)
Dynamic RSS feed generation. Creates RSS XML with:
- Scholarship title, link, description
- Deadline and reward in description
- Images via `<enclosure>` tags

### [src/lib/data.ts](src/lib/data.ts)
Vercel KV database operations:
- `getAllScholarships()`: Fetch all scholarships
- `addScholarship()`: Add new scholarship
- `getScholarshipById()`: Get single scholarship

### [src/lib/auth.ts](src/lib/auth.ts)
API key validation for protected endpoints.

## API Reference

### POST /api/scholarships

**Headers:**
```
Content-Type: application/json
X-API-Key: YOUR_API_KEY
```

**Body:**
```json
{
  "name": "Scholarship Name",
  "deadline": "2025-12-31",
  "reward": "$5,000",
  "link": "https://example.com",
  "image_url": "https://example.com/image.jpg",
  "description": "Optional description"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Scholarship created successfully",
  "data": { /* scholarship object */ }
}
```

### GET /api/scholarships

**Response:**
```json
{
  "success": true,
  "data": [ /* array of scholarships */ ],
  "count": 10
}
```

### GET /rss.xml

Returns RSS 2.0 XML feed with all scholarships.

## Common Commands

```bash
# Install dependencies
npm install

# Run development server
npm run dev

# Build for production
npm run build

# Start production server
npm start

# Run linter
npm run lint

# Generate secure API key
openssl rand -base64 32
```

## Environment Variables

| Variable | Description | Required |
|----------|-------------|----------|
| `SCHOLARSHIP_RSS_API_KEY` | API key for authentication | Yes |
| `SCHOLARSHIP_RSS_SITE_URL` | Your site URL | Yes |
| `SCHOLARSHIP_RSS_MAX_SCHOLARSHIPS` | Max scholarships (default: 100) | No |
| `SCHOLARSHIP_RSS_KV_URL` | Upstash Redis URL | Yes (production) |
| `SCHOLARSHIP_RSS_KV_REST_API_URL` | Upstash Redis REST URL | Yes (production) |
| `SCHOLARSHIP_RSS_KV_REST_API_TOKEN` | Upstash Redis token | Yes (production) |
| `SCHOLARSHIP_RSS_KV_REST_API_READ_ONLY_TOKEN` | Upstash Redis read-only token | No |

## Troubleshooting

### Build Errors
```bash
# Clear cache and rebuild
rm -rf .next node_modules
npm install
npm run build
```

### TypeScript Errors
```bash
# Check for type errors
npx tsc --noEmit
```

### KV Connection Errors (Local)
**Note:** Vercel KV only works in production. For local testing without KV:
1. Mock the KV operations in `src/lib/data.ts`
2. Or use a local Redis instance

### API Returns 401
- Check that `SCHOLARSHIP_RSS_API_KEY` is set
- Verify the API key in your request headers
- Ensure header name is `X-API-Key` or `Authorization: Bearer`

## Next Steps

1. ✅ Complete local setup
2. ✅ Deploy to Vercel
3. ✅ Set up Vercel KV
4. ✅ Configure Zapier
5. 📝 Add your first scholarship
6. 🎉 Share your RSS feed URL!

## Resources

- [Full Documentation](./README.md)
- [All Documentation](./docs/) - Browse all guides
- [Deployment Guide](./docs/deployment.md)
- [Zapier Setup](./docs/zapier-setup.md)
- [Local Development](./docs/local-development.md)
- [API Reference](./docs/api-reference.md)
- [Architecture](./docs/architecture.md)
- [Next.js Docs](https://nextjs.org/docs)
- [Vercel KV Docs](https://vercel.com/docs/storage/vercel-kv)
- [RSS 2.0 Spec](https://www.rssboard.org/rss-specification)

---

**Need Help?**
- Check the [Troubleshooting](#troubleshooting) section
- Review [Deployment Guide](./docs/deployment.md) for deployment issues
- See [Zapier Setup Guide](./docs/zapier-setup.md) for Zapier problems
- Browse [All Documentation](./docs/) for comprehensive guides
