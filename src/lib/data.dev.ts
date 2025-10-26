/**
 * Development Mock Data Layer
 *
 * This file provides an in-memory implementation of the data layer for local development.
 * It mimics the Vercel KV interface but stores data in memory (resets on server restart).
 *
 * Benefits:
 * - No Redis/KV setup required for local testing
 * - Fast iteration and testing
 * - Automatic cleanup on restart
 * - Same interface as production data layer
 */

import { Scholarship, CreateScholarshipInput } from "./types";

/**
 * In-memory storage for scholarships
 * Key: scholarship ID, Value: scholarship object
 */
const scholarships = new Map<string, Scholarship>();

/**
 * Set to store all scholarship IDs (mimics Redis Set)
 */
const scholarshipIds = new Set<string>();

/**
 * Generates a unique ID for a scholarship
 */
function generateScholarshipId(): string {
  return `${Date.now()}-${Math.random().toString(36).substring(2, 9)}`;
}

/**
 * Gets a single scholarship by ID
 *
 * @param id - The scholarship ID
 * @returns The scholarship object or null if not found
 */
export async function getScholarshipById(
  id: string
): Promise<Scholarship | null> {
  const scholarship = scholarships.get(id);
  return scholarship || null;
}

/**
 * Finds a scholarship by its link URL (for deduplication)
 *
 * @param link - The scholarship link URL
 * @returns The scholarship object if found, null otherwise
 */
export async function findScholarshipByLink(
  link: string
): Promise<Scholarship | null> {
  const allScholarships = Array.from(scholarships.values());
  const found = allScholarships.find((s) => s.link === link);
  return found || null;
}

/**
 * Gets all scholarships from in-memory storage
 *
 * @returns Array of all scholarships, sorted by creation date (newest first)
 */
export async function getAllScholarships(): Promise<Scholarship[]> {
  const allScholarships = Array.from(scholarships.values());

  // Sort by createdAt (newest first)
  return allScholarships.sort(
    (a, b) =>
      new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime()
  );
}

/**
 * Parses a deadline string and returns a Date object
 * Handles various formats: ISO, US format, text dates
 * Returns null if parsing fails (treat as "no deadline")
 */
function parseDeadline(deadline: string): Date | null {
  try {
    const parsed = new Date(deadline);
    if (!isNaN(parsed.getTime())) {
      return parsed;
    }
    return null;
  } catch {
    return null;
  }
}

/**
 * Enforces the maximum scholarship limit by deleting oldest/expired scholarships
 * Deletion priority: expired scholarships first, then oldest by creation date
 *
 * @returns Number of scholarships deleted
 */
export async function enforceMaxSize(): Promise<number> {
  try {
    const maxScholarships = parseInt(
      process.env.SCHOLARSHIP_RSS_MAX_SCHOLARSHIPS || "100",
      10
    );
    const allScholarships = await getAllScholarships();
    const currentCount = allScholarships.length;

    if (currentCount <= maxScholarships) {
      return 0;
    }

    const excessCount = currentCount - maxScholarships;
    const now = new Date();

    // Separate expired and non-expired scholarships
    const expired: Scholarship[] = [];
    const active: Scholarship[] = [];

    allScholarships.forEach((scholarship) => {
      const deadlineDate = parseDeadline(scholarship.deadline);
      if (deadlineDate && deadlineDate < now) {
        expired.push(scholarship);
      } else {
        active.push(scholarship);
      }
    });

    // Sort expired by deadline (oldest first), then by createdAt
    expired.sort((a, b) => {
      const dateA = parseDeadline(a.deadline) || new Date(0);
      const dateB = parseDeadline(b.deadline) || new Date(0);
      if (dateA.getTime() !== dateB.getTime()) {
        return dateA.getTime() - dateB.getTime();
      }
      return (
        new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime()
      );
    });

    // Sort active by createdAt (oldest first)
    active.sort(
      (a, b) =>
        new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime()
    );

    // Collect scholarships to delete (expired first, then oldest active)
    const toDelete: Scholarship[] = [];

    // First, delete from expired
    while (toDelete.length < excessCount && expired.length > 0) {
      toDelete.push(expired.shift()!);
    }

    // Then, delete from active (oldest first) if needed
    while (toDelete.length < excessCount && active.length > 0) {
      toDelete.push(active.shift()!);
    }

    // Delete the scholarships
    for (const s of toDelete) {
      await deleteScholarship(s.id);
    }

    console.log(
      `[DEV] Enforced max size: deleted ${toDelete.length} scholarships`
    );

    return toDelete.length;
  } catch (error) {
    console.error("[DEV] Error enforcing max size:", error);
    return 0;
  }
}

/**
 * Adds a new scholarship to in-memory storage
 * Handles deduplication by link URL and enforces max size limit
 *
 * @param input - The scholarship data to add
 * @returns Object containing the created scholarship and metadata
 */
export async function addScholarship(
  input: CreateScholarshipInput
): Promise<{
  scholarship: Scholarship;
  wasReplaced: boolean;
  oldId?: string;
  deletedCount: number;
}> {
  let wasReplaced = false;
  let oldId: string | undefined;

  // Check for existing scholarship with same link (deduplication)
  const existing = await findScholarshipByLink(input.link);

  if (existing) {
    // Found duplicate - delete the old one first
    oldId = existing.id;
    await deleteScholarship(existing.id);
    wasReplaced = true;
    console.log(
      `[DEV] Replacing existing scholarship: ${existing.name} (${existing.id})`
    );
  }

  // Create new scholarship with new ID and timestamp
  const id = generateScholarshipId();
  const createdAt = new Date().toISOString();

  const scholarship: Scholarship = {
    id,
    ...input,
    createdAt,
  };

  // Store the scholarship
  scholarships.set(id, scholarship);
  scholarshipIds.add(id);

  console.log(`[DEV] Added scholarship: ${scholarship.name} (${id})`);

  // Enforce max size limit (delete oldest/expired if needed)
  const deletedCount = await enforceMaxSize();

  return {
    scholarship,
    wasReplaced,
    oldId,
    deletedCount,
  };
}

/**
 * Deletes a scholarship by ID
 *
 * @param id - The scholarship ID to delete
 * @returns true if deleted successfully, false otherwise
 */
export async function deleteScholarship(id: string): Promise<boolean> {
  const exists = scholarships.has(id);

  if (exists) {
    scholarships.delete(id);
    scholarshipIds.delete(id);
    console.log(`[DEV] Deleted scholarship: ${id}`);
    return true;
  }

  console.log(`[DEV] Scholarship not found: ${id}`);
  return false;
}

/**
 * Deletes all scholarships from in-memory storage
 *
 * @returns The number of scholarships deleted
 */
export async function deleteAllScholarships(): Promise<number> {
  const count = scholarships.size;

  scholarships.clear();
  scholarshipIds.clear();

  console.log(`[DEV] Cleared all scholarships (${count} deleted)`);

  return count;
}

/**
 * Gets the count of all scholarships
 *
 * @returns The total number of scholarships
 */
export async function getScholarshipCount(): Promise<number> {
  return scholarships.size;
}

// Log when the dev data layer is loaded
console.log("📦 [DEV MODE] Using in-memory mock storage for scholarships");
