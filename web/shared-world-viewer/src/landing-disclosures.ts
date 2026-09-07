/** Keep native disclosures, adding interruptible motion to both directions. */
export function animateLandingDisclosures() {
  const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
  document
    .querySelectorAll<HTMLDetailsElement>(".landing-questions details")
    .forEach((details) => {
      const summary = details.querySelector("summary")!;
      const answer = details.querySelector("p")!;
      let expanded = details.open;
      let resize: Animation | undefined;
      let fade: Animation | undefined;

      summary.addEventListener("click", (event) => {
        event.preventDefault();
        const fromHeight = details.getBoundingClientRect().height;
        const fromOpacity = details.open
          ? getComputedStyle(answer).opacity
          : "0";
        resize?.cancel();
        fade?.cancel();
        expanded = !expanded;
        details.dataset.expanded = String(expanded);
        summary.setAttribute("aria-expanded", String(expanded));

        if (reducedMotion.matches) {
          details.open = expanded;
          details.classList.remove("is-animating");
          return;
        }

        // Keep the content rendered until the closing animation finishes.
        details.open = true;
        const toHeight = expanded
          ? details.getBoundingClientRect().height
          : details.getBoundingClientRect().height -
            answer.getBoundingClientRect().height;
        details.classList.add("is-animating");
        const timing = {
          duration: 320,
          easing: "cubic-bezier(0.22, 1, 0.36, 1)",
          fill: "both" as const,
        };
        resize = details.animate(
          [{ height: `${fromHeight}px` }, { height: `${toHeight}px` }],
          timing,
        );
        fade = answer.animate(
          [{ opacity: fromOpacity }, { opacity: expanded ? 1 : 0 }],
          timing,
        );
        resize.onfinish = () => {
          details.open = expanded;
          details.classList.remove("is-animating");
          resize?.cancel();
          fade?.cancel();
          resize = fade = undefined;
        };
      });
    });
}
