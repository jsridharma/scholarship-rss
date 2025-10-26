# Zapier Setup Guide

This guide provides detailed instructions for setting up Zapier to automatically add scholarships to your RSS feed.

## Overview

Zapier will:
1. Monitor your data source (Google Sheets, Airtable, etc.)
2. Trigger when a new scholarship is added
3. Send the scholarship data to your API endpoint
4. Automatically update the RSS feed

## Prerequisites

- [ ] Zapier account (free tier works)
- [ ] Deployed Scholarship RSS Feed Service on Vercel
- [ ] Your API key (`SCHOLARSHIP_RSS_API_KEY` from Vercel environment variables)
- [ ] Data source with scholarship information

## Setup Instructions

### Step 1: Create a New Zap

1. Log in to [Zapier](https://zapier.com)
2. Click **Create Zap**
3. Give it a name: "Add Scholarships to RSS Feed"

### Step 2: Configure Trigger

#### Option A: Google Sheets

1. **Choose App**: Google Sheets
2. **Choose Event**: New Spreadsheet Row
3. **Choose Account**: Connect your Google account
4. **Configure**:
   - **Drive**: My Google Drive
   - **Spreadsheet**: Select your scholarships spreadsheet
   - **Worksheet**: Select the worksheet (e.g., "Sheet1")
5. **Test**: Click "Test trigger" to verify

**Example Sheet Structure:**

| Scholarship Name | Deadline | Reward | Link | Image URL | Description |
|-----------------|----------|--------|------|-----------|-------------|
| Smith Scholarship | 2025-12-31 | $5,000 | https://... | https://... | For STEM students |

#### Option B: Airtable

1. **Choose App**: Airtable
2. **Choose Event**: New Record
3. **Choose Account**: Connect your Airtable account
4. **Configure**:
   - **Base**: Select your base
   - **Table**: Select your scholarships table
5. **Test**: Click "Test trigger"

#### Option C: Other Sources

Zapier supports many triggers:
- Google Forms (new response)
- Typeform (new entry)
- Notion (new database item)
- Monday.com (new item)
- And 5,000+ more apps

### Step 3: Add Webhook Action

1. Click the **+** button to add an action
2. **Choose App**: Webhooks by Zapier
3. **Choose Event**: POST
4. Click **Continue**

### Step 4: Configure Webhook

#### URL
```
https://your-app.vercel.app/api/scholarships
```
Replace `your-app.vercel.app` with your actual Vercel URL.

#### Payload Type
Select: **JSON**

#### Data

Map your trigger fields to the scholarship fields. The exact field names depend on your data source.

**For Google Sheets example:**

| Key | Value (from Google Sheets) |
|-----|---------------------------|
| `name` | Scholarship Name (Column A) |
| `deadline` | Deadline (Column B) |
| `reward` | Reward (Column C) |
| `link` | Link (Column D) |
| `image_url` | Image URL (Column E) |
| `description` | Description (Column F) |

In Zapier's interface, click **+** to add each field:
- Click the key field, type: `name`
- Click the value field, select the Google Sheets column
- Repeat for all fields

**JSON Preview (what Zapier will send):**
```json
{
  "name": "Smith Scholarship",
  "deadline": "2025-12-31",
  "reward": "$5,000",
  "link": "https://example.com/scholarship",
  "image_url": "https://placid.app/image123.jpg",
  "description": "For STEM students"
}
```

#### Headers

Click **+** under Headers to add:

| Key | Value |
|-----|-------|
| `Content-Type` | `application/json` |
| `X-API-Key` | Your API key from Vercel |

**Important:** Get your API key from:
- Vercel Dashboard → Your Project → Settings → Environment Variables → `SCHOLARSHIP_RSS_API_KEY`

#### Wrap Request in Array
Leave this **OFF**

#### Unflatten
Leave this **OFF**

### Step 5: Test the Action

1. Click **Test action**
2. Zapier will send a test scholarship to your API
3. You should see a success response:
   ```json
   {
     "success": true,
     "message": "Scholarship created successfully",
     "data": { ... }
   }
   ```
4. If you get an error, see the Troubleshooting section below

### Step 6: Verify in RSS Feed

1. Open your RSS feed: `https://your-app.vercel.app/rss.xml`
2. You should see the test scholarship in the feed
3. Verify all fields are correct:
   - Title/name
   - Deadline
   - Reward
   - Link
   - Image (via enclosure tag)

### Step 7: Activate Your Zap

1. Click **Publish** or **Turn on Zap**
2. Your Zap is now live!
3. Any new rows/records in your data source will automatically appear in the RSS feed

## Example Workflows

### Workflow 1: Google Sheets → RSS Feed

**Use Case:** Manually add scholarships to a Google Sheet

1. **Trigger**: Google Sheets - New Spreadsheet Row
2. **Action**: Webhooks POST to your API
3. **Result**: RSS feed updates automatically

**Benefits:**
- Easy to update (just add a row to the sheet)
- Multiple people can collaborate
- Can use Google Forms to collect submissions

### Workflow 2: Airtable → Placid → RSS Feed

**Use Case:** Generate custom images with Placid, then add to RSS

1. **Trigger**: Airtable - New Record
2. **Action 1**: Placid - Create Image
3. **Action 2**: Airtable - Update Record (with Placid image URL)
4. **Action 3**: Webhooks POST to your API (with Placid URL)

**Benefits:**
- Automatically generate beautiful scholarship images
- Store everything in Airtable
- One-click publishing

### Workflow 3: Typeform → RSS Feed

**Use Case:** Scholarship submission form

1. **Trigger**: Typeform - New Entry
2. **Filter**: Only continue if approved = Yes
3. **Action**: Webhooks POST to your API

**Benefits:**
- Accept scholarship submissions via form
- Review before publishing (using filters)
- Automatic RSS updates

## Advanced Configuration

### Adding Filters

Add a filter step to only publish certain scholarships:

1. Between trigger and action, click **+**
2. Choose **Filter**
3. Set conditions, e.g.:
   - **Approved** is **Yes**
   - **Deadline** is after **today**

### Adding Formatter

Format data before sending:

1. Add **Formatter** step
2. Use it to:
   - Format dates (e.g., "12/31/2025" → "2025-12-31")
   - Add currency symbols (e.g., "5000" → "$5,000")
   - Combine fields (e.g., first + last name)

### Multi-Step Workflow Example

```
1. Trigger: New Airtable Record
   ↓
2. Filter: Status = "Approved"
   ↓
3. Formatter: Format Deadline (Date)
   ↓
4. Formatter: Format Reward (Currency)
   ↓
5. Placid: Create Scholarship Image
   ↓
6. Webhooks: POST to API (with all data)
   ↓
7. Airtable: Update Record (mark as published)
```

## Testing Tips

### Test with Sample Data

Create a test scholarship in your data source:

```
Name: Test Scholarship - DELETE
Deadline: 2099-12-31
Reward: $1
Link: https://example.com
Image URL: https://via.placeholder.com/400x300
Description: This is a test - please delete
```

Then verify:
1. Zap triggers
2. API receives data
3. RSS feed updates
4. All fields are correct

### Check Zap History

1. Go to **Zap History** in Zapier dashboard
2. View each Zap run
3. Check for errors or warnings
4. Click "Replay" to re-run a failed Zap

## Troubleshooting

### Error: "Unauthorized: Invalid or missing API key"

**Solution:**
1. Check that `X-API-Key` header is set in Zapier
2. Verify the API key matches the one in Vercel environment variables
3. Ensure there are no extra spaces in the API key

### Error: "Missing required fields"

**Solution:**
1. Verify all required fields are mapped:
   - name
   - deadline
   - reward
   - link
   - image_url
2. Check that the field mappings are correct in Zapier
3. Ensure no fields are empty in your data source

### Error: "Invalid URL format"

**Solution:**
1. Ensure `link` and `image_url` start with `http://` or `https://`
2. Use Formatter step to add `https://` if needed
3. Validate URLs in your data source

### Zap Doesn't Trigger

**Solution:**
1. Check that the Zap is turned on
2. Verify the trigger is set up correctly
3. Test the trigger manually in Zapier
4. Check Zapier's task history for any skipped runs

### RSS Feed Not Updating

**Solution:**
1. Check Zap History - did the Zap run successfully?
2. Clear your RSS reader's cache (RSS feeds cache for 1 hour)
3. Verify the scholarship was added: `curl https://your-app.vercel.app/api/scholarships`
4. Check Vercel logs for any errors

## Zapier Pricing & Limits

### Free Plan
- 100 tasks/month
- Single-step Zaps
- 15-minute update time

### Starter Plan ($19.99/mo)
- 750 tasks/month
- Multi-step Zaps
- Faster updates

**Note:** Each scholarship added = 1 task

## Best Practices

1. **Test First**: Always test your Zap before activating
2. **Use Filters**: Prevent duplicate or invalid entries
3. **Monitor History**: Check Zap History regularly for errors
4. **Validate Data**: Ensure your data source has clean data
5. **Add Error Handling**: Use Zapier's error notifications
6. **Document Your Setup**: Keep notes on your Zap configuration

## Support Resources

- [Zapier Help Center](https://help.zapier.com)
- [Webhooks by Zapier Guide](https://zapier.com/apps/webhook/help)
- [Google Sheets Integration](https://zapier.com/apps/google-sheets/integrations)
- [Airtable Integration](https://zapier.com/apps/airtable/integrations)

---

**You're all set!** Your scholarships will now automatically appear in your RSS feed whenever you add them to your data source.
