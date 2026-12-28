//
//  CardsView.swift
//  IndustrialKit
//
//  Created by Artem on 22.12.2022.
//

import SwiftUI
import RealityKit
import IndustrialKit

//MARK: - Box card view
public struct BoxCard<Content: View>: View
{
    // Titles
    let title: String?
    let subtitle: String?
    
    // Color
    let color: Color
    
    // Shape
    let corner_radius: CGFloat
    let depth: CGFloat
    let shows_shadow: Bool
    
    // Behavior
    let enables_hover: Bool
    
    // Symbol
    let symbol_name: String
    let symbol_size: CGFloat
    let symbol_weight: Font.Weight
    
    // Rename
    @Binding public var is_renaming: Bool
    @State private var new_name: String
    @FocusState private var is_focused: Bool
    let on_rename: (String) -> ()
    
    // Overlay
    let overlay_view: Content?
    
    private let default_color = Color(red: 192/255, green: 192/255, blue: 192/255)
    private let gradient: LinearGradient
    
    public init(
        title: String? = nil,
        subtitle: String? = nil,
        
        color: Color? = nil,
        
        corner_radius: CGFloat = 16,
        depth: CGFloat = 10,
        shows_shadow: Bool = true,
        
        enables_hover: Bool = true,
        
        symbol_name: String = String(),
        symbol_size: CGFloat = 96,
        symbol_weight: Font.Weight = .semibold,
        
        is_renaming: Binding<Bool> = .constant(false),
        on_rename: @escaping (String) -> () = { _ in },
        
        @ViewBuilder overlay: () -> Content? = { EmptyView() }
    )
    {
        self.title = title
        self.subtitle = subtitle
        
        self.color = color ?? default_color
        self.gradient = LinearGradient(
            gradient: Gradient(stops: [
                Gradient.Stop(color: self.color.opacity(0.4), location: 0.0),
                Gradient.Stop(color: self.color.opacity(0.2), location: 1.0)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
        
        self.corner_radius = corner_radius
        self.depth = depth
        self.shows_shadow = shows_shadow
        
        self.enables_hover = enables_hover
        
        self.symbol_name = symbol_name
        self.symbol_size = symbol_size
        self.symbol_weight = symbol_weight
        
        self._is_renaming = is_renaming
        self.new_name = title ?? String()
        self.on_rename = on_rename
        
        self.overlay_view = overlay()
    }
    
    @State private var hovered = false
    
    public var body: some View
    {
        ZStack
        {
            // Shadow
            if shows_shadow
            {
                RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                    .intersection(
                        RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                            .offset(y: depth)
                    )
                    .foregroundStyle(color)
                    .blur(radius: 16)
                    .opacity({
                        #if !os(visionOS)
                        0.5
                        #else
                        0.1
                        #endif
                    }())
            }
            
            // Box
            ZStack
            {
                // Bottom
                Rectangle()
                    .foregroundStyle(color)
                    .brightness(-0.05)
                
                Rectangle()
                    .foregroundStyle(gradient)
                
                // Top
                VStack(spacing: 0)
                {
                    ZStack
                    {
                        Rectangle()
                            .foregroundStyle(color)
                        
                        Rectangle()
                            .foregroundStyle(gradient)
                            .overlay
                            {
                                Image(systemName: symbol_name)
                                    .font(.system(size: symbol_size))
                                    .fontWeight(symbol_weight)
                                    .foregroundStyle(.black)
                                    .opacity(0.1)
                                    .padding()
                            }
                            .overlay(alignment: .bottomLeading)
                            {
                                if let displayed_title = title
                                {
                                    HStack
                                    {
                                        if !is_renaming
                                        {
                                            VStack(alignment: .leading)
                                            {
                                                if let subtitle = subtitle
                                                {
                                                    Text(displayed_title)
                                                        .font(.system(size: 28, design: .rounded))
                                                        .foregroundColor(.white)
                                                        .padding(.top, 8)
                                                        .padding(.leading, 4)
                                                    
                                                    Text(subtitle)
                                                        .font(.system(size: 20, design: .rounded))
                                                        .foregroundColor(.white)
                                                        .opacity(0.75)
                                                        .padding(.bottom, 8)
                                                        .padding(.leading, 4)
                                                }
                                                else
                                                {
                                                    Text(displayed_title)
                                                        .font(.system(size: 28, design: .rounded))
                                                        .foregroundColor(.white)
                                                        .padding(.vertical, 8)
                                                        .padding(.leading, 4)
                                                }
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.trailing, 4)
                                        }
                                        else
                                        {
                                            VStack(alignment: .leading)
                                            {
                                                HStack
                                                {
                                                    #if os(macOS)
                                                    TextField("Name", text: $new_name)
                                                        .font(.system(size: 28, design: .rounded))
                                                        .foregroundColor(.white)
                                                        .textFieldStyle(.plain)
                                                        .focused($is_focused)
                                                        .labelsHidden()
                                                        .padding()
                                                        .onSubmit
                                                        {
                                                            on_rename(new_name)
                                                            is_renaming = false
                                                        }
                                                        .onExitCommand
                                                        {
                                                            is_renaming = false
                                                        }
                                                    #else
                                                    TextField("Name", text: $new_name, onCommit: {
                                                        on_rename(new_name)
                                                        is_renaming = false
                                                    })
                                                    .font(.system(size: 28, design: .rounded))
                                                    .foregroundColor(.white)
                                                    .textFieldStyle(.plain)
                                                    .focused($is_focused)
                                                    .labelsHidden()
                                                    .padding()
                                                    #endif
                                                }
                                            }
                                        }
                                    }
                                    .padding(4)
                                    .onChange(of: is_renaming)
                                    { _, new_value in
                                        new_name = title ?? String()
                                        is_focused = new_value
                                    }
                                    .onChange(of: is_focused)
                                    { _, new_value in
                                        if !new_value
                                        {
                                            is_renaming = false
                                        }
                                    }
                                }
                            }
                        
                        overlay_view
                    }
                    .clipShape(RoundedRectangle(cornerRadius: corner_radius, style: .continuous))
                    
                    Spacer(minLength: depth)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: corner_radius, style: .continuous))
            .onHover
            { hovered in
                if enables_hover
                {
                    withAnimation(.easeInOut(duration: 0.2))
                    {
                        self.hovered = hovered
                    }
                }
            }
            .offset(y: hovered && !is_renaming ? -2 : 0)
        }
    }
}

//MARK: - Glass box card view
public struct GlassBoxCard<Content: View>: View
{
    // Titles
    let title: String?
    let subtitle: String?
    
    // Color
    let color: Color
    
    // Shape
    let corner_radius: CGFloat
    let depth: CGFloat
    let shows_shadow: Bool
    
    // Behavior
    let enables_hover: Bool
    
    // Image
    let image: UIImage?
    
    // Symbol
    let symbol_name: String?
    let symbol_size: CGFloat
    let symbol_weight: Font.Weight
    
    // Entity
    let entity: Entity?
    private var center_entity = false
    
    // Rename
    @Binding public var is_renaming: Bool
    @State private var new_name: String
    @FocusState private var is_focused: Bool
    let on_rename: (String) -> ()
    
    // Overlay
    let overlay_view: Content?
    
    private let default_color = Color(red: 192/255, green: 192/255, blue: 192/255)
    private let gradient: LinearGradient
    
    // Init without any properties
    public init(
        color: Color? = nil,
        
        corner_radius: CGFloat = 16,
        depth: CGFloat = 10,
        shows_shadow: Bool = true,
        
        enables_hover: Bool = true,
        
        @ViewBuilder overlay: () -> Content? = { EmptyView() }
    )
    {
        self.color = color ?? default_color
        self.gradient = LinearGradient(
            gradient: Gradient(stops: [
                Gradient.Stop(color: self.color.opacity(0.4), location: 0.0),
                Gradient.Stop(color: self.color.opacity(0.2), location: 1.0)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
        
        self.corner_radius = corner_radius
        self.depth = depth
        self.shows_shadow = shows_shadow
        
        self.enables_hover = enables_hover
        
        self.title = nil
        self.subtitle = nil
        self.image = nil
        
        self.symbol_name = nil
        self.symbol_size = 96
        self.symbol_weight = .semibold
        self.entity = nil
        
        self._is_renaming = .constant(false)
        self.new_name = title ?? String()
        self.on_rename = { _ in }
        
        self.overlay_view = overlay()
    }
    
    // Init with Image
    public init(
        title: String? = nil,
        subtitle: String? = nil,
        
        color: Color? = nil,
        
        corner_radius: CGFloat = 16,
        depth: CGFloat = 10,
        shows_shadow: Bool = true,
        
        enables_hover: Bool = true,
        
        image: UIImage?,
        
        is_renaming: Binding<Bool> = .constant(false),
        on_rename: @escaping (String) -> () = { _ in },
        
        @ViewBuilder overlay: () -> Content? = { EmptyView() }
    )
    {
        self.title = title
        self.subtitle = subtitle
        
        self.color = color ?? default_color
        self.gradient = LinearGradient(
            gradient: Gradient(stops: [
                Gradient.Stop(color: self.color.opacity(0.4), location: 0.0),
                Gradient.Stop(color: self.color.opacity(0.2), location: 1.0)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
        
        self.corner_radius = corner_radius
        self.depth = depth
        self.shows_shadow = shows_shadow
        
        self.enables_hover = enables_hover
        
        self.image = image
        
        self.symbol_name = nil
        self.symbol_size = 96
        self.symbol_weight = .semibold
        self.entity = nil
        
        self._is_renaming = is_renaming
        self.new_name = title ?? String()
        self.on_rename = on_rename
        
        self.overlay_view = overlay()
    }
    
    // Init with Symbol
    public init(
        title: String? = nil,
        subtitle: String? = nil,
        
        color: Color? = nil,
        
        corner_radius: CGFloat = 16,
        depth: CGFloat = 10,
        shows_shadow: Bool = true,
        
        enables_hover: Bool = true,
        
        symbol_name: String = String(),
        symbol_size: CGFloat = 96,
        symbol_weight: Font.Weight = .semibold,
        
        is_renaming: Binding<Bool> = .constant(false),
        on_rename: @escaping (String) -> () = { _ in },
        
        @ViewBuilder overlay: () -> Content? = { EmptyView() }
    )
    {
        self.title = title
        self.subtitle = subtitle
        
        self.color = color ?? default_color
        self.gradient = LinearGradient(
            gradient: Gradient(stops: [
                Gradient.Stop(color: self.color.opacity(0.4), location: 0.0),
                Gradient.Stop(color: self.color.opacity(0.2), location: 1.0)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
        
        self.corner_radius = corner_radius
        self.depth = depth
        self.shows_shadow = shows_shadow
        
        self.enables_hover = enables_hover
        
        self.symbol_name = symbol_name
        self.symbol_size = symbol_size
        self.symbol_weight = symbol_weight
        
        self.image = nil
        self.entity = nil
        
        self._is_renaming = is_renaming
        self.new_name = title ?? String()
        self.on_rename = on_rename
        
        self.overlay_view = overlay()
    }
    
    // Init with Entity
    public init(
        title: String? = nil,
        subtitle: String? = nil,
        
        color: Color? = nil,
        
        corner_radius: CGFloat = 16,
        depth: CGFloat = 10,
        shows_shadow: Bool = true,
        
        enables_hover: Bool = true,
        
        entity: Entity?,
        center_entity: Bool = false,
        
        is_renaming: Binding<Bool> = .constant(false),
        on_rename: @escaping (String) -> () = { _ in },
        
        @ViewBuilder overlay: () -> Content? = { EmptyView() }
    )
    {
        self.title = title
        self.subtitle = subtitle
        
        self.color = color ?? default_color
        self.gradient = LinearGradient(
            gradient: Gradient(stops: [
                Gradient.Stop(color: self.color.opacity(0.4), location: 0.0),
                Gradient.Stop(color: self.color.opacity(0.2), location: 1.0)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
        
        self.corner_radius = corner_radius
        self.depth = depth
        self.shows_shadow = shows_shadow
        
        self.enables_hover = enables_hover
        
        #if !os(visionOS)
        self.entity = entity
        #else
        self.entity = entity?.clone(recursive: true)
        #endif
        self.center_entity = center_entity
        
        self.image = nil
        self.symbol_name = nil
        self.symbol_size = 96
        self.symbol_weight = .semibold
        
        self._is_renaming = is_renaming
        self.new_name = title ?? String()
        self.on_rename = on_rename
        
        self.overlay_view = overlay()
    }
    
    @State private var hovered = false
    
    private let shadow_line_width: CGFloat = 4
    private let shadow_corner_scale: CGFloat = 0.94
    
    public var body: some View
    {
        ZStack
        {
            // Shadow
            if shows_shadow
            {
                GeometryReader
                { geometry in
                    RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                        .intersection(
                            RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                                .offset(y: depth)
                        )
                        .subtracting(
                            RoundedRectangle(cornerRadius: corner_radius * shadow_corner_scale, style: .continuous)
                                .intersection(
                                    RoundedRectangle(cornerRadius: corner_radius * shadow_corner_scale, style: .continuous)
                                        .offset(y: depth)
                                )
                                .scale(
                                    x: 1 - shadow_line_width / geometry.size.width,
                                    y: 1 - shadow_line_width / (geometry.size.height - depth)
                                )
                        )
                        .foregroundStyle(color)
                        .blur(radius: 16)
                        .opacity({
                            #if !os(visionOS)
                            0.5
                            #else
                            0.1
                            #endif
                        }())
                }
            }
            
            // Box
            ZStack
            {
                // Bottom Side
                RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                    .intersection(
                        RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                            .offset(y: depth)
                    )
                    .foregroundStyle(gradient)
                    .opacity(0.2)
                
                // Back Side
                RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                    .subtracting(
                        RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                            .offset(y: depth)
                    )
                    .foregroundStyle(gradient)
                    .opacity(0.5)
                
                // Internals
                if let image = image
                {
                    Rectangle()
                        .foregroundStyle(.clear)
                        .overlay
                        {
                            #if os(macOS)
                            Image(nsImage: image)
                            #else
                            Image(uiImage: image)
                            #endif
                        }
                        .clipShape(RoundedRectangle(cornerRadius: corner_radius, style: .continuous))
                }
                else if let symbol_name = symbol_name
                {
                    Image(systemName: symbol_name)
                        .font(.system(size: symbol_size))
                        .fontWeight(symbol_weight)
                        .foregroundStyle(.black)
                        .opacity(0.1)
                        .padding()
                }
                else if let entity = entity
                {
                    #if os(macOS) || os(iOS)
                    GeometryReader
                    { geometry in
                        RealityView
                        { content in
                            content.add(entity)
                            
                            if center_entity
                            {
                                let camera = PerspectiveCamera()
                                let bounds = entity.visualBounds(relativeTo: entity)
                                
                                let fov_y = camera.camera.fieldOfViewInDegrees * .pi / 180
                                let aspect = Float(geometry.size.width / geometry.size.height)
                                let fov_x = 2 * atan(tan(fov_y / 2) * aspect)
                                
                                let dx = bounds.extents.x / (2 * tan(fov_x / 2))
                                let dy = bounds.extents.y / (2 * tan(fov_y / 2))
                                let dz = bounds.extents.z / 2 + bounds.center.z
                                
                                let distance = max(dx, dy, dz)
                                
                                camera.position = [bounds.center.x, bounds.center.y, distance + Float(0.25)]
                                content.add(camera)
                            }
                        }
                    }
                    .disabled(true)
                    .clipShape(RoundedRectangle(cornerRadius: corner_radius, style: .continuous))
                    #else
                    GeometryReader
                    { geometry in
                        RealityView
                        { content in
                            let previewed_entity = entity
                            
                            let bounds = previewed_entity.visualBounds(relativeTo: previewed_entity)
                            model_size = bounds.extents
                            
                            content.add(previewed_entity)
                        }
                        .frame(depth: first_lodaded ? 0 : CGFloat(scale * model_size.x * 1000 + depth_shift * scale))
                        .opacity(first_lodaded ? 0 : 1)
                        .onChange(of: geometry.size)
                        { _, new_size in
                            view_size = new_size
                            update_scale()
                        }
                        .onAppear
                        {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25)
                            {
                                view_size = geometry.size
                                update_scale()
                                first_lodaded = false
                            }
                        }
                    }
                    .disabled(true)
                    .clipShape(RoundedRectangle(cornerRadius: corner_radius, style: .continuous))
                    #endif
                }
                
                // Forward Side
                RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                    .subtracting(
                        RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                            .offset(y: -depth)
                    )
                    .foregroundStyle(gradient)
                    .opacity(0.5)
                
                // Top Side
                VStack(spacing: 0)
                {
                    ZStack
                    {
                        RoundedRectangle(cornerRadius: corner_radius, style: .continuous)
                            .foregroundStyle(gradient)
                            .opacity(0.2)
                            .overlay(alignment: .bottomLeading)
                            {
                                if let displayed_title = title
                                {
                                    // Rename Handling
                                    HStack
                                    {
                                        if !is_renaming
                                        {
                                            VStack(alignment: .leading)
                                            {
                                                if let subtitle = subtitle
                                                {
                                                    Text(displayed_title)
                                                        .font(.headline)
                                                        .padding(.top, 8)
                                                        .padding(.leading, 4)
                                                    
                                                    Text(subtitle)
                                                    #if os(macOS) || os(iOS)
                                                        .foregroundColor(.gray)
                                                    #endif
                                                        .padding(.bottom, 8)
                                                        .padding(.leading, 4)
                                                }
                                                else
                                                {
                                                    Text(displayed_title)
                                                        .font(.headline)
                                                        .padding(.vertical, 8)
                                                        .padding(.leading, 4)
                                                }
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.trailing, 4)
                                            //Spacer()
                                        }
                                        else
                                        {
                                            VStack(alignment: .leading)
                                            {
                                                HStack
                                                {
                                                    #if os(macOS)
                                                    TextField("Name", text: $new_name)
                                                        .textFieldStyle(.roundedBorder)
                                                        .focused($is_focused)
                                                        .labelsHidden()
                                                        .padding()
                                                        .onSubmit
                                                        {
                                                            on_rename(new_name)
                                                            is_renaming = false
                                                        }
                                                        .onExitCommand
                                                        {
                                                            is_renaming = false
                                                        }
                                                    #else
                                                    TextField(
                                                        "Name",
                                                        text: $new_name, onCommit:
                                                            {
                                                                on_rename(new_name)
                                                                is_renaming = false
                                                            }
                                                    )
                                                    #if !os(visionOS)
                                                    .textFieldStyle(.roundedBorder)
                                                    #endif
                                                    .focused($is_focused)
                                                    .labelsHidden()
                                                    #if !os(visionOS)
                                                    .padding()
                                                    #else
                                                    .padding(depth)
                                                    #endif
                                                    #endif
                                                }
                                            }
                                        }
                                    }
                                    #if !os(visionOS)
                                    .background(.bar)
                                    #else
                                    .background(.thinMaterial)
                                    #endif
                                    .clipShape(RoundedRectangle(cornerRadius: corner_radius * 10 / 16, style: .continuous))
                                    .padding(8)
                                    #if os(visionOS)
                                    .border(.ultraThinMaterial.opacity(0.0000000000000000000000000001)) //??
                                    .frame(depth: entity == nil || first_lodaded ? 0 : CGFloat(scale * model_size.x * 1000 + depth_shift * scale) * 2)
                                    .animation(.easeInOut(duration: 0.2), value: CGFloat(scale * model_size.x * 1000 + depth_shift * scale) * 2)
                                    #endif
                                    .onChange(of: is_renaming)
                                    { _, new_value in
                                        new_name = title ?? String()
                                        is_focused = new_value
                                    }
                                    .onChange(of: is_focused)
                                    { _, new_value in
                                        if !new_value
                                        {
                                            is_renaming = false
                                        }
                                    }
                                }
                            }
                        
                        overlay_view
                        #if os(visionOS)
                            .border(.ultraThinMaterial.opacity(0.0000000000000000000000000001)) //??
                            .frame(depth: entity == nil || first_lodaded ? 0 : CGFloat(scale * model_size.x * 1000 + depth_shift * scale) * 2)
                            .animation(.easeInOut(duration: 0.2), value: CGFloat(scale * model_size.x * 1000 + depth_shift * scale) * 2)
                        #endif
                    }
                    .clipShape(RoundedRectangle(cornerRadius: corner_radius, style: .continuous))
                    
                    Spacer(minLength: depth)
                }
            }
            .onHover
            { hovered in
                if enables_hover
                {
                    withAnimation(.easeInOut(duration: 0.2))
                    {
                        self.hovered = hovered
                    }
                }
            }
            .offset(y: hovered && !is_renaming ? -2 : 0)
        }
    }
    
    #if os(visionOS)
    @State private var model_size: SIMD3<Float> = .zero
    @State private var view_size: CGSize = .zero
    @State private var scale: Float = 1
    
    @State private var first_lodaded = true
    
    private let factor: Float = 0.5
    private let depth_shift: Float = 100 //200
    //private let grid_factor: Float = 0.675
    
    private func update_scale()
    {
        guard let previewed_entity = entity else { return }
        guard model_size != .zero else { return }
        
        let view_width = Float(view_size.width) * 0.001
        let view_height = Float(view_size.height) * 0.001
        
        let min_view_dimension = min(view_width, view_height)
        
        let model_radius = length(model_size) * 0.5
        
        guard model_radius > 0, min_view_dimension > 0
        else { return }
        
        scale = (min_view_dimension / length(model_size)) * factor
        
        previewed_entity.scale = SIMD3<Float>(repeating: scale)
        
        if center_entity
        {
            let bounds = previewed_entity.visualBounds(relativeTo: previewed_entity)
            
            previewed_entity.position = -bounds.center * scale /*[
                bounds.extents.x / 2 + bounds.center.x,
                bounds.extents.y / 2 + bounds.center.y,
                bounds.extents.z / 2 + bounds.center.z
            ] * -0.5 * scale*/
        }
    }
    #endif
}

//MARK: - Register card view
public struct RegisterCard: View
{
    @Binding var value: Float
    
    public var number: Int
    public var color: Color
    private let gradient: LinearGradient
    
    public init(value: Binding<Float>, number: Int, color: Color)
    {
        self._value = value
        self.number = number
        self.color = color
        self.gradient = LinearGradient(
            gradient: Gradient(stops: [
                Gradient.Stop(color: .clear, location: 0.0),
                Gradient.Stop(color: .white.opacity(0.1), location: 1.0)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    public var body: some View
    {
        ZStack
        {
            Rectangle()
                .foregroundStyle(color)
                .brightness(-0.05)
            
            Rectangle()
                .foregroundStyle(gradient)
            
            VStack(spacing: 0)
            {
                ZStack
                {
                    Rectangle()
                        .foregroundStyle(color)
                    
                    Rectangle()
                        .foregroundStyle(gradient)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                
                Spacer(minLength: 4)
            }
            
            TextField("0", value: $value, format: .number)
                .font(.system(size: register_card_font_size))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .textFieldStyle(.plain)
            #if !os(macOS)
                .keyboardType(.decimalPad)
            #endif
        }
        .frame(width: register_card_scale, height: register_card_scale)
        .overlay(alignment: .bottomLeading)
        {
            Text("\(number)")
                .foregroundColor(.white)
                .padding(10)
            #if os(iOS) || os(visionOS)
                .font(.system(size: 20))
            #endif
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        #if !os(visionOS)
        .shadow(color: color.opacity(0.2), radius: 8)
        #else
        .frame(depth: 8)
        #endif
    }
}

#if os(macOS)
let register_card_scale: CGFloat = 80
let register_card_spacing: CGFloat = 16
let register_card_font_size: CGFloat = 20
#else
let register_card_scale: CGFloat = 112
let register_card_spacing: CGFloat = 20
let register_card_font_size: CGFloat = 32
#endif

//MARK: - Cards preview
#Preview//(windowStyle: .volumetric)
{
    @Previewable @State var is_renaming = [false, false, false]
    @Previewable @State var names = ["Robotic", "Image", "Entity"]
    
    VStack(spacing: 0) //HStack(spacing: 0)
    {
        VStack()
        {
            BoxCard(
                title: names[0],
                subtitle: "Workspace",
                color: .teal,
                //corner_radius: 20,
                //depth: 5,
                symbol_name: "cube",
                is_renaming: $is_renaming[0]
            )
            { new_name in
                names[0] = new_name
            }
            .contextMenu
            {
                RenameButton()
                    .renameAction
                {
                    withAnimation
                    {
                        is_renaming[0].toggle()
                    }
                }
            }
            .padding()
        }
        .padding(4)
        .frame(width: 320, height: 192)
        
        VStack()
        {
            GlassBoxCard(
                title: names[1],
                subtitle: "Color Wheel",
                color: .green,
                image: UIImage(named: "NSTouchBarColorPickerFill"),
                is_renaming: $is_renaming[1]
            )
            { new_name in
                names[1] = new_name
            }
            .contextMenu
            {
                RenameButton()
                    .renameAction
                {
                    withAnimation
                    {
                        is_renaming[1].toggle()
                    }
                }
            }
            .padding()
        }
        .padding(4)
        .frame(width: 320, height: 192)
        
        VStack()
        {
            GlassBoxCard(
                title: names[2],
                entity: ModelEntity(
                    mesh: .generateBox(size: Float(1), cornerRadius: Float(0.1)),
                    materials: [SimpleMaterial(color: .white, isMetallic: false)]
                ),
                is_renaming: $is_renaming[2]
            )
            { new_name in
                names[2] = new_name
            }
            .contextMenu
            {
                RenameButton()
                    .renameAction
                {
                    withAnimation
                    {
                        is_renaming[2].toggle()
                    }
                }
            }
            .padding()
        }
        .padding(4)
        .frame(width: 320, height: 192)
    }
    #if !os(visionOS)
    .padding(8)
    #else
    .padding(16)
    .glassEffect(.regular, in: .rect(cornerRadius: 32, style: .continuous))
    #endif
    //.padding(60)
}

#Preview
{
    @Previewable @State var values: [Float] = [2, 4, 6]
    
    HStack(spacing: 24)
    {
        RegisterCard(value: $values[0], number: 40, color: .mint)
        
        RegisterCard(value: $values[1], number: 60, color: .cyan)
        
        RegisterCard(value: $values[2], number: 20, color: .indigo)
    }
    #if !os(visionOS)
    .padding(16)
    #else
    .padding(24)
    .glassEffect(.regular, in: .rect(cornerRadius: 32, style: .continuous))
    #endif
}
