import type { MetadataRoute } from "next";
import { serviceSlugs } from "@/lib/menu";

const SITE = "https://www.brogetai.com";

export default function sitemap(): MetadataRoute.Sitemap {
  const now = new Date();
  const pages: { path: string; priority: number; changeFrequency: "weekly" | "monthly" | "yearly" }[] = [
    { path: "", priority: 1, changeFrequency: "weekly" },
    { path: "/about", priority: 0.7, changeFrequency: "monthly" },
    { path: "/flights", priority: 0.8, changeFrequency: "weekly" },
    { path: "/hotels", priority: 0.8, changeFrequency: "weekly" },
    { path: "/contact", priority: 0.6, changeFrequency: "monthly" },
    { path: "/privacy", priority: 0.3, changeFrequency: "yearly" },
    { path: "/terms", priority: 0.3, changeFrequency: "yearly" },
  ];
  return [
    ...pages.map(({ path, priority, changeFrequency }) => ({ url: `${SITE}${path}`, lastModified: now, changeFrequency, priority })),
    ...serviceSlugs.map((slug) => ({ url: `${SITE}/services/${slug}`, lastModified: now, changeFrequency: "monthly" as const, priority: 0.7 })),
  ];
}
