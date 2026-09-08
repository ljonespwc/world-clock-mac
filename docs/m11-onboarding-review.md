# M11 Home and import-personalization review

Status: implemented, verified, and accepted across native onboarding and the final-domain production-link recipient path. Lance's hands-on first-launch, shared-recipient, optional naming, restoration, and Settings quit review is now joined by final Mondo identity, warm- and cold-app handoff, listed- and unlisted-recipient personalization, and persistence evidence. The remaining M11 release work remains separately gated.

## Scope

This is one bounded M11 slice:

- Replace the development seed on an ordinary clean launch with explicit Home confirmation.
- Present shared-recipient and start-from-scratch paths with equal prominence, then require an explicit city choice when starting fresh without guessing from the Mac's timezone or requesting precise location.
- Create the protected private `My World` with only the confirmed Home.
- Let a person find a city and optionally name the person, family role, office, or place before one final Add action saves it.
- Require every imported World recipient to choose a listed place or find an unlisted one.
- Make the recipient's choice first, Home, initially focused, and the reference for relative offsets in the independent imported copy.
- On a clean import, use that one choice to create both the private one-place `My World` and the personalized imported World, with the imported World active.
- Replace the unused file handoff with the same shared link the recipient already received: accept it from the welcome screen or **File → Open Shared World…**, fetch and validate the immutable snapshot, then continue through preview and **Which one is you?**.
- Let a shared web page open `mondoclock://share/<opaque-code>` directly in the installed app. Remove the public file association and website download; no pre-release backward compatibility is required.

The slice does not add accounts, synchronization, sender-recipient state, a second search implementation, precise-location permission, or another persistence owner.

## Implementation

- `WorldPersistence.restoreForLaunch()` distinguishes genuinely missing data from recovery. Missing data exposes the existing seed only as temporary internal state and does not persist it.
- `ApplicationState` owns the single `requiresHomeConfirmation` flag and atomically persists Home confirmation or clean-import personalization through the existing World store.
- `HomeOnboardingView` owns the small first-launch presentation. Two equally styled choices distinguish **Someone shared a World** from **Starting fresh?**; the latter enters the existing place-search provider, then offers **Add People and Places** or **Not Now**.
- Standard `PlaceSearchView` adds a focused naming step after a result is resolved. Its optional **Name in this World** field feeds the existing canonical `ApplicationState.addPlace` mutation, so the display name and location persist together without a second editor or save path. Home and import-recipient pickers retain their direct selection actions.
- `WorldImportView` retains strict document validation and preview, then adds **Which one is you?** with listed-place selection and **I'm Not Listed** search.
- `SharedWorldImportLink` accepts only `https://mondoclock.com/s/<opaque-code>` or the Mondo app scheme with one valid 32-character opaque code. `SharedWorldImportService` performs one ephemeral bounded JSON request and maps missing, expired, busy, unavailable, malformed, and invalid-snapshot states into recipient-facing errors.
- `SharedWorldLinkView` is the single paste-to-open surface reused by first launch and **File → Open Shared World…**. A valid app URL skips retyping and advances into the same import preview.
- `WorldImportMaterializer` creates fresh local IDs, promotes the chosen place, assigns Home, and switches the imported copy to Relative to Home without changing the source snapshot.
- Settings ends with one quiet **Quit Mondo** action. It uses the standard macOS termination path so a person can reliably leave the otherwise menu-bar-first app without hunting for an active application menu.
- Closing the import returns to onboarding only when Home is still unresolved; otherwise it opens the active Mondo World.

## Automated verification on Hooli

- Focused persistence, place-search, place-management, and sharing tests: **44 passed, 0 failed**.
- Complete Debug suite: **183 passed, 0 failed**.
- Swift warnings treated as errors for both test runs.
- Clean unsigned universal Release build: **passed**.
- Release architectures: **x86_64 arm64**.
- The only Release diagnostic was the expected App Intents metadata-extraction skip.
- Logs: `.build/review/m11-onboarding/focused-tests.log`, `.build/review/m11-onboarding/full-tests.log`, and `.build/review/m11-onboarding/release-build.log` in the Hooli checkout.

Regression coverage includes missing-data launch without seed persistence, one-place private-World persistence, optional-name persistence and blank-name city fallback, clean listed-recipient import, existing-user import without private-World mutation, and unlisted-recipient insertion.

### Direct-link correction verification

- Focused shared-link and World-sharing tests: **18 passed, 0 failed**.
- Updated complete native Debug suite: **185 passed, 0 failed**, with Swift warnings treated as errors.
- Updated clean unsigned universal Release build: **passed** for **x86_64 arm64**; the only diagnostic was the expected App Intents metadata-extraction skip.
- Signed universal Release verification: valid strict signature, embedded WeatherKit entitlement/profile, registered `meridian` URL scheme, and no public document type registration.
- Shared-viewer unit tests: **60 passed, 0 failed**.
- Shared-viewer browser suite: **126 passed, 0 failed** across Chromium, Firefox, and WebKit.
- Windowed Hooli verification proved that both a running app and a cold app launch from `meridian://share/<opaque-code>` enter the native shared-link flow. A deliberately missing code produced the intended not-found guidance without opening Finder or creating a downloaded file.
- Updated Hooli logs: `.build/review/m11-onboarding/full-tests-direct-link.log`, `.build/review/m11-onboarding/release-build-direct-link.log`, and `.build/review/m11-onboarding/signed-direct-link-release-build.log`.
- First-run choice refinement: **18 focused sharing tests** and the complete **185-test** suite passed again with warnings treated as errors. The isolated Hooli review app showed matching shared-World and fresh-start cards; the share-link field placeholder now reads **Paste your Meridian share link** instead of displaying URL syntax.
- Settings quit refinement: **38 focused settings/navigation tests** and the complete **185-test** suite passed with warnings treated as errors. The action uses `NSApplication.terminate`, the standard macOS termination path.

## Native Hooli review

An isolated review bundle identifier was used so the installed review app and its real Worlds were not changed.

- Ordinary clean launch now shows **How would you like to begin?** with equally prominent **Open Shared World** and **Choose My City** paths, no timezone-derived city suggestion, and no location prompt; choosing a city creates one-place `My World`.
- **Not Now** opened the one-place World; **Add People and Places** opened Find Place.
- Standard Find Place showed **Add a Person or Place**, resolved Montréal, offered the optional **Name in this World** field, and saved Noah with Montréal retained as the city through one final **Add to World** action.
- The earlier clean import proof preserved the preview and recipient-personalization behavior. The final acceptance pass below repeated the journey from a real final-domain shared HTTPS link after the direct-link web/native update was deployed.
- Choosing Mum/London imported an independent World with London first, Home, focused on the Globe, and relative offsets.
- Pressing Done opened the newly active imported World instead of leaving the user at the desktop.
- The World selector showed both the protected `My World` and the active imported World.
- **I'm Not Listed** opened the reused **Find Your Place** search sheet.

The initial onboarding and import interactions were driven through windowed Screen Sharing. They do not claim physical-keyboard, VoiceOver-speech, or secondary-display verification.

### Signed-service correction

The first clean-start handoff accidentally installed the verified ad-hoc Release product at `/Users/clockdev/Applications/Meridian.app`. That product contained all 30 accepted Living Clock scenes, but it could not authenticate WeatherKit. Weather therefore appeared unavailable, and Living Clock correctly fell back to its neutral legacy Sun/Moon composition. This was an installation/signing error, not stale source or a missing scene catalogue.

The same current source was rebuilt in the logged-in Hooli desktop context with the existing private Apple development identity and Xcode-managed WeatherKit profile; no signing values entered the repository. The replacement app has a valid signature, an embedded profile, the WeatherKit entitlement, universal `x86_64 arm64` code, and all 30 scene assets. Windowed native verification then showed live conditions for Victoria, Seattle, Montreal, and Porto and rendered Victoria's condition-mapped nighttime partial-cloud scene in Living Clock. The signed build log is `.build/review/m11-onboarding/signed-gui-release-build.log` in the Hooli checkout.

## Native acceptance result

Lance completed the reversible Hooli review using both ordinary first launch and a real shared World. The review covered explicit city selection, adding people by choosing a city and optionally naming them, opening and importing the shared link as a recipient, selecting the recipient's Home, preserving an independent private `My World`, collision-safe duplicate behavior, restoring the original local state, and quitting the menu-bar-first app from Settings. The final signed universal build retained live WeatherKit and the accepted Living Clock catalogue.

The native and direct-link cross-surface slice is accepted and closed. Final product naming and domain are complete; App Store packaging, distribution signing, privacy/legal surfaces, store presentation, clean-install beta, archive validation, and submission remain open M11 work.

### Final-domain production recipient pass

The final acceptance pass used a fresh fictional five-place snapshot at `https://mondoclock.com` whose saved native view was deliberately Globe. The public page opened in Places, retained the explicit Globe option, identified itself as a World shared with the recipient, and resolved the exact snapshot. The pass exercised the registered deep-link handoff; the later final widget cleanup removed its redundant app-open button while preserving HTTPS-link paste into Mondo.

On Hooli, the installed `/Users/clockdev/Applications/Mondo Review.app` accepted the final `mondoclock://share/<opaque-code>` handoff both while running and from a cold launch. The native preview showed all five entries before mutation. A listed Vancouver recipient produced an independent five-place copy with Vancouver first and Home. Repeating the same link through **I'm Not Listed** and Find Place produced `M11 Recipient Verification (2)`, added Victoria first and Home, and preserved collision-safe naming. Both copies use Relative to Home and fresh World and entry identifiers.

The two Worlds that existed before the test remained byte-for-byte unchanged. A private pre-test persistence backup remains at `/Users/clockdev/Library/Application Support/Mondo QA Backups/pre-production-recipient-20260907-2149.plist`. The two additive verification Worlds remain available for inspection; nothing was deleted, and `Toyo Team` was restored as the active World. A fresh warnings-as-errors Hooli run of `WorldsSharingTests`, `WorldPersistenceTests`, and `PlaceSearchTests` passed **42 tests, 0 failed**.

The snapshot-authorized weather endpoint returned its intentional public rate-limit response during the final refresh attempt. Snapshot retrieval, web presentation, native handoff, import, and personalization were unaffected; rate-limit mapping is covered by the focused sharing tests. This pass does not claim fresh live weather beyond the prior final-domain service smoke proof.
