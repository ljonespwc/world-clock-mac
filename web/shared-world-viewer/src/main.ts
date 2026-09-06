import "./style.css";
import "./landing.css";
import {
  decodeDocument,
  decodeFragment,
  displayName,
  home,
  ordered,
  InputError,
  type Entry,
} from "./document";
import {
  SelectedInstant,
  civilInstant,
  clock,
  distance,
  reading,
  DAY,
} from "./time";
import { altitude, fraction, moonPhase, solarDay, transition } from "./solar";
import { Globe } from "./globe";
import { exampleWorld } from "./example-world";
import { brandName, acquisitionURL, weatherEndpoint } from "./config";
import { WeatherClient, liveWeatherCopy, legalURLs } from "./live-weather";
import { weatherGlyph } from "./weather-glyph";
import type { WeatherCopyResult } from "./weather";
import { weatherCopy, validateWeather, type CapturedWeather } from "./weather";

import { shareCode } from "../shared/transport";
import { loadSnapshot } from "./shared-snapshot";

const app = document.querySelector<HTMLElement>("#app")!;
const liveReview = import.meta.env.MODE === "live-review";
function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  className = "",
  text = "",
) {
  const node = document.createElement(tag);
  node.className = className;
  node.textContent = text;
  return node;
}
function button(text: string, action: () => void, className = "") {
  const node = el("button", className, text);
  node.type = "button";
  node.onclick = action;
  return node;
}
function weatherLine(
  value: WeatherCopyResult,
  daylight: boolean,
  tag: "span" | "p" = "span",
) {
  const line = el(tag, "weather-reading");
  if (value.conditionCode)
    line.append(weatherGlyph(value.conditionCode, daylight));
  line.append(el("span", "", value.reading));
  return line;
}
function clockNode(value: { digits: string; period: string }, className = "") {
  const node = el("span", "clock " + className);
  node.append(
    el("span", "digits", value.digits),
    el("span", "period", value.period),
  );
  return node;
}
function acquisition() {
  const url = acquisitionURL();
  if (url) {
    const a = el("a", "get-mac", `Get ${brandName} for Mac ↗`);
    a.href = url;
    a.rel = "noreferrer";
    return a;
  }
  return button(
    `Get ${brandName} for Mac`,
    () => {
      const dialog = document.querySelector<HTMLDialogElement>("#mac-dialog")!;
      dialog.showModal();
    },
    "get-mac",
  );
}
const macDialog = el("dialog");
macDialog.id = "mac-dialog";
macDialog.setAttribute("aria-labelledby", "mac-title");
const macTitle = el("h2", "", `${brandName} for Mac`);
macTitle.id = "mac-title";
macDialog.append(
  macTitle,
  el(
    "p",
    "",
    "The Mac App Store destination has not been announced. This local preview does not link to a store listing.",
  ),
  button("Close", () => macDialog.close()),
);
document.body.append(macDialog);
document.querySelector("#page-hero-acquisition")!.append(acquisition());
document.querySelector("#landing-acquisition")!.append(acquisition());
document
  .querySelectorAll<HTMLElement>(".landing-weather-glyph")
  .forEach((slot) => {
    const code = slot.dataset.weatherCode;
    if (!code) return;
    slot.replaceChildren(weatherGlyph(code, slot.dataset.daylight === "true"));
  });

async function start() {
  let snapshot: ReturnType<typeof decodeDocument>;
  let now: () => number = Date.now;
  let review = false;
  let example = false;
  let weather: CapturedWeather | undefined;
  let code: string | null = null;
  try {
    const params = new URLSearchParams(location.search);
    code = shareCode(location.pathname);
    if (code && (location.search || location.hash))
      throw new InputError(
        "malformed",
        "This shared link contains conflicting World data. Ask the sender for the original link.",
      );
    const name = params.get("fixture");
    const queryWorld = params.get("world");
    if (
      params.getAll("world").length > 1 ||
      (params.has("world") && location.hash)
    )
      throw new InputError(
        "malformed",
        "This link contains more than one World. Ask the sender for a new link.",
      );
    if (code) {
      snapshot = await loadSnapshot(code);
    } else if (
      (import.meta.env.DEV ||
        import.meta.env.MODE === "review" ||
        import.meta.env.MODE === "live-review") &&
      name &&
      !location.hash &&
      !params.has("world")
    ) {
      const fixtures = await import("./review");
      if (liveReview && name !== "five")
        throw new InputError(
          "unavailable",
          "Only the five-place live review is enabled here.",
        );
      if (!fixtures.reviewNames.includes(name as never))
        throw new InputError(
          "unavailable",
          "This review fixture is unavailable.",
        );
      snapshot = decodeDocument(fixtures.fixtureBytes(name));
      review = true;
      if (!liveReview) now = () => fixtures.REVIEW_NOW;
      if (!liveReview && (name === "weather" || name === "stale"))
        weather = validateWeather(
          {
            capturedAt:
              name === "stale"
                ? "2026-09-01T18:00:00Z"
                : "2026-09-04T18:00:00Z",
            entries: snapshot.document.world.entries.map((e, i) => ({
              entryID: e.id,
              celsius: [18, 24, 20, 26, 14][i],
              condition: [
                "Cloudy",
                "Clear",
                "Mostly cloudy",
                "Clear",
                "Partly cloudy",
              ][i],
            })),
          },
          snapshot.document.world.entries.map((e) => e.id),
        );
    } else if (
      !location.hash &&
      !params.has("world") &&
      !params.has("fixture")
    ) {
      snapshot = exampleWorld();
      example = true;
    } else {
      snapshot = decodeFragment(
        params.has("world") ? "#world=" + queryWorld : location.hash,
      );
      if (import.meta.env.MODE === "review") {
        review = true;
        const fixtures = await import("./review");
        now = () => fixtures.REVIEW_NOW;
      }
      if (liveReview) review = true;
    }
  } catch (error) {
    app.replaceChildren();
    const header = el("header", "site-header");
    header.append(el("span", "brand", `◉ ${brandName}`), acquisition());
    app.append(header);
    const section = el("main", "error");
    section.append(
      el(
        "h1",
        "",
        error instanceof InputError && error.code === "unavailable"
          ? "World unavailable"
          : "This World could not be opened",
      ),
      el(
        "p",
        "",
        error instanceof Error
          ? error.message
          : "Please ask the sender for a new link.",
      ),
      el("p", "secondary", "Nothing has been imported or saved."),
    );
    section.setAttribute("role", "alert");
    app.append(section);
    return;
  }
  const world = snapshot.document.world,
    entries = ordered(world),
    reference = home(world);
  const state = new SelectedInstant(now);
  const liveWeather = new WeatherClient(
    weather
      ? null
      : code
        ? `/api/snapshots/${code}/weather`
        : weatherEndpoint(),
    entries.map((e) => e.coordinates),
    () => update(),
    fetch,
    now,
    Boolean(code),
  );
  function weatherFor(e: Entry) {
    const copy = weather
      ? weatherCopy(weather, e.id, now(), world.viewPreferences.units)
      : liveWeatherCopy(
          liveWeather.state,
          e.coordinates,
          state.selected,
          now(),
          state.mode === "live",
          world.viewPreferences.units,
        );
    if (import.meta.env.MODE === "review")
      copy.context = "Fixture · " + copy.context;
    return copy;
  }
  let selected = reference.id;
  let view =
    world.viewPreferences.lastUsedView === "globe" ? "globe" : "places";
  let globe: Globe | undefined;
  let gestureAnchor: number | null = null;
  let rulerAnchor = now();
  document.title = example
    ? brandName + " · Your people. Their places. One world."
    : world.name + " · " + brandName;
  document.querySelector<HTMLElement>("#shared-world-note")!.hidden = example;
  app.replaceChildren();
  const header = el("header", "site-header");
  const brand = el("span", "brand", `◉ ${brandName}`);
  const download = el("a", "download", "Download World ↓");
  const blob = new Blob([snapshot.bytes.slice().buffer as ArrayBuffer], {
    type: "application/json",
  });
  download.href = URL.createObjectURL(blob);
  download.download = "Shared World.meridianworld";
  download.title = `Download the exact World snapshot to open in ${brandName} for Mac`;
  header.append(brand, download);
  app.append(header);
  if (review)
    header.append(
      el(
        "p",
        "review-note",
        liveReview
          ? "Local live review · Sample places · Apple WeatherKit"
          : import.meta.env.MODE === "review"
            ? "Fixture weather · Fixed review time · Not live Apple Weather"
            : weather
              ? "Captured fixture weather · Fixed review time · Not live"
              : "Local fixture review · Fixed review time · Weather disabled",
      ),
    );
  const titlebar = el("section", "titlebar");
  titlebar.setAttribute("aria-label", "Shared World identity");
  const titleblock = el("div");
  titleblock.append(
    el("h2", "world-name", world.name),
    el(
      "p",
      "shared-note",
      example
        ? "An example World · Five places, one moment · Explore it here"
        : "Shared World · " +
            entries.length +
            " places · An independent snapshot",
    ),
  );
  const nav = el("nav", "view-nav");
  nav.setAttribute("aria-label", "World views");
  const placesButton = button("▤ Places", () => setView("places"));
  const globeButton = button("◎ Globe", () => setView("globe"));
  nav.append(placesButton, globeButton);
  titlebar.append(titleblock, nav);
  app.append(titlebar);
  const main = el("main");
  app.append(main);
  const places = el("section", "places");
  places.setAttribute("aria-label", "Places");
  const hero = el("div", "hero");
  const heroText = el("div", "hero-text");
  const heroContext = el("p", "eyebrow");
  const heroName = el(
    "h2",
    "hero-name",
    reference.city +
      (displayName(reference) !== reference.city
        ? " (" + displayName(reference) + ")"
        : ""),
  );
  const heroTime = el("div");
  const heroDate = el("p", "hero-date");
  const heroSolar = el("div", "hero-solar");
  const heroImage = el("img", "hero-earth");
  heroImage.src =
    import.meta.env.BASE_URL + "assets/hero-earth.webp?v=20260906a";
  heroImage.alt = "";
  heroImage.setAttribute("aria-hidden", "true");
  heroText.append(heroContext, heroName, heroTime, heroDate);
  hero.append(heroImage, heroText, heroSolar);
  places.append(hero);
  const ledger = el("div", "ledger");
  ledger.setAttribute("aria-label", "Saved places");
  places.append(ledger);
  const rows = entries.map((e) => {
    const row = el("article", "place-row");
    row.dataset.entry = e.id;
    const select = button("", () => selectPlace(e.id), "identity");
    select.setAttribute("aria-pressed", String(e.id === selected));
    const identityName = el("span", "place-name", displayName(e));
    const city = el(
      "span",
      "city",
      e.city + (e.id === reference.id ? " · Home" : ""),
    );
    select.append(identityName, city);
    const time = el("div", "row-clock");
    const context = el("div", "row-context");
    const weatherNode = el("div", "row-weather");
    const lane = el("div", "lane");
    const ticks = el("div", "lane-ticks");
    for (const label of ["0", "6", "12", "18", "24"])
      ticks.append(el("span", "", label));
    const track = el("div", "lane-track");
    const bands = el("div", "lane-bands");
    const marker = el("span", "lane-marker");
    track.append(bands, marker);
    const scrub = el("input", "lane-input");
    scrub.type = "range";
    scrub.min = "0";
    scrub.max = "1440";
    scrub.step = "1";
    scrub.setAttribute(
      "aria-label",
      "Time in " + displayName(e) + ", " + e.city,
    );
    scrub.onpointerdown = () => {
      gestureAnchor = state.selected;
    };
    scrub.onpointerup = scrub.onpointercancel = () => {
      gestureAnchor = null;
    };
    scrub.oninput = () => {
      state.explore(
        civilInstant(
          gestureAnchor ?? state.selected,
          e.timeZoneIdentifier,
          Number(scrub.value) / 1440,
        ),
      );
      update();
    };
    scrub.onkeydown = (event) => {
      if (event.key === "ArrowLeft" || event.key === "ArrowRight") {
        event.preventDefault();
        state.explore(
          state.selected +
            (event.key === "ArrowLeft" ? -1 : 1) *
              (event.shiftKey ? 60 : 15) *
              60000,
        );
        update();
      }
    };
    lane.append(ticks, track, scrub);
    row.append(select, time, context, weatherNode, lane);
    ledger.append(row);
    return { e, row, select, time, context, weatherNode, bands, marker, scrub };
  });
  const globeSection = el("section", "globe-section");
  globeSection.setAttribute("aria-label", "Globe");
  const earth = el("div", "earth-stage");
  const details = el("section", "place-details");
  details.setAttribute("aria-label", "Selected place");
  details.tabIndex = 0;
  const globeControls = el("div", "globe-controls");
  globeControls.append(
    button("−", () => globe?.changeZoom(-0.1)),
    button("+", () => globe?.changeZoom(0.1)),
    button("Focus selected", () =>
      globe?.focus(entries.find((e) => e.id === selected)!),
    ),
  );
  globeControls.children[0].setAttribute("aria-label", "Zoom out");
  globeControls.children[1].setAttribute("aria-label", "Zoom in");
  const hint = el(
    "p",
    "globe-hint",
    "Drag to turn · Focus Earth to use arrow keys or scroll to zoom",
  );
  const globeArea = el("div", "globe-area");
  globeArea.append(earth, globeControls, hint);
  globeSection.append(globeArea, details);
  const placePicker = el("div", "place-picker");
  placePicker.setAttribute("aria-label", "Focus a saved place");
  const picks = entries.map((e) => {
    const b = button(displayName(e) + " · " + e.city, () => selectPlace(e.id));
    b.setAttribute("aria-pressed", String(e.id === selected));
    placePicker.append(b);
    return b;
  });
  globeSection.append(placePicker);
  main.append(places, globeSection);
  const travel = el("section", "time-travel");
  travel.setAttribute("aria-label", "Shared time travel");
  const travelTop = el("div", "travel-top");
  const mode = el("p", "mode");
  mode.setAttribute("role", "status");
  const returnNow = button(
    "Return to Now",
    () => {
      state.returnToNow();
      rulerAnchor = now();
      range.min = "-4320";
      range.max = "4320";
      update();
    },
    "return-now",
  );
  travelTop.append(el("span", "", "Shared time travel"), mode, returnNow);
  const range = el("input", "shared-ruler");
  range.type = "range";
  range.min = "-4320";
  range.max = "4320";
  range.step = "15";
  range.value = "0";
  range.setAttribute("aria-label", "Shared time travel, minutes from now");
  range.onpointerdown = () => {
    rulerAnchor = now();
  };
  range.oninput = () => {
    state.explore(rulerAnchor + Number(range.value) * 60000);
    update();
  };
  const rulerLabels = el("div", "ruler-labels");
  rulerLabels.append(
    el("span", "", "−3 days"),
    el("span", "", "Now"),
    el("span", "", "+3 days"),
  );
  const stepControls = el("div", "step-controls");
  stepControls.append(
    button("−1 day", () => step(-DAY)),
    button("−1 hour", () => step(-3600000)),
    button("+1 hour", () => step(3600000)),
    button("+1 day", () => step(DAY)),
  );
  travel.append(travelTop, range, rulerLabels, stepControls);
  app.append(travel);
  const footer = el("footer", "footer");
  footer.append(
    el(
      "p",
      "",
      `Explore this World here. Make it yours in ${brandName} for Mac.`,
    ),
    el(
      "p",
      "secondary",
      "The shared places stay as they were sent. Time and daylight follow the moment you select.",
    ),
  );
  const credits = el("details", "credits");
  credits.append(
    el("summary", "", "About this view"),
    el(
      "p",
      "",
      `Globe artwork: ${brandName}, informed by Natural Earth geography, GMT SRTM15+ terrain and Beck et al. historical climate data. Night lights: NASA Earth Observatory / Suomi NPP VIIRS / Black Marble, 2016 observed illumination, not live lights or population counts. Rajdhani Light: SIL Open Font License. Solar times are calculated approximations for an unobstructed horizon. When enabled, weather sends only shared-place coordinates through ${brandName} to Apple Weather. Weather is never saved in the World download.`,
    ),
  );
  footer.append(credits);
  const weatherCredit = el("p", "weather-credit");
  weatherCredit.hidden = true;
  footer.append(weatherCredit);
  app.append(footer);

  function step(amount: number) {
    state.explore(state.selected + amount);
    update();
  }
  function selectPlace(id: string) {
    selected = id;
    globe?.focus(entries.find((e) => e.id === id)!);
    update();
  }
  function setView(next: string) {
    view = next;
    places.hidden = view !== "places";
    globeSection.hidden = view !== "globe";
    placesButton.setAttribute("aria-pressed", String(view === "places"));
    globeButton.setAttribute("aria-pressed", String(view === "globe"));
    if (view === "globe" && !globe) {
      try {
        globe = new Globe(earth, entries, reference.id, selectPlace);
        globe.focus(entries.find((e) => e.id === selected)!);
      } catch (error) {
        earth.replaceChildren(
          el(
            "p",
            "globe-status",
            error instanceof Error
              ? error.message
              : "Earth is unavailable. Select a place below.",
          ),
        );
      }
    }
    globe?.show(view === "globe");
    update();
  }
  function solarText(e: Entry) {
    const day = solarDay(state.selected, e),
      container = el("div", "solar-events");
    for (const kind of ["Sunrise", "Sunset"] as const) {
      const event = day.events.find((v) => v.kind === kind);
      const line = el("div", kind.toLowerCase());
      line.append(
        el("span", "", kind === "Sunrise" ? "☀ Sunrise" : "☾ Sunset"),
      );
      line.append(
        el(
          "span",
          "",
          event
            ? Object.values(
                clock(
                  event.ms,
                  e.timeZoneIdentifier,
                  world.viewPreferences.clockFormat,
                ),
              )
                .filter(Boolean)
                .join(" ")
            : day.condition === "polarDay"
              ? "Sun above horizon"
              : day.condition === "polarNight"
                ? "Sun below horizon"
                : "Not on this date",
        ),
      );
      container.append(line);
    }
    return container;
  }
  function update() {
    const ms = state.selected;
    app.dataset.instant = String(ms);
    app.dataset.mode = state.mode;
    const homeReading = reading(ms, reference, world, reference);
    heroContext.textContent =
      state.mode === "live" ? "Now in" : ms < now() ? "Earlier in" : "Later in";
    heroTime.replaceChildren(clockNode(homeReading.clock, "hero-clock"));
    heroDate.textContent = homeReading.date;
    heroSolar.replaceChildren(solarText(reference));
    mode.textContent =
      state.mode === "live" ? "Now" : "Exploring · " + distance(now(), ms);
    mode.classList.toggle("exploring", state.mode === "exploring");
    returnNow.disabled = state.mode === "live";
    const span = Math.max(
      Number(range.max),
      Math.ceil(Math.abs(ms - rulerAnchor) / DAY) * 1440,
    );
    range.min = String(-span);
    range.max = String(span);
    rulerLabels.children[0].textContent = "−" + span / 1440 + " days";
    rulerLabels.children[2].textContent = "+" + span / 1440 + " days";
    range.value = String((ms - rulerAnchor) / 60000);
    range.setAttribute(
      "aria-valuetext",
      mode.textContent +
        "; " +
        homeReading.clock.digits +
        " " +
        homeReading.clock.period +
        " in " +
        reference.city,
    );
    for (const r of rows) {
      const value = reading(ms, r.e, world, reference);
      const day = solarDay(ms, r.e);
      const light = altitude(ms, r.e) >= 0;
      r.row.classList.toggle("selected", r.e.id === selected);
      r.select.setAttribute("aria-pressed", String(r.e.id === selected));
      r.time.replaceChildren(clockNode(value.clock));
      r.time.title = value.date;
      r.context.replaceChildren(
        el(
          "span",
          value.relative === "Today" ? "relative today" : "relative",
          value.relative,
        ),
        el(
          "span",
          "",
          value.zone +
            " " +
            (r.e.id === reference.id &&
            world.viewPreferences.offsetMode !== "utc"
              ? "Home"
              : value.offset),
        ),
        el("span", "sr-only", value.date),
      );
      const wc = weatherFor(r.e);
      r.weatherNode.classList.toggle(
        "has-weather",
        !!weather || liveWeather.state.status !== "disabled",
      );
      r.weatherNode.replaceChildren(weatherLine(wc, light));
      r.weatherNode.title = wc.context;
      if (weather || liveWeather.state.status !== "disabled")
        r.weatherNode.append(el("small", "", wc.context));
      r.bands.replaceChildren(
        ...day.ranges.map(([a, b]) => {
          const band = el("span", "day-band");
          band.style.left = a * 100 + "%";
          band.style.width = Math.max(0, b - a) * 100 + "%";
          return band;
        }),
      );
      r.marker.style.left = fraction(ms, r.e.timeZoneIdentifier) * 100 + "%";
      r.marker.textContent = light ? "☀" : "☾";
      r.marker.classList.toggle("night", !light);
      r.scrub.value = String(
        Math.round(fraction(ms, r.e.timeZoneIdentifier) * 1440),
      );
      r.scrub.setAttribute(
        "aria-valuetext",
        value.clock.digits +
          " " +
          value.clock.period +
          ", " +
          value.date +
          ", " +
          (light ? "Daylight" : moonPhase(ms)) +
          ". " +
          transition(ms, r.e),
      );
    }
    const e = entries.find((e) => e.id === selected)!,
      value = reading(ms, e, world, reference),
      wc = weatherFor(e);
    details.replaceChildren(
      el("p", "eyebrow", state.mode === "live" ? "Now in" : "Exploring"),
      el(
        "h2",
        "detail-name",
        e.city + (displayName(e) !== e.city ? " (" + displayName(e) + ")" : ""),
      ),
      clockNode(value.clock, "detail-clock"),
      el("p", "secondary", value.zone),
      el("p", "detail-date", value.date),
      el(
        "p",
        "relative",
        value.relative +
          " · " +
          (e.id === reference.id
            ? "Home"
            : value.offset + " from " + reference.city),
      ),
      el(
        "p",
        "coordinates",
        e.coordinates.latitude.toFixed(2) +
          "° latitude · " +
          e.coordinates.longitude.toFixed(2) +
          "° longitude",
      ),
      el("h3", "", "Weather"),
      weatherLine(wc, altitude(ms, e) >= 0, "p"),
      el("p", "secondary weather-context", wc.context),
      el("h3", "", "Daylight"),
      el("p", "", altitude(ms, e) >= 0 ? "☀ In daylight" : "☾ In darkness"),
      el("p", "secondary", transition(ms, e)),
      solarText(e),
    );
    picks.forEach((b, i) =>
      b.setAttribute("aria-pressed", String(entries[i].id === selected)),
    );
    globe?.time(ms);
    const urls = legalURLs(liveWeather.state);
    weatherCredit.hidden = !urls.length;
    const weatherMark = el("img");
    weatherMark.src = "/assets/apple-weather.png?v=20260906a";
    weatherMark.alt = "Apple Weather";
    weatherMark.width = 88;
    weatherMark.height = 16;
    weatherCredit.replaceChildren(weatherMark, document.createTextNode(" · "));
    urls.forEach((url, index) => {
      const link = el(
        "a",
        "",
        index ? " · Additional data sources" : "Data sources",
      );
      link.href = url;
      link.rel = "noreferrer";
      weatherCredit.append(link);
    });
  }
  setView(view);
  void liveWeather.refresh();
  // Only one live clock, minute precision; no polling or drawing while hidden.
  let timer: ReturnType<typeof setTimeout>;
  function schedule() {
    clearTimeout(timer);
    if (document.hidden) return;
    timer = setTimeout(
      () => {
        void liveWeather.refresh();
        if (state.mode === "live") {
          state.tick();
          update();
        }
        schedule();
      },
      60000 - (Date.now() % 60000) + 20,
    );
  }
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) {
      void liveWeather.refresh();
      state.tick();
      update();
    }
    schedule();
  });
  schedule();
  window.addEventListener("pagehide", (event) => {
    clearTimeout(timer);
    if (!event.persisted) {
      URL.revokeObjectURL(download.href);
      liveWeather.dispose();
      globe?.dispose();
    }
  });
  window.addEventListener("pageshow", (event) => {
    if (event.persisted) {
      state.tick();
      update();
      schedule();
    }
  });
}
void start();

window.addEventListener("hashchange", () => location.reload());
