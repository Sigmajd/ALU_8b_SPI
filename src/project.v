module tt_um_alu_8bit_spi_die (
    // 4 Entradas dedicadas del DIE (0 GPIOs usados de los 8 disponibles)
    input  wire        enable,     // Habilitación general del bloque
    input  wire        sck,        // Reloj SPI (captura en flanco ascendente)
    input  wire        cs_n,       // Chip Select activo en bajo (0 = trama activa)
    input  wire        mosi,       // Entrada serial MSB primero

    // 4 Salidas dedicadas del DIE
    output reg         miso,       // Salida serial del resultado de 8 bits
    output reg         carry_out,  // Bandera de acarreo / bit desplazado
    output reg         overflow,   // Bandera de desbordamiento en complemento a dos
    output wire        zero        // Bandera de resultado igual a cero
);

    // Códigos de operación (3 bits)
    localparam [2:0] OP_ADD = 3'b000;   // Suma con signo: A + B
    localparam [2:0] OP_SUB = 3'b001;   // Resta con signo: A - B
    localparam [2:0] OP_AND = 3'b010;   // AND bit a bit
    localparam [2:0] OP_OR  = 3'b011;   // OR bit a bit
    localparam [2:0] OP_XOR = 3'b100;   // XOR bit a bit
    localparam [2:0] OP_NOT = 3'b101;   // NOT bit a bit sobre A
    localparam [2:0] OP_SHL = 3'b110;   // Desplazamiento lógico a la izquierda
    localparam [2:0] OP_SRA = 3'b111;   // Desplazamiento aritmético a la derecha

    // Registros internos (sin bloque initial para síntesis ASIC limpia)
    reg [18:0]        rx_shift;     // 3 bits OP + 8 bits A + 8 bits B = 19 bits útiles
    reg [7:0]         tx_shift;     // Registro de desplazamiento de salida
    reg [4:0]         bit_cnt;      // Contador de pulsos (0 a 26)
    reg [7:0]         alu_result;   // Resultado congelado para bandera zero

    // Señales combinacionales de la ALU
    reg [2:0]         op_reg;
    reg signed [7:0]  a_reg;
    reg signed [7:0]  b_reg;

    reg [7:0]         next_result;
    reg               next_carry;
    reg               next_overflow;

    // Trama activa: habilitada y CS en bajo
    wire frame_active = enable & ~cs_n;

    // Decodificación combinacional sobre la palabra de 19 bits (al entrar el bit 18)
    wire [18:0] rx_next = {rx_shift[17:0], mosi};

    // Aritmética extendida a 9 bits sin signo para acarreo/préstamo exacto de 8 bits
    wire [8:0] add_u9 = {1'b0, rx_next[15:8]} + {1'b0, rx_next[7:0]};
    wire [8:0] sub_u9 = {1'b0, rx_next[15:8]} - {1'b0, rx_next[7:0]};

    always @(*) begin
        op_reg        = rx_next[18:16];
        a_reg         = rx_next[15:8];
        b_reg         = rx_next[7:0];

        next_result   = 8'sd0;
        next_carry    = 1'b0;
        next_overflow = 1'b0;

        case (op_reg)
            OP_ADD: begin
                next_result   = add_u9[7:0];
                next_carry    = add_u9[8];
                next_overflow = (a_reg[7] == b_reg[7]) && (next_result[7] != a_reg[7]);
            end
            OP_SUB: begin
                next_result   = sub_u9[7:0];
                next_carry    = sub_u9[8];
                next_overflow = (a_reg[7] != b_reg[7]) && (next_result[7] != a_reg[7]);
            end
            OP_AND: begin
                next_result   = a_reg & b_reg;
            end
            OP_OR: begin
                next_result   = a_reg | b_reg;
            end
            OP_XOR: begin
                next_result   = a_reg ^ b_reg;
            end
            OP_NOT: begin
                next_result   = ~a_reg;
            end
            OP_SHL: begin
                next_carry    = a_reg[7];
                next_result   = {a_reg[6:0], 1'b0};
                next_overflow = (a_reg[7] != a_reg[6]);
            end
            OP_SRA: begin
                next_carry    = a_reg[0];
                next_result   = a_reg >>> 1;
            end
            default: begin
                next_result   = 8'sd0;
            end
        endcase
    end

    // Lógica puramente síncrona en flanco ascendente de SCK (sin reset asíncrono compuesto)
    // Pulsos 0..18  (19 pulsos): captura OP[2:0], A[7:0], B[7:0]
    // Pulso  18     (19º pulso): fija resultado y banderas, saca MSB (bit 7) por MISO
    // Pulsos 19..25 (7 pulsos):  saca bits 6..0 por MISO
    always @(posedge sck) begin
        if (!frame_active) begin
            rx_shift   <= 19'd0;
            tx_shift   <= 8'd0;
            bit_cnt    <= 5'd0;
            alu_result <= 8'sd0;
            carry_out  <= 1'b0;
            overflow   <= 1'b0;
            miso       <= 1'b0;
        end else begin
            if (bit_cnt < 5'd18) begin
                rx_shift <= rx_next;
                bit_cnt  <= bit_cnt + 5'd1;
                miso     <= 1'b0;
            end else if (bit_cnt == 5'd18) begin
                rx_shift   <= rx_next;
                alu_result <= next_result;
                carry_out  <= next_carry;
                overflow   <= next_overflow;
                miso       <= next_result[7];
                tx_shift   <= {next_result[6:0], 1'b0};
                bit_cnt    <= bit_cnt + 5'd1;
            end else if (bit_cnt <= 5'd25) begin
                miso     <= tx_shift[7];
                tx_shift <= {tx_shift[6:0], 1'b0};
                bit_cnt  <= bit_cnt + 5'd1;
            end else begin
                miso     <= 1'b0;
            end
        end
    end

    assign zero = enable ? (alu_result == 8'sd0) : 1'b0;

endmodule
