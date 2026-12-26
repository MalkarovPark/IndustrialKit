//
//  PositionControl.swift
//  IndustrialKit
//
//  Created by Artem on 15.01.2026.
//

import SwiftUI
import IndustrialKit

// MARK: - Position Control
public struct PositionControl: View
{
    @ObservedObject var robot: Robot
    
    @State private var tilt_x: CGFloat = 0
    @State private var tilt_y: CGFloat = 0
    @State private var is_touching = false
    
    #if os(macOS) || os(iOS)
    private let max_tilt: CGFloat = 1
    #else
    private let max_tilt: CGFloat = 2.5 //5
    #endif
    private let panel_update_interval: TimeInterval = 0.016 // ~60 FPS
    
    @State private var is_central_pressed = false
    
    @State private var control_state: ControlState = .xy_movement
    
    public init(robot: Robot)
    {
        self.robot = robot
    }
    
    private enum ControlState: String, Equatable, CaseIterable
    {
        case xy_movement = "XY"
        case xz_movement = "XZ"
        case pw_movement = "PW"
        case pr_movement = "PR"
        
        var c1_image_name: String
        {
            switch self
            {
            case .xy_movement: "chevron.up"
            case .xz_movement: "arrow.up"
            case .pw_movement: "arrow.trianglehead.topright.capsulepath.clockwise"
            case .pr_movement: "arrow.trianglehead.topright.capsulepath.clockwise"
            }
        }
        
        var c2_image_name: String
        {
            switch self
            {
            case .xy_movement: "chevron.right"
            case .xz_movement: "chevron.right"
            case .pw_movement: "arrow.turn.up.right"
            case .pr_movement: "arrow.trianglehead.clockwise.rotate.90"
            }
        }
        
        var c3_image_name: String
        {
            switch self
            {
            case .xy_movement: "chevron.down"
            case .xz_movement: "arrow.down"
            case .pw_movement: "arrow.trianglehead.bottomleft.capsulepath.clockwise"
            case .pr_movement: "arrow.trianglehead.bottomleft.capsulepath.clockwise"
            }
        }
        
        var c4_image_name: String
        {
            switch self
            {
            case .xy_movement: "chevron.left"
            case .xz_movement: "chevron.left"
            case .pw_movement: "arrow.turn.up.left"
            case .pr_movement: "arrow.trianglehead.counterclockwise.rotate.90"
            }
        }
    }
    
    public var body: some View
    {
        ZStack
        {
            HStack(spacing: 0)
            {
                Image(systemName: control_state.c4_image_name)
                    .contentTransition(.symbolEffect(.replace.offUp.byLayer))
                    .animation(.easeInOut(duration: 0.3), value: control_state)
                
                Spacer()
                
                Image(systemName: control_state.c2_image_name)
                    .contentTransition(.symbolEffect(.replace.offUp.byLayer))
                    .animation(.easeInOut(duration: 0.3), value: control_state)
            }
            .font(.system(size: 16))
            .padding(10)
            .opacity(0.2)
            
            VStack(spacing: 0)
            {
                Image(systemName: control_state.c1_image_name)
                    .contentTransition(.symbolEffect(.replace.offUp.byLayer))
                    .animation(.easeInOut(duration: 0.3), value: control_state)
                
                Spacer()
                
                Image(systemName: control_state.c3_image_name)
                    .contentTransition(.symbolEffect(.replace.offUp.byLayer))
                    .animation(.easeInOut(duration: 0.3), value: control_state)
            }
            .font(.system(size: 16))
            .padding(10)
            .opacity(0.2)
            
            Circle()
                .fill(.quinary)
                .frame(width: 48, height: 48)
                .scaleEffect(is_central_pressed ? 0.85 : 1)
                .animation(
                    .interactiveSpring(
                        response: 0.35 + (0.2 * (1 - (is_central_pressed ? 0.85 : 1))),
                        dampingFraction: 0.6,
                        blendDuration: 0
                    ),
                    //.interactiveSpring(response: 0.35, dampingFraction: 0.6, blendDuration: 0),
                    value: is_central_pressed
                )
                .gesture(
                    LongPressGesture(minimumDuration: 0.5)
                        .onChanged
                        { _ in
                            is_central_pressed = true
                        }
                        .onEnded
                        { _ in
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1)
                            {
                                long_press_action()
                                is_central_pressed = false
                            }
                        }
                        .simultaneously(with:
                            TapGesture()
                                .onEnded
                                {
                                    is_central_pressed = true
                                    
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.025)
                                    {
                                        //is_central_pressed = false
                                        tap_action()
                                        is_central_pressed = false
                                    }
                                }
                        )
                )
        }
        .frame(width: 120, height: 120)
        .glassEffect(.regular.interactive(), in: .circle)
        #if os(visionOS)
        .offset(z: 4) //8)
        #endif
        .contentShape(Circle())
        .compositingGroup()
        #if !os(visionOS)
        //.rotation3DEffect(.degrees(tilt_magnitude), axis: (x: tilt_x, y: tilt_y, z: 0), perspective: 0.12)
        .modifier(
            _Rotation3DEffect(angle: .degrees(tilt_magnitude), axis: (x: tilt_x, y: tilt_y, z: 0), anchor: .center)
                .ignoredByLayout()
        )
        #else
        .rotation3DEffect(.degrees(tilt_magnitude), axis: (x: tilt_x, y: tilt_y, z: 0))
        #endif
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged
                { value in
                    update_tilt(location: value.location)
                    
                    if !is_touching
                    {
                        is_touching = true
                        start_continuous_update()
                    }
                }
                .onEnded { _ in reset_tilt() }
        )
        .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.8), value: tilt_x)
        .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.8), value: tilt_y)
    }
    
    private var tilt_magnitude: Double
    {
        Double(sqrt(tilt_x * tilt_x + tilt_y * tilt_y))
    }
    
    // MARK: - Tilt logic
    private func update_tilt(location: CGPoint)
    {
        is_central_pressed = false
        
        let size: CGFloat = 120
        
        let nx = ((location.x / size) - 0.5) * 2
        let ny = ((location.y / size) - 0.5) * 2
        
        let clamped_x = max(-1, min(1, nx))
        let clamped_y = max(-1, min(1, ny))
        
        tilt_y = clamped_x * max_tilt
        tilt_x = -clamped_y * max_tilt
    }
    
    private func reset_tilt()
    {
        tilt_x = 0
        tilt_y = 0
        
        is_touching = false
    }
    
    // MARK: - Incremental control
    private var intensity: CGFloat
    {
        min(1, sqrt(tilt_x * tilt_x + tilt_y * tilt_y) / max_tilt)
    }
    
    private var curved_intensity: CGFloat
    {
        intensity * intensity
    }
    
    private func apply_incremental_control()
    {
        let dy = -Float(tilt_y / max_tilt) * Float(curved_intensity)
        let dx = Float(tilt_x / max_tilt) * Float(curved_intensity)
        
        switch control_state
        {
        case .xy_movement:
            robot.pointer_position.x += dx
            robot.pointer_position.y += dy
        case .xz_movement:
            robot.pointer_position.z += dx
            robot.pointer_position.y += dy
        case .pw_movement:
            robot.pointer_position.p += dx
            robot.pointer_position.w += dy
        case .pr_movement:
            robot.pointer_position.p += dx
            robot.pointer_position.r += dy
        }
    }
    
    // MARK: - Continuous update while touching
    private func start_continuous_update()
    {
        Task
        {
            while is_touching
            {
                apply_incremental_control()
                try? await Task.sleep(nanoseconds: UInt64(panel_update_interval * 1_000_000_000))
            }
        }
    }
    
    // MARK: – Central press
    private func tap_action()
    {
        switch control_state
        {
        case .xy_movement:
            control_state = .xz_movement
        case .xz_movement:
            control_state = .xy_movement
        case .pw_movement:
            control_state = .pr_movement
        case .pr_movement:
            control_state = .pw_movement
        }
    }
    
    private func long_press_action()
    {
        switch control_state
        {
        case .xy_movement:
            control_state = .pw_movement
        case .xz_movement:
            control_state = .pr_movement
        case .pw_movement:
            control_state = .xz_movement
        case .pr_movement:
            control_state = .xy_movement
        }
    }
}

// MARK: - Position Pane
public struct PositionPane: View
{
    @ObservedObject var robot: Robot
    
    @State private var is_expanded = true
    @State private var is_editor_mode = false
    @State private var is_central_pressed = false
    
    var is_vertical: Bool
    
    let on_expand: () -> ()
    let on_collapse: () -> ()
    
    @Namespace private var glass_pane
    
    public init(
        robot: Robot,
        
        is_vertical: Bool = true,
        
        on_expand: @escaping () -> Void = {},
        on_collapse: @escaping () -> Void = {}
    )
    {
        self.robot = robot
        
        self.is_vertical = is_vertical
        
        self.on_expand = on_expand
        self.on_collapse = on_collapse
    }
    
    public var body: some View
    {
        ZStack
        {
            if !is_expanded && !is_editor_mode
            {
                HStack
                {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                    #if os(macOS)
                        .frame(width: 32, height: 32)
                    #else
                        .frame(width: 40, height: 40)
                    #endif
                }
                .background(.clear)
                .frame(width: 120)
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .gesture(
                    LongPressGesture(minimumDuration: 0.5)
                        .onChanged
                        { _ in
                            is_central_pressed = true
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5)
                            {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85))
                                {
                                    is_central_pressed = false
                                }
                            }
                        }
                        .onEnded
                        { _ in
                            is_expanded = true
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1)
                            {
                                is_central_pressed = false
                            }
                        }
                        .simultaneously(
                            with:
                            TapGesture()
                                .onEnded
                                {
                                    is_central_pressed = true
                                    
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.025)
                                    {
                                        is_expanded = true
                                        is_central_pressed = false
                                    }
                                }
                            )
                )
            }
            else if is_expanded && !is_editor_mode
            {
                // Coordinate Pane
                VStack(alignment: .center, spacing: 10)
                {
                    ZStack
                    {
                        Text("X: \(String(format: "%.0f", robot.pointer_position.x)) Y: \(String(format: "%.0f", robot.pointer_position.y)) Z: \(String(format: "%.0f", robot.pointer_position.z))")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    
                    ZStack
                    {
                        Text("R: \(String(format: "%.0f", robot.pointer_position.r)) P: \(String(format: "%.0f", robot.pointer_position.p)) W: \(String(format: "%.0f", robot.pointer_position.w))")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(8)
                .frame(width: 120)
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .gesture(
                    LongPressGesture(minimumDuration: 0.5)
                        .onChanged
                        { _ in
                            is_central_pressed = true
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5)
                            {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85))
                                {
                                    is_central_pressed = false
                                }
                            }
                        }
                        .onEnded
                        { _ in
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1)
                            {
                                long_press_action()
                                is_central_pressed = false
                            }
                        }
                        .simultaneously(
                            with:
                                TapGesture()
                                .onEnded
                                {
                                    is_central_pressed = true
                                    
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.025)
                                    {
                                        tap_action()
                                        is_central_pressed = false
                                    }
                                }
                            )
                )
            }
            else if is_editor_mode
            {
                // Editor
                VStack(alignment: .leading, spacing: 0)
                {
                    Button(action: collapse_tap_action)
                    {
                        Image(systemName: "xmark")
                            .padding(10)
                        #if os(iOS)
                            .font(.system(size: 16))
                        #endif
                    }
                    .buttonStyle(.borderless)
                    #if os(iOS)
                    .tint(.black)
                    #endif
                    .buttonBorderShape(.circle)
                    .animation(.spring(response: 0.35, dampingFraction: 0.75), value: is_editor_mode)
                    
                    HStack
                    {
                        PositionView(
                            position: $robot.pointer_position,
                            with_steppers: false/*!is_vertical*/,
                            with_spacer: !is_vertical
                        )
                        .opacity(is_editor_mode ? 1 : 0)
                    }
                    .padding([.horizontal, .bottom], 10)
                }
                .frame(
                    width: is_vertical ? expanded_position_view_width : position_view_width,
                    height: is_vertical ? nil : expanded_position_view_height
                )
                .animation(.spring(response: 0.35, dampingFraction: 0.95), value: is_editor_mode)
            }
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 16, style: .continuous))
        .animation(.spring(response: 0.35, dampingFraction: 0.95), value: is_expanded)
        .scaleEffect(is_central_pressed ? 1.05 : 1)
        .animation(
            .interactiveSpring(response: 0.35, dampingFraction: 0.6, blendDuration: 0),
            value: is_central_pressed
        )
        #if os(visionOS)
        .offset(z: 2)
        #endif
    }
    
    // MARK: – Central press actions
    private func tap_action()
    {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.95))
        {
            is_editor_mode = true
            
            on_expand()
        }
    }
    
    private func collapse_tap_action()
    {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75))
        {
            is_editor_mode = false
            
            on_collapse()
        }
    }
    
    private func long_press_action()
    {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.95))
        {
            is_expanded = false
            is_editor_mode = false
            
            on_collapse()
        }
    }
}

#if os(macOS)
internal let expanded_position_view_width: CGFloat = pendant_content_width // 200 // 280
internal let expanded_position_view_height: CGFloat = 200
internal let position_view_width: CGFloat = 260
#elseif os(iOS)
internal let expanded_position_view_width: CGFloat = 332
internal let expanded_position_view_height: CGFloat = 260
internal let position_view_width: CGFloat = 300
#elseif os(visionOS)
internal let expanded_position_view_width: CGFloat = 372
internal let expanded_position_view_height: CGFloat = 300
internal let position_view_width: CGFloat = 340
#endif

// MARK: - Previews
struct PositionControl_Previews: PreviewProvider
{
    struct Container: View
    {
        @State var is_vertical = true
        
        @StateObject var robot = Robot()
        
        @State private var position_pane_expanded = false
        
        var body: some View
        {
            VStack(spacing: 0)
            {
                Spacer()
                
                PositionPane(
                    robot: robot,
                    is_vertical: is_vertical,
                    on_expand: { withAnimation { position_pane_expanded = true } },
                    on_collapse: { withAnimation { position_pane_expanded = false } }
                )
                .zIndex(1)
                
                if !position_pane_expanded
                {
                    PositionControl(robot: robot)
                        .frame(width: 120)
                    #if !os(visionOS)
                        .transition(.scale(scale: 0, anchor: .center).combined(with: .opacity))
                    #else
                        .transition(
                            .asymmetric(
                                insertion: .identity,
                                removal: .offset(x: 0, y: -4) //8)
                                    .combined(with: .scale(scale: 0, anchor: .center))
                                    .combined(with: .opacity)
                            )
                        )
                        .offset(z: position_pane_expanded ? -8 : 0)
                    #endif
                        .padding(10)
                }
                /*PositionControl(robot: robot)
                    .padding(10)
                    .offset(z: position_pane_expanded ? -8 : 0)
                    .frame(width: position_pane_expanded ? 0 : 120, height: position_pane_expanded ? 0 : 120)
                    .scaleEffect(position_pane_expanded ? 0 : 1)*/
            }
            #if !os(visionOS)
            .frame(width: 400, height: 400)
            #else
            .frame(width: 400, height: 600)
            #endif
            .overlay(alignment: .topLeading)
            {
                Button(is_vertical ? "Vertical" : "Horizontal")
                {
                    is_vertical.toggle()
                }
            }
        }
    }
    
    static var previews: some View
    {
        Container()
            .padding()
            //.padding(60)
    }
}
