GHDL ?= ghdl
STD  := --std=08
ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)
BUILD_DIR := $(ROOT)/build/ghdl

SOURCES := \
	$(ROOT)/src/sine_lut.vhd \
	$(ROOT)/src/nco.vhd \
	$(ROOT)/src/dds.vhd \
	$(ROOT)/src/lerp.vhd

TESTBENCHES := \
	$(ROOT)/tb/convergent_round_tb.vhd \
	$(ROOT)/tb/lerp_tb.vhd \
	$(ROOT)/tb/sine_lut_tb.vhd

.PHONY: all test dds-dataset clean clean-data analyze

all: test

analyze:
	mkdir -p $(BUILD_DIR)
	$(GHDL) -a $(STD) --workdir=$(BUILD_DIR) $(SOURCES)

test: analyze
	cd $(ROOT) && set -e; \
	for source in $(TESTBENCHES); do \
		testbench=$$(basename $$source .vhd); \
		$(GHDL) -a $(STD) --workdir=$(BUILD_DIR) $$source; \
		$(GHDL) -e $(STD) --workdir=$(BUILD_DIR) $$testbench; \
		if [ "$$testbench" = convergent_round_tb ]; then \
			$(GHDL) -r $(STD) --workdir=$(BUILD_DIR) $$testbench --stop-time=1ms; \
		else \
			$(GHDL) -r $(STD) --workdir=$(BUILD_DIR) $$testbench; \
		fi; \
	done

dds-dataset: analyze
	$(GHDL) -a $(STD) --workdir=$(BUILD_DIR) $(ROOT)/tb/dds_dataset_tb.vhd
	$(GHDL) -e $(STD) --workdir=$(BUILD_DIR) dds_dataset_tb
	cd $(ROOT) && $(GHDL) -r $(STD) --workdir=$(BUILD_DIR) dds_dataset_tb

clean:
	rm -rf $(ROOT)/build

clean-data:
	rm -f $(ROOT)/dds_samples.csv
