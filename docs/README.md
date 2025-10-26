# Documentation

Complete documentation for the Scholarship RSS Feed Service.

## Quick Links

- [Get Started](../README.md) - Main documentation
- [Quick Start](../QUICKSTART.md) - Get up and running in 5 minutes

## Core Documentation

### [API Reference](./api-reference.md)
Complete API documentation for all endpoints.

**Contents:**
- All endpoints (POST, GET, DELETE)
- Request/response formats
- Authentication details
- Error handling
- Data models
- Complete examples

**Use this when:** You need to understand the API or integrate with it.

---

### [Local Development](./local-development.md)
Guide for testing and developing locally.

**Contents:**
- How mock storage works
- Environment configuration
- Testing workflows
- DELETE operations testing
- Troubleshooting
- Development tips

**Use this when:** You want to test changes locally without deploying.

---

### [Architecture](./architecture.md)
Technical architecture and design decisions.

**Contents:**
- Tech stack overview
- Architecture diagrams
- Data layer design
- API route structure
- Performance optimizations
- Scaling considerations

**Use this when:** You want to understand how the system works internally.

---

## Deployment & Integration

### [Deployment Guide](./deployment.md)
Step-by-step guide to deploy to Vercel.

**Contents:**
- Vercel setup
- Upstash Redis configuration
- Environment variables
- Testing deployment
- Troubleshooting

**Use this when:** You're ready to deploy to production.

---

### [Zapier Setup](./zapier-setup.md)
Complete guide for Zapier integration.

**Contents:**
- Zapier configuration
- Workflow examples
- Field mapping
- Testing Zaps
- Advanced workflows
- Troubleshooting

**Use this when:** You want to automate scholarship additions via Zapier.

---

## Additional Resources

### [Implementation Summary](./implementation-summary.md)
Summary of recent DELETE endpoints and mock storage implementation.

**Contents:**
- What was implemented
- Testing results
- Files modified
- Usage examples

**Use this when:** You want a quick overview of the DELETE and local dev features.

---

### [Project Summary](./project-summary.md)
High-level project overview and status.

**Contents:**
- Project overview
- Tech stack
- Key features
- Project structure
- Deployment status

**Use this when:** You need a quick project reference or onboarding document.

---

## Common Tasks

### I want to...

#### ...get started quickly
→ [Quick Start Guide](../QUICKSTART.md)

#### ...test locally
→ [Local Development](./local-development.md)

#### ...understand the API
→ [API Reference](./api-reference.md)

#### ...deploy to production
→ [Deployment Guide](./deployment.md)

#### ...set up Zapier automation
→ [Zapier Setup](./zapier-setup.md)

#### ...understand how it works
→ [Architecture](./architecture.md)

#### ...add a scholarship manually
→ See [API Reference - POST](./api-reference.md#post-apischolarships)

#### ...delete test data
→ See [Local Development - DELETE Operations](./local-development.md#5-clear-all-test-data)

#### ...view the RSS feed
→ Navigate to `/rss.xml` on your deployed site

#### ...troubleshoot an issue
→ Check the troubleshooting section in:
- [Local Development](./local-development.md#troubleshooting)
- [Deployment Guide](./deployment.md#troubleshooting)
- [Zapier Setup](./zapier-setup.md#troubleshooting)

---

## Documentation Structure

```
docs/
├── README.md                      # This file - documentation index
├── api-reference.md              # Complete API documentation
├── local-development.md          # Local testing guide
├── architecture.md               # Technical architecture
├── deployment.md                 # Deployment guide
├── zapier-setup.md               # Zapier integration
├── implementation-summary.md     # Implementation details
└── project-summary.md            # Project overview
```

## Contributing to Documentation

When updating documentation:

1. **Keep it current** - Update docs when code changes
2. **Add examples** - Include curl commands and code snippets
3. **Link between docs** - Cross-reference related documentation
4. **Test examples** - Ensure all code examples work
5. **Update index** - Add new docs to this README

## Version Information

- **Framework:** Next.js 14+
- **Language:** TypeScript
- **Database:** Upstash Redis (Redis)
- **Deployment:** Vercel
- **Last Updated:** October 2025

## Support

For issues or questions:
1. Check the relevant documentation guide
2. Review troubleshooting sections
3. Check Vercel logs in the dashboard
4. Verify environment variables are set correctly

---

**Need help?** Start with the [Quick Start Guide](../QUICKSTART.md) or [API Reference](./api-reference.md).
