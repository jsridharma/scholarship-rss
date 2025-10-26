import RSS from "rss";
import { getAllScholarships } from "@/lib/data.factory";
import { Scholarship } from "@/lib/types";

/**
 * GET /rss.xml
 * Generates a dynamic RSS feed of all scholarships
 * Public endpoint - accessible to RSS readers and aggregators
 */
export async function GET() {
  try {
    // Fetch all scholarships from the database
    const scholarships = await getAllScholarships();

    // Determine the site URL (use environment variable or fallback)
    const siteUrl =
      process.env.SCHOLARSHIP_RSS_SITE_URL || "https://your-site.vercel.app";

    // Initialize RSS feed
    const feed = new RSS({
      title: "Scholarship Listings Feed",
      description:
        "Latest scholarship opportunities with deadlines, rewards, and application details",
      site_url: siteUrl,
      feed_url: `${siteUrl}/rss.xml`,
      language: "en",
      pubDate: new Date(),
      copyright: `${new Date().getFullYear()} Scholarship Feed`,
      ttl: 60, // Time to live in minutes (how often readers should check for updates)
    });

    // Add each scholarship as an RSS item
    scholarships.forEach((scholarship: Scholarship) => {
      // Build a comprehensive description
      const description = `
        <p><strong>Deadline:</strong> ${scholarship.deadline}</p>
        <p><strong>Reward:</strong> ${scholarship.reward}</p>
        ${scholarship.description ? `<p>${scholarship.description}</p>` : ""}
        <p><a href="${scholarship.link}">Apply or Learn More</a></p>
      `.trim();

      feed.item({
        title: scholarship.name,
        description: description,
        url: scholarship.link,
        guid: scholarship.id, // Unique identifier for this item
        date: new Date(scholarship.createdAt),
        // Include the scholarship image as an enclosure
        // This allows RSS readers to display the image as a thumbnail
        enclosure: {
          url: scholarship.image_url,
          type: "image/jpeg", // Assuming JPEG; could be dynamic if needed
        },
        // Custom fields (some RSS readers may support these)
        custom_elements: [
          { deadline: scholarship.deadline },
          { reward: scholarship.reward },
          { image: scholarship.image_url },
        ],
      });
    });

    // Generate the XML
    const xml = feed.xml({ indent: true });

    // Return the RSS feed with appropriate headers
    return new Response(xml, {
      status: 200,
      headers: {
        "Content-Type": "text/xml; charset=utf-8",
        // Cache for 1 hour, but allow stale content for up to 5 hours while revalidating
        "Cache-Control": "s-maxage=3600, stale-while-revalidate=18000",
      },
    });
  } catch (error) {
    console.error("Error generating RSS feed:", error);

    // Return an error response
    return new Response(
      `<?xml version="1.0" encoding="UTF-8"?>
<error>
  <message>Failed to generate RSS feed</message>
</error>`,
      {
        status: 500,
        headers: {
          "Content-Type": "text/xml; charset=utf-8",
        },
      }
    );
  }
}
