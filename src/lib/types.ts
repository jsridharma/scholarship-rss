/**
 * Scholarship data model
 */
export interface Scholarship {
  /** Unique identifier for the scholarship */
  id: string;
  /** Name/title of the scholarship */
  name: string;
  /** Application deadline (can be a date string or formatted text) */
  deadline: string;
  /** Scholarship award amount or description (e.g., "$5,000" or "Full tuition") */
  reward: string;
  /** URL to the scholarship application or details page */
  link: string;
  /** URL to the scholarship image/logo (from Placid or other source) */
  image_url: string;
  /** Timestamp when the scholarship was added to the system */
  createdAt: string;
  /** Optional description field for additional details */
  description?: string;
}

/**
 * Input data for creating a new scholarship (id and createdAt auto-generated)
 */
export interface CreateScholarshipInput {
  name: string;
  deadline: string;
  reward: string;
  link: string;
  image_url: string;
  description?: string;
}

/**
 * API response for scholarship operations
 */
export interface ScholarshipApiResponse {
  success: boolean;
  message: string;
  data?: Scholarship;
  error?: string;
  /** Indicates if this scholarship replaced an existing duplicate */
  wasReplaced?: boolean;
  /** ID of the scholarship that was replaced (if wasReplaced is true) */
  oldId?: string;
  /** Number of scholarships auto-deleted to maintain max size limit */
  deletedCount?: number;
}

/**
 * List response for multiple scholarships
 */
export interface ScholarshipsListResponse {
  success: boolean;
  data: Scholarship[];
  count: number;
}
