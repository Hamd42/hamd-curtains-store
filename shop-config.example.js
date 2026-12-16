/**
 * Example shop configuration for the future reusable template.
 * Copy to shop-config.js for a client installation and replace every example value.
 * This file is a specification/example only; current HTML pages are not wired to it yet.
 * Never put service-role keys, passwords, Resend keys or other secrets here.
 */
window.SHOP_CONFIG = {
  brand: {
    name: "Example Shop",
    shortName: "Example",
    tagline: "Quality products, delivered to your door",
    logoUrl: "assets/logo-placeholder.png",
    faviconUrl: "assets/favicon-placeholder.png"
  },
  business: {
    ownerName: "",
    email: "",
    phone: "",
    whatsapp: "",
    address: "",
    city: "",
    country: "Pakistan",
    currency: "PKR",
    locale: "en-PK",
    social: {
      facebook: "",
      instagram: "",
      tiktok: ""
    }
  },
  appearance: {
    theme: "light",
    primaryColor: "#171713",
    accentColor: "#c9a45c",
    backgroundColor: "#f7f4ee"
  },
  catalogue: {
    categories: ["Category One", "Category Two"],
    showOutOfStock: false
  },
  delivery: {
    currency: "PKR",
    managedFromAdmin: true
  },
  payments: {
    enabledMethods: ["Cash on Delivery"],
    instructions: "",
    qrImageUrl: ""
  },
  seo: {
    title: "Example Shop",
    description: "Shop online at Example Shop.",
    canonicalBaseUrl: "",
    googleSiteVerification: ""
  }
};
