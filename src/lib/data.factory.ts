/**
 * Data Layer Factory
 *
 * Automatically selects the appropriate data layer based on the environment:
 * - Development (NODE_ENV === 'development'): Uses in-memory mock storage
 * - Development with USE_PRODUCTION_DB=true: Uses Upstash Redis for testing production
 * - Production/Preview: Uses Upstash Redis
 *
 * This allows seamless local testing without Redis setup while maintaining
 * the same interface for all environments.
 */

const isDevelopment = process.env.NODE_ENV === "development";
const useProductionDB = process.env.USE_PRODUCTION_DB === "true";

/**
 * Re-export all data layer functions
 * The actual implementation is selected based on the environment
 */
export const {
  getAllScholarships,
  addScholarship,
  deleteScholarship,
  deleteAllScholarships,
  getScholarshipById,
  getScholarshipCount,
} = isDevelopment && !useProductionDB
  ? // Development: Use in-memory mock storage
    require("./data.dev")
  : // Production/Preview or Development with USE_PRODUCTION_DB: Use Upstash Redis
    require("./data");

// Log which data layer is being used
if (isDevelopment && !useProductionDB) {
  console.log("🔧 [DATA LAYER] Using development mock storage (in-memory)");
} else if (isDevelopment && useProductionDB) {
  console.log("🔧 [DATA LAYER] Using production storage for testing (Upstash Redis)");
} else {
  console.log("🔧 [DATA LAYER] Using production storage (Upstash Redis)");
}
