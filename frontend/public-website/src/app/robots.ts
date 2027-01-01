import type { MetadataRoute } from "next";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [{ userAgent: "*", allow: "/", disallow: ["/login", "/register"] }],
    sitemap: "https://www.brogetai.com/sitemap.xml",
    host: "https://www.brogetai.com",
  };
}
