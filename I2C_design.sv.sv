 // Code your design here
module i2c(
    inout wire sda,
    input wire scl
    //output reg [7:0] data_out    
);

// States
parameter IDLE 			         = 2'b00;
parameter START_10BIT            = 2'b01; // Added for 10-bit addressing
parameter ADDRESS_RECEIVED_7bit  = 2'b01;
parameter READ_WRITE 		     = 2'b10;
parameter ADDR_ACK1		         = 3'b011;
parameter DATA_TRANSFER 	     = 3'b100;
parameter DATA_ACK		         = 3'b101;
parameter STOP	        		 = 3'b110;
parameter ADDRESS_RECEIVED_10bit = 3'b111;
parameter ADDR_ACK2 	       	 = 4'b1000;



reg [7:0] RAM[0:1023];
reg [6:0] addr1;
reg [7:0] addr2;
reg [9:0] addr3;
reg read_mode;
reg data;
reg data_ack;
reg [7:0] data_out;
reg [3:0] state = IDLE;
reg [3:0] prev_state;
reg sda_prev;
reg ack;
reg slave;
reg [7:0]data_in;
reg [6:0] addressCounter1 = 7'b000_0000;
reg [4:0] addressCounter2 = 4'b0000;
reg [7:0] datacounter     = 8'b0000_0000;
reg [7:0] dataoutcounter  = 8'b0000_0000;
integer i, X;
reg [1:0] address_state; // Added for 10-bit addressing
reg reset = 1;

always @(posedge reset) begin  
reset = 1'b0;
if(reset == 0)begin
  for ( i = 0; i <= 1023; i=i+1) begin
        RAM[i] = 8'h0; // Initialize each element to zero
    end
end
reset = 1'b1;
end

assign sda = slave ? ack : 1'bz;
always @(posedge scl or posedge sda)begin //or negedge sda ) begin
    // I2C state machine    
	case (state)
   

    
	IDLE: begin			//0
		//@ (negedge scl);
		slave = 0;		
		addressCounter1 <= 0;
		data <= 1'bx;
		sda_prev <= sda;
		prev_state <= state;
		if (scl && sda_prev && !sda && state == 2'b00) begin		
        	state <= ADDRESS_RECEIVED_7bit;
		
                // Wait for the start condition
		end		
		end

//	START_10BIT: begin 		//1 - Added for 10-bit addressing
//        // Detect the start condition for 10-bit addressing
//        	if (scl && sda_prev && !sda) begin
//            	address_state <= 2'b00; // Reset address_state for 10-bit address reception
//            	state <= ADDRESS_RECEIVED_;
//        	end
//    		end
//
	STOP: begin			//6	
		if (scl && state == STOP) begin
		slave = 1'b0;
		ack = 1'bx;
		//sda_prev <= sda;
		end
		if (scl && !sda_prev && sda && state == STOP)begin
        	state <= IDLE;
                // Wait for the start condition
		end
		end

endcase
end

always @(posedge scl or state) begin	    
case (state)
	ADDRESS_RECEIVED_7bit: begin		//1
		//addressCounter <= 0;
		//sda_prev = 1'bx;
		if (scl && state == ADDRESS_RECEIVED_7bit) begin
		//addr[addressCounter] = sda;
		@ (negedge scl);
		addr1 = {sda,addr1[6:1]};
		addressCounter1 <= addressCounter1 + 1;
		if (addressCounter1 == 6)begin
		state <= READ_WRITE;
		
		end
		end
		end

	ADDRESS_RECEIVED_10bit: begin 		//7
		//if (address_state == 2'b00) begin
		//sda_prev = 1'bx;
		slave = 1'b0;
		ack = 1'bx;
		if (scl && state == ADDRESS_RECEIVED_10bit) begin
		//addr[addressCounter] = sda;
		@ (negedge scl);
		addr2 = {sda,addr2[7:1]};
		addressCounter2 <= addressCounter2 + 1;
		if (addressCounter2 == 7)begin
		//@ (posedge scl);
		state <= ADDR_ACK2;
		
		end
		end
    		end
		//end


endcase
end
always @(posedge scl) begin	
	case (state)

	READ_WRITE: begin	//2
		@ (negedge scl);		
    		data = sda;	
                state <= ADDR_ACK1;
		end

	ADDR_ACK1: begin	//3
		//sda_prev <= sda;		
		if(^addr1 === 1'bx || ^addr1 === 1'bz)begin		
		slave = 1'b1;
		ack = 1'b1;
		@ (posedge scl);
		state <= IDLE;
		end
		else
		begin
		slave = 1'b1;
		//@ (posedge scl);
		ack = 1'b0;
		if (addr1[4:0] == 5'b01111)begin
		@ (posedge scl);
		addr3[9:8] <=addr1[6:5];
		addressCounter2 = 5'h0;
		state <= ADDRESS_RECEIVED_10bit;
		end
//		else
//		begin
//		datacounter = 8'h0;
//		if (addr1[4:0] == 5'b01111)begin
//		//data_out <= RAM[addr3];
//		state <= DATA_TRANSFER;	
//		end
		else
		begin
		datacounter = 8'h0;
		data_out <= RAM[addr1];		
		state <= DATA_TRANSFER;
		end	
		end		
		end
	ADDR_ACK2: begin	//8
		//sda_prev <= sda;
		if(^addr2 === 1'bx || ^addr2 === 1'bz)begin
		slave = 1'b1;
		ack = 1'b1;
		@(posedge scl);		
		state <= IDLE;
		end
		else
		begin
		slave = 1'b1;
		ack = 1'b0;
		datacounter = 8'h0;
		addr3[7:0] = addr2[7:0];	
		data_out <= RAM[addr3];
		state <= DATA_TRANSFER;	
		end		
		end

	DATA_TRANSFER: begin	//4		
                // Send data back to master in read mode
		if (scl && state == DATA_TRANSFER) begin                
		if (data == 1'b0)begin
		slave = 1'b0;
		ack = 1'bx;
		@ (negedge scl);
		data_in <= {sda,data_in[7:1]};		
		datacounter <= datacounter + 1;		
		if (datacounter == 7)begin		
		state <= DATA_ACK;
		//slave <= 1'b1;		
		end			
		end		
		
		if( data == 1'b1)begin
		slave = 1'b1;				
		ack <= data_out[datacounter];
		datacounter <= datacounter + 1;
		if (datacounter == 7)begin
		state <= DATA_ACK;		
		end	
		end			

            	end
		end

	DATA_ACK:begin	//5
		if(data == 1'b0 && ^data_in === 1'bx)begin //&& datacounter == 1'bz)begin
		//@(negedge scl);		
		slave = 1'b1;
		ack = 1'b1;
		@(negedge scl);
		state <= STOP;
		end
		else
		begin
		if (addr1[4:0] == 5'b01111)begin
		RAM[addr3] <= data_in;
		end
		else
		RAM[addr1] <= data_in;
		slave <= 1'b1;
		ack = 1'b0;
		state <= STOP;
		end

		if(data == 1'b1 && ^data_out === 1'bx)begin //&& datacounter == 1'bz)begin
		slave = 1'b0;
		data_ack = sda;
		state <= STOP;
		end
		end		
	
	
		
        endcase
    end
endmodule

 
