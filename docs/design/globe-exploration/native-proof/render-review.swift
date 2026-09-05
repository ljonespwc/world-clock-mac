import AppKit
import MetalKit
import simd

struct Uniforms {
  var viewportSize: SIMD2<Float>
  var cameraDistance: Float
  var yaw: Float
  var pitch: Float
  var sunDirection: SIMD3<Float>
  var backgroundColor: SIMD3<Float>
}

let root = URL(fileURLWithPath: "/Users/clockdev/Developer/meridian-globe-lab/native-proof")
let output = root.appendingPathComponent(".build/globe-evidence")
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let device = MTLCreateSystemDefaultDevice()!
let queue = device.makeCommandQueue()!
let bundle = root.appendingPathComponent(".build/DerivedData/Build/Products/Debug/WorldClock.app/Contents/Resources")
let library = try device.makeLibrary(URL: bundle.appendingPathComponent("default.metallib"))
let loader = MTKTextureLoader(device: device)
let options: [MTKTextureLoader.Option: Any] = [.SRGB: true, .origin: MTKTextureLoader.Origin.topLeft, .generateMipmaps: true]
var dataOptions = options
dataOptions[.SRGB] = false
let start = CFAbsoluteTimeGetCurrent()
let maps = try ["basecolor", "night-emission", "normal", "roughness"].enumerated().map { index, name in
  try loader.newTexture(URL: bundle.appendingPathComponent("EnamelGlobe/\(name)-4k.png"), options: index < 2 ? options : dataOptions)
}
let enamelLoad = CFAbsoluteTimeGetCurrent() - start
let originalStart = CFAbsoluteTimeGetCurrent()
let originalMaps = try ["day", "night"].map { try loader.newTexture(URL: bundle.appendingPathComponent("earth-\($0)-4k.jpg"), options: options) }
let originalLoad = CFAbsoluteTimeGetCurrent() - originalStart
precondition(maps.allSatisfy { $0.width == 4096 && $0.height == 2048 && $0.mipmapLevelCount > 1 })
precondition([MTLPixelFormat.rgba8Unorm_srgb, .bgra8Unorm_srgb].contains(maps[0].pixelFormat))
precondition([MTLPixelFormat.rgba8Unorm, .bgra8Unorm].contains(maps[2].pixelFormat))
let sampler = MTLSamplerDescriptor()
sampler.minFilter = .linear; sampler.magFilter = .linear; sampler.mipFilter = .linear
sampler.sAddressMode = .repeat; sampler.tAddressMode = .clampToEdge
let samplerState = device.makeSamplerState(descriptor: sampler)!
let size = 1200
let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm_srgb, width: size, height: size, mipmapped: false)
descriptor.usage = [.renderTarget, .shaderRead]
descriptor.storageMode = .shared
let target = device.makeTexture(descriptor: descriptor)!
let pipelines = try ["enamelGlobeFragment", "globeFragment"].map { name in
  let d = MTLRenderPipelineDescriptor()
  d.vertexFunction = library.makeFunction(name: "globeVertex")
  d.fragmentFunction = library.makeFunction(name: name)
  d.colorAttachments[0].pixelFormat = .rgba8Unorm_srgb
  return try device.makeRenderPipelineState(descriptor: d)
}

func render(lon: Double, lat: Double, instant: String, original: Bool = false, save: String? = nil) throws -> (Double, [UInt8]) {
  let sun = SunPosition.direction(at: ISO8601DateFormatter().date(from: instant)!)
  var uniforms = Uniforms(viewportSize: SIMD2(repeating: Float(size)), cameraDistance: 2.65,
    yaw: Float(-lon * .pi / 180), pitch: Float(lat * .pi / 180),
    sunDirection: SIMD3(Float(sun.x), Float(sun.y), Float(sun.z)),
    backgroundColor: SIMD3(0.018 / 12.92, 0.026 / 12.92, 0.034 / 12.92))
  let pass = MTLRenderPassDescriptor()
  pass.colorAttachments[0].texture = target
  pass.colorAttachments[0].loadAction = .dontCare
  pass.colorAttachments[0].storeAction = .store
  let command = queue.makeCommandBuffer()!
  let encoder = command.makeRenderCommandEncoder(descriptor: pass)!
  encoder.setRenderPipelineState(pipelines[original ? 1 : 0])
  encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
  for (index, texture) in (original ? originalMaps : maps).enumerated() { encoder.setFragmentTexture(texture, index: index) }
  encoder.setFragmentSamplerState(samplerState, index: 0)
  encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
  encoder.endEncoding()
  command.commit(); command.waitUntilCompleted()
  precondition(command.status == .completed, "GPU command failed")
  var bytes = [UInt8](repeating: 0, count: size * size * 4)
  target.getBytes(&bytes, bytesPerRow: size * 4, from: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0)
  if let save {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: size * 4, bitsPerPixel: 32)!
    bytes.withUnsafeBytes { rep.bitmapData!.update(from: $0.bindMemory(to: UInt8.self).baseAddress!, count: bytes.count) }
    try rep.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(save + ".png"))
  }
  return ((command.gpuEndTime - command.gpuStartTime) * 1000, bytes)
}

let cases: [(String, Double, Double, String)] = [
  ("01-africa-evening", 16, 18, "2026-09-05T18:00:00Z"),
  ("02-africa-day", 16, 18, "2026-09-05T12:00:00Z"),
  ("03-asia-night", 110, 25, "2026-09-05T18:00:00Z"),
  ("04-americas", -90, 18, "2026-09-05T19:00:00Z"),
  ("05-dateline", 180, 0, "2026-09-05T01:00:00Z"),
  ("06-north-pole", 0, 80, "2026-09-05T12:00:00Z"),
  ("07-south-pole", 0, -80, "2026-09-05T12:00:00Z")]
for (name, lon, lat, instant) in cases { _ = try render(lon: lon, lat: lat, instant: instant, save: name) }
let (_, baseline) = try render(lon: 16, lat: 18, instant: cases[0].3, original: true, save: "08-original-comparison")
let (_, candidate) = try render(lon: 16, lat: 18, instant: cases[0].3)
// Outer aura/background must be byte-identical, independent of the material.
var outside = 0
for y in 0..<size { for x in 0..<size {
  let dx = (Double(x) + 0.5 - Double(size)/2)/(Double(size)/2)
  let dy = (Double(y) + 0.5 - Double(size)/2)/(Double(size)/2)
  if dx * dx + dy * dy > 0.75 * 0.75 {
    let i = (y * size + x) * 4
    precondition(Array(baseline[i..<i+4]) == Array(candidate[i..<i+4]))
    outside += 1
  }
} }
var timing: [String: [Double]] = [:]
for original in [true, false] {
  var values: [Double] = []
  for n in 0..<65 {
    let (ms, _) = try render(lon: Double(n * 6), lat: 18, instant: cases[0].3, original: original)
    if n >= 5 { values.append(ms) }
  }
  timing[original ? "original" : "enamel"] = values
}
let report: [String: Any] = [
  "device": device.name, "render_size": [size, size], "sample_count": 1,
  "load_seconds": ["enamel": enamelLoad, "original": originalLoad],
  "texture_allocated_bytes": ["enamel": maps.reduce(0) { $0 + $1.allocatedSize }, "original": originalMaps.reduce(0) { $0 + $1.allocatedSize }],
  "gpu_ms": timing.mapValues { ["median": $0.sorted()[$0.count/2], "max": $0.max()!] },
  "outer_pixels_identical": outside, "status": "PASS",
  "limitations": "Offscreen GPU render timings; not display frame rate, app startup, or interactive acceptance."
]
try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]).write(to: output.appendingPathComponent("renderer-qa.json"))
print(String(data: try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]), encoding: .utf8)!)
