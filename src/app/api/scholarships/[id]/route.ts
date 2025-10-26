import { NextRequest, NextResponse } from "next/server";
import {
  deleteScholarship,
  getScholarshipById,
} from "@/lib/data.factory";
import { validateApiKey, unauthorizedResponse } from "@/lib/auth";

/**
 * DELETE /api/scholarships/:id
 * Deletes a single scholarship by ID
 * Requires API key authentication via Authorization or X-API-Key header
 */
export async function DELETE(
  request: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  // Validate API key
  if (!validateApiKey(request)) {
    return unauthorizedResponse();
  }

  try {
    const { id } = await params;

    // Check if scholarship exists
    const scholarship = await getScholarshipById(id);

    if (!scholarship) {
      return NextResponse.json(
        {
          success: false,
          error: `Scholarship with ID '${id}' not found`,
        },
        { status: 404 }
      );
    }

    // Delete the scholarship
    const deleted = await deleteScholarship(id);

    if (deleted) {
      return NextResponse.json(
        {
          success: true,
          message: `Scholarship '${scholarship.name}' deleted successfully`,
        },
        { status: 200 }
      );
    } else {
      return NextResponse.json(
        {
          success: false,
          error: "Failed to delete scholarship",
        },
        { status: 500 }
      );
    }
  } catch (error) {
    console.error("Error deleting scholarship:", error);
    return NextResponse.json(
      {
        success: false,
        error: "Internal server error while deleting scholarship",
      },
      { status: 500 }
    );
  }
}
