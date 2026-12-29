
# UART-FIFO: RTL Design and RTL-to-GDSII Implementation Using OpenLane 2

## Project Overview

This project focuses on the design, simulation, and physical implementation of an enhanced UART (Universal Asynchronous Receiver-Transmitter) communication system incorporating independent synchronous FIFO buffers at both the transmitter and receiver ends.

The primary objective was to improve UART data handling by introducing dedicated buffering mechanisms, allowing data to be queued and processed independently of the serial transmission and reception operations.

The complete design was implemented using Verilog HDL and taken through the RTL-to-GDSII physical design flow using OpenLane 2 and the SkyWater SKY130A PDK.

## Design Architecture

The UART-FIFO architecture consists of the following major functional blocks:

- **UART Transmitter (`uart_tx.v`):** Implements serial data transmission using a shift-register-based architecture.
- **UART Receiver (`uart_rx.v`):** Implements serial data reception using a finite state machine (FSM), including input synchronization.
- **Baud Rate Generator (`baud_gen.v`):** Generates the baud-rate timing required for UART communication using a parameterized clock divider.
- **Synchronous FIFO (`sync_fifo.v`):** Implements circular-buffer-based data storage using binary read and write pointers.
- **UART Top Module (`uart_top.v`):** Integrates the transmitter, receiver, and their respective FIFO buffers.

### FIFO Implementation

Two independent FIFO buffers were incorporated into the architecture:

| Parameter | TX FIFO | RX FIFO |
|---|---|---|
| Data width | 8 bits | 10 bits |
| Depth | 16 entries | 16 entries |
| Architecture | Synchronous FIFO | Synchronous FIFO |
| Pointer mechanism | Circular binary pointers | Circular binary pointers |

The TX FIFO stores parallel data before it is serialized by the UART transmitter, while the RX FIFO buffers received data before it is retrieved by the receiving interface.

The FIFO implementation uses circular binary pointers and a First-Word Fall-Through (FWFT) read interface. Memory contents are not reset, avoiding unnecessary reset logic on the storage array.

## RTL Verification and Simulation

The RTL design was verified through simulation to evaluate the functionality of the UART communication blocks and FIFO buffering mechanisms.

The verification process focused on:

- UART serial transmission and reception.
- Baud-rate generation and timing behaviour.
- FIFO read and write operations.
- Independent TX and RX buffering.
- Data integrity across the buffering and serial communication paths.

## RTL-to-GDSII Implementation Flow

The complete design was implemented using OpenLane 2 targeting the SkyWater SKY130A technology.

The following stages were performed:

1. **RTL Elaboration:** Processed and elaborated the Verilog modules to establish the complete design hierarchy.
2. **Logic Synthesis:** Used Yosys for RTL synthesis, logic optimization, and mapping to SKY130A standard cells.
3. **Floorplanning:** Defined the core area, utilization constraints, and physical design parameters.
4. **Placement:** Performed standard-cell placement within the designated core area.
5. **Clock Tree Synthesis (CTS):** Constructed the clock distribution network.
6. **Global and Detailed Routing:** Established physical interconnections between the mapped standard cells.
7. **Physical Verification:** Evaluated the generated layout using the available physical verification tools.
8. **GDSII Generation:** Generated the final physical layout database.

   <img width="1854" height="933" alt="Screenshot from 2026-11-03 23-38-11" src="https://github.com/user-attachments/assets/d1ef583c-ab6d-496a-b8ea-fa0cb968e9b8" />


## Baseline vs FIFO-Enhanced Architecture

A baseline UART implementation was compared against the enhanced UART-FIFO architecture to understand the hardware overhead introduced by additional buffering.

The comparison highlighted the increase in standard-cell instance count and physical area resulting from the inclusion of dedicated TX and RX FIFO storage.

This provided practical insight into the trade-off between improved data buffering capabilities and the additional silicon area required for hardware implementation.

<img width="1854" height="933" alt="Screenshot from 2026-11-03 23-44-57" src="https://github.com/user-attachments/assets/ade7aa42-587a-4987-8da4-f546281aa360" />


## Tools and Technologies

- **HDL:** Verilog
- **RTL Simulation:** Icarus Verilog
- **Waveform Analysis:** GTKWave
- **RTL Synthesis:** Yosys
- **RTL-to-GDSII Flow:** OpenLane 2
- **Physical Design:** OpenROAD
- **Layout and Verification:** Magic, Netgen
- **Technology:** SkyWater SKY130A
- **Standard Cell Library:** sky130_fd_sc_hd
- **Operating Environment:** Ubuntu Linux

## Key Learning Outcomes

- Designed and integrated a UART communication architecture with independent TX and RX FIFO buffers.
- Developed a parameterized synchronous FIFO using circular binary pointers.
- Explored First-Word Fall-Through (FWFT) FIFO behaviour.
- Understood the interaction between serial communication and parallel data buffering.
- Gained practical experience in RTL simulation and waveform-based debugging.
- Executed the complete RTL-to-GDSII implementation flow using OpenLane 2.
- Compared baseline and FIFO-enhanced implementations to understand area overhead and hardware trade-offs.

## Final Output

The project successfully progressed through the RTL-to-GDSII implementation flow, producing a physical layout for the FIFO-enhanced UART architecture.

The project also includes a baseline-versus-FIFO implementation comparison to demonstrate the physical design implications of incorporating dedicated data buffers into a UART system.

<img width="1491" height="365" alt="Screenshot from 2026-11-03 23-59-59" src="https://github.com/user-attachments/assets/5b9aab48-73e7-4707-bd9b-19122e43d21e" />



<img width="1854" height="933" alt="Screenshot from 2026-11-03 23-48-55" src="https://github.com/user-attachments/assets/cdb8d396-99a4-4369-88b1-705d11e5dea7" />

