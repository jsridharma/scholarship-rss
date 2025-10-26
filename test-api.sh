#!/bin/bash

# Comprehensive Test Script for Scholarship RSS Feed Service
# Tests all API endpoints, authentication, deduplication, max size, and edge cases

set -o pipefail

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
BASE_URL="${BASE_URL:-http://localhost:3000}"
API_KEY="${SCHOLARSHIP_RSS_API_KEY:-test-api-key-for-local-dev}"

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Helper functions
print_section() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_test() {
    echo -e "${YELLOW}TEST: $1${NC}"
}

print_pass() {
    echo -e "${GREEN}✓ PASS: $1${NC}"
    ((PASSED_TESTS++))
    ((TOTAL_TESTS++))
}

print_fail() {
    echo -e "${RED}✗ FAIL: $1${NC}"
    echo -e "${RED}  Details: $2${NC}"
    ((FAILED_TESTS++))
    ((TOTAL_TESTS++))
}

print_info() {
    echo -e "${YELLOW}  ℹ INFO: $1${NC}"
}

# JSON validation helper
validate_json() {
    echo "$1" | jq empty 2>/dev/null
    return $?
}

# Cleanup function
cleanup_all() {
    print_info "Cleaning up all scholarships..."
    curl -s -X DELETE "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "X-Confirm-Delete: all" > /dev/null 2>&1
    sleep 1
}

# Start tests
echo -e "${BLUE}╔════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Scholarship RSS Feed - Comprehensive Test Suite      ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════╝${NC}"
echo -e "${YELLOW}Base URL: ${BASE_URL}${NC}"
echo -e "${YELLOW}API Key: ${API_KEY}${NC}"

# Verify server is running
print_section "Verifying Server Connection"
response=$(curl -s -o /dev/null -w "%{http_code}" "${BASE_URL}/api/scholarships")
if [ "$response" = "200" ]; then
    print_pass "Server is running and accessible"
else
    print_fail "Cannot connect to server" "HTTP status: $response"
    exit 1
fi

# ============================================
# 1. AUTHENTICATION TESTS
# ============================================
print_section "1. Authentication Tests"

# Test 1.1: Valid API key with X-API-Key header
print_test "Valid API key with X-API-Key header"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Auth Test Scholarship",
        "deadline": "2025-12-31",
        "reward": "$1,000",
        "link": "https://example.com/auth-test",
        "image_url": "https://example.com/image.jpg"
    }')
if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
    print_pass "X-API-Key header authentication works"
else
    print_fail "X-API-Key header authentication failed" "$response"
fi
cleanup_all

# Test 1.2: Valid API key with Authorization Bearer header
print_test "Valid API key with Authorization Bearer header"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "Authorization: Bearer ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Auth Test Scholarship 2",
        "deadline": "2025-12-31",
        "reward": "$1,000",
        "link": "https://example.com/auth-test-2",
        "image_url": "https://example.com/image.jpg"
    }')
if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
    print_pass "Authorization Bearer header authentication works"
else
    print_fail "Authorization Bearer header authentication failed" "$response"
fi
cleanup_all

# Test 1.3: Invalid API key
print_test "Invalid API key should return 401"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: invalid-key-12345" \
    -H "Content-Type: application/json" \
    -d '{"name": "Test"}')
status=$(curl -s -o /dev/null -w "%{http_code}" -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: invalid-key-12345" \
    -H "Content-Type: application/json" \
    -d '{"name": "Test"}')
if [ "$status" = "401" ]; then
    print_pass "Invalid API key correctly rejected"
else
    print_fail "Invalid API key not rejected properly" "Status: $status"
fi

# Test 1.4: Missing API key
print_test "Missing API key should return 401"
status=$(curl -s -o /dev/null -w "%{http_code}" -X POST "${BASE_URL}/api/scholarships" \
    -H "Content-Type: application/json" \
    -d '{"name": "Test"}')
if [ "$status" = "401" ]; then
    print_pass "Missing API key correctly rejected"
else
    print_fail "Missing API key not rejected properly" "Status: $status"
fi

# ============================================
# 2. CREATE SCHOLARSHIP TESTS
# ============================================
print_section "2. Create Scholarship Tests"

# Test 2.1: Valid scholarship creation
print_test "Create valid scholarship with all required fields"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Merit-Based Scholarship 2025",
        "deadline": "2025-12-31",
        "reward": "$5,000",
        "link": "https://example.com/merit-scholarship",
        "image_url": "https://example.com/images/merit.jpg",
        "description": "A scholarship for academic excellence"
    }')
if echo "$response" | jq -e '.success == true and .data.id != null and .data.createdAt != null' > /dev/null 2>&1; then
    print_pass "Valid scholarship created successfully"
    SCHOLARSHIP_ID=$(echo "$response" | jq -r '.data.id')
    print_info "Created scholarship ID: $SCHOLARSHIP_ID"
else
    print_fail "Failed to create valid scholarship" "$response"
fi

# Test 2.2: Missing required field - name
print_test "Missing 'name' field should return 400"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "deadline": "2025-12-31",
        "reward": "$5,000",
        "link": "https://example.com/test",
        "image_url": "https://example.com/image.jpg"
    }')
status=$(curl -s -o /dev/null -w "%{http_code}" -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "deadline": "2025-12-31",
        "reward": "$5,000",
        "link": "https://example.com/test",
        "image_url": "https://example.com/image.jpg"
    }')
if [ "$status" = "400" ] && echo "$response" | jq -e '.error' | grep -i "name" > /dev/null; then
    print_pass "Missing 'name' field correctly rejected"
else
    print_fail "Missing 'name' field not handled properly" "Status: $status, Response: $response"
fi

# Test 2.3: Missing required field - deadline
print_test "Missing 'deadline' field should return 400"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Test Scholarship",
        "reward": "$5,000",
        "link": "https://example.com/test",
        "image_url": "https://example.com/image.jpg"
    }')
if echo "$response" | jq -e '.error' | grep -i "deadline" > /dev/null; then
    print_pass "Missing 'deadline' field correctly rejected"
else
    print_fail "Missing 'deadline' field not handled properly" "$response"
fi

# Test 2.4: Invalid URL format for link
print_test "Invalid link URL should return 400"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Test Scholarship",
        "deadline": "2025-12-31",
        "reward": "$5,000",
        "link": "not-a-valid-url",
        "image_url": "https://example.com/image.jpg"
    }')
if echo "$response" | jq -e '.error' | grep -i "url" > /dev/null; then
    print_pass "Invalid link URL correctly rejected"
else
    print_fail "Invalid link URL not handled properly" "$response"
fi

# Test 2.5: Invalid URL format for image_url
print_test "Invalid image_url should return 400"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Test Scholarship",
        "deadline": "2025-12-31",
        "reward": "$5,000",
        "link": "https://example.com/test",
        "image_url": "not-a-valid-url"
    }')
if echo "$response" | jq -e '.error' | grep -i "url" > /dev/null; then
    print_pass "Invalid image_url correctly rejected"
else
    print_fail "Invalid image_url not handled properly" "$response"
fi

# Test 2.6: Optional description field
print_test "Scholarship without optional description field"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "No Description Scholarship",
        "deadline": "2025-12-31",
        "reward": "$2,000",
        "link": "https://example.com/no-desc",
        "image_url": "https://example.com/image2.jpg"
    }')
if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
    print_pass "Scholarship created without optional description"
else
    print_fail "Failed to create scholarship without description" "$response"
fi

# ============================================
# 3. DEDUPLICATION TESTS
# ============================================
print_section "3. Deduplication Tests"
cleanup_all

# Test 3.1: Add scholarship twice with same link
print_test "Add scholarship with same link URL twice"
response1=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Original Scholarship",
        "deadline": "2025-12-31",
        "reward": "$1,000",
        "link": "https://example.com/duplicate-test",
        "image_url": "https://example.com/original.jpg",
        "description": "Original version"
    }')
original_id=$(echo "$response1" | jq -r '.data.id')
sleep 1

response2=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Updated Scholarship",
        "deadline": "2026-01-15",
        "reward": "$2,000",
        "link": "https://example.com/duplicate-test",
        "image_url": "https://example.com/updated.jpg",
        "description": "Updated version"
    }')

if echo "$response2" | jq -e '.wasReplaced == true and .oldId != null' > /dev/null 2>&1; then
    print_pass "Duplicate scholarship correctly replaced"
    old_id=$(echo "$response2" | jq -r '.oldId')
    if [ "$old_id" = "$original_id" ]; then
        print_pass "oldId matches original scholarship ID"
    else
        print_fail "oldId doesn't match original" "Expected: $original_id, Got: $old_id"
    fi
else
    print_fail "Deduplication not working properly" "$response2"
fi

# Test 3.2: Verify old entry was deleted
print_test "Verify old duplicate entry was deleted"
all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
count=$(echo "$all_scholarships" | jq '[.data[] | select(.link == "https://example.com/duplicate-test")] | length')
if [ "$count" = "1" ]; then
    print_pass "Only one scholarship with duplicate link exists"
    name=$(echo "$all_scholarships" | jq -r '.data[] | select(.link == "https://example.com/duplicate-test") | .name')
    if [ "$name" = "Updated Scholarship" ]; then
        print_pass "Correct (newest) scholarship retained"
    else
        print_fail "Wrong scholarship retained" "Expected: Updated Scholarship, Got: $name"
    fi
else
    print_fail "Duplicate entries still exist" "Count: $count"
fi

# ============================================
# 4. MAX SIZE ENFORCEMENT TESTS
# ============================================
print_section "4. Max Size Enforcement Tests"
cleanup_all

# Test 4.1: Add scholarships up to max size
print_test "Add scholarships up to max size (100)"
print_info "Creating 100 scholarships... (this may take a moment)"
for i in {1..100}; do
    deadline="2025-12-31"
    curl -s -X POST "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"Scholarship $i\",
            \"deadline\": \"$deadline\",
            \"reward\": \"\$$((i * 100))\",
            \"link\": \"https://example.com/scholarship-$i\",
            \"image_url\": \"https://example.com/image-$i.jpg\"
        }" > /dev/null
done

all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
count=$(echo "$all_scholarships" | jq '.count')
if [ "$count" = "100" ]; then
    print_pass "Successfully added 100 scholarships"
else
    print_fail "Incorrect scholarship count" "Expected: 100, Got: $count"
fi

# Test 4.2: Add 101st scholarship to trigger deletion
print_test "Add 101st scholarship to trigger auto-deletion"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Scholarship 101",
        "deadline": "2026-01-15",
        "reward": "$10,100",
        "link": "https://example.com/scholarship-101",
        "image_url": "https://example.com/image-101.jpg"
    }')

deleted_count=$(echo "$response" | jq -r '.deletedCount')
if [ "$deleted_count" = "1" ]; then
    print_pass "One scholarship auto-deleted to maintain max size"
else
    print_fail "Unexpected deletion count" "Expected: 1, Got: $deleted_count"
fi

# Test 4.3: Verify total count is still 100
print_test "Verify total count maintained at 100"
all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
count=$(echo "$all_scholarships" | jq '.count')
if [ "$count" = "100" ]; then
    print_pass "Total count maintained at 100"
else
    print_fail "Total count incorrect after auto-deletion" "Expected: 100, Got: $count"
fi

# Test 4.4: Verify oldest scholarship was deleted
print_test "Verify oldest scholarship was deleted"
all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
has_scholarship_1=$(echo "$all_scholarships" | jq '[.data[] | select(.name == "Scholarship 1")] | length')
has_scholarship_101=$(echo "$all_scholarships" | jq '[.data[] | select(.name == "Scholarship 101")] | length')
if [ "$has_scholarship_1" = "0" ] && [ "$has_scholarship_101" = "1" ]; then
    print_pass "Oldest scholarship (Scholarship 1) was deleted, newest retained"
else
    print_fail "Wrong scholarship deleted" "Has Scholarship 1: $has_scholarship_1, Has Scholarship 101: $has_scholarship_101"
fi

# Test 4.5: Test deletion priority - expired scholarships first
print_section "4.5. Expired Scholarship Deletion Priority"
cleanup_all

print_test "Add mix of expired and active scholarships"
# Add 95 active scholarships
for i in {1..95}; do
    curl -s -X POST "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"Active Scholarship $i\",
            \"deadline\": \"2026-12-31\",
            \"reward\": \"\$$((i * 100))\",
            \"link\": \"https://example.com/active-$i\",
            \"image_url\": \"https://example.com/image-$i.jpg\"
        }" > /dev/null
done

# Add 5 expired scholarships with old deadlines
for i in {1..5}; do
    curl -s -X POST "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"Expired Scholarship $i\",
            \"deadline\": \"2024-0$i-01\",
            \"reward\": \"\$$((i * 100))\",
            \"link\": \"https://example.com/expired-$i\",
            \"image_url\": \"https://example.com/expired-$i.jpg\"
        }" > /dev/null
done

# Add 6 more scholarships to trigger deletion
for i in {1..6}; do
    response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"New Scholarship $i\",
            \"deadline\": \"2027-12-31\",
            \"reward\": \"\$5000\",
            \"link\": \"https://example.com/new-$i\",
            \"image_url\": \"https://example.com/new-$i.jpg\"
        }")
    deleted_count=$(echo "$response" | jq -r '.deletedCount')
    print_info "Added scholarship $i, deleted: $deleted_count"
done

all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
expired_count=$(echo "$all_scholarships" | jq '[.data[] | select(.name | startswith("Expired"))] | length')
active_count=$(echo "$all_scholarships" | jq '[.data[] | select(.name | startswith("Active"))] | length')

if [ "$expired_count" = "0" ]; then
    print_pass "All expired scholarships were deleted first"
else
    print_fail "Expired scholarships still exist" "Expired count: $expired_count"
fi

if [ "$active_count" -ge "94" ]; then
    print_pass "Active scholarships mostly retained"
else
    print_fail "Too many active scholarships deleted" "Active count: $active_count"
fi

# ============================================
# 5. GET ALL SCHOLARSHIPS TESTS
# ============================================
print_section "5. Get All Scholarships Tests"
cleanup_all

# Test 5.1: Get empty list
print_test "Get scholarships from empty database"
response=$(curl -s -X GET "${BASE_URL}/api/scholarships")
count=$(echo "$response" | jq '.count')
if [ "$count" = "0" ] && echo "$response" | jq -e '.success == true' > /dev/null; then
    print_pass "Empty list returned correctly"
else
    print_fail "Empty list not handled correctly" "$response"
fi

# Test 5.2: Get populated list
print_test "Get scholarships from populated database"
# Add a few scholarships
for i in {1..5}; do
    curl -s -X POST "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"Test Scholarship $i\",
            \"deadline\": \"2025-12-31\",
            \"reward\": \"\$$((i * 1000))\",
            \"link\": \"https://example.com/test-$i\",
            \"image_url\": \"https://example.com/test-$i.jpg\"
        }" > /dev/null
done

response=$(curl -s -X GET "${BASE_URL}/api/scholarships")
count=$(echo "$response" | jq '.count')
data_length=$(echo "$response" | jq '.data | length')

if [ "$count" = "5" ] && [ "$data_length" = "5" ]; then
    print_pass "Correct number of scholarships returned"
else
    print_fail "Incorrect scholarship count" "Count: $count, Data length: $data_length"
fi

# Test 5.3: Verify data structure
print_test "Verify scholarship data structure"
first_scholarship=$(echo "$response" | jq '.data[0]')
has_required_fields=$(echo "$first_scholarship" | jq 'has("id") and has("name") and has("deadline") and has("reward") and has("link") and has("image_url") and has("createdAt")')
if [ "$has_required_fields" = "true" ]; then
    print_pass "Scholarship data structure correct"
else
    print_fail "Scholarship data structure incomplete" "$first_scholarship"
fi

# ============================================
# 6. RSS FEED TESTS
# ============================================
print_section "6. RSS Feed Tests"

# Test 6.1: RSS feed is valid XML
print_test "RSS feed returns valid XML"
rss_response=$(curl -s -X GET "${BASE_URL}/rss.xml")
echo "$rss_response" | xmllint --noout - 2>/dev/null
if [ $? -eq 0 ]; then
    print_pass "RSS feed is valid XML"
else
    print_fail "RSS feed is not valid XML" "First 200 chars: ${rss_response:0:200}"
fi

# Test 6.2: Content-Type header
print_test "RSS feed has correct Content-Type"
content_type=$(curl -s -I "${BASE_URL}/rss.xml" | grep -i "content-type" | awk '{print $2}' | tr -d '\r\n')
if echo "$content_type" | grep -i "xml" > /dev/null; then
    print_pass "Content-Type is correct: $content_type"
else
    print_fail "Incorrect Content-Type" "Got: $content_type"
fi

# Test 6.3: RSS contains scholarship items
print_test "RSS feed contains scholarship items"
item_count=$(echo "$rss_response" | grep -o "<item>" | wc -l)
if [ "$item_count" -ge "5" ]; then
    print_pass "RSS feed contains $item_count items"
else
    print_fail "RSS feed has too few items" "Expected: 5+, Got: $item_count"
fi

# Test 6.4: RSS items have required elements
print_test "RSS items have required elements"
has_title=$(echo "$rss_response" | grep "<title>" | wc -l)
has_link=$(echo "$rss_response" | grep "<link>" | wc -l)
has_description=$(echo "$rss_response" | grep "<description>" | wc -l)
has_enclosure=$(echo "$rss_response" | grep "<enclosure" | wc -l)

if [ "$has_title" -ge "5" ] && [ "$has_link" -ge "5" ] && [ "$has_description" -ge "5" ]; then
    print_pass "RSS items have required elements"
else
    print_fail "RSS items missing elements" "Titles: $has_title, Links: $has_link, Descriptions: $has_description"
fi

# Test 6.5: RSS items have image enclosures
print_test "RSS items have image enclosures"
if [ "$has_enclosure" -ge "5" ]; then
    print_pass "RSS items have image enclosures"
else
    print_fail "RSS items missing enclosures" "Expected: 5+, Got: $has_enclosure"
fi

# Test 6.6: RSS has custom elements
print_test "RSS items have custom elements (deadline, reward)"
has_deadline=$(echo "$rss_response" | grep "<deadline>" | wc -l)
has_reward=$(echo "$rss_response" | grep "<reward>" | wc -l)

if [ "$has_deadline" -ge "5" ] && [ "$has_reward" -ge "5" ]; then
    print_pass "RSS items have custom elements"
else
    print_fail "RSS items missing custom elements" "Deadlines: $has_deadline, Rewards: $has_reward"
fi

# ============================================
# 7. DELETE SINGLE SCHOLARSHIP TESTS
# ============================================
print_section "7. Delete Single Scholarship Tests"

# Test 7.1: Delete existing scholarship
print_test "Delete existing scholarship by ID"
# Get a scholarship ID
all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
scholarship_id=$(echo "$all_scholarships" | jq -r '.data[0].id')
scholarship_name=$(echo "$all_scholarships" | jq -r '.data[0].name')

response=$(curl -s -X DELETE "${BASE_URL}/api/scholarships/${scholarship_id}" \
    -H "X-API-Key: ${API_KEY}")

if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
    print_pass "Scholarship deleted successfully"

    # Verify deletion
    all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
    still_exists=$(echo "$all_scholarships" | jq "[.data[] | select(.id == \"$scholarship_id\")] | length")
    if [ "$still_exists" = "0" ]; then
        print_pass "Scholarship no longer exists in database"
    else
        print_fail "Scholarship still exists after deletion" "ID: $scholarship_id"
    fi
else
    print_fail "Failed to delete scholarship" "$response"
fi

# Test 7.2: Delete non-existent scholarship
print_test "Delete non-existent scholarship should return 404"
status=$(curl -s -o /dev/null -w "%{http_code}" -X DELETE "${BASE_URL}/api/scholarships/non-existent-id" \
    -H "X-API-Key: ${API_KEY}")
if [ "$status" = "404" ]; then
    print_pass "Non-existent scholarship deletion returns 404"
else
    print_fail "Wrong status for non-existent scholarship" "Expected: 404, Got: $status"
fi

# Test 7.3: Delete without authentication
print_test "Delete without authentication should return 401"
all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
scholarship_id=$(echo "$all_scholarships" | jq -r '.data[0].id')
status=$(curl -s -o /dev/null -w "%{http_code}" -X DELETE "${BASE_URL}/api/scholarships/${scholarship_id}")
if [ "$status" = "401" ]; then
    print_pass "Deletion without auth correctly rejected"
else
    print_fail "Deletion without auth not rejected properly" "Status: $status"
fi

# ============================================
# 8. DELETE ALL SCHOLARSHIPS TESTS
# ============================================
print_section "8. Delete All Scholarships Tests"

# Test 8.1: Delete all without confirmation header
print_test "Delete all without confirmation header should fail"
response=$(curl -s -X DELETE "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}")
if echo "$response" | jq -e '.success == false' > /dev/null 2>&1 && echo "$response" | jq -e '.error' | grep -i "confirm" > /dev/null; then
    print_pass "Delete all without confirmation correctly rejected"
else
    print_fail "Delete all without confirmation not rejected properly" "$response"
fi

# Test 8.2: Delete all with wrong confirmation header
print_test "Delete all with wrong confirmation header should fail"
response=$(curl -s -X DELETE "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "X-Confirm-Delete: wrong")
if echo "$response" | jq -e '.success == false' > /dev/null 2>&1; then
    print_pass "Delete all with wrong confirmation rejected"
else
    print_fail "Delete all with wrong confirmation not rejected properly" "$response"
fi

# Test 8.3: Delete all with correct confirmation
print_test "Delete all with correct confirmation header"
# First, add some scholarships
for i in {1..3}; do
    curl -s -X POST "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"Delete Test $i\",
            \"deadline\": \"2025-12-31\",
            \"reward\": \"\$1000\",
            \"link\": \"https://example.com/delete-test-$i\",
            \"image_url\": \"https://example.com/image.jpg\"
        }" > /dev/null
done

response=$(curl -s -X DELETE "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "X-Confirm-Delete: all")

if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
    deleted_count=$(echo "$response" | jq -r '.count')
    print_pass "Delete all successful, deleted $deleted_count scholarships"

    # Verify all deleted
    all_scholarships=$(curl -s -X GET "${BASE_URL}/api/scholarships")
    count=$(echo "$all_scholarships" | jq '.count')
    if [ "$count" = "0" ]; then
        print_pass "All scholarships successfully deleted"
    else
        print_fail "Some scholarships remain after delete all" "Remaining count: $count"
    fi
else
    print_fail "Delete all failed" "$response"
fi

# Test 8.4: Delete all without authentication
print_test "Delete all without authentication should return 401"
status=$(curl -s -o /dev/null -w "%{http_code}" -X DELETE "${BASE_URL}/api/scholarships" \
    -H "X-Confirm-Delete: all")
if [ "$status" = "401" ]; then
    print_pass "Delete all without auth correctly rejected"
else
    print_fail "Delete all without auth not rejected properly" "Status: $status"
fi

# ============================================
# 9. EDGE CASES & ERROR HANDLING
# ============================================
print_section "9. Edge Cases & Error Handling"

# Test 9.1: Very long field values
print_test "Handle very long field values"
long_string=$(printf 'A%.0s' {1..5000})
# Use jq to properly construct JSON with the long string
json_payload=$(jq -n \
    --arg name "$long_string" \
    '{
        name: $name,
        deadline: "2025-12-31",
        reward: "$1000",
        link: "https://example.com/long-test",
        image_url: "https://example.com/image.jpg"
    }')
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d "$json_payload")
if echo "$response" | jq -e '.success' > /dev/null 2>&1; then
    print_pass "Very long field values handled"
else
    print_fail "Failed to handle long field values" "${response:0:200}..."
fi
cleanup_all

# Test 9.2: Special characters in fields
print_test "Handle special characters in fields"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Test «Scholarship» with 'special' \"characters\" & symbols!",
        "deadline": "December 31st, 2025",
        "reward": "$5,000 + benefits",
        "link": "https://example.com/special?param=value&other=123",
        "image_url": "https://example.com/image.jpg?size=large&format=jpg"
    }')
if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
    print_pass "Special characters handled correctly"
else
    print_fail "Failed to handle special characters" "$response"
fi
cleanup_all

# Test 9.3: Malformed JSON
print_test "Handle malformed JSON gracefully"
status=$(curl -s -o /dev/null -w "%{http_code}" -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{invalid json here}')
if [ "$status" = "400" ] || [ "$status" = "500" ]; then
    print_pass "Malformed JSON handled with error status"
else
    print_fail "Malformed JSON not handled properly" "Status: $status"
fi

# Test 9.4: Empty string values
print_test "Reject empty string values for required fields"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "",
        "deadline": "2025-12-31",
        "reward": "$1000",
        "link": "https://example.com/empty-test",
        "image_url": "https://example.com/image.jpg"
    }')
status=$(curl -s -o /dev/null -w "%{http_code}" -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "",
        "deadline": "2025-12-31",
        "reward": "$1000",
        "link": "https://example.com/empty-test",
        "image_url": "https://example.com/image.jpg"
    }')
if [ "$status" = "400" ]; then
    print_pass "Empty string values correctly rejected"
else
    print_fail "Empty string values not handled properly" "Status: $status"
fi

# Test 9.5: Different date formats for deadlines
print_test "Accept various date formats for deadlines"
date_formats=(
    "2025-12-31"
    "December 31, 2025"
    "31/12/2025"
    "12/31/2025"
    "2025-12-31T23:59:59Z"
    "Rolling deadline"
)

successful_formats=0
test_counter=1
for date_format in "${date_formats[@]}"; do
    # Use jq to properly construct JSON with the date format
    json_payload=$(jq -n \
        --arg deadline "$date_format" \
        --arg link "https://example.com/date-test-${test_counter}" \
        '{
            name: "Date Format Test",
            deadline: $deadline,
            reward: "$1000",
            link: $link,
            image_url: "https://example.com/image.jpg"
        }')
    response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
        -H "X-API-Key: ${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "$json_payload")
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        ((successful_formats++))
    fi
    ((test_counter++))
done

if [ "$successful_formats" -ge "4" ]; then
    print_pass "Multiple date formats accepted ($successful_formats/${#date_formats[@]})"
else
    print_fail "Too few date formats accepted" "Accepted: $successful_formats/${#date_formats[@]}"
fi
cleanup_all

# Test 9.6: Whitespace trimming
print_test "Verify whitespace is trimmed from fields"
response=$(curl -s -X POST "${BASE_URL}/api/scholarships" \
    -H "X-API-Key: ${API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "  Whitespace Test  ",
        "deadline": "  2025-12-31  ",
        "reward": "  $1000  ",
        "link": "  https://example.com/whitespace  ",
        "image_url": "  https://example.com/image.jpg  "
    }')
if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
    scholarship_name=$(echo "$response" | jq -r '.data.name')
    if [ "$scholarship_name" = "Whitespace Test" ]; then
        print_pass "Whitespace correctly trimmed"
    else
        print_fail "Whitespace not trimmed properly" "Name: '$scholarship_name'"
    fi
else
    print_fail "Failed to create scholarship with whitespace" "$response"
fi

# ============================================
# FINAL CLEANUP AND SUMMARY
# ============================================
print_section "Test Summary"
cleanup_all

echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║                   TEST RESULTS                         ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  Total Tests:   ${YELLOW}${TOTAL_TESTS}${NC}"
echo -e "  Passed:        ${GREEN}${PASSED_TESTS}${NC}"
echo -e "  Failed:        ${RED}${FAILED_TESTS}${NC}"
echo ""

if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "${GREEN}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║  ✓ ALL TESTS PASSED! API is working correctly!        ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════════════════╝${NC}"
    exit 0
else
    echo -e "${RED}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${RED}║  ✗ SOME TESTS FAILED. Please review the output above. ║${NC}"
    echo -e "${RED}╚════════════════════════════════════════════════════════╝${NC}"
    exit 1
fi
