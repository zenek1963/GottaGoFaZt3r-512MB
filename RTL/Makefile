# ISE 14.7 CPLD flow. Output stays in build/.
PROJECT := Z3RAM512
PART := xc95144xl-10-tq100
BUILD := build
SOURCES := top.v autoconfig.v sdram.v globalparams.vh
.PHONY: all fit timing sim

all: $(BUILD)/$(PROJECT).jed
fit: $(BUILD)/$(PROJECT).vm6
timing: $(BUILD)/$(PROJECT).tim

$(BUILD):
	mkdir -p "$@"

$(BUILD)/$(PROJECT).ngc: $(SOURCES) template.xst | $(BUILD)
	cp $(SOURCES) "$(BUILD)/"
	printf 'verilog work %s\n' top.v autoconfig.v sdram.v > "$(BUILD)/$(PROJECT).prj"
	sed -e 's/IFN/$(PROJECT).prj/' -e 's/OFN/$(PROJECT).ngc/' template.xst > "$(BUILD)/run.xst"
	cd "$(BUILD)" && xst -ifn run.xst -ofn xst.log
	test -s "$@"

$(BUILD)/$(PROJECT).ngd: $(BUILD)/$(PROJECT).ngc GottaGoFaZt3r.ucf
	cd "$(BUILD)" && ngdbuild -p $(PART) -uc ../GottaGoFaZt3r.ucf $(PROJECT).ngc $(PROJECT).ngd

$(BUILD)/$(PROJECT).vm6: $(BUILD)/$(PROJECT).ngd
	cd "$(BUILD)" && cpldfit -p $(PART) -loc on -slew slow -init low -terminate keeper -unused float -power std -optimize speed -keepio $(PROJECT).ngd
	test -s "$@"

$(BUILD)/$(PROJECT).jed: $(BUILD)/$(PROJECT).vm6
	cd "$(BUILD)" && hprep6 -i $(PROJECT).vm6
	test -s "$@"

$(BUILD)/$(PROJECT).tim: $(BUILD)/$(PROJECT).vm6
	cd "$(BUILD)" && taengine -l $(PROJECT).tim -f $(PROJECT)
	test -s "$@"

sim: | $(BUILD)
	iverilog -g2012 -I . -s zorro512_tb -o $(BUILD)/zorro512.vvp top.v autoconfig.v sdram.v ../Testy/zorro512_tb.sv
	vvp $(BUILD)/zorro512.vvp
