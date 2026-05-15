 
class i2c_driver extends uvm_driver #(i2c_sequence_item);
  
  
    i2c_sequence_item t;
   
    virtual i2c_interface i2c_if;
     
    bit ACK;
    
    bit temp_ack;
   
    logic [7:0] data_temp;
  
   `uvm_component_utils(i2c_driver)
    
  function new(string name = "i2c_driver",uvm_component parent = null);
        super.new(name,parent);  
      endfunction
      
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      t = i2c_sequence_item::type_id::create("t");

      if(!uvm_config_db#(virtual i2c_interface)::get(this,"","i2c_if",i2c_if))
        begin
          `uvm_error("DRV","Unable to access uvm config db from driver")
        end
       else
         `uvm_info("DRV","Successfully accessed the uvm config db",UVM_NONE)
   endfunction         
   
         
    task run_phase(uvm_phase phase);
      super.run_phase(phase);
      
      forever begin
        seq_item_port.get_next_item(t);
        
        if(t.rw == 0)
          
          begin
             
            write_address_method();
             
            if(ACK == 1)
               
              stop_method();
             
            else
               
              write_data_method();
          end
         
        else
           
    `ifdef ADDR_10_BIT
           
          begin
            write_address_method();      
            repeated_start_method();     
            write_address_read_phase();  
            read_data_method();
          end
     `endif
         
     `ifdef ADDR_7_BIT
        
        begin
          
          write_address_method();
             
          if(ACK == 1)
               
            stop_method();
             
          else
               
            read_data_method();
        end
      
      `endif
      

         
         seq_item_port.item_done();
      end
        
       
      endtask     

      task write_address_method();
        
        @(posedge i2c_if.scl)
        	begin
        		i2c_if.sda <= 1;
           	     #4;
        		i2c_if.sda <= 0;
            end
       
  `ifdef ADDR_10_BIT
        for(int i=4;i>=0;i--) begin
          @(posedge i2c_if.scl);
          i2c_if.sda <= t.general_address[i];
          end
        
        for(int i=1;i>=0;i--) begin
          @(posedge i2c_if.scl);
          i2c_if.sda <= t.msb_address[i];
          
        end
          
        begin
          @(posedge i2c_if.scl);
          i2c_if.sda <= t.rw;
          ack_method();
        end
        
        if(ACK == 1) begin
          `uvm_info("NACK","RECEIVED NACK",UVM_NONE)
          stop_method();
        end
          
        else begin
          
          for(int i=7;i>=0;i--) begin
            @(posedge i2c_if.scl);
            i2c_if.sda <= t.lsb_address[i];
           end    
        end
        ack_method();
        
  `endif
        
  `ifdef ADDR_7_BIT 
          
          for(int i=6;i>=0;i--) begin
            @(posedge i2c_if.scl);
            i2c_if.sda <= t.address[i];
          end
          
          begin
            @(posedge i2c_if.scl);
            i2c_if.sda <= t.rw;
            ack_method();
          end
  `endif
   endtask

      task write_data_method();
        for(int i=7;i>=0;i--)
          begin
            @(posedge i2c_if.scl)
            i2c_if.sda <= t.data[i];
           end
    
        ack_method();
        stop_method();
             
      endtask
      
      task ack_method();
        
        @(posedge i2c_if.scl)
           begin
           	i2c_if.sda <= 1'bz;             
           end
        
        @(negedge i2c_if.scl)
        ACK = i2c_if.sda_reg;
        
        
        if(ACK == 0)
          begin
            `uvm_info("ACK","RECEIVED *****ACK",UVM_NONE)
          end
        else    
            `uvm_error("NACK","RECEIVED ****NACK")
      endtask
           
   
        task stop_method();
        @(posedge i2c_if.scl)
        	begin
        		i2c_if.sda <= 0;
           	     #4;
        		i2c_if.sda <= 1;
            end
      endtask

      task read_data_method();
         
        for(int i = 7; i >= 0; i--) begin
          @(posedge i2c_if.scl)
           data_temp[i] = i2c_if.sda_reg;
         end
        
        for(int i=7;i >= 0;i--) begin
          i2c_if.sda <= 1'bz;
          
          if(data_temp[i] == 1'b0 || data_temp[i] == 1'b1)
            begin
              temp_ack = 1'b0;
            end
          else
            begin
              temp_ack = 1'b1;
            end
        end
        @(posedge i2c_if.scl)
        
        if(temp_ack == 0)
          begin
            i2c_if.sda <= 1'b0;
          end
        else begin
          i2c_if.sda<= 1'b1;
        end
        
         begin
          i2c_if.sda <= 1'b0;
        end
        
        stop_method();
      endtask  
      
      task repeated_start_method();
        @(posedge i2c_if.scl);
        i2c_if.sda <= 1;
        #4;
        i2c_if.sda <= 0;
      endtask

      task write_address_read_phase();
        for(int i=4;i>=0;i--) begin
          @(posedge i2c_if.scl);
          i2c_if.sda <= t.general_address[i];
        end
        
        for(int i=1;i>=0;i--) begin
          @(posedge i2c_if.scl);
          i2c_if.sda <= t.msb_address[i];
        end
        
        @(posedge i2c_if.scl);
        i2c_if.sda <= 1'b1; 
        ack_method();
      endtask
      
endclass
