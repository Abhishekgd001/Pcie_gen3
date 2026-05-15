
class i2c_agent extends uvm_agent;
  `uvm_component_utils(i2c_agent)
  
  function new(string path = "i2c_agent", uvm_component parent = null);
    super.new(path,parent);
  endfunction : new
  
  i2c_monitor m;
  i2c_driver d;
  i2c_sequencer seqr;
  
  virtual function void build_phase(uvm_phase phase);
    
    super.build_phase(phase);
    m    = i2c_monitor::type_id::create("m",this);
    d    = i2c_driver::type_id::create("d",this);
    seqr = i2c_sequencer::type_id::create("seqr",this);
    
  endfunction : build_phase
  
  
  virtual function void connect_phase(uvm_phase phase);
    
    super.connect_phase(phase);
    d.seq_item_port.connect(seqr.seq_item_export);
    
  endfunction : connect_phase
  
endclass : i2c_agent
