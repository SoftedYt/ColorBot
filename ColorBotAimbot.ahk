;============================================================;
; NEON PRECISION: VELOCITY GLIDE (V3.6 STABLE TRUE TRACK)    ;
; Instant Close Tracking • Zero Shake • No Delay            ;
;============================================================;

; [ TARGET SETTINGS ]
scan_color      := 0x39FF14
color_margin    := 65
fov_radius      := 65
activation_key  := "RButton"

; [ FEEL TUNING ]
speed_cap       := 16
smoothness      := 2.2

sticky_dist     := 10

; Close-range PD (STABILIZED)
close_P         := 1.3        ; positional pull
close_D         := 0.6        ; derivative strength (lower = smoother)
damping         := 0.6        ; derivative smoothing (KEY FIX)
max_d           := 6          ; derivative clamp (anti-shake)

; Far tracking
far_inertia     := 0.55
max_turn        := 8

; Offsets
y_offset        := 5
x_offset        := 1

; [ TECHNICAL ]
Loop_Sleep      := 1
hold_frames     := 4

#NoEnv
#SingleInstance Force
SetBatchLines -1
ListLines Off
SetMouseDelay, -1
SetKeyDelay, -1
CoordMode, Mouse, Screen
CoordMode, Pixel, Screen

; State
ResX := 0
ResY := 0
VelX := 0
VelY := 0

LastDX := 0
LastDY := 0
dDXf := 0
dDYf := 0

LastX := 0
LastY := 0
Hold := 0

centerX := A_ScreenWidth // 2
centerY := A_ScreenHeight // 2

Loop {
    if (GetKeyState(activation_key, "P")) {

        L := centerX - fov_radius
        T := centerY - fov_radius
        R := centerX + fov_radius
        B := centerY + fov_radius

        PixelSearch, TX, TY, L, T, R, B, scan_color, color_margin, Fast RGB

        if (ErrorLevel = 0) {
            LastX := TX
            LastY := TY
            Hold := hold_frames
        } else if (Hold > 0) {
            TX := LastX
            TY := LastY
            Hold--
        } else {
            continue
        }

        DX := (TX + x_offset) - centerX
        DY := (TY + y_offset) - centerY
        Dist := Sqrt(DX*DX + DY*DY)

        ;================ CLOSE RANGE (STABLE PD) ===================
        if (Dist <= sticky_dist) {

            ; Raw derivative
            dDX := DX - LastDX
            dDY := DY - LastDY

            ; Low-pass filter derivative (kills shake)
            dDXf := (dDXf * damping) + (dDX * (1 - damping))
            dDYf := (dDYf * damping) + (dDY * (1 - damping))

            ; Clamp derivative
            dMag := Sqrt(dDXf*dDXf + dDYf*dDYf)
            if (dMag > max_d) {
                Ratio := max_d / dMag
                dDXf *= Ratio
                dDYf *= Ratio
            }

            MoveX := (DX / close_P) + (dDXf * close_D)
            MoveY := (DY / close_P) + (dDYf * close_D)

            VelX := 0
            VelY := 0

        ;================ FAR RANGE ================================
        } else {

            RawX := DX / smoothness
            RawY := DY / smoothness

            VelX := (VelX * far_inertia) + (RawX * (1 - far_inertia))
            VelY := (VelY * far_inertia) + (RawY * (1 - far_inertia))

            Turn := Sqrt((VelX-RawX)**2 + (VelY-RawY)**2)
            if (Turn > max_turn) {
                Ratio := max_turn / Turn
                VelX := RawX + (VelX - RawX) * Ratio
                VelY := RawY + (VelY - RawY) * Ratio
            }

            MoveX := VelX
            MoveY := VelY
        }

        ;================ SPEED CLAMP ==============================
        Speed := Sqrt(MoveX*MoveX + MoveY*MoveY)
        if (Speed > speed_cap) {
            Ratio := speed_cap / Speed
            MoveX *= Ratio
            MoveY *= Ratio
        }

        ;================ SUB-PIXEL ================================
        MoveX += ResX
        MoveY += ResY

        IX := Round(MoveX)
        IY := Round(MoveY)

        ResX := MoveX - IX
        ResY := MoveY - IY

        DllCall("mouse_event", "UInt", 0x0001, "Int", IX, "Int", IY, "UInt", 0, "UInt", 0)

        LastDX := DX
        LastDY := DY

    } else {
        ResX := 0
        ResY := 0
        VelX := 0
        VelY := 0
        LastDX := 0
        LastDY := 0
        dDXf := 0
        dDYf := 0
        Hold := 0
    }

    Sleep, Loop_Sleep
}

F7::ExitApp
