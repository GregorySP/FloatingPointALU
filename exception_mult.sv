`include "my_defs.sv"
import my_defs::*;

module exception_handling (
    output logic [31:0] z, output logic zero_f,
    output logic inf_f, output logic nan_f,
    output logic tiny_f, output logic huge_f,
    output logic inexact_f,
    input logic [31:0] a,
    input logic [31:0] b,
    input logic [31:0] z_calc,
    input logic overflow, input logic underflow, // calculate in main module
    input logic inexact, input logic [2:0] rnd
  );

  //enumerated typedef

  typedef enum logic[2:0] {ZERO, INF, NORM, MIN_NORM, MAX_NORM} interp_t;

  // FUNCTION NUM_INTERP

  function interp_t num_interp(input logic [31:0] a);
    if (a[30:23] == 0)
    begin // handle zeroes and denormals
      return ZERO;
    end
    else
    begin // exp non zero, check normal or inf
      if ((a[30:23] > 0) && (a[30:23] < 8'b11111111))
      begin
        return NORM;
      end
      else
      begin
        return INF;
      end

    end

  endfunction

  //function z_num

  function logic [31:0] z_num(interp_t interpeter);
    case (interpeter)
      ZERO:
        z_num = 31'b0;
      INF:
        z_num = {8'b11111111,23'b0};
      MIN_NORM:
        z_num = {8'b00000001,23'b0};
      MAX_NORM:
        z_num = {8'b11111110,23'b11111111111111111111111};
      default:
        z_num = 31'b0;
    endcase

  endfunction

  //combinational logic

  interp_t a_interp;
  interp_t b_interp;

  round_values rv;


//   always_comb
//   begin : exception_block

//     zero_f = 0;
//     inf_f = 0;
//     nan_f = 0;
//     tiny_f = 0;
//     huge_f = 0;
//     inexact_f = 0;

//     a_interp = num_interp(a); // tag of a
//     b_interp = num_interp(b); // tag of b

//     rv = round_values'(rnd);

//     case (a_interp)
//       ZERO:
//         if (b_interp == ZERO)
//         begin
//           z = {z_calc[31], z_num(ZERO)}; //b also zero
//           zero_f = 1;
//         end
//         else
//         begin
//           z = {1'b0,z_num(INF)}; //0*inf -> NaN
//           inf_f = 1;
//           nan_f = 1;
//         end
//       INF:
//         if (b_interp == ZERO)
//         begin
//           z = {1'b0,z_num(INF)}; //0*inf -> NaN
//           inf_f = 1;
//           nan_f = 1;
//         end
//         else
//         begin
//           inf_f = 1;
//           z = {z_calc[31], z_num(INF)}; //inf*inf -> inf
//         end
//       NORM:
//         if (b_interp == ZERO)
//         begin
//           z = {z_calc[31], z_num(ZERO)}; //norm*zero-> zero
//           zero_f = 1;
//         end
//         else
//         begin
//           if (b_interp == INF)
//           begin
//             z = {z_calc[31], z_num(INF)}; //norm*inf -> inf
//             inf_f = 1;
//           end
//           else
//           begin //normal normal
//             if (overflow)
//             begin
//               huge_f = 1;
//               case (rv)
//                 IEEE_pinf:
//                 begin
//                   z = {z_calc[31], z_calc[31] ? z_num(MAX_NORM) : z_num(INF)};
//                   inf_f = z_calc[31] ? 0 : 1;
//                 end
//                 IEEE_ninf:
//                 begin
//                   z = {z_calc[31], z_calc[31] ? z_num(INF) : z_num(MAX_NORM)};
//                   inf_f = z_calc[31] ? 1 : 0;
//                 end
//                 IEEE_zero:
//                   z = {z_calc[31], z_num(MAX_NORM)};
//                 IEEE_near:
//                 begin
//                   z = {z_calc[31], z_num(INF)}; // tie to even is towards inf
//                   inf_f = 1;
//                 end
//                 near_up:
//                 begin
//                   z = {z_calc[31], z_num(INF)};
//                   inf_f = 1;
//                 end
//                 away_zero:
//                 begin
//                   z = {z_calc[31], z_num(INF)};
//                   inf_f = 1;
//                 end
//                 default:
//                   z = {z_calc[31], z_num(MAX_NORM)};
//               endcase
//             end
//             else if (underflow)
//             begin
//               tiny_f = 1;
//               case (rv)
//                 IEEE_pinf:
//                 begin
//                   z = {z_calc[31], z_calc[31] ? z_num(ZERO) : z_num(MIN_NORM)};
//                   zero_f = z_calc[31] ? 1 : 0;
//                 end
//                 IEEE_ninf:
//                 begin
//                   z = {z_calc[31], z_calc[31] ? z_num(MIN_NORM) : z_num(ZERO)};
//                   zero_f = z_calc[31] ? 0 : 1;
//                 end
//                 IEEE_zero:
//                 begin
//                   z = {z_calc[31], z_num(ZERO)};
//                   zero_f = 1;
//                 end
//                 IEEE_near:
//                 begin
//                   z = {z_calc[31], z_num(ZERO)};
//                   zero_f = 1;
//                 end
//                 near_up:
//                 begin
//                   z = {z_calc[31], z_num(ZERO)};
//                   zero_f = 1;
//                 end
//                 away_zero:
//                   z = {z_calc[31], z_num(MIN_NORM)};
//                 default:
//                   z = {z_calc[31], z_num(ZERO)};
//               endcase
//             end
//             else
//             begin
//               z=z_calc;
//               inexact_f= inexact;
//             end
//           end
//         end
//       default:
//       begin
//         z={z_calc[31],8'b11111111,23'b11111111111111111111110}; //nan
//         nan_f= 1'b1;
//       end
//     endcase



//   end

always_comb begin : exception_block
    // Initialize outputs
    z = z_calc;  
    zero_f = 0;
    inf_f = 0;
    nan_f = 0;
    tiny_f = 0;
    huge_f = 0;
    inexact_f = 0;

    // Interpret input types
    a_interp = num_interp(a);
    b_interp = num_interp(b);
    rv = round_values'(rnd);

    case (a_interp)
        ZERO: begin
            if (b_interp == ZERO) begin //b also zero
                z = {z_calc[31], z_num(ZERO)};
            end else begin
                z = {1'b0, z_num(INF)}; //0*inf -> NaN
                nan_f = 1;
            end
        end

        INF: begin
            if (b_interp == ZERO) begin
                z = {1'b0, z_num(INF)}; //0*inf -> NaN
                nan_f = 1;
            end else begin
                z = {z_calc[31], z_num(INF)}; //inf*inf -> inf
            end
        end

        NORM: begin
            if (b_interp == ZERO) begin
                z = {z_calc[31], z_num(ZERO)}; //norm*zero-> zero
            end 
            else if (b_interp == INF) begin
                z = {z_calc[31], z_num(INF)}; //norm * inf -> inf
            end 
            else begin  // NORM * NORM
                if (overflow) begin
                    huge_f = 1;
                    case (rv) //decide based on rounding techniques if we will round to +inf or max_norm
                        IEEE_pinf: 
                            z = {z_calc[31], z_calc[31] ? z_num(MAX_NORM) : z_num(INF)};
                        IEEE_ninf: 
                            z = {z_calc[31], z_calc[31] ? z_num(INF) : z_num(MAX_NORM)};
                        IEEE_zero:
                            z = {z_calc[31], z_num(MAX_NORM)};
                        IEEE_near, near_up, away_zero:
                            z = {z_calc[31], z_num(INF)};
                        default: 
                            z = {z_calc[31], z_num(MAX_NORM)};
                    endcase
                end 
                else if (underflow) begin //decide based on rounding techniques if we will round to -inf or min_norm
                    tiny_f = 1;
                    case (rv)
                        IEEE_pinf: 
                            z = {z_calc[31], z_calc[31] ? z_num(ZERO) : z_num(MIN_NORM)};
                        IEEE_ninf: 
                            z = {z_calc[31], z_calc[31] ? z_num(MIN_NORM) : z_num(ZERO)};
                        IEEE_zero, IEEE_near, near_up:
                            z = {z_calc[31], z_num(ZERO)};
                        away_zero:
                            z = {z_calc[31], z_num(MIN_NORM)};
                        default:
                            z = {z_calc[31], z_num(ZERO)};
 
                    endcase
                end 
                else begin
                    z = z_calc;
                    inexact_f = inexact;
                end
            end
        end

        default: begin
            z = {z_calc[31], 8'b11111111, 23'b11111111111111111111110}; // NaN
            nan_f = 1;
        end
    endcase

    // Final flag assignment based on z value
    if ((z[30:23] == 8'b00000000) && (z[22:0] == 0))
        zero_f = 1;
    else if ((z[30:23] == 8'b11111111) && (z[22:0] == 0))
        inf_f = 1;
    else if ((z[30:23] == 8'b11111111) && (z[22:0] != 0))
        nan_f = 1;
end


endmodule
