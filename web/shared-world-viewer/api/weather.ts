import { handlePublicWeather } from "../server/vercel-runtime.js";

export default { fetch: handlePublicWeather };
