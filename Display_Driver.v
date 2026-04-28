`timescale 1ns / 1ps

module Display_Driver(
    input clk,
    input rst,
    input i_clk_scan,
    input [7:0] i_wall_pos,
    input [3:0] i_remain,
    input [1:0] i_char_state,

    output reg [7:0] o_seg_en,   
    output reg [7:0] o_seg_data, 
    output reg [7:0] o_score_data 
    );

    // Active High (1=ON) 정의
    // (Top 모듈에서 반전을 없앴으니 여기서 1=ON으로 정의하면 됩니다)
    
    localparam SHAPE_WALL = 8'b0000_0110; // b,c
    localparam SHAPE_OFF  = 8'b0000_0000; 

    localparam CHAR_RUN   = 8'b0111_1000; // d,e,f,g
    localparam CHAR_ATK   = 8'b0111_1010; // d,e,f,g + b
    
    // [수정] 충돌 모양: b,c,d,e,f,g 켜짐 (a=0, dp=0)
    // 순서: dp(7) g f e d c b a(0) -> 0111_1110
    localparam CHAR_CRASH = 8'b0111_1110; 
    
    localparam CHAR_WIN   = 8'b0111_0110; // H 비슷한 모양

    localparam SCORE_P    = 8'b0111_0011; // P
    localparam SCORE_F    = 8'b0111_0001; // F

    reg [2:0] scan_idx;

    // 점수판 로직
    always @(*) begin
        // [수정] 캐릭터 상태가 2(CRASH)거나 4(FAIL)면 'F' 출력
        // Game_Logic에서 S_FAIL은 4지만, o_char_state는 2비트라 2(CRASH)로 유지됨.
        // 따라서 i_char_state == 2 일 때 'F'를 띄우면 됨.
        if (i_char_state == 2) begin
            o_score_data = SCORE_F;
        end else begin
            case (i_remain)
                0: o_score_data = SCORE_P;
                1: o_score_data = 8'b0000_0110; 
                2: o_score_data = 8'b0101_1011; 
                3: o_score_data = 8'b0100_1111; 
                4: o_score_data = 8'b0110_0110; 
                5: o_score_data = 8'b0110_1101; 
                6: o_score_data = 8'b0111_1101; 
                7: o_score_data = 8'b0000_0111; 
                8: o_score_data = 8'b0111_1111; 
                9: o_score_data = 8'b0110_1111; 
                10: o_score_data = 8'b1011_1111;
                11: o_score_data = 8'b1000_0110;
                12: o_score_data = 8'b1101_1011;
                13: o_score_data = 8'b1100_1111;
                14: o_score_data = 8'b1110_0110;
                15: o_score_data = 8'b1110_1101;
                default: o_score_data = SHAPE_OFF;
            endcase
        end
    end

    always @(posedge i_clk_scan or posedge rst) begin
        if (rst) scan_idx <= 0;
        else scan_idx <= scan_idx + 1;
    end

    always @(*) begin
        o_seg_en = 8'b1111_1111; 
        o_seg_data = SHAPE_OFF;

        o_seg_en[scan_idx] = 0; 

        if (scan_idx == 7) begin
            case (i_char_state)
                0: o_seg_data = CHAR_RUN;
                1: o_seg_data = CHAR_ATK;
                2: o_seg_data = CHAR_CRASH; // 충돌/실패 시 이 모양
                3: o_seg_data = CHAR_RUN;
            endcase
        end else begin
            if (i_wall_pos[scan_idx] == 1) o_seg_data = SHAPE_WALL;
            else o_seg_data = SHAPE_OFF;
        end
    end
endmodule