/** Original Meridian weather geometry. No SF Symbols, emoji, external SVG or network assets. */
export const weatherCodes = [
  "Clear",
  "MostlyClear",
  "PartlyCloudy",
  "Cloudy",
  "MostlyCloudy",
  "BlowingDust",
  "Foggy",
  "Haze",
  "Smoky",
  "Breezy",
  "Windy",
  "Drizzle",
  "HeavyRain",
  "Rain",
  "SunShowers",
  "Hail",
  "Hurricane",
  "IsolatedThunderstorms",
  "ScatteredThunderstorms",
  "StrongStorms",
  "Thunderstorms",
  "TropicalStorm",
  "Blizzard",
  "BlowingSnow",
  "Flurries",
  "HeavySnow",
  "Snow",
  "SunFlurries",
  "FreezingDrizzle",
  "FreezingRain",
  "Frigid",
  "Sleet",
  "WintryMix",
  "Hot",
] as const;
type Kind =
  | "clear"
  | "mostly-clear"
  | "partial-cloud"
  | "cloud"
  | "dust"
  | "fog"
  | "haze"
  | "smoke"
  | "breeze"
  | "wind"
  | "drizzle"
  | "rain"
  | "heavy-rain"
  | "showers"
  | "hail"
  | "cyclone"
  | "partial-storm"
  | "storm"
  | "blizzard"
  | "flurries"
  | "snow"
  | "heavy-snow"
  | "sun-flurries"
  | "freezing-rain"
  | "cold"
  | "wintry"
  | "hot"
  | "unknown";
const kinds: Record<(typeof weatherCodes)[number], Kind> = {
  Clear: "clear",
  MostlyClear: "mostly-clear",
  PartlyCloudy: "partial-cloud",
  Cloudy: "cloud",
  MostlyCloudy: "cloud",
  BlowingDust: "dust",
  Foggy: "fog",
  Haze: "haze",
  Smoky: "smoke",
  Breezy: "breeze",
  Windy: "wind",
  Drizzle: "drizzle",
  HeavyRain: "heavy-rain",
  Rain: "rain",
  SunShowers: "showers",
  Hail: "hail",
  Hurricane: "cyclone",
  IsolatedThunderstorms: "partial-storm",
  ScatteredThunderstorms: "partial-storm",
  StrongStorms: "storm",
  Thunderstorms: "storm",
  TropicalStorm: "cyclone",
  Blizzard: "blizzard",
  BlowingSnow: "blizzard",
  Flurries: "flurries",
  HeavySnow: "heavy-snow",
  Snow: "snow",
  SunFlurries: "sun-flurries",
  FreezingDrizzle: "freezing-rain",
  FreezingRain: "freezing-rain",
  Frigid: "cold",
  Sleet: "wintry",
  WintryMix: "wintry",
  Hot: "hot",
};
type Part = {
  tag: "path" | "circle" | "g";
  attrs: Record<string, string>;
  children?: Part[];
};
const path = (d: string, tone: string, solid = false): Part => ({
  tag: "path",
  attrs: { d, class: "wx-" + tone, "data-fill": solid ? "solid" : "none" },
});
const circle = (cx: number, cy: number, r: number, tone: string): Part => ({
  tag: "circle",
  attrs: {
    cx: String(cx),
    cy: String(cy),
    r: String(r),
    class: "wx-" + tone,
    "data-fill": "solid",
  },
});
const group = (transform: string, children: Part[]): Part => ({
  tag: "g",
  attrs: { transform },
  children,
});
const sun = (): Part[] => [
  path(
    "M11 2V4 M11 16V18 M3 10H5 M17 10H19 M5.3 4.3L6.7 5.7 M15.3 14.3L16.7 15.7 M5.3 15.7L6.7 14.3 M15.3 5.7L16.7 4.3",
    "sun-ray",
  ),
  circle(11, 10, 4, "sun"),
];
const moon = (): Part[] => [
  path("M13 2C6 2 3 9 6 14C9 19 16 19 19 14C12 16 8 8 13 2Z", "moon", true),
];
const sky = (day: boolean): Part[] => (day ? sun() : moon());
const cloud = (): Part =>
  path("M8 21C3 21 3 14 8 14C9 7 18 7 20 13C27 10 31 20 25 21Z", "cloud", true);
const snowflake = (): Part =>
  path("M0 -3V3 M-2.6 -1.5L2.6 1.5 M-2.6 1.5L2.6 -1.5", "snow");
const flake = (x: number, y: number): Part =>
  group("translate(" + x + " " + y + ")", [snowflake()]);
const wind = (): Part[] => [
  path("M4 12H21C27 12 27 5 22 6 M3 17H26 M6 22H19C25 22 25 29 20 28", "wind"),
];
const rain = (heavy = false): Part =>
  path(
    heavy ? "M9 24L7 29 M17 24L15 29 M25 24L23 29" : "M11 24L9 28 M22 24L20 28",
    "rain",
  );
export function weatherGlyphDefinition(code: string, daylight: boolean) {
  // Native lowerCamelCase and REST UpperCamelCase share one taxonomy; captured descriptions may contain spaces.
  const canonical = weatherCodes.find(
    (c) => c.toLowerCase() === code.replace(/\s/g, "").toLowerCase(),
  );
  const kind: Kind = canonical ? kinds[canonical] : "unknown";
  const phase = daylight ? "day" : "night";
  let parts: Part[];
  switch (kind) {
    case "clear":
      parts = [group("translate(5 5)", sky(daylight))];
      break;
    case "mostly-clear":
    case "partial-cloud":
      parts = [...sky(daylight), cloud()];
      break;
    case "cloud":
      parts = [path("M7 12C9 6 17 5 21 11", "cloud-back"), cloud()];
      break;
    case "fog":
      parts = [cloud(), path("M5 25H26 M9 29H23", "mist")];
      break;
    case "haze":
      parts = [...sky(daylight), path("M4 19H28 M7 24H25 M10 28H22", "mist")];
      break;
    case "smoke":
      parts = [
        path(
          "M8 25C2 19 17 17 10 10C6 6 11 3 15 4 M20 28C13 21 29 17 22 11",
          "mist",
        ),
      ];
      break;
    case "dust":
      parts = [
        ...wind(),
        circle(8, 7, 1, "dust"),
        circle(15, 26, 1, "dust"),
        circle(28, 22, 1, "dust"),
      ];
      break;
    case "breeze":
    case "wind":
      parts = wind();
      break;
    case "drizzle":
      parts = [
        cloud(),
        circle(10, 26, 1, "rain-dot"),
        circle(17, 28, 1, "rain-dot"),
        circle(24, 25, 1, "rain-dot"),
      ];
      break;
    case "showers":
      parts = [...sky(daylight), cloud(), rain()];
      break;
    case "rain":
    case "heavy-rain":
      parts = [cloud(), rain(kind === "heavy-rain")];
      break;
    case "hail":
      parts = [
        cloud(),
        path("M10 24L13 27L10 30L7 27Z M23 23L26 26L23 29L20 26Z", "ice", true),
      ];
      break;
    case "cyclone":
      parts = [
        path(
          "M8 26C0 15 9 4 20 8C29 11 27 23 18 24C9 25 6 15 13 12C20 9 24 16 21 20 M23 5C30 10 31 16 27 22",
          "storm-wind",
        ),
      ];
      break;
    case "partial-storm":
    case "storm":
      parts = [
        ...(kind === "partial-storm" ? sky(daylight) : []),
        cloud(),
        path("M17 21L12 27H17L15 31L23 24H18L21 21Z", "lightning", true),
      ];
      break;
    case "flurries":
      parts = [cloud(), flake(16, 27)];
      break;
    case "snow":
    case "heavy-snow":
      parts = [
        cloud(),
        flake(10, 27),
        flake(23, 27),
        ...(kind === "heavy-snow" ? [circle(16.5, 29, 1, "ice")] : []),
      ];
      break;
    case "sun-flurries":
      parts = [...sky(daylight), cloud(), flake(16, 27)];
      break;
    case "blizzard":
      parts = [
        cloud(),
        path("M3 25H15 M18 28H28", "wind"),
        flake(23, 24),
        flake(10, 28),
      ];
      break;
    case "freezing-rain":
    case "wintry":
      parts = [cloud(), path("M9 24L7 29", "rain"), flake(22, 27)];
      break;
    case "cold":
      parts = [
        group("translate(16 15) scale(2.8)", [snowflake()]),
        path("M24 24V28 M22 26H26", "snow"),
      ];
      break;
    case "hot":
      parts = [
        ...sky(daylight),
        path(
          "M23 14V24C18 27 25 33 28 28C29 26 27 24 26 24V14C26 11 23 11 23 14Z",
          "heat",
          true,
        ),
      ];
      break;
    default:
      parts = [
        path(
          "M8 21C3 21 3 14 8 14C9 7 18 7 20 13C27 10 31 20 25 21Z M10 26H23",
          "neutral",
        ),
      ];
  }
  return { kind, phase, parts };
}
export function weatherGlyph(code: string, daylight: boolean): SVGSVGElement {
  const definition = weatherGlyphDefinition(code, daylight),
    ns = "http://www.w3.org/2000/svg";
  const svg = document.createElementNS(ns, "svg");
  for (const [key, value] of Object.entries({
    viewBox: "0 0 32 32",
    width: "22",
    height: "22",
    "aria-hidden": "true",
    focusable: "false",
    class: "weather-glyph",
    "data-kind": definition.kind,
    "data-phase": definition.phase,
  }))
    svg.setAttribute(key, value);
  const node = (part: Part): SVGElement => {
    const n = document.createElementNS(ns, part.tag);
    for (const [k, v] of Object.entries(part.attrs)) n.setAttribute(k, v);
    part.children?.forEach((child) => n.append(node(child)));
    return n;
  };
  definition.parts.forEach((part) => svg.append(node(part)));
  return svg;
}
