`timescale 1ns / 1ps

module Debounce(
    input clk,
    input rst,          // [수정] Active High Reset
    input i_btn,
    output reg o_btn_pulse
    );

    parameter CNT_MAX = 500000; // 10ms

    reg [31:0] cnt;
    reg btn_prev;
    reg btn_stable;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 0;
            btn_stable <= 0;
        end else begin
            if (i_btn != btn_stable) begin
                if (cnt < CNT_MAX) cnt <= cnt + 1;
                else begin
                    btn_stable <= i_btn; 
                    cnt <= 0;
                end
            end else begin
                cnt <= 0;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            btn_prev <= 0;
            o_btn_pulse <= 0;
        end else begin
            btn_prev <= btn_stable;
            if (btn_stable == 1 && btn_prev == 0) o_btn_pulse <= 1;
            else o_btn_pulse <= 0;
        end
    end
endmodule