# API Reference

Complete API documentation for the Scholarship RSS Feed Service.

## Base URL

- **Local Development:** `http://localhost:3000`
- **Production:** `https://your-app.vercel.app`

## Authentication

Write operations require API key authentication via one of these headers:

```
Authorization: Bearer YOUR_API_KEY
```

or

```
X-API-Key: YOUR_API_KEY
```

## Endpoints

### Public Endpoints (No Authentication)

#### GET /api/scholarships

Retrieve all scholarships.

**Request:**
```bash
curl http://localhost:3000/api/scholarships
```

**Response:**
```json
{
  "success": true,
  "data": [
    {
      "id": "1730000000000-abc123",
      "name": "Example Scholarship",
      "deadline": "2025-12-31",
      "reward": "$5,000",
      "link": "https://example.com/apply",
      "image_url": "https://example.com/image.jpg",
      "description": "Optional description",
      "createdAt": "2025-10-25T00:00:00.000Z"
    }
  ],
  "count": 1
}
```

**Status Codes:**
- `200` - Success
- `500` - Internal server error

---

#### GET /rss.xml

Dynamic RSS 2.0 feed of all scholarships.

**Request:**
```bash
curl http://localhost:3000/rss.xml
```

**Response:**
```xml
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0">
  <channel>
    <title>Scholarship Listings Feed</title>
    <description>Latest scholarship opportunities...</description>
    <link>https://your-site.com</link>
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
      <deadline>2025-12-31</deadline>
      <reward>$5,000</reward>
      <image>https://example.com/image.jpg</image>
    </item>
  </channel>
</rss>
```

**Features:**
- RSS 2.0 compliant
- Images via `<enclosure>` tags
- Custom elements (deadline, reward, image)
- Cached for 1 hour with stale-while-revalidate

**Status Codes:**
- `200` - Success
- `500` - Internal server error

---

### Protected Endpoints (Authentication Required)

#### POST /api/scholarships

Create a new scholarship entry.

**Authentication:** Required

**Request:**
```bash
curl -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '{
    "name": "Example Scholarship",
    "deadline": "2025-12-31",
    "reward": "$5,000",
    "link": "https://example.com/apply",
    "image_url": "https://example.com/image.jpg",
    "description": "Optional description"
  }'
```

**Request Body:**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Scholarship name/title |
| `deadline` | string | Yes | Application deadline |
| `reward` | string | Yes | Award amount or description |
| `link` | string (URL) | Yes | Application or details URL |
| `image_url` | string (URL) | Yes | Scholarship image URL |
| `description` | string | No | Additional description |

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
    "image_url": "https://example.com/image.jpg",
    "description": "Optional description",
    "createdAt": "2025-10-25T00:00:00.000Z"
  }
}
```

**Status Codes:**
- `201` - Created successfully
- `400` - Missing required fields or invalid URL format
- `401` - Unauthorized (invalid or missing API key)
- `500` - Internal server error

---

#### DELETE /api/scholarships/:id

Delete a single scholarship by ID.

**Authentication:** Required

**Request:**
```bash
curl -X DELETE http://localhost:3000/api/scholarships/1730000000000-abc123 \
  -H "X-API-Key: YOUR_API_KEY"
```

**URL Parameters:**

| Parameter | Type | Description |
|-----------|------|-------------|
| `id` | string | Scholarship ID |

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
  "error": "Scholarship with ID '1730000000000-abc123' not found"
}
```

**Status Codes:**
- `200` - Deleted successfully
- `401` - Unauthorized (invalid or missing API key)
- `404` - Scholarship not found
- `500` - Internal server error

---

#### DELETE /api/scholarships

Delete all scholarships (requires confirmation).

**Authentication:** Required + Confirmation Header

**Request:**
```bash
curl -X DELETE http://localhost:3000/api/scholarships \
  -H "X-API-Key: YOUR_API_KEY" \
  -H "X-Confirm-Delete: all"
```

**Required Headers:**

| Header | Value | Description |
|--------|-------|-------------|
| `X-API-Key` | YOUR_API_KEY | Authentication |
| `X-Confirm-Delete` | `all` | Confirmation (safety) |

**Response (Success):**
```json
{
  "success": true,
  "message": "Successfully deleted all scholarships (10 total)",
  "count": 10
}
```

**Response (Missing Confirmation):**
```json
{
  "success": false,
  "error": "Missing or invalid confirmation header. Include 'X-Confirm-Delete: all' to confirm deletion of all scholarships."
}
```

**Status Codes:**
- `200` - Deleted successfully
- `400` - Missing or invalid confirmation header
- `401` - Unauthorized (invalid or missing API key)
- `500` - Internal server error

---

## Data Models

### Scholarship Object

```typescript
interface Scholarship {
  id: string;              // Auto-generated unique ID
  name: string;            // Scholarship name
  deadline: string;        // Application deadline
  reward: string;          // Award amount/description
  link: string;            // Application URL
  image_url: string;       // Image URL
  createdAt: string;       // ISO 8601 timestamp
  description?: string;    // Optional description
}
```

### CreateScholarshipInput

```typescript
interface CreateScholarshipInput {
  name: string;
  deadline: string;
  reward: string;
  link: string;
  image_url: string;
  description?: string;
}
```

## Error Responses

All errors follow this format:

```json
{
  "success": false,
  "error": "Error message describing what went wrong"
}
```

### Common Errors

**401 Unauthorized:**
```json
{
  "success": false,
  "error": "Unauthorized: Invalid or missing API key"
}
```

**400 Bad Request (Missing Fields):**
```json
{
  "success": false,
  "error": "Missing required fields: name, deadline"
}
```

**400 Bad Request (Invalid URL):**
```json
{
  "success": false,
  "error": "Invalid URL format for 'link' or 'image_url'"
}
```

**404 Not Found:**
```json
{
  "success": false,
  "error": "Scholarship with ID '...' not found"
}
```

**500 Internal Server Error:**
```json
{
  "success": false,
  "error": "Internal server error while creating scholarship"
}
```

## Rate Limiting

Rate limiting is handled by Vercel's edge network. No explicit rate limits are enforced by the application.

## Caching

- **RSS Feed:** Cached for 1 hour (`s-maxage=3600`)
- **Stale-while-revalidate:** 5 hours for RSS feed
- **API Endpoints:** No caching (always fresh data)

## CORS

CORS is enabled for:
- All GET requests (public endpoints)
- POST/DELETE requests require proper authentication

## Examples

### Complete Workflow Example

```bash
# 1. Create a scholarship
curl -X POST http://localhost:3000/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '{
    "name": "STEM Excellence Award",
    "deadline": "2025-06-30",
    "reward": "$10,000",
    "link": "https://example.com/stem-award",
    "image_url": "https://via.placeholder.com/400x300",
    "description": "For outstanding STEM students"
  }'

# 2. View all scholarships
curl http://localhost:3000/api/scholarships

# 3. View RSS feed
curl http://localhost:3000/rss.xml

# 4. Delete a specific scholarship
curl -X DELETE http://localhost:3000/api/scholarships/SCHOLARSHIP_ID \
  -H "X-API-Key: YOUR_API_KEY"

# 5. Clear all test data
curl -X DELETE http://localhost:3000/api/scholarships \
  -H "X-API-Key: YOUR_API_KEY" \
  -H "X-Confirm-Delete: all"
```

## Zapier Integration

For Zapier webhook configuration, see [Zapier Setup Guide](./zapier-setup.md).

**Quick Setup:**
- **URL:** `https://your-app.vercel.app/api/scholarships`
- **Method:** POST
- **Headers:**
  - `Content-Type: application/json`
  - `X-API-Key: YOUR_API_KEY`
- **Payload:** JSON with scholarship fields

## See Also

- [Local Development Guide](./local-development.md) - Testing locally
- [Deployment Guide](./deployment.md) - Deploy to Vercel
- [Zapier Setup](./zapier-setup.md) - Automation setup
- [Architecture](./architecture.md) - Technical details
