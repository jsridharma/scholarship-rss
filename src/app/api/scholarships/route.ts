import { NextRequest, NextResponse } from "next/server";
import {
  addScholarship,
  getAllScholarships,
  deleteAllScholarships,
} from "@/lib/data.factory";
import { validateApiKey, unauthorizedResponse } from "@/lib/auth";
import { CreateScholarshipInput, ScholarshipApiResponse } from "@/lib/types";

/**
 * POST /api/scholarships
 * Creates a new scholarship entry
 * Requires API key authentication via Authorization or X-API-Key header
 */
export async function POST(request: NextRequest) {
  // Validate API key
  if (!validateApiKey(request)) {
    return unauthorizedResponse();
  }

  try {
    // Parse the request body
    const body = await request.json();

    // Validate required fields
    const requiredFields = ["name", "deadline", "reward", "link", "image_url"];
    const missingFields = requiredFields.filter((field) => !body[field]);

    if (missingFields.length > 0) {
      return NextResponse.json(
        {
          success: false,
          error: `Missing required fields: ${missingFields.join(", ")}`,
        } as ScholarshipApiResponse,
        { status: 400 }
      );
    }

    // Validate URL format for link and image_url
    try {
      new URL(body.link);
      new URL(body.image_url);
    } catch {
      return NextResponse.json(
        {
          success: false,
          error: "Invalid URL format for 'link' or 'image_url'",
        } as ScholarshipApiResponse,
        { status: 400 }
      );
    }

    // Create scholarship input object
    const scholarshipInput: CreateScholarshipInput = {
      name: body.name.trim(),
      deadline: body.deadline.trim(),
      reward: body.reward.trim(),
      link: body.link.trim(),
      image_url: body.image_url.trim(),
      description: body.description?.trim(),
    };

    // Add scholarship to the database
    const result = await addScholarship(scholarshipInput);

    return NextResponse.json(
      {
        success: true,
        message: result.wasReplaced
          ? "Scholarship replaced successfully"
          : "Scholarship created successfully",
        data: result.scholarship,
        wasReplaced: result.wasReplaced,
        oldId: result.oldId,
        deletedCount: result.deletedCount,
      } as ScholarshipApiResponse,
      { status: 201 }
    );
  } catch (error) {
    console.error("Error creating scholarship:", error);
    return NextResponse.json(
      {
        success: false,
        error: "Internal server error while creating scholarship",
      } as ScholarshipApiResponse,
      { status: 500 }
    );
  }
}

/**
 * GET /api/scholarships
 * Returns all scholarships (for internal use or testing)
 * Public endpoint - no authentication required
 */
export async function GET() {
  try {
    const scholarships = await getAllScholarships();

    return NextResponse.json(
      {
        success: true,
        data: scholarships,
        count: scholarships.length,
      },
      { status: 200 }
    );
  } catch (error) {
    console.error("Error fetching scholarships:", error);
    return NextResponse.json(
      {
        success: false,
        error: "Internal server error while fetching scholarships",
      },
      { status: 500 }
    );
  }
}

/**
 * DELETE /api/scholarships
 * Deletes all scholarships from the database
 * Requires API key authentication AND X-Confirm-Delete: all header for safety
 *
 * This is useful for clearing test data or resetting the feed.
 * The confirmation header prevents accidental deletion.
 */
export async function DELETE(request: NextRequest) {
  // Validate API key
  if (!validateApiKey(request)) {
    return unauthorizedResponse();
  }

  // Require confirmation header for safety
  const confirmHeader = request.headers.get("x-confirm-delete");
  if (confirmHeader !== "all") {
    return NextResponse.json(
      {
        success: false,
        error:
          "Missing or invalid confirmation header. Include 'X-Confirm-Delete: all' to confirm deletion of all scholarships.",
      },
      { status: 400 }
    );
  }

  try {
    // Delete all scholarships
    const count = await deleteAllScholarships();

    return NextResponse.json(
      {
        success: true,
        message: `Successfully deleted all scholarships (${count} total)`,
        count,
      },
      { status: 200 }
    );
  } catch (error) {
    console.error("Error deleting all scholarships:", error);
    return NextResponse.json(
      {
        success: false,
        error: "Internal server error while deleting scholarships",
      },
      { status: 500 }
    );
  }
}
