`include "my_defs.sv"
import my_defs::*;

module rounding (
    output logic [24:0] mantissa_rnd,
    output logic inexact,
    input logic [23:0] mantissa_norm,
    input logic [2:0] rnd,
    input logic guard,
    input logic sticky,
    input logic calc_sign
);
    
//find if we get an exact result

assign inexact = (guard == 0 && sticky == 0) ? 0 : 1; // if guard and sticky 0, then result is exact 


always_comb begin : rounding
    round_values round_case;
    round_case = round_values'(rnd);

    case (round_case)
       IEEE_near : if (guard == 0) begin
        mantissa_rnd = mantissa_norm; // if guard is 0, then abs value smaller (no addition)
       end else begin
        if (sticky == 1) begin
            mantissa_rnd = mantissa_norm + 1; // guard 1, sticky 1, so closer to 'bigger' value
        end else begin
            if (mantissa_norm[0] == 1) begin //uneven, so add 1
                mantissa_rnd = mantissa_norm + 1;
            end else begin
                mantissa_rnd = mantissa_norm; //even, so keep as is
            end
        end
        
       end
       IEEE_zero : mantissa_rnd = mantissa_norm; // truncating moves it closer to 0
       IEEE_pinf : if (calc_sign == 1) begin
        mantissa_rnd = mantissa_norm; // if negative keep it closer to 0
       end else begin
        if (sticky || guard) begin // if any residuals, increase to +inf
            mantissa_rnd = mantissa_norm + 1;
        end else begin
            mantissa_rnd = mantissa_norm;
        end
        
       end
       IEEE_ninf : if (calc_sign == 0) begin
        mantissa_rnd = mantissa_norm; // if pos keep it closer to 0
       end else begin
        if (sticky || guard) begin // if any residuals, increase abs value to -inf
            mantissa_rnd = mantissa_norm +1;
        end else begin
            mantissa_rnd = mantissa_norm;
        end
       end
       near_up : if (guard == 0) begin
        mantissa_rnd = mantissa_norm; // if guard is 0, then abs value smaller (no addition)
       end else begin
        if (sticky == 1) begin
            mantissa_rnd = mantissa_norm + 1; // guard 1, sticky 1, so closer to 'bigger' value
        end else begin
            if (calc_sign == 0) begin //pos, so adding 1 moves it to +inf
                mantissa_rnd = mantissa_norm + 1;
            end else begin
                mantissa_rnd = mantissa_norm; //neg, so truncating makes it closer to +inf
            end
        end
        end
       away_zero : if (sticky || guard) begin //if there are residuals
        mantissa_rnd = mantissa_norm + 1; // increases abs value
       end else begin
        mantissa_rnd = mantissa_norm;
       end 
       default: begin if (guard == 0) begin // invalid round, return IEEE_near result
        mantissa_rnd = mantissa_norm; // if guard is 0, then abs value smaller (no addition)
       end else begin
        if (sticky == 1) begin
            mantissa_rnd = mantissa_norm + 1; // guard 1, sticky 1, so closer to 'bigger' value
        end else begin
            if (mantissa_norm[0] == 1) begin //uneven, so add 1
                mantissa_rnd = mantissa_norm + 1;
            end else begin
                mantissa_rnd = mantissa_norm; //even, so keep as is
            end
        end
        
       end
    end
    endcase
    
end


endmodule