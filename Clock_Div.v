`timescale 1ns / 1ps

module Clock_Div(
    input clk,
    input rst,                // Active High Reset
    input [1:0] i_difficulty, // [입력] 난이도 (1, 2, 3)
    
    output reg o_clk_scan,
    output reg o_clk_game,
    output reg o_clk_rand
    );

    // [설정] 보드 메인 클럭 (50MHz)
    parameter SYSTEM_CLK_FREQ = 50000000; 
    
    // [설정] 스캔(1kHz) & 랜덤(1MHz)
    parameter SCAN_TARGET_FREQ = 1000;    
    parameter RAND_TARGET_FREQ = 1000000; 

    // [설정] 난이도별 게임 속도 카운터 값 (50MHz / 목표주파수 / 2)
    // Lv1 (2Hz, 500ms): 느림
    localparam CNT_GAME_LV1 = 12500000; 
    // Lv2 (3Hz, 333ms): 보통
    localparam CNT_GAME_LV2 = 8333333;  
    // Lv3 (4Hz, 250ms): 빠름
    localparam CNT_GAME_LV3 = 6250000;  

    localparam CNT_SCAN_MAX = SYSTEM_CLK_FREQ / SCAN_TARGET_FREQ / 2;
    localparam CNT_RAND_MAX = SYSTEM_CLK_FREQ / RAND_TARGET_FREQ / 2;

    reg [31:0] cnt_scan, cnt_game, cnt_rand;
    reg [31:0] current_game_max; // 현재 선택된 속도 리미트

    // [로직] 난이도에 따라 속도 자동 선택 (MUX)
    always @(*) begin
        case (i_difficulty)
            1: current_game_max = CNT_GAME_LV1; // 2Hz
            2: current_game_max = CNT_GAME_LV2; // 3Hz
            3: current_game_max = CNT_GAME_LV3; // 4Hz
            default: current_game_max = CNT_GAME_LV2;
        endcase
    end

    // 1. Game Clock (가변)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt_game <= 0;
            o_clk_game <= 0;
        end else begin
            if (cnt_game >= current_game_max - 1) begin
                cnt_game <= 0;
                o_clk_game <= ~o_clk_game;
            end else begin
                cnt_game <= cnt_game + 1;
            end
        end
    end

    // 2. Scan Clock
    always @(posedge clk or posedge rst) begin
        if (rst) begin cnt_scan <= 0; o_clk_scan <= 0; end
        else begin
            if (cnt_scan >= CNT_SCAN_MAX - 1) begin cnt_scan <= 0; o_clk_scan <= ~o_clk_scan; end
            else cnt_scan <= cnt_scan + 1;
        end
    end

    // 3. Random Clock
    always @(posedge clk or posedge rst) begin
        if (rst) begin cnt_rand <= 0; o_clk_rand <= 0; end
        else begin
            if (cnt_rand >= CNT_RAND_MAX - 1) begin cnt_rand <= 0; o_clk_rand <= ~o_clk_rand; end
            else cnt_rand <= cnt_rand + 1;
        end
    end
endmodule