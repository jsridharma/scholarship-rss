import { Redis } from "@upstash/redis";
import { Scholarship, CreateScholarshipInput } from "./types";

/**
 * Initialize Upstash Redis client with custom environment variables
 */
const redis = new Redis({
  url: process.env.SCHOLARSHIP_RSS_KV_REST_API_URL!,
  token: process.env.SCHOLARSHIP_RSS_KV_REST_API_TOKEN!,
});

/**
 * Key used to store the list of all scholarship IDs in Redis
 */
const SCHOLARSHIP_IDS_KEY = "scholarship:ids";

/**
 * Prefix for individual scholarship data keys
 */
const SCHOLARSHIP_KEY_PREFIX = "scholarship:";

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
  try {
    const scholarship = await redis.get<Scholarship>(
      `${SCHOLARSHIP_KEY_PREFIX}${id}`
    );
    return scholarship;
  } catch (error) {
    console.error(`Error fetching scholarship ${id}:`, error);
    return null;
  }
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
  try {
    const allScholarships = await getAllScholarships();
    const found = allScholarships.find((s) => s.link === link);
    return found || null;
  } catch (error) {
    console.error(`Error finding scholarship by link ${link}:`, error);
    return null;
  }
}

/**
 * Gets all scholarships from Redis
 *
 * @returns Array of all scholarships, sorted by creation date (newest first)
 */
export async function getAllScholarships(): Promise<Scholarship[]> {
  try {
    // Get the list of all scholarship IDs
    const ids = (await redis.smembers(SCHOLARSHIP_IDS_KEY)) as string[];

    if (!ids || ids.length === 0) {
      return [];
    }

    // Fetch all scholarships in parallel
    const scholarships = await Promise.all(
      ids.map((id) => getScholarshipById(id))
    );

    // Filter out null values and sort by createdAt (newest first)
    return scholarships
      .filter((s): s is Scholarship => s !== null)
      .sort(
        (a, b) =>
          new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime()
      );
  } catch (error) {
    console.error("Error fetching all scholarships:", error);
    return [];
  }
}

/**
 * Parses a deadline string and returns a Date object
 * Handles various formats: ISO, US format, text dates
 * Returns null if parsing fails (treat as "no deadline")
 */
function parseDeadline(deadline: string): Date | null {
  try {
    // Try direct Date parsing first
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
    const scholarships = await getAllScholarships();
    const currentCount = scholarships.length;

    if (currentCount <= maxScholarships) {
      return 0; // No need to delete
    }

    const excessCount = currentCount - maxScholarships;
    const now = new Date();

    // Separate expired and non-expired scholarships
    const expired: Scholarship[] = [];
    const active: Scholarship[] = [];

    scholarships.forEach((scholarship) => {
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
    const deletePromises = toDelete.map((s) => deleteScholarship(s.id));
    await Promise.all(deletePromises);

    console.log(
      `Enforced max size: deleted ${toDelete.length} scholarships (${expired.length} expired, ${toDelete.length - Math.min(expired.length, toDelete.length)} oldest)`
    );

    return toDelete.length;
  } catch (error) {
    console.error("Error enforcing max size:", error);
    return 0;
  }
}

/**
 * Adds a new scholarship to Redis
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

  try {
    // Check for existing scholarship with same link (deduplication)
    const existing = await findScholarshipByLink(input.link);

    if (existing) {
      // Found duplicate - delete the old one first
      oldId = existing.id;
      await deleteScholarship(existing.id);
      wasReplaced = true;
      console.log(
        `Replacing existing scholarship: ${existing.name} (${existing.id})`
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

    // Store the scholarship data
    await redis.set(`${SCHOLARSHIP_KEY_PREFIX}${id}`, scholarship);

    // Add the ID to the set of all scholarship IDs
    await redis.sadd(SCHOLARSHIP_IDS_KEY, id);

    // Enforce max size limit (delete oldest/expired if needed)
    const deletedCount = await enforceMaxSize();

    return {
      scholarship,
      wasReplaced,
      oldId,
      deletedCount,
    };
  } catch (error) {
    console.error("Error adding scholarship:", error);
    throw new Error("Failed to add scholarship to database");
  }
}

/**
 * Deletes a scholarship by ID (optional - for future use)
 *
 * @param id - The scholarship ID to delete
 * @returns true if deleted successfully, false otherwise
 */
export async function deleteScholarship(id: string): Promise<boolean> {
  try {
    // Remove from the IDs set
    await redis.srem(SCHOLARSHIP_IDS_KEY, id);

    // Delete the scholarship data
    await redis.del(`${SCHOLARSHIP_KEY_PREFIX}${id}`);

    return true;
  } catch (error) {
    console.error(`Error deleting scholarship ${id}:`, error);
    return false;
  }
}

/**
 * Deletes all scholarships from Redis
 *
 * @returns The number of scholarships deleted
 */
export async function deleteAllScholarships(): Promise<number> {
  try {
    // Get all scholarship IDs
    const ids = (await redis.smembers(SCHOLARSHIP_IDS_KEY)) as string[];

    if (!ids || ids.length === 0) {
      return 0;
    }

    const count = ids.length;

    // Delete all scholarship data
    const deletePromises = ids.map((id) =>
      redis.del(`${SCHOLARSHIP_KEY_PREFIX}${id}`)
    );
    await Promise.all(deletePromises);

    // Clear the IDs set
    await redis.del(SCHOLARSHIP_IDS_KEY);

    console.log(`Deleted all scholarships (${count} total)`);

    return count;
  } catch (error) {
    console.error("Error deleting all scholarships:", error);
    throw new Error("Failed to delete all scholarships");
  }
}

/**
 * Gets the count of all scholarships
 *
 * @returns The total number of scholarships
 */
export async function getScholarshipCount(): Promise<number> {
  try {
    const count = await redis.scard(SCHOLARSHIP_IDS_KEY);
    return count || 0;
  } catch (error) {
    console.error("Error getting scholarship count:", error);
    return 0;
  }
}
