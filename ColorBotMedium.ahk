;============================================================;
;     NEON PRECISION: VELOCITY GLIDE (V3.1)                  ;
;            Smoother Approach -> Soft Landing               ;
;============================================================;

; [ TARGET SETTINGS ]
scan_color      := 0x39FF14      ; Neon Green
color_margin    := 65            ; Tolerance
fov_radius      := 65            ; Search area
activation_key  := "RButton"     ; Key to hold

; [ FEEL TUNING ]
; Speed_Cap: The speed limit. Higher = Faster swipe, Lower = Smoother glide.
speed_cap       := 10            ; <<< LOWERED (Was 16). Try 8-12 for very smooth.

; Smoothness: Higher = Slower/Fluid, Lower = Sharper.
smoothness      := 3.5           ; <<< INCREASED (Was 2.8). General deceleration

; Sticky: Extra slow-down when very close to stop jitter.
sticky_slow     := 5.5           ; <<< INCREASED (Was 4.0). More resistance when on target
sticky_dist     := 8             ; Pixel distance to engage sticky mode

; Offsets (Adjust for recoil/hitbox)
y_offset        := 5             ; Aim slightly lower than color top
x_offset        := 1             ; Center correction

; [ TECHNICAL ]
Loop_Sleep      := 1

#NoEnv
#SingleInstance Force
SetBatchLines -1
ListLines Off
SetMouseDelay, -1
SetKeyDelay, -1
CoordMode, Mouse, Screen
CoordMode, Pixel, Screen

; Sub-pixel accumulators (The "Liquid" feel)
ResX := 0
ResY := 0

centerX := A_ScreenWidth // 2
centerY := A_ScreenHeight // 2

Loop {
    if (GetKeyState(activation_key, "P")) {
        
        L := centerX - fov_radius
        T := centerY - fov_radius
        R := centerX + fov_radius
        B := centerY + fov_radius

        PixelSearch, TargetX, TargetY, L, T, R, B, scan_color, color_margin, Fast RGB
        
        if (ErrorLevel = 0) { 
            
            ; 1. Center Offset Correction
            AimX := TargetX + x_offset
            AimY := TargetY + y_offset

            ; 2. Calculate Distance
            DeltaX := AimX - centerX
            DeltaY := AimY - centerY
            Distance := Sqrt(DeltaX**2 + DeltaY**2)

            if (Distance > 0) {
                
                ; 3. Determine Smoothing Factor
                ; If close, use sticky_slow. If far, use standard smoothness.
                if (Distance <= sticky_dist)
                    Factor := sticky_slow
                else
                    Factor := smoothness

                ; 4. Calculate Raw Movement
                MoveX := (DeltaX / Factor)
                MoveY := (DeltaY / Factor)

                ; 5. THE "ANTI-SNAP" CLAMP
                ; This ensures we never move more than 'speed_cap' pixels in one frame.
                ; It turns an instant snap into a fast, human-like swipe.
                CurrentSpeed := Sqrt(MoveX**2 + MoveY**2)
                if (CurrentSpeed > speed_cap) {
                    Ratio := speed_cap / CurrentSpeed
                    MoveX := MoveX * Ratio
                    MoveY := MoveY * Ratio
                }

                ; 6. Sub-Pixel Accumulation (Liquid Motion)
                MoveX += ResX
                MoveY += ResY
                
                IntX := Round(MoveX)
                IntY := Round(MoveY)

                ResX := MoveX - IntX
                ResY := MoveY - IntY

                ; 7. Execute
                DllCall("mouse_event", "UInt", 0x0001, "Int", IntX, "Int", IntY, "UInt", 0, "UInt", 0)
            }
        }
    } else {
        ResX := 0
        ResY := 0
    }
    Sleep, Loop_Sleep
}

F7::ExitApp