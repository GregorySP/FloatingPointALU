module normalization (
    input logic [47:0] P,  // Product of mantissas
    input logic [9:0] exponent_sum,  // Exponent sum
    output logic [22:0] mantissa_out,  // Normalized mantissa output
    output logic [9:0] exponent_out,  // Normalized exponent output
    output logic sticky,  // Sticky bit output
    output logic guard  // guard bit output
);

  // intermediate values

  logic arbiter_bit;
  assign arbiter_bit = P[47];  // decides output variables


  //exponent
  always_comb begin : exponent_handle
    if (arbiter_bit) begin  //add 1 if MSB 1
      exponent_out = exponent_sum + 1;
    end else begin
      exponent_out = exponent_sum;
    end
  end

  //mantissa
  always_comb begin : mantissa_handle
    if (arbiter_bit) begin  //shift left if MSB 1
      mantissa_out = P[46:24];
    end else begin
      mantissa_out = P[45:23];
    end
  end

  //guard bit
  always_comb begin : guard_handle
    if (arbiter_bit) begin
      guard = P[23];
    end else begin
      guard = P[22];
    end
  end

  //sticky bit
  always_comb begin : sticky_handle
    if (arbiter_bit) begin  //OR each bit of the LSB
      sticky = | P[23:0]; 
    end else begin
      sticky = | P[22:0];
    end
  end
endmodule
