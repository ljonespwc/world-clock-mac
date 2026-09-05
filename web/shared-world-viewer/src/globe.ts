import { displayName, type Entry } from "./document";
import { sunDirection, vector } from "./solar";
import { globeFragment, globeMaps } from "./globe-material";

export function rotate(v: number[], yaw: number, pitch: number) {
  const x = Math.cos(yaw) * v[0] + Math.sin(yaw) * v[2],
    z = -Math.sin(yaw) * v[0] + Math.cos(yaw) * v[2];
  return [
    x,
    Math.cos(pitch) * v[1] - Math.sin(pitch) * z,
    Math.sin(pitch) * v[1] + Math.cos(pitch) * z,
  ];
}
const vertex =
  "attribute vec2 position; void main(){gl_Position=vec4(position,0.,1.);}";
/** One quad, a ray/sphere intersection and four local maps. No animation loop. */
export class Globe {
  private gl: WebGLRenderingContext;
  private program: WebGLProgram;
  private yaw = 0;
  private pitch = 0;
  private zoom = 1;
  private instant = 0;
  private selected = "";
  private visible = false;
  private frame = 0;
  private loaded = false;
  private markers: { e: Entry; button: HTMLButtonElement }[] = [];
  private observer: ResizeObserver;
  private textures: WebGLTexture[] = [];
  private images = new Set<HTMLImageElement>();
  private stopped = false;
  private buffer: WebGLBuffer;
  private gradients: boolean;
  readonly canvas = document.createElement("canvas");
  private status = document.createElement("p");
  constructor(
    private host: HTMLElement,
    entries: Entry[],
    private homeID: string,
    private select: (id: string) => void,
  ) {
    this.canvas.setAttribute(
      "aria-label",
      "Earth. Drag to rotate; arrow keys rotate; plus and minus zoom.",
    );
    this.canvas.setAttribute("role", "img");
    this.canvas.tabIndex = 0;
    this.canvas.id = "earth";
    this.host.append(this.canvas);
    this.status.className = "globe-status";
    this.status.setAttribute("role", "status");
    this.status.textContent = "Loading Earth…";
    this.host.append(this.status);
    const gl = this.canvas.getContext("webgl", {
      alpha: false,
      antialias: true,
      preserveDrawingBuffer: true,
    });
    if (!gl)
      throw new Error(
        "WebGL is unavailable. Select any place below to explore its time and daylight.",
      );
    this.gl = gl;
    this.gradients = !!(
      gl.getExtension("OES_standard_derivatives") &&
      gl.getExtension("EXT_shader_texture_lod")
    );
    const compile = (type: number, source: string) => {
      const shader = gl.createShader(type)!;
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS))
        throw new Error(
          "Earth could not be rendered in this browser. Places remains available.",
        );
      return shader;
    };
    const vs = compile(gl.VERTEX_SHADER, vertex),
      fs = compile(gl.FRAGMENT_SHADER, globeFragment(this.gradients));
    this.program = gl.createProgram()!;
    gl.attachShader(this.program, vs);
    gl.attachShader(this.program, fs);
    gl.linkProgram(this.program);
    gl.deleteShader(vs);
    gl.deleteShader(fs);
    if (!gl.getProgramParameter(this.program, gl.LINK_STATUS))
      throw new Error(
        "Earth rendering is unavailable. Places remains available.",
      );
    gl.useProgram(this.program);
    this.buffer = gl.createBuffer()!;
    gl.bindBuffer(gl.ARRAY_BUFFER, this.buffer);
    gl.bufferData(
      gl.ARRAY_BUFFER,
      new Float32Array([-1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 1]),
      gl.STATIC_DRAW,
    );
    const position = gl.getAttribLocation(this.program, "position");
    gl.enableVertexAttribArray(position);
    gl.vertexAttribPointer(position, 2, gl.FLOAT, false, 0, 0);
    entries.forEach((e) => {
      const button = document.createElement("button");
      button.className = "marker";
      button.hidden = true;
      button.setAttribute(
        "aria-label",
        "Focus " + displayName(e) + ", " + e.city,
      );
      button.title = displayName(e) + " · " + e.city;
      const dot = document.createElement("span");
      dot.className = "dot";
      const label = document.createElement("span");
      label.className = "marker-label";
      label.textContent = displayName(e);
      button.append(dot, label);
      button.onclick = () => select(e.id);
      this.host.append(button);
      this.markers.push({ e, button });
    });
    this.observer = new ResizeObserver(() => this.request());
    this.observer.observe(host);
    let drag: { x: number; y: number } | null = null;
    this.canvas.onpointerdown = (e) => {
      drag = { x: e.clientX, y: e.clientY };
      this.canvas.setPointerCapture(e.pointerId);
    };
    this.canvas.onpointermove = (e) => {
      if (!drag) return;
      this.turn((e.clientX - drag.x) * 0.006, (e.clientY - drag.y) * 0.006);
      drag = { x: e.clientX, y: e.clientY };
    };
    this.canvas.onpointerup = this.canvas.onpointercancel = () => {
      drag = null;
    };
    this.canvas.onkeydown = (e) => {
      const moves: Record<string, number[]> = {
        ArrowLeft: [-0.12, 0],
        ArrowRight: [0.12, 0],
        ArrowUp: [0, -0.12],
        ArrowDown: [0, 0.12],
      };
      if (moves[e.key]) {
        e.preventDefault();
        this.turn(...(moves[e.key] as [number, number]));
      }
      if (["+", "=", "-"].includes(e.key)) {
        e.preventDefault();
        this.changeZoom(e.key === "-" ? -0.1 : 0.1);
      }
    };
    // Wheel zoom is opt-in while the globe has focus, so ordinary page scrolling survives.
    this.canvas.addEventListener(
      "wheel",
      (e) => {
        if (document.activeElement !== this.canvas) return;
        e.preventDefault();
        this.changeZoom(-e.deltaY * 0.001);
      },
      { passive: false },
    );
    this.canvas.addEventListener("webglcontextlost", (e) => {
      e.preventDefault();
      this.dispose();
      this.status.hidden = false;
      this.status.textContent =
        "Earth rendering was interrupted. Reload to restore it; Places remains available.";
      this.markers.forEach((m) => (m.button.hidden = true));
    });
    Promise.all(globeMaps.map(([name], i) => this.loadTexture(name, i)))
      .then(() => {
        if (this.stopped) return;
        this.loaded = true;
        this.status.hidden = true;
        this.request();
      })
      .catch(() => {
        if (this.stopped) return;
        this.dispose();
        this.status.hidden = false;
        this.status.textContent =
          "Earth imagery is unavailable. Times and daylight remain available below and in Places.";
      });
  }
  private loadTexture(name: string, index: number) {
    return new Promise<void>((resolve, reject) => {
      const image = new Image();
      this.images.add(image);
      image.onload = () => {
        this.images.delete(image);
        if (this.stopped) return;
        if (image.naturalWidth !== 2048 || image.naturalHeight !== 1024) {
          reject(new Error("Invalid Earth map dimensions"));
          return;
        }
        const gl = this.gl;
        // Preserve map bytes: colour decoding is explicit in the shader and
        // linear PNG normal/roughness data must never receive browser conversion.
        gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
        gl.activeTexture(gl.TEXTURE0 + index);
        const texture = gl.createTexture()!;
        this.textures.push(texture);
        gl.bindTexture(gl.TEXTURE_2D, texture);
        gl.texImage2D(
          gl.TEXTURE_2D,
          0,
          gl.RGB,
          gl.RGB,
          gl.UNSIGNED_BYTE,
          image,
        );
        gl.generateMipmap(gl.TEXTURE_2D);
        gl.texParameteri(
          gl.TEXTURE_2D,
          gl.TEXTURE_MIN_FILTER,
          this.gradients ? gl.LINEAR_MIPMAP_LINEAR : gl.LINEAR,
        );
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        gl.uniform1i(
          gl.getUniformLocation(this.program, globeMaps[index][1]),
          index,
        );
        resolve();
      };
      image.onerror = () => {
        this.images.delete(image);
        reject(new Error("Earth map unavailable"));
      };
      image.src = import.meta.env.BASE_URL + "assets/" + name;
    });
  }
  dispose() {
    if (this.stopped) return;
    this.stopped = true;
    this.loaded = false;
    cancelAnimationFrame(this.frame);
    this.frame = 0;
    this.observer.disconnect();
    for (const image of this.images) {
      image.onload = image.onerror = null;
      image.removeAttribute("src");
    }
    this.images.clear();
    this.textures.forEach((texture) => this.gl.deleteTexture(texture));
    this.textures = [];
    this.gl.deleteBuffer(this.buffer);
    this.gl.deleteProgram(this.program);
  }
  focus(e: Entry) {
    this.selected = e.id;
    this.yaw = (-e.coordinates.longitude * Math.PI) / 180;
    this.pitch = (e.coordinates.latitude * Math.PI) / 180;
    this.request();
  }
  show(value: boolean) {
    this.visible = value;
    if (value) this.request();
  }
  time(ms: number) {
    this.instant = ms;
    this.request();
  }
  turn(x: number, y: number) {
    this.yaw = (this.yaw + x) % (2 * Math.PI);
    this.pitch = Math.max(-Math.PI / 2, Math.min(Math.PI / 2, this.pitch + y));
    this.request();
  }
  changeZoom(delta: number) {
    this.zoom = Math.max(0.65, Math.min(1.25, this.zoom + delta));
    this.request();
  }
  private request() {
    if (!this.visible || this.frame || !this.loaded || document.hidden) return;
    this.frame = requestAnimationFrame(() => {
      this.frame = 0;
      if (this.visible && this.loaded && !document.hidden) this.draw();
    });
  }
  private draw() {
    const w = this.host.clientWidth,
      h = this.host.clientHeight;
    if (!w || !h) return;
    const dpr = Math.min(devicePixelRatio || 1, 2),
      r = Math.min(w, h) * 0.405 * this.zoom,
      gl = this.gl;
    this.canvas.width = Math.round(w * dpr);
    this.canvas.height = Math.round(h * dpr);
    gl.viewport(0, 0, this.canvas.width, this.canvas.height);
    gl.uniform2f(
      gl.getUniformLocation(this.program, "size"),
      this.canvas.width,
      this.canvas.height,
    );
    gl.uniform1f(gl.getUniformLocation(this.program, "radius"), r * dpr);
    gl.uniform2f(
      gl.getUniformLocation(this.program, "rotation"),
      this.yaw,
      this.pitch,
    );
    gl.uniform3fv(
      gl.getUniformLocation(this.program, "sun"),
      sunDirection(this.instant),
    );
    gl.drawArrays(gl.TRIANGLES, 0, 6);
    this.canvas.dataset.instant = String(this.instant);
    this.canvas.dataset.renders = String(
      Number(this.canvas.dataset.renders || 0) + 1,
    );
    const occupied: { x: number; y: number }[] = [];
    const sorted = [...this.markers].sort(
      (a, b) =>
        Number(b.e.id === this.selected) - Number(a.e.id === this.selected),
    );
    for (const { e, button } of sorted) {
      const v = rotate(
        vector(e.coordinates.latitude, e.coordinates.longitude),
        this.yaw,
        this.pitch,
      );
      const x = w / 2 + v[0] * r,
        y = h / 2 - v[1] * r;
      const collision = occupied.some((p) => Math.hypot(x - p.x, y - p.y) < 26);
      button.hidden =
        v[2] < 0.05 ||
        x < 12 ||
        x > w - 12 ||
        y < 12 ||
        y > h - 12 ||
        collision;
      if (button.hidden) continue;
      occupied.push({ x, y });
      button.style.left = x + "px";
      button.style.top = y + "px";
      button.classList.toggle("selected", e.id === this.selected);
      button.classList.toggle(
        "home",
        e.id.toLowerCase() === this.homeID.toLowerCase(),
      );
      button.classList.toggle("label-left", x > w * 0.62);
      button.setAttribute("aria-pressed", String(e.id === this.selected));
    }
  }
}
