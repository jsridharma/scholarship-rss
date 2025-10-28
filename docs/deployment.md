# Deployment Checklist

Follow this checklist to deploy your Scholarship RSS Feed Service to Vercel.

## Prerequisites

- [ ] GitHub account
- [ ] Vercel account (sign up at [vercel.com](https://vercel.com))
- [ ] Git repository initialized (this project)

## Step-by-Step Deployment

### 1. Prepare Your Repository

```bash
# Initialize git if not already done
git init

# Add all files
git add .

# Commit
git commit -m "Initial commit: Scholarship RSS Feed Service"

# Create GitHub repository and push
# Follow GitHub instructions to add remote and push
```

### 2. Import to Vercel

1. Go to [vercel.com/new](https://vercel.com/new)
2. Click "Import Git Repository"
3. Select your scholarship-rss repository
4. Click "Import"

### 3. Configure Vercel Project

Vercel will automatically detect Next.js. You don't need to change any build settings.

**Framework Preset:** Next.js (auto-detected)
**Build Command:** `npm run build` (default)
**Output Directory:** `.next` (default)

Click "Deploy" (you'll configure environment variables in the next step)

### 4. Set Up Upstash Redis

1. Go to your Vercel project dashboard
2. Click the **Storage** tab
3. Click **Create Database**
4. Select **KV** (key-value store)
5. Choose a database name (e.g., "scholarship-kv")
6. Select a region close to your users
7. Click **Create**

Vercel will automatically add the KV environment variables to your project:
- `SCHOLARSHIP_RSS_KV_URL`
- `SCHOLARSHIP_RSS_KV_REST_API_URL`
- `SCHOLARSHIP_RSS_KV_REST_API_TOKEN`
- `SCHOLARSHIP_RSS_KV_REST_API_READ_ONLY_TOKEN`

### 5. Generate API Key

On your local machine, generate a secure API key:

```bash
openssl rand -base64 32
```

Copy the output (e.g., `abc123XYZ...`)

### 6. Add Environment Variables

1. In your Vercel project, go to **Settings** → **Environment Variables**
2. Add the following variables:

| Name | Value | Environment |
|------|-------|-------------|
| `SCHOLARSHIP_RSS_API_KEY` | Your generated API key | Production, Preview, Development |
| `SCHOLARSHIP_RSS_SITE_URL` | Your Vercel URL (e.g., `https://scholarship-rss.vercel.app`) | Production |
| `SCHOLARSHIP_RSS_SITE_URL` | Your preview URL or `https://your-app-git-main.vercel.app` | Preview |
| `SCHOLARSHIP_RSS_SITE_URL` | `http://localhost:3000` | Development |

**Note:** KV variables are automatically added when you create the KV database.

### 7. Redeploy with Environment Variables

1. Go to **Deployments** tab
2. Click the three dots (...) next to the latest deployment
3. Click **Redeploy**
4. Check "Use existing build cache"
5. Click **Redeploy**

Wait for the deployment to complete.

### 8. Test Your Deployment

Once deployed, test the endpoints:

#### Test RSS Feed
Visit in browser: `https://your-app.vercel.app/rss.xml`

You should see an empty RSS feed (no scholarships yet).

#### Test API (GET)
```bash
curl https://your-app.vercel.app/api/scholarships
```

Expected response:
```json
{
  "success": true,
  "data": [],
  "count": 0
}
```

#### Test API (POST)
```bash
curl -X POST https://your-app.vercel.app/api/scholarships \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_ACTUAL_API_KEY" \
  -d '{
    "name": "Test Scholarship",
    "deadline": "2025-12-31",
    "reward": "$10,000",
    "link": "https://example.com",
    "image_url": "https://via.placeholder.com/400x300"
  }'
```

Expected response:
```json
{
  "success": true,
  "message": "Scholarship created successfully",
  "data": { ... }
}
```

#### Verify RSS Feed Updated
Visit `https://your-app.vercel.app/rss.xml` again - you should now see the test scholarship.

### 9. Set Up Zapier Integration

1. Create a new Zap in Zapier
2. **Trigger**: Choose your data source (Google Sheets, Airtable, etc.)
3. **Action**: Webhooks by Zapier → POST
4. Configure webhook:
   - **URL**: `https://your-app.vercel.app/api/scholarships`
   - **Payload Type**: JSON
   - **Data**: Map your fields to scholarship fields
   - **Headers**:
     ```
     Content-Type: application/json
     X-API-Key: YOUR_ACTUAL_API_KEY
     ```
5. Test the Zap
6. Activate the Zap

### 10. Monitor and Maintain

#### View Logs
1. Vercel Dashboard → Your Project → **Logs** tab
2. Monitor for errors or issues

#### Update RSS Feed URL
The RSS feed is available at:
```
https://your-app.vercel.app/rss.xml
```

Share this URL with RSS readers or services that need it.

## Troubleshooting

### Deployment Fails

**Check build logs:**
1. Go to **Deployments** tab
2. Click on the failed deployment
3. View build logs for errors

**Common issues:**
- Missing environment variables
- TypeScript errors
- Build timeouts

### KV Connection Errors

**Verify KV is connected:**
1. Go to **Storage** tab
2. Ensure KV database is created and linked
3. Check that KV environment variables are set

### API Returns 401 Unauthorized

**Check API key:**
1. Ensure `SCHOLARSHIP_RSS_API_KEY` is set in Vercel environment variables
2. Verify you're sending the correct header: `X-API-Key` or `Authorization: Bearer`
3. Ensure the API key matches exactly (no extra spaces)

### RSS Feed Returns Error

**Check if scholarships exist:**
```bash
curl https://your-app.vercel.app/api/scholarships
```

If no scholarships exist, add one via the POST endpoint.

## Next Steps

- [ ] Set up custom domain (optional)
- [ ] Configure Zapier automation
- [ ] Test end-to-end workflow
- [ ] Monitor RSS feed subscribers
- [ ] Set up error alerts in Vercel

## Custom Domain (Optional)

1. Go to **Settings** → **Domains**
2. Click **Add**
3. Enter your domain name
4. Follow DNS configuration instructions
5. Update `SCHOLARSHIP_RSS_SITE_URL` environment variable to your custom domain

## Security Best Practices

- [ ] Keep your `SCHOLARSHIP_RSS_API_KEY` secret
- [ ] Rotate API key periodically
- [ ] Monitor Vercel logs for suspicious activity
- [ ] Use Vercel's built-in DDoS protection
- [ ] Enable Vercel's Web Application Firewall (WAF) if needed

---

**Deployment Complete!** 🎉

Your Scholarship RSS Feed Service is now live at:
- RSS Feed: `https://your-app.vercel.app/rss.xml`
- API Endpoint: `https://your-app.vercel.app/api/scholarships`
