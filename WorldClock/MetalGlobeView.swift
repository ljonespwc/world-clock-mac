import AppKit
import MetalKit
import SwiftUI

struct MetalGlobeView: NSViewRepresentable {
  @ObservedObject var model: GlobeViewModel

  func makeCoordinator() -> Coordinator {
    Coordinator(model: model)
  }

  func makeNSView(context: Context) -> InteractiveMetalView {
    let view = InteractiveMetalView()
    view.device = MTLCreateSystemDefaultDevice()
    view.colorPixelFormat = .bgra8Unorm_srgb
    view.clearColor = MTLClearColor(
      red: MeridianVisualStyle.surfaceLinearRed,
      green: MeridianVisualStyle.surfaceLinearGreen,
      blue: MeridianVisualStyle.surfaceLinearBlue,
      alpha: 1
    )
    view.framebufferOnly = true
    view.enableSetNeedsDisplay = true
    view.isPaused = true
    view.preferredFramesPerSecond = 60
    if view.device?.supportsTextureSampleCount(4) == true {
      view.sampleCount = 4
    }

    guard let device = view.device else {
      preconditionFailure("Metal is required for Meridian globe rendering")
    }
    let renderer = GlobeRenderer(
      device: device,
      colorPixelFormat: view.colorPixelFormat,
      sampleCount: view.sampleCount,
      bundle: .main
    )
    context.coordinator.renderer = renderer
    view.delegate = renderer
    view.interactionDelegate = context.coordinator
    view.setAccessibilityRole(.group)
    view.setAccessibilityLabel("Interactive Meridian globe")
    view.setAccessibilityHelp(
      "Drag to rotate, scroll to zoom, or use arrow and plus or minus keys.")
    context.coordinator.update(view: view)
    return view
  }

  func updateNSView(_ view: InteractiveMetalView, context: Context) {
    context.coordinator.model = model
    context.coordinator.update(view: view)
  }

  @MainActor
  final class Coordinator: NSObject, InteractiveMetalViewDelegate {
    var model: GlobeViewModel
    var renderer: GlobeRenderer?

    init(model: GlobeViewModel) {
      self.model = model
    }

    func interactionBegan(in view: InteractiveMetalView) {
      model.beginInteraction()
    }

    func interactionChanged(in view: InteractiveMetalView, deltaX: Double, deltaY: Double) {
      model.rotate(deltaX: deltaX, deltaY: deltaY)
      update(view: view)
    }

    func interactionEnded(in view: InteractiveMetalView) {
      model.endInteraction()
      update(view: view)
    }

    func zoomChanged(in view: InteractiveMetalView, delta: Double) {
      model.beginInteraction()
      model.zoom(delta: delta)
      update(view: view)
      model.endInteraction()
    }

    func keyboardRotation(in view: InteractiveMetalView, deltaX: Double, deltaY: Double) {
      model.rotate(deltaX: deltaX, deltaY: deltaY)
      update(view: view)
    }

    func viewportChanged(in view: InteractiveMetalView) {
      model.updateProjection(viewSize: view.bounds.size)
      view.needsDisplay = true
    }

    func update(view: MTKView) {
      renderer?.rotation = model.rotation
      renderer?.sunDirection = model.renderInputs.sunDirection
      model.updateProjection(viewSize: view.bounds.size)
      view.needsDisplay = true
    }
  }
}

@MainActor
protocol InteractiveMetalViewDelegate: AnyObject {
  func interactionBegan(in view: InteractiveMetalView)
  func interactionChanged(in view: InteractiveMetalView, deltaX: Double, deltaY: Double)
  func interactionEnded(in view: InteractiveMetalView)
  func zoomChanged(in view: InteractiveMetalView, delta: Double)
  func keyboardRotation(in view: InteractiveMetalView, deltaX: Double, deltaY: Double)
  func viewportChanged(in view: InteractiveMetalView)
}

final class InteractiveMetalView: MTKView {
  weak var interactionDelegate: InteractiveMetalViewDelegate?
  private var lastDragLocation: CGPoint?

  override var acceptsFirstResponder: Bool { true }

  override func mouseDown(with event: NSEvent) {
    window?.makeFirstResponder(self)
    lastDragLocation = convert(event.locationInWindow, from: nil)
    interactionDelegate?.interactionBegan(in: self)
  }

  override func mouseDragged(with event: NSEvent) {
    let location = convert(event.locationInWindow, from: nil)
    defer { lastDragLocation = location }
    guard let previous = lastDragLocation else { return }
    let delta = GlobeInteraction.dragDelta(from: previous, to: location)
    interactionDelegate?.interactionChanged(
      in: self,
      deltaX: delta.x,
      deltaY: delta.y
    )
  }

  override func mouseUp(with event: NSEvent) {
    lastDragLocation = nil
    interactionDelegate?.interactionEnded(in: self)
  }

  override func scrollWheel(with event: NSEvent) {
    interactionDelegate?.zoomChanged(in: self, delta: event.scrollingDeltaY)
  }

  override func keyDown(with event: NSEvent) {
    let step = event.modifierFlags.contains(.shift) ? 18.0 : 7.0
    switch event.keyCode {
    case 123:
      interactionDelegate?.keyboardRotation(in: self, deltaX: -step, deltaY: 0)
    case 124:
      interactionDelegate?.keyboardRotation(in: self, deltaX: step, deltaY: 0)
    case 125:
      interactionDelegate?.keyboardRotation(in: self, deltaX: 0, deltaY: step)
    case 126:
      interactionDelegate?.keyboardRotation(in: self, deltaX: 0, deltaY: -step)
    case 24, 69:
      interactionDelegate?.zoomChanged(in: self, delta: step)
    case 27, 78:
      interactionDelegate?.zoomChanged(in: self, delta: -step)
    default:
      super.keyDown(with: event)
    }
  }

  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    window?.makeFirstResponder(self)
  }

  override func layout() {
    super.layout()
    interactionDelegate?.viewportChanged(in: self)
  }
}

private struct GlobeUniforms {
  var viewportSize: SIMD2<Float>
  var cameraDistance: Float
  var yaw: Float
  var pitch: Float
  var sunDirection: SIMD3<Float>
  var backgroundColor: SIMD3<Float>
}

final class GlobeRenderer: NSObject, MTKViewDelegate {
  private let commandQueue: MTLCommandQueue
  private let pipelineState: MTLRenderPipelineState
  private let dayTexture: MTLTexture
  private let nightTexture: MTLTexture
  private let normalTexture: MTLTexture
  private let roughnessTexture: MTLTexture
  private let samplerState: MTLSamplerState

  var rotation = GlobeRotation()
  var sunDirection = SIMD3<Double>(0, 0, 1)

  init(
    device: MTLDevice,
    colorPixelFormat: MTLPixelFormat,
    sampleCount: Int,
    bundle: Bundle
  ) {
    guard
      let commandQueue = device.makeCommandQueue(),
      let library = device.makeDefaultLibrary(),
      let vertex = library.makeFunction(name: "globeVertex"),
      let fragment = library.makeFunction(name: "enamelGlobeFragment")
    else {
      preconditionFailure("Metal is required for Meridian globe rendering")
    }

    let textureLoader = MTKTextureLoader(device: device)
    let colorTextureOptions: [MTKTextureLoader.Option: Any] = [
      .SRGB: true,
      .origin: MTKTextureLoader.Origin.topLeft,
      .generateMipmaps: true,
    ]
    let dataTextureOptions: [MTKTextureLoader.Option: Any] = [
      .SRGB: false,
      .origin: MTKTextureLoader.Origin.topLeft,
      .generateMipmaps: true,
    ]
    guard
      let dayURL = bundle.url(
        forResource: "basecolor-4k",
        withExtension: "png",
        subdirectory: "EnamelGlobe"
      ),
      let nightURL = bundle.url(
        forResource: "night-emission-4k",
        withExtension: "png",
        subdirectory: "EnamelGlobe"
      ),
      let normalURL = bundle.url(
        forResource: "normal-4k",
        withExtension: "png",
        subdirectory: "EnamelGlobe"
      ),
      let roughnessURL = bundle.url(
        forResource: "roughness-4k",
        withExtension: "png",
        subdirectory: "EnamelGlobe"
      ),
      let dayTexture = try? textureLoader.newTexture(URL: dayURL, options: colorTextureOptions),
      let nightTexture = try? textureLoader.newTexture(URL: nightURL, options: colorTextureOptions),
      let normalTexture = try? textureLoader.newTexture(URL: normalURL, options: dataTextureOptions),
      let roughnessTexture = try? textureLoader.newTexture(
        URL: roughnessURL,
        options: dataTextureOptions
      )
    else {
      preconditionFailure("The bundled Meridian globe textures are required")
    }

    let samplerDescriptor = MTLSamplerDescriptor()
    samplerDescriptor.minFilter = .linear
    samplerDescriptor.magFilter = .linear
    samplerDescriptor.mipFilter = .linear
    samplerDescriptor.sAddressMode = .repeat
    samplerDescriptor.tAddressMode = .clampToEdge
    guard let samplerState = device.makeSamplerState(descriptor: samplerDescriptor) else {
      preconditionFailure("Unable to create the globe texture sampler")
    }

    let descriptor = MTLRenderPipelineDescriptor()
    descriptor.vertexFunction = vertex
    descriptor.fragmentFunction = fragment
    descriptor.colorAttachments[0].pixelFormat = colorPixelFormat
    descriptor.rasterSampleCount = sampleCount

    do {
      pipelineState = try device.makeRenderPipelineState(descriptor: descriptor)
    } catch {
      preconditionFailure("Unable to create globe pipeline: \(error)")
    }

    self.commandQueue = commandQueue
    self.dayTexture = dayTexture
    self.nightTexture = nightTexture
    self.normalTexture = normalTexture
    self.roughnessTexture = roughnessTexture
    self.samplerState = samplerState
    super.init()
  }

  func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
    view.needsDisplay = true
  }

  func draw(in view: MTKView) {
    guard
      view.drawableSize.width > 0,
      view.drawableSize.height > 0,
      let descriptor = view.currentRenderPassDescriptor,
      let drawable = view.currentDrawable,
      let commandBuffer = commandQueue.makeCommandBuffer(),
      let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)
    else { return }

    var uniforms = GlobeUniforms(
      viewportSize: SIMD2(Float(view.drawableSize.width), Float(view.drawableSize.height)),
      cameraDistance: Float(rotation.cameraDistance),
      yaw: Float(rotation.yaw),
      pitch: Float(rotation.pitch),
      sunDirection: sunDirection.asFloat,
      backgroundColor: SIMD3(
        Float(MeridianVisualStyle.surfaceLinearRed),
        Float(MeridianVisualStyle.surfaceLinearGreen),
        Float(MeridianVisualStyle.surfaceLinearBlue)
      )
    )

    encoder.setRenderPipelineState(pipelineState)
    encoder.setFragmentBytes(&uniforms, length: MemoryLayout<GlobeUniforms>.stride, index: 0)
    encoder.setFragmentTexture(dayTexture, index: 0)
    encoder.setFragmentTexture(nightTexture, index: 1)
    encoder.setFragmentTexture(normalTexture, index: 2)
    encoder.setFragmentTexture(roughnessTexture, index: 3)
    encoder.setFragmentSamplerState(samplerState, index: 0)
    encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
    encoder.endEncoding()
    commandBuffer.present(drawable)
    commandBuffer.commit()
  }
}

extension SIMD3 where Scalar == Double {
  fileprivate var asFloat: SIMD3<Float> {
    SIMD3<Float>(Float(x), Float(y), Float(z))
  }
}
