export function JsonLd() {
  const schema = {
    "@context": "https://schema.org",
    "@type": "SoftwareApplication",
    name: "MoneyLens",
    applicationCategory: "FinanceApplication",
    operatingSystem: "Android, iOS, Web",
    description:
      "Personal finance OS with AI-powered expense tracking, investment management, goal planning, and financial insights.",
    offers: {
      "@type": "AggregateOffer",
      priceCurrency: "INR",
      lowPrice: "0",
      highPrice: "1200",
      offerCount: "3",
    },
    author: {
      "@type": "Person",
      name: "Sahil Khan",
    },
    aggregateRating: {
      "@type": "AggregateRating",
      ratingValue: "4.8",
      ratingCount: "1250",
    },
  };

  return (
    <script
      type="application/ld+json"
      dangerouslySetInnerHTML={{ __html: JSON.stringify(schema) }}
    />
  );
}
