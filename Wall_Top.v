`timescale 1ns / 1ps

module Wall_Top(
    input clk,              
    input rst,              // Active High Reset
    input btn_start,        
    input btn_attack,       
    input btn_diff,         // 난이도 버튼
    
    output [7:0] seg_en,    
    output [7:0] seg_data,  
    output [7:0] score_data,
    output piezo_out,
    output [3:0] led_r, output [3:0] led_g, output [3:0] led_b
    );

    wire w_clk_scan, w_clk_game, w_clk_rand;
    wire w_btn_start_clean, w_btn_attack_clean, w_btn_diff_clean;
    wire [7:0] w_wall_pos;
    wire [3:0] w_remain;
    wire [1:0] w_char_state;
    wire [2:0] w_sound_cmd; 
    wire [1:0] w_difficulty;
    
    wire [7:0] w_seg_en_raw;
    wire [7:0] w_seg_data_raw;
    wire [7:0] w_score_data_raw;

    reg [31:0] r_rand_counter;
    reg [31:0] w_captured_seed;

    // =========================================================================
    // [추가] 번쩍임(Flash) 효과 타이머 로직
    // =========================================================================
    reg [25:0] flash_timer; // 0.1초를 세기 위한 타이머
    reg is_flashing;        // 지금 번쩍이는 중인가?

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            flash_timer <= 0;
            is_flashing <= 0;
        end else begin
            // 1. 타격음 감지 (Trigger)
            // 우리 코드는 '4'(퍽) 또는 '1'(YESSS)이 타격음입니다.
            // 소리 명령이 들어오면 플래시 타이머를 리셋하고 켭니다.
            if (w_sound_cmd == 4 || w_sound_cmd == 1) begin
                is_flashing <= 1;
                flash_timer <= 0;
            end
            
            // 2. 타이머 동작 (0.1초 유지)
            if (is_flashing) begin
                if (flash_timer < 5000000) begin // 50MHz 기준 0.1초
                    flash_timer <= flash_timer + 1;
                end else begin
                    is_flashing <= 0; // 시간 다 되면 끔
                end
            end
        end
    end

    // =========================================================================
    // [수정] LED 우선순위 로직 (Flash > 상태표시)
    // =========================================================================
    // 1순위: 타격 순간 (Flash) -> R+G+B 다 켜서 하얀색(또는 노란색)으로 번쩍!
    // 2순위: 실패 (Fail) -> 빨간색
    // 3순위: 성공 (Win) -> 초록색
    
    assign led_r = (is_flashing)       ? 4'b1111 : // 번쩍!
                   (w_char_state == 2) ? 4'b1111 : 4'b0000; 

    assign led_g = (is_flashing)       ? 4'b1111 : // 번쩍!
                   (w_char_state == 3) ? 4'b1111 : 4'b0000; 
    
    // 파란색도 같이 켜면 '하얀색' 섬광이 되어 더 화려합니다. (싫으면 0000으로 하세요)
    assign led_b = (is_flashing)       ? 4'b1111 : 4'b0000; 
    
    // =========================================================================

    // --- 세그먼트 보정 (Active Low) ---
    assign seg_en = {w_seg_en_raw[0], w_seg_en_raw[1], w_seg_en_raw[2], w_seg_en_raw[3], 
                     w_seg_en_raw[4], w_seg_en_raw[5], w_seg_en_raw[6], w_seg_en_raw[7]};
    assign seg_data   = w_seg_data_raw;   
    assign score_data = w_score_data_raw; 

    // --- 모듈 연결 ---
    Clock_Div u_clock (
        .clk(clk), .rst(rst),
        .i_difficulty(w_difficulty), 
        .o_clk_scan(w_clk_scan), .o_clk_game(w_clk_game), .o_clk_rand(w_clk_rand)
    );

    always @(posedge w_clk_rand or posedge rst) begin if (rst) r_rand_counter <= 0; else r_rand_counter <= r_rand_counter + 1; end
    always @(posedge w_btn_start_clean or posedge rst) begin if (rst) w_captured_seed <= 0; else w_captured_seed <= r_rand_counter; end

    Debounce u_db_start ( .clk(clk), .rst(rst), .i_btn(btn_start), .o_btn_pulse(w_btn_start_clean) );
    Debounce u_db_attack ( .clk(clk), .rst(rst), .i_btn(btn_attack), .o_btn_pulse(w_btn_attack_clean) );
    Debounce u_db_diff ( .clk(clk), .rst(rst), .i_btn(btn_diff), .o_btn_pulse(w_btn_diff_clean) );

    Game_Logic u_game (
        .clk(clk), .rst(rst),
        .i_clk_game(w_clk_game), .i_clk_scan(w_clk_scan),
        .i_btn_start(w_btn_start_clean), .i_btn_attack(w_btn_attack_clean),
        .i_btn_diff(w_btn_diff_clean),
        .i_rand_seed(w_captured_seed),
        
        .o_wall_pos(w_wall_pos), .o_remain_walls(w_remain),
        .o_char_state(w_char_state), .o_sound_cmd(w_sound_cmd),
        .o_difficulty(w_difficulty)
    );

    Display_Driver u_display (
        .clk(clk), .rst(rst), .i_clk_scan(w_clk_scan),
        .i_wall_pos(w_wall_pos), .i_remain(w_remain), .i_char_state(w_char_state),
        .o_seg_en(w_seg_en_raw), .o_seg_data(w_seg_data_raw), .o_score_data(w_score_data_raw)
    );

    Piezo_Driver u_piezo ( .clk(clk), .rst(rst), .i_sound_cmd(w_sound_cmd), .o_piezo(piezo_out) );

endmodule