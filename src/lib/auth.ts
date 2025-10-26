import { NextRequest } from "next/server";

/**
 * Validates the API key from the request headers
 * Zapier should include the API key in the Authorization header or X-API-Key header
 *
 * @param request - The Next.js request object
 * @returns true if the API key is valid, false otherwise
 */
export function validateApiKey(request: NextRequest): boolean {
  const apiKey = process.env.SCHOLARSHIP_RSS_API_KEY;

  if (!apiKey) {
    console.error("SCHOLARSHIP_RSS_API_KEY environment variable is not set");
    return false;
  }

  // Check for API key in Authorization header (Bearer token format)
  const authHeader = request.headers.get("authorization");
  if (authHeader) {
    const token = authHeader.replace("Bearer ", "");
    if (token === apiKey) {
      return true;
    }
  }

  // Check for API key in X-API-Key header
  const apiKeyHeader = request.headers.get("x-api-key");
  if (apiKeyHeader === apiKey) {
    return true;
  }

  return false;
}

/**
 * Creates an unauthorized response with appropriate status and message
 */
export function unauthorizedResponse() {
  return new Response(
    JSON.stringify({
      success: false,
      error: "Unauthorized: Invalid or missing API key",
    }),
    {
      status: 401,
      headers: {
        "Content-Type": "application/json",
      },
    }
  );
}
