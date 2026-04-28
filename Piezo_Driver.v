`timescale 1ns / 1ps

module Piezo_Driver(
    input clk,
    input rst,              // Active High Reset
    input [2:0] i_sound_cmd,// 0:Off, 1:Yesss, 2:Win, 3:Lose, 4:Hit
    output reg o_piezo
    );

    // =====================================================
    // 1. 주파수(음계) 정의
    // =====================================================
    parameter TONE_C3 = 191113; 
    parameter TONE_G3 = 127551; 
    parameter TONE_C4 = 95785;  
    parameter TONE_D4 = 85178;  
    parameter TONE_E4 = 75757;  
    parameter TONE_G4 = 63775;  
    parameter TONE_C5 = 47801;  
    parameter TONE_E5 = 37937;
    
    parameter TONE_G5 = 31888;  
    parameter TONE_C6 = 23889;  
    
    parameter TONE_OFF = 0;     

    // =====================================================
    // 2. 재생 속도 정의
    // =====================================================
    parameter DUR_NORMAL = 7500000; // 0.15초
    parameter DUR_FAST   = 2500000; // 0.05초

    reg [31:0] clk_cnt;      
    reg [31:0] note_period;  
    reg [31:0] duration_cnt; 
    reg [2:0]  melody_step;  
    reg [31:0] target_duration; 
    
    reg [2:0] current_cmd; 
    reg [2:0] prev_cmd; // [추가] 이전 명령 기억용

    // 1. 멜로디 시퀀서 (Edge Detection 적용)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            duration_cnt <= 0; melody_step <= 0;
            note_period <= TONE_OFF; target_duration <= DUR_NORMAL;
            current_cmd <= 0;
            prev_cmd <= 0;
        end else begin
            prev_cmd <= i_sound_cmd; // 현재 입력을 과거로 저장
            
            // [수정] 명령이 '변했을 때'만 재시작 (Edge Detection)
            // 0이 아니고, 이전과 다르면 -> 새로운 소리 시작!
            if (i_sound_cmd != 0 && i_sound_cmd != prev_cmd) begin
                current_cmd <= i_sound_cmd;
                duration_cnt <= 0;
                melody_step <= 0;
            end 
            
            // [유지] 명령이 그대로거나 0이더라도, 이미 재생 중인 건 끝까지 연주
            else if (current_cmd != 0) begin
                
                // 속도 설정
                if (current_cmd == 1 || current_cmd == 4) target_duration <= DUR_FAST;
                else target_duration <= DUR_NORMAL;

                // 타이머
                if (duration_cnt >= target_duration) begin
                    duration_cnt <= 0;
                    if (melody_step < 4) melody_step <= melody_step + 1; 
                    else begin
                        current_cmd <= 0; // 연주 끝
                        melody_step <= 0;
                        note_period <= TONE_OFF;
                    end
                end else duration_cnt <= duration_cnt + 1;

                // 음계 선택
                case (current_cmd)
                    // 1: YESSS (고음)
                    3'b001: begin 
                        case (melody_step)
                            0: note_period <= TONE_G5; 
                            1: note_period <= TONE_C6; 
                            default: note_period <= TONE_OFF;
                        endcase
                    end

                    // 2: WIN (성공)
                    3'b010: begin
                        case (melody_step)
                            0: note_period <= TONE_C4; 1: note_period <= TONE_E4;
                            2: note_period <= TONE_G4; 3: note_period <= TONE_C5;
                            default: note_period <= TONE_OFF;
                        endcase
                    end

                    // 3: LOSE (실패)
                    3'b011: begin
                        case (melody_step)
                            0: note_period <= TONE_E4; 1: note_period <= TONE_D4;
                            2: note_period <= TONE_C4; 3: note_period <= TONE_G3;
                            default: note_period <= TONE_OFF;
                        endcase
                    end
                    
                    // 4: HIT (타격)
                    3'b100: begin
                        case (melody_step)
                            0: note_period <= TONE_C3; 
                            default: note_period <= TONE_OFF;
                        endcase
                    end
                    default: note_period <= TONE_OFF;
                endcase
            end else begin
                note_period <= TONE_OFF;
            end
        end
    end

    // 2. 주파수 생성기
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clk_cnt <= 0; o_piezo <= 0;
        end else begin
            if (note_period == TONE_OFF) begin
                o_piezo <= 0; clk_cnt <= 0;
            end else begin
                if (clk_cnt >= note_period) begin
                    clk_cnt <= 0; o_piezo <= ~o_piezo; 
                end else clk_cnt <= clk_cnt + 1;
            end
        end
    end
endmodule