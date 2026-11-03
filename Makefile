# UART + FIFO + error detection : RTL-to-GDSII project
RTL := rtl/baud_gen.v rtl/sync_fifo.v rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v
IVF := -g2012 -Wall -Wno-timescale

.PHONY: all regress lint sim_fifo sim_n sim_e sim_o sim_real synth ol_prep wave clean
all: regress

# one command for everything that must be green before touching OpenLane
regress: lint sim_fifo sim_n sim_e sim_o

# Verilator lint on the synthesizable RTL only, for all three parity configs
lint:
	verilator --lint-only -Wall --top-module uart_top -GPARITY=0 $(RTL)
	verilator --lint-only -Wall --top-module uart_top -GPARITY=1 $(RTL)
	verilator --lint-only -Wall --top-module uart_top -GPARITY=2 $(RTL)
	@echo "LINT CLEAN"

sim_fifo: build/fifo.vvp
	vvp build/fifo.vvp | grep -E "checks|FIFO TEST|FAIL"
build/fifo.vvp: rtl/sync_fifo.v tb/tb_sync_fifo.v
	@mkdir -p build
	iverilog $(IVF) -o $@ rtl/sync_fifo.v tb/tb_sync_fifo.v

sim_n: ; $(MAKE) --no-print-directory run_sys P=0
sim_e: ; $(MAKE) --no-print-directory run_sys P=1
sim_o: ; $(MAKE) --no-print-directory run_sys P=2
run_sys:
	@mkdir -p build
	iverilog $(IVF) -P tb_uart_top.PARITY=$(P) -o build/sys$(P).vvp $(RTL) tb/tb_uart_top.v
	vvp build/sys$(P).vvp | grep -E "CONFIG|TEST |FAIL"

# real 50 MHz / 9600 baud timing, loopback only (a few seconds)
sim_real:
	@mkdir -p build
	iverilog $(IVF) -P tb_uart_top.CLK_FREQ=50000000 -P tb_uart_top.NUM_LOOP=3 \
	  -P tb_uart_top.RUN_ALL=0 -P tb_uart_top.PARITY=1 -o build/real.vvp $(RTL) tb/tb_uart_top.v
	vvp build/real.vvp | grep -E "CONFIG|TEST |FAIL"

# quick Yosys sanity check (latches, unresolved modules, cell count)
synth:
	@mkdir -p build
	yosys -q -l build/yosys.log -p "read_verilog $(RTL); hierarchy -check -top uart_top; synth -flatten -top uart_top; check -assert; stat"
	@grep -E "Number of cells|DLATCH" build/yosys.log | tail -3

# copy RTL into the OpenLane design folders
ol_prep:
	mkdir -p openlane/uart_top/src openlane/uart_baseline/src
	cp $(RTL) openlane/uart_top/src/
	cp legacy/baud_rate_generator.v legacy/uart_tx.v legacy/uart_rx.v legacy/uart_top.v openlane/uart_baseline/src/
	@echo "OpenLane design folders ready: openlane/uart_top  openlane/uart_baseline"

wave:
	gtkwave build/uart.vcd &

clean:
	rm -rf build
