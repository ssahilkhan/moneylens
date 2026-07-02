export function OrganizationSchema() {
  const schema = {
    "@context": "https://schema.org",
    "@type": "Organization",
    name: "MoneyLens",
    url: "https://moneylens.app",
    logo: "https://moneylens.app/logo.png",
    description:
      "AI-powered personal finance operating system for Indian users.",
    foundingDate: "2025",
    contactPoint: {
      "@type": "ContactPoint",
      email: "sahil@example.com",
      contactType: "support",
    },
    sameAs: [
      "https://github.com/ssahilkhan",
      "https://sahilkhan.dev",
    ],
  };

  return (
    <script
      type="application/ld+json"
      dangerouslySetInnerHTML={{ __html: JSON.stringify(schema) }}
    />
  );
}
