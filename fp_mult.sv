module fp_mult(
    input logic [31:0] a, // 32-bit floating point input
    input logic [31:0] b, // 32-bit floating point input
    input logic [2:0] rnd, // 0: IEEE_near, 1: IEEE_zero, 2: away_zero
    output logic [31:0] z, // 32-bit floating point output
    output logic [7:0] status, // Status flags
    input logic clk, input logic rst
);
   
// extract the exponent, sign and mantissa
logic [7:0] a_exp, b_exp;
logic [22:0] a_mant, b_mant;
logic a_sign, b_sign;
// assign the exponent, mantissa and sign bits
assign a_exp = a[30:23];
assign b_exp = b[30:23];

assign a_mant = a[22:0];
assign b_mant = b[22:0];


assign a_sign = a[31];
assign b_sign = b[31];

// intermediate variables for the multiplication
logic [9:0] exp_sum;
logic [47:0] mant_product;
logic result_sign;

// intermediate connections to the norm module
logic [9:0] norm_exponent;
logic [22:0] norm_mantissa;
logic guard_connect;
logic sticky_connect;

// pipeline registers
logic [9:0] norm_exponent_reg;
logic [22:0] norm_mantissa_reg;
logic guard_reg;
logic sticky_reg;
logic result_sign_reg;
logic [2:0] rnd_reg;

//rounding outputs
logic [24:0] mantissa_rounded;
logic inexact;

//post-rounding intermediate variables
logic [23:0] post_rounding_mantissa;
logic [9:0] post_rounding_exponent;
logic [31:0] z_calc;
logic underflow;
logic overflow;




// // exponent addition
// assign exp_sum = a_exp + b_exp - 127;

// // mantissa multiplication
// assign mant_product = {1'b1, a_mant} * {1'b1, b_mant};

// // sign logic
// assign result_sign = a_sign ^ b_sign;

//combinational logic
always_comb begin : comboLogic
    exp_sum = a_exp + b_exp - 127;
    mant_product = {1'b1, a_mant} * {1'b1, b_mant};
    result_sign = a_sign ^ b_sign; // calculated for norm

    //calculate post-rounding mantissa and exponent
    if (mantissa_rounded[24] == 1) begin // if MSB 1, right-shift mantissa, increment exp
        post_rounding_mantissa = mantissa_rounded >> 1; 
        post_rounding_exponent = norm_exponent + 1;
    end else begin // if MSB 0, stay the same
        post_rounding_mantissa = mantissa_rounded;
        post_rounding_exponent = norm_exponent;
    end

    //calculate overflow, underflow
    overflow = post_rounding_exponent > 254; //255 is max value
    underflow = post_rounding_exponent < 1;

    //set last status bits
    status[6] = 0; //unused, reserved to 0
    status[7] = 0; // div by 0/reserved to 0
end

//normalization

//   input logic [47:0] P,  // Product of mantissas
//     input logic [9:0] exponent_sum,  // Exponent sum
//     output logic [22:0] mantissa_out,  // Normalized mantissa output
//     output logic [9:0] exponent_out,  // Normalized exponent output
//     output logic sticky,  // Sticky bit output
//     output logic guard  // guard bit output

normalization norm1 (.exponent_sum(exp_sum),.P(mant_product),
.mantissa_out(norm_mantissa), .exponent_out(norm_exponent),
.sticky(sticky_connect), .guard(guard_connect));

//pipeline stage

always @(posedge clk) begin
    if (!rst) begin //active_low, reset regs
        norm_exponent_reg <= 0;
        norm_mantissa_reg <= 0;
        guard_reg <= 0;
        sticky_reg <= 0;
        result_sign_reg <= 0;
        rnd_reg <= 0;
    end else begin
        norm_exponent_reg <= norm_exponent;
        norm_mantissa_reg <= norm_mantissa;
        guard_reg <= guard_connect;
        sticky_reg <= sticky_connect;
        result_sign_reg <= result_sign;
        rnd_reg <= rnd;
    end
end

// rounding instance

// module rounding (
//     output logic [24:0] mantissa_rnd,
//     output logic inexact,
//     input logic [23:0] mantissa_norm,
//     input logic [2:0] rnd,
//     input logic guard,
//     input logic sticky,
//     input logic calc_sign
// );

rounding round1(.mantissa_norm(norm_mantissa_reg), .rnd(rnd_reg),
.guard(guard_reg), .sticky(sticky_reg), .calc_sign(result_sign_reg),
.mantissa_rnd(mantissa_rounded), .inexact(inexact));

//exception instance

// module exception_handling (
//     output logic [31:0] z, output logic zero_f,
//     output logic inf_f, output logic nan_f,
//     output logic tiny_f, output logic huge_f,
//     output logic inexact_f,
//     input logic [31:0] a,
//     input logic [31:0] b,
//     input logic [31:0] z_calc,
//     input logic overflow, input logic underflow, // calculate in main module
//     input logic inexact, input logic [2:0] rnd
//   );

exception_handling handle1(.z(z), .zero_f(status[0]),
.inf_f(status[1]), .nan_f(status[2]), .tiny_f(status[3]),
.huge_f(status[4]), .inexact_f(status[5]),
.a(a), .b(b), .z_calc({result_sign_reg,post_rounding_exponent,post_rounding_mantissa}), .rnd(rnd_reg),
.underflow(underflow), .overflow(overflow), .inexact(inexact));

endmodule