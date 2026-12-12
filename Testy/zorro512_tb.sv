`timescale 1ns/1ps
// External bus pin test. The sparse SDRAM model observes commands at MEMCLK.
module zorro512_tb;
  reg CLK=0, E=0, RST_n=1, FCS_n=1, SENSEZ3=1, CFGIN_n=0;
  reg DOE=0, READ=0, drive=0, BERR_n=1;
  reg [2:0] FC=3'b101;
  reg [31:0] addr=0, hostdata=0;
  reg [3:0] hostad=0, DS_n=4'hf;
  wire [3:0] AD;
  wire DTACK_n, SLAVE_n, CFGOUT_n, BUFOE_n, BUFDIR, CAS_n, RAS_n, WE_n, CKE, MEMCLK;
  wire [12:0] MA;
  wire [3:0] CS_n, DQM_n;
  wire [1:0] BA;
  assign AD=drive ? hostad : 4'bzzzz;
  always #7.5 CLK=~CLK;
  always #700 E=~E;
  GottaGoFaZt3r dut(.A(addr[27:2]),.AD(AD),.BERR_n(BERR_n),.CFGIN_n(CFGIN_n),.CLK(CLK),
    .DOE(DOE),.DS_n(DS_n),.E(E),.FC(FC),.FCS_n(FCS_n),.MTCR_n(1'b1),.READ(READ),.RST_n(RST_n),
    .SENSEZ3(SENSEZ3),.CFGOUT_n(CFGOUT_n),.DTACK_n(DTACK_n),.SLAVE_n(SLAVE_n),.MTACK_n(),
    .BUFDIR(BUFDIR),.BUFOE_n(BUFOE_n),.CAS_n(CAS_n),.CKE(CKE),.CS_n(CS_n),
    .BA(BA),.DQM_n(DQM_n),.MA(MA),.MEMCLK(MEMCLK),.RAS_n(RAS_n),.WE_n(WE_n));
  task check(input logic pass, input string why);
    if(pass!==1'b1) $fatal(1,"%s, bus %08x, time %0t",why,addr,$time);
  endtask
  integer nkeys=0, refreshes=0, pre=0, modes=0, cmds=0;
  reg [26:0] keys[0:255];
  reg [31:0] words[0:255], observed;
  reg [12:0] openrow[0:15];
  reg [15:0] opened=0;
  reg [3:0] observed_ranks=0;
  reg [31:0] base, pending_word;
  integer read_latency=0;
  reg previous_cke=1, output_valid=0;
  time lastrefresh, resetrelease, last_rank_refresh[0:3];
  always @(posedge RST_n) resetrelease=$time;
  always @(negedge RST_n) begin
    refreshes=0; pre=0; modes=0; opened=0; lastrefresh=0;
  end
  always @(posedge MEMCLK) begin : model
    integer r,idx,byteidx,bank;
    reg [26:0] key;
    if (!RST_n) begin read_latency=0;output_valid=0;end
    else if(previous_cke) begin
      output_valid=0;
      if(read_latency>0)begin
        read_latency=read_latency-1;
        if(!read_latency)begin observed=pending_word;output_valid=1;end
      end
    end
    previous_cke=CKE;
    if(RST_n && CS_n!=4'hf) begin
      case ({RAS_n,CAS_n,WE_n})
        3'b010:begin
          check(CS_n==0 && MA[10],"initial precharge on all ranks");
          check($time-resetrelease>=200000,"power-up wait"); pre=pre+1;
        end
        3'b001:begin
          r=refreshes%4;
          check(CS_n==~(4'b1<<r) && pre==1,"staggered refresh in rank order");
          if(refreshes>=4)check($time-last_rank_refresh[r]<7813,"rank refresh interval");
          last_rank_refresh[r]=$time;
          if(refreshes) check($time-lastrefresh>=66,"refresh recovery time");
          lastrefresh=$time; refreshes=refreshes+1;
        end
        3'b000:begin
          check(CS_n==0 && BA==0 && MA==13'h220 && refreshes==8,"SDR mode / initialization order");
          check($time-lastrefresh>=66,"mode after refresh"); modes=modes+1;
        end
        3'b011,3'b101,3'b100:begin
          check(modes==1 && CKE,"data command before initialization or CKE low");
          case(CS_n)
            4'b1110:r=0; 4'b1101:r=1; 4'b1011:r=2; 4'b0111:r=3;
            default:$fatal(1,"rank select is not one-hot active-low");
          endcase
          check(r=={addr[28],~addr[26]} && BA==addr[25:24],"rank or internal bank");
          bank=4*r+BA;
          if(!RAS_n) begin
            check(MA==addr[23:11] && !opened[bank],"row address or duplicate row activate");
            openrow[bank]=MA; opened[bank]=1;
          end else begin
            check(opened[bank] && MA[10] && MA[9:0]=={addr[27],addr[10:2]},"column or auto-precharge");
            check(!BUFOE_n && BUFDIR==READ,"data transceiver");
            opened[bank]=0; observed_ranks[r]=1; cmds=cmds+1;
            key={r[1:0],BA,openrow[bank],MA[9:0]};
            idx=0; while(idx<nkeys && keys[idx]!=key) idx=idx+1;
            if(idx==nkeys) begin check(nkeys<256,"sparse model full"); keys[idx]=key;words[idx]=0;nkeys=nkeys+1;end
            if(!WE_n) begin
              check(!READ && DQM_n==DS_n,"byte write mask");
              for(byteidx=0;byteidx<4;byteidx=byteidx+1)
                if(!DQM_n[byteidx]) words[idx][byteidx*8 +:8]=hostdata[byteidx*8 +:8];
            end else begin
              check(READ && !DQM_n,"full-word read mask"); pending_word=words[idx];read_latency=2;
            end
          end
        end
      endcase
    end
  end
  task reset_bus;
    begin
      @(negedge CLK);#1;RST_n=0;repeat(5) @(negedge CLK);#1;RST_n=1;
      repeat(16430) @(negedge CLK);check(modes==1,"power-on sequence");
    end
  endtask
  task begin_cycle(input [31:0] a,input integer rd,input [3:0] ds,input [31:0] data);
    begin
      @(negedge CLK);#1;addr=a;hostad=a[31:28];drive=1;READ=rd;hostdata=data;
      #2;FCS_n=0;#2;hostad=data[31:28];drive=!rd;DOE=1;DS_n=ds;
    end
  endtask
  task end_cycle;
    begin
      @(negedge CLK);#1;FCS_n=1;DOE=0;DS_n=15;drive=0;
      repeat(10) @(negedge CLK);
      check(SLAVE_n==1 && DTACK_n===1'bz && BUFOE_n==1,"bus release");
    end
  endtask
  task ack;
    integer count;
    begin
      count=0;while(DTACK_n!==1'b0 && count<45) begin @(negedge CLK);#1;count=count+1;end
      check(DTACK_n===1'b0,"missing DTACK");
    end
  endtask
  task config_read(input [31:0] a,input [3:0] expected);
    begin begin_cycle(a,1,0,0);ack;check(AD===expected,"AutoConfig nibble");end_cycle;end
  endtask
  task configure(input [31:0] a);
    begin
      config_read('hff000000,4'ha); config_read('hff000100,4'h5);
      config_read('hff000008,4'h4); config_read('hff000108,4'hf);
      begin_cycle('hff000044,0,0,a);ack;end_cycle;check(CFGOUT_n==0,"AutoConfig chain");base=a;
    end
  endtask
  task quiet(input [31:0] a);
    integer i,oldcmd;
    begin
      oldcmd=cmds;begin_cycle(a,1,0,0);
      for(i=0;i<20;i=i+1)begin @(negedge CLK);#1;
        check(SLAVE_n==1 && DTACK_n===1'bz && BUFOE_n && AD===4'bzzzz,"response outside window");
      end
      check(cmds==oldcmd,"unexpected data command");end_cycle;
    end
  endtask
  task transfer(input [31:0] off,input bit rd,input [3:0] mask,input [31:0] value);
    integer prev;
    begin
      prev=cmds;observed='hx;begin_cycle(base+off,rd,mask,value);ack;
      check(cmds==prev+1,"one SDRAM transfer per Zorro cycle");
      if(rd) begin
        check(output_valid && observed===value,"read data at DTACK (CL=2)");
        repeat(4) begin @(negedge CLK);#1;check(output_valid && observed===value,"read hold");end
      end
      end_cycle;
    end
  endtask
  integer i,j,m,ref0;
  reg [31:0] offsets[0:39], values[0:39], v;
  initial begin
    reset_bus;CFGIN_n=1;quiet('hff000000);CFGIN_n=0;SENSEZ3=0;quiet('hff000000);check(!CFGOUT_n,"Z2 daisy chain");
    SENSEZ3=1;quiet('h40000000);configure('h40000000);
    quiet(base-4);quiet(base+'h20000000);quiet('hff000000);
    begin_cycle(base,0,15,0);repeat(12) @(negedge CLK);#1;
    check(DTACK_n!==1'b0 && cmds==0,"write without data strobes");
    end_cycle;
    offsets[0]=0;
    for(i=2;i<=28;i=i+1)offsets[i-1]=32'b1<<i;
    offsets[28]='h03fffffc;offsets[29]='h07fffffc;offsets[30]='h0ffffffc;
    offsets[31]='h13fffffc;offsets[32]='h17fffffc;offsets[33]='h1ffffffc;
    for(i=0;i<34;i=i+1)begin values[i]=32'h9e3779b9*(i+1);transfer(offsets[i],0,0,values[i]);end
    for(i=33;i>=0;i=i-1)transfer(offsets[i],1,4'hf,values[i]);
    v=values[0];
    for(m=0;m<15;m=m+1)begin
      transfer(0,0,m,32'h13579bdf*m);
      for(j=0;j<4;j=j+1)if(!m[j])v[j*8 +:8]=(32'h13579bdf*m)>>(8*j);
      transfer(0,1,0,v);
    end
    check(observed_ranks==15,"rank coverage");
    ref0=refreshes;repeat(1200)@(negedge CLK);check(refreshes>ref0,"periodic refresh");
    reset_bus;configure('h60000000);quiet('h40000000);
    transfer('h1ffffffc,0,0,'h1234abcd);transfer('h1ffffffc,1,0,'h1234abcd);
    reset_bus;begin_cycle('hff00004c,0,0,0);ack;end_cycle;check(!CFGOUT_n,"shutup daisy chain");
    quiet('hff000000);quiet('h60000000);
    $display("PASS 512 MiB: two bases, 34 physical addresses, four ranks, 15 write masks, reset, refresh, shutup");$finish;
  end
endmodule
