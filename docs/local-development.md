# Local Development Guide

Complete guide for testing and developing the Scholarship RSS Feed Service locally.

## Quick Start

```bash
# 1. Install dependencies
npm install

# 2. Configure environment
cp .env.example .env.local

# 3. Start development server
npm run dev
```

That's it! No Upstash Redis setup required for local development.

## How Local Development Works

### Automatic Mock Storage

The application automatically uses **in-memory mock storage** when running locally:

- **Detection:** Checks `NODE_ENV === 'development'`
- **Storage:** Uses JavaScript Map (in-memory)
- **Persistence:** Data persists while dev server runs
- **Reset:** Data clears when you restart the server
- **Perfect for:** Testing without affecting production

### Console Output

When you start the dev server, you'll see:

```
📦 [DEV MODE] Using in-memory mock storage for scholarships
🔧 [DATA LAYER] Using development mock storage (in-memory)
```

When you add/delete scholarships:

```
[DEV] Added scholarship: Test Scholarship (1761419986504-mr4xm7c)
[DEV] Deleted scholarship: 1761419986504-mr4xm7c
[DEV] Cleared all scholarships (3 deleted)
```

## Environment Configuration

### Minimum Required (.env.local)

```env
SCHOLARSHIP_RSS_API_KEY=your-secret-api-key-here
SCHOLARSHIP_RSS_SITE_URL=http://localhost:3000
```

You can use any value for `SCHOLARSHIP_RSS_API_KEY` during local testing.

### Not Required Locally

These are only needed in production:

```env
SCHOLARSHIP_RSS_KV_URL=
SCHOLARSHIP_RSS_KV_REST_API_URL=
SCHOLARSHIP_RSS_KV_REST_API_TOKEN=
SCHOLARSHIP_RSS_KV_REST_API_READ_ONLY_TOKEN=
```

## Testing the API

### 1. Create a Scholarship

```bash
curl -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your-secret-api-key-here" \
  -d '{
    "name": "Test Scholarship",
    "deadline": "2025-12-31",
    "reward": "$10,000",
    "link": "https://example.com",
    "image_url": "https://via.placeholder.com/400x300",
    "description": "This is a test scholarship"
  }'
```

**Expected Response:**
```json
{
  "success": true,
  "message": "Scholarship created successfully",
  "data": {
    "id": "1761419986504-mr4xm7c",
    "name": "Test Scholarship",
    ...
  }
}
```

### 2. View All Scholarships

```bash
curl http://localhost:3000/api/scholarships
```

Or open in browser: http://localhost:3000/api/scholarships

### 3. View RSS Feed

```bash
curl http://localhost:3000/rss.xml
```

Or open in browser: http://localhost:3000/rss.xml

### 4. Delete a Scholarship

```bash
# First, get the scholarship ID
curl http://localhost:3000/api/scholarships

# Then delete by ID
curl -X DELETE http://localhost:3000/api/scholarships/SCHOLARSHIP_ID \
  -H "X-API-Key: your-secret-api-key-here"
```

**Expected Response:**
```json
{
  "success": true,
  "message": "Scholarship 'Test Scholarship' deleted successfully"
}
```

### 5. Clear All Test Data

```bash
curl -X DELETE http://localhost:3000/api/scholarships \
  -H "X-API-Key: your-secret-api-key-here" \
  -H "X-Confirm-Delete: all"
```

**Expected Response:**
```json
{
  "success": true,
  "message": "Successfully deleted all scholarships (3 total)",
  "count": 3
}
```

## Testing Workflow Examples

### Basic Testing

```bash
# Start dev server
npm run dev

# Add a scholarship
curl -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your-secret-api-key-here" \
  -d '{"name":"Test 1","deadline":"2025-12-31","reward":"$5000","link":"https://example.com","image_url":"https://via.placeholder.com/400"}'

# View in browser
open http://localhost:3000/rss.xml

# Clean up
curl -X DELETE http://localhost:3000/api/scholarships \
  -H "X-API-Key: your-secret-api-key-here" \
  -H "X-Confirm-Delete: all"
```

### Bulk Testing

```bash
# Add multiple scholarships
for i in {1..5}; do
  curl -s -X POST http://localhost:3000/api/scholarships \
    -H "Content-Type: application/json" \
    -H "X-API-Key: your-secret-api-key-here" \
    -d "{\"name\":\"Scholarship $i\",\"deadline\":\"2025-12-31\",\"reward\":\"\$$((i*1000))\",\"link\":\"https://example.com/$i\",\"image_url\":\"https://via.placeholder.com/400x300\"}"
done

# Verify count
curl http://localhost:3000/api/scholarships | grep -o '"count":[0-9]*'

# View RSS feed
curl http://localhost:3000/rss.xml | head -50
```

### Testing DELETE Operations

```bash
# Add test data
curl -s -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your-secret-api-key-here" \
  -d '{"name":"Delete Test","deadline":"2025-12-31","reward":"$1000","link":"https://example.com","image_url":"https://via.placeholder.com/400"}' > /tmp/response.json

# Get the ID
SCHOLARSHIP_ID=$(cat /tmp/response.json | python3 -c "import sys,json; print(json.load(sys.stdin)['data']['id'])")

# Delete it
curl -X DELETE http://localhost:3000/api/scholarships/$SCHOLARSHIP_ID \
  -H "X-API-Key: your-secret-api-key-here"

# Verify it's gone
curl http://localhost:3000/api/scholarships
```

## Common Workflows

### Testing Zapier Integration Locally

1. Use a tool like [ngrok](https://ngrok.com/) to expose localhost:

```bash
ngrok http 3000
```

2. Use the ngrok URL in Zapier:

```
https://abc123.ngrok.io/api/scholarships
```

3. Test your Zap - it will post to your local dev server!

### Testing RSS Feed Readers

1. Start your dev server
2. Add some test scholarships
3. Use an RSS reader (like Feedly, NetNewsWire, etc.)
4. Subscribe to: `http://localhost:3000/rss.xml`

**Note:** Some RSS readers require public URLs. Use ngrok if needed.

### Testing Image Display

Use placeholder services for test images:

```bash
curl -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your-secret-api-key-here" \
  -d '{
    "name": "Visual Test",
    "deadline": "2025-12-31",
    "reward": "$5,000",
    "link": "https://example.com",
    "image_url": "https://via.placeholder.com/400x300/0066cc/ffffff?text=Scholarship"
  }'
```

## Development Tips

### Auto-Restart on Changes

Next.js automatically restarts when you change files. The mock storage will reset, so:

**Tip 1:** Create a test script to quickly populate data:

```bash
# Create test-data.sh
#!/bin/bash
for i in {1..3}; do
  curl -s -X POST http://localhost:3000/api/scholarships \
    -H "Content-Type: application/json" \
    -H "X-API-Key: your-secret-api-key-here" \
    -d "{\"name\":\"Test $i\",\"deadline\":\"2025-12-31\",\"reward\":\"\$$((i*1000))\",\"link\":\"https://example.com/$i\",\"image_url\":\"https://via.placeholder.com/400\"}"
done
```

Then run: `bash test-data.sh` after each restart.

**Tip 2:** Keep a collection of curl commands in a file or use a tool like Postman/Insomnia.

### Data Persistence

**In-memory data persists:**
- ✅ While dev server is running
- ✅ Across different API calls
- ✅ Across page refreshes

**In-memory data resets:**
- ❌ When you restart the dev server
- ❌ When you modify code (triggers auto-restart)
- ❌ On build/deploy

This is **perfect for testing** - you always start with a clean slate!

### Debugging

Enable verbose logging by checking the dev server console:

```
📦 [DEV MODE] Using in-memory mock storage for scholarships
🔧 [DATA LAYER] Using development mock storage (in-memory)
[DEV] Added scholarship: Test Scholarship (1761419986504-mr4xm7c)
POST /api/scholarships 201 in 22ms (compile: 11ms, render: 11ms)
```

## Troubleshooting

### "Unauthorized: Invalid or missing API key"

**Solution:** Check that your API key in the request matches `.env.local`:

```bash
# In .env.local
SCHOLARSHIP_RSS_API_KEY=your-secret-api-key-here

# In your curl command
-H "X-API-Key: your-secret-api-key-here"
```

### Data Not Persisting

**Expected Behavior:** Data resets when dev server restarts. This is intentional!

**If you need persistence during development:**
- Use the production Upstash Redis (not recommended for testing)
- Or run a local Redis instance and modify the data layer

### Port Already in Use

```bash
# Kill the process on port 3000
lsof -ti:3000 | xargs kill -9

# Then restart
npm run dev
```

### Changes Not Reflecting

**Solution:** Hard refresh your browser or clear the cache:
- Chrome/Edge: `Cmd+Shift+R` (Mac) or `Ctrl+Shift+R` (Windows)
- Or restart the dev server

## Production vs Development

### Automatic Detection

The app automatically detects the environment:

| Environment | NODE_ENV | Storage | Detection Log |
|-------------|----------|---------|---------------|
| Local Dev | `development` | In-memory | `Using development mock storage` |
| Vercel Preview | `production` | Upstash Redis | `Using production storage (Upstash Redis)` |
| Vercel Production | `production` | Upstash Redis | `Using production storage (Upstash Redis)` |

### Switching Storage (Advanced)

To force using Upstash Redis locally (not recommended):

```bash
# Set environment variable
NODE_ENV=production npm run dev
```

This will attempt to connect to Upstash Redis. You'll need all KV environment variables set.

## Next Steps

Once you've tested locally:

1. **Deploy to Vercel:** See [Deployment Guide](./deployment.md)
2. **Set up Zapier:** See [Zapier Setup Guide](./zapier-setup.md)
3. **Review API:** See [API Reference](./api-reference.md)

## See Also

- [API Reference](./api-reference.md) - Complete API documentation
- [Deployment Guide](./deployment.md) - Deploy to production
- [Architecture](./architecture.md) - How it works internally
- [Project Summary](./project-summary.md) - Project overview
