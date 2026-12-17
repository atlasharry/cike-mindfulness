import Foundation
import Metal
import simd

/// Normalized coordinates are shared by the touch surface, camera and light.
/// +y is up on the stage, +z points at the viewer. Each scene fits a 300 pt square.
struct ReliefFrame: Equatable {
    enum Scene: UInt32, CaseIterable {
        case hands, feet, sound, sight, breath, emotion
        case stillWater, rain, tide, reeds

        func imageName(night: Bool) -> String {
            "Form-" + String(describing: self) + (night ? "-night" : "-day")
        }

        init(_ family: PracticeFamily) {
            switch family {
            case .hands: self = .hands
            case .feet: self = .feet
            case .sound: self = .sound
            case .sight: self = .sight
            case .breath: self = .breath
            case .emotion: self = .emotion
            }
        }
    }

    var scene: Scene
    var seconds: Double
    var night: Bool
    var focus = CGPoint.zero
    var pressure = 0.0
    var origin = CGPoint.zero
    var waveAge = 5.0
    var waveStrength = 0.0
    var pull = CGPoint.zero
    var speed = 0.0
    var light = 0.0
    var rotation = SIMD4<Float>(0, 0, 0, 1)
}

/// A small set of shared pipelines for all six forms. The light sees the same deformed
/// geometry as the camera. Inactive views keep the last frame, never a timer.
final class ReliefRenderer {
    private struct Uniforms {
        var frame: SIMD4<Float>
        var touch: SIMD4<Float>
        var wave: SIMD4<Float>
        var dynamics: SIMD4<Float>
        var rotation: SIMD4<Float>
        var model: SIMD4<UInt32>
    }

    fileprivate struct Mesh {
        let columns: Int
        let rows: Int
        let indices: MTLBuffer
        var count: Int { columns * rows * 6 }
        init?(_ device: MTLDevice, _ columns: Int, _ rows: Int) {
            self.columns = columns
            self.rows = rows
            var values = [UInt16]()
            values.reserveCapacity(6 * columns * rows)
            for j in 0..<rows {
                for i in 0..<columns {
                    let a = UInt16(j * (columns + 1) + i)
                    let b = a + UInt16(columns + 1)
                    values.append(contentsOf: [a, a + 1, b, b, a + 1, b + 1])
                }
            }
            guard let buffer = device.makeBuffer(bytes: values, length: values.count * 2,
                                                 options: .storageModeShared) else { return nil }
            indices = buffer
        }
    }

    fileprivate struct Batch {
        let mesh: Mesh
        let part: UInt32
        let copies: Int
        init(_ mesh: Mesh, _ part: UInt32, _ count: Int = 1) {
            self.mesh = mesh
            self.part = part
            self.copies = count
        }
    }

    // All surfaces on a device share immutable pipelines and a serial queue.
    // Draw attachments belong to one view, so a fade can overlap two scenes.
    final class Studio {
        fileprivate let device: MTLDevice
        fileprivate let queue: MTLCommandQueue
        fileprivate let shadow: MTLRenderPipelineState
        fileprivate let distribution: MTLComputePipelineState
        fileprivate let diffuse: MTLComputePipelineState
        fileprivate let absorb: MTLRenderPipelineState
        fileprivate let surface: MTLRenderPipelineState
        fileprivate let atmosphere: MTLRenderPipelineState
        fileprivate let depth: MTLDepthStencilState
        fileprivate let samples: Int
        fileprivate let batches: [ReliefFrame.Scene: [Batch]]

        init?(device: MTLDevice, library: MTLLibrary, multisample: Bool = true) {
            self.device = device
            guard let queue = device.makeCommandQueue(),
                  let wing = Mesh(device, 48, 28), let smooth = Mesh(device, 180, 58),
                  let iris = Mesh(device, 76, 36), let bead = Mesh(device, 40, 28),
                  let dew = Mesh(device, 20, 12), let plane = Mesh(device, 108, 74) else { return nil }
            self.queue = queue
            let layouts: [ReliefFrame.Scene: [Batch]] = [
                .hands: [Batch(wing, 0, 8), Batch(bead, 1)],
                .feet: [Batch(iris, 0, 3)],
                .sound: [Batch(smooth, 0), Batch(bead, 1)],
                .sight: [Batch(iris, 0, 5), Batch(bead, 1)],
                .breath: [Batch(wing, 0, 8), Batch(wing, 2, 8), Batch(bead, 1)],
                .emotion: [Batch(smooth, 0)],
                .stillWater: [Batch(plane, 0), Batch(bead, 1)],
                .rain: [Batch(plane, 0), Batch(dew, 1, 7)],
                .tide: [Batch(plane, 0)],
                .reeds: [Batch(wing, 0, 6)]
            ]
            batches = layouts
            let count = multisample && device.supportsTextureSampleCount(4) ? 4 : 1
            samples = count
            func pipeline(_ vertex: String, _ fragment: String? = nil) throws -> MTLRenderPipelineState {
                let desc = MTLRenderPipelineDescriptor()
                desc.label = vertex
                desc.vertexFunction = library.makeFunction(name: vertex)
                desc.depthAttachmentPixelFormat = .depth32Float
                if let fragment {
                    desc.fragmentFunction = library.makeFunction(name: fragment)
                    if fragment == "reliefDensity" {
                        desc.depthAttachmentPixelFormat = .invalid
                        let layer = desc.colorAttachments[0]!
                        layer.pixelFormat = .rgba16Float
                        layer.isBlendingEnabled = true
                        layer.sourceRGBBlendFactor = .one
                        layer.destinationRGBBlendFactor = .one
                        layer.sourceAlphaBlendFactor = .one
                        layer.destinationAlphaBlendFactor = .one
                    } else {
                        desc.rasterSampleCount = count
                        let layer = desc.colorAttachments[0]!
                        layer.pixelFormat = .bgra8Unorm
                        if fragment == "reliefMaterial" {
                            layer.isBlendingEnabled = true
                            layer.sourceRGBBlendFactor = .one
                            layer.destinationRGBBlendFactor = .oneMinusSourceAlpha
                            layer.sourceAlphaBlendFactor = .one
                            layer.destinationAlphaBlendFactor = .oneMinusSourceAlpha
                        }
                    }
                }
                return try device.makeRenderPipelineState(descriptor: desc)
            }
            let ds = MTLDepthStencilDescriptor()
            ds.depthCompareFunction = .less
            ds.isDepthWriteEnabled = true
            guard let depth = device.makeDepthStencilState(descriptor: ds) else { return nil }
            self.depth = depth
            do {
                guard let first = library.makeFunction(name: "reliefDistribution"),
                      let second = library.makeFunction(name: "reliefDiffuse") else { return nil }
                distribution = try device.makeComputePipelineState(function: first)
                diffuse = try device.makeComputePipelineState(function: second)
                shadow = try pipeline("reliefLight")
                absorb = try pipeline("reliefSurface", "reliefDensity")
                surface = try pipeline("reliefSurface", "reliefMaterial")
                atmosphere = try pipeline("reliefPlane", "reliefAtmosphere")
            } catch {
                #if DEBUG
                print("Relief pipeline: \(error)")
                #endif
                return nil
            }
        }
    }

    private let studio: Studio
    private var canvas: MTLTexture?
    private var depth: MTLTexture?
    private let shadow: MTLTexture
    private let horizontal: MTLTexture
    private let distribution: MTLTexture
    private let absorb: MTLTexture
    private static let resolution = 384

    init?(studio: Studio) {
        self.studio = studio
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .depth32Float, width: Self.resolution,
                                                           height: Self.resolution, mipmapped: false)
        desc.storageMode = .private
        desc.usage = [.renderTarget, .shaderRead]
        guard let shadow = studio.device.makeTexture(descriptor: desc) else { return nil }
        self.shadow = shadow
        desc.pixelFormat = .rg16Float
        desc.usage = [.shaderRead, .shaderWrite]
        guard let horizontal = studio.device.makeTexture(descriptor: desc),
              let distribution = studio.device.makeTexture(descriptor: desc) else { return nil }
        self.horizontal = horizontal
        self.distribution = distribution
        desc.pixelFormat = .rgba16Float
        desc.usage = [.renderTarget, .shaderRead]
        guard let absorb = studio.device.makeTexture(descriptor: desc) else { return nil }
        self.absorb = absorb
    }

    private func prepare(width: Int, height: Int) -> Bool {
        if depth?.width == width, depth?.height == height { return true }
        func target(_ format: MTLPixelFormat) -> MTLTexture? {
            let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: width,
                                                                height: height, mipmapped: false)
            desc.textureType = studio.samples == 1 ? .type2D : .type2DMultisample
            desc.sampleCount = studio.samples
            desc.usage = .renderTarget
            #if targetEnvironment(simulator)
            desc.storageMode = .private
            #else
            desc.storageMode = studio.device.supportsFamily(.apple4) ? .memoryless : .private
            #endif
            return studio.device.makeTexture(descriptor: desc)
        }
        canvas = studio.samples > 1 ? target(.bgra8Unorm) : nil
        guard studio.samples == 1 || canvas != nil else { depth = nil; return false }
        depth = target(.depth32Float)
        return depth != nil
    }

    func encode(_ state: ReliefFrame, into target: MTLTexture) -> MTLCommandBuffer? {
        guard target.width > 0, target.height > 0, prepare(width: target.width, height: target.height),
              let commands = studio.queue.makeCommandBuffer() else { return nil }
        commands.label = "此刻 · Surface"
        guard let layout = studio.batches[state.scene] else { return nil }
        let breath = PresenceRhythm.breath(at: state.seconds)
        var params = Uniforms(
            frame: .init(Float(state.seconds), Float(target.width), Float(target.height), state.night ? 1 : 0),
            touch: .init(Float(state.focus.x), -Float(state.focus.y), Float(state.pressure), Float(state.light)),
            wave: .init(Float(state.origin.x), -Float(state.origin.y), Float(state.waveAge), Float(state.waveStrength)),
            dynamics: .init(Float(state.pull.x), -Float(state.pull.y), Float(state.speed), Float(breath.openingAmount)),
            rotation: state.rotation,
            model: .init(state.scene.rawValue, 0, 0, 0))
        let bytes = MemoryLayout<Uniforms>.stride
        func draw(_ encoder: MTLRenderCommandEncoder, pipeline: MTLRenderPipelineState) {
            if pipeline !== studio.absorb { encoder.setDepthStencilState(studio.depth) }
            encoder.setRenderPipelineState(pipeline)
            for batch in layout {
                params.model = .init(state.scene.rawValue, batch.part, UInt32(batch.mesh.columns), UInt32(batch.mesh.rows))
                encoder.setVertexBytes(&params, length: bytes, index: 0)
                if pipeline !== studio.shadow { encoder.setFragmentBytes(&params, length: bytes, index: 0) }
                encoder.drawIndexedPrimitives(type: .triangle, indexCount: batch.mesh.count, indexType: .uint16,
                                              indexBuffer: batch.mesh.indices, indexBufferOffset: 0,
                                              instanceCount: batch.copies)
            }
            encoder.endEncoding()
        }
        let light = MTLRenderPassDescriptor()
        light.depthAttachment.texture = shadow
        light.depthAttachment.loadAction = .clear
        light.depthAttachment.clearDepth = 1
        light.depthAttachment.storeAction = .store
        guard let lightPass = commands.makeRenderCommandEncoder(descriptor: light) else { return nil }
        draw(lightPass, pipeline: studio.shadow)
        // Filter two depth moments to keep the self-shadow soft during a fold.
        guard let filter = commands.makeComputeCommandEncoder() else { return nil }
        let groups = MTLSize(width: Self.resolution / 16, height: Self.resolution / 16, depth: 1)
        let threads = MTLSize(width: 16, height: 16, depth: 1)
        filter.setComputePipelineState(studio.distribution)
        filter.setTexture(shadow, index: 0)
        filter.setTexture(horizontal, index: 1)
        filter.dispatchThreadgroups(groups, threadsPerThreadgroup: threads)
        filter.setComputePipelineState(studio.diffuse)
        filter.setTexture(horizontal, index: 0)
        filter.setTexture(distribution, index: 1)
        filter.dispatchThreadgroups(groups, threadsPerThreadgroup: threads)
        filter.endEncoding()

        // Every petal contributes optical thickness, including those hidden
        // behind the front surface. Only the nearest layer reflects directly.
        let layers = MTLRenderPassDescriptor()
        layers.colorAttachments[0].texture = absorb
        layers.colorAttachments[0].loadAction = .clear
        layers.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        layers.colorAttachments[0].storeAction = .store
        guard let transmission = commands.makeRenderCommandEncoder(descriptor: layers) else { return nil }
        draw(transmission, pipeline: studio.absorb)

        let paint = MTLRenderPassDescriptor()
        paint.colorAttachments[0].texture = canvas ?? target
        paint.colorAttachments[0].loadAction = .clear
        paint.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        if canvas != nil {
            paint.colorAttachments[0].resolveTexture = target
            paint.colorAttachments[0].storeAction = .multisampleResolve
        } else { paint.colorAttachments[0].storeAction = .store }
        paint.depthAttachment.texture = depth
        paint.depthAttachment.loadAction = .clear
        paint.depthAttachment.clearDepth = 1
        paint.depthAttachment.storeAction = .dontCare
        guard let camera = commands.makeRenderCommandEncoder(descriptor: paint) else { return nil }
        camera.setRenderPipelineState(studio.atmosphere)
        camera.setFragmentBytes(&params, length: bytes, index: 0)
        camera.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        camera.setFragmentTexture(distribution, index: 0)
        camera.setFragmentTexture(absorb, index: 1)
        draw(camera, pipeline: studio.surface)
        return commands
    }
}
