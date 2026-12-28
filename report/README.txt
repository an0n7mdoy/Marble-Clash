This game requires two Nexys A7 FPGA boards and a custom map configuration PCB.

Setting up the game:

1. Connect the boards together via an Ethernet cable.
2. Connect each board to a separate monitor via a VGA cable.
2. On any ONE of the boards, flip the rightmost switch (SW0) to the enabled (upper) position. Leave the same switch on the other board in the disabled (lower) position.
3. Turn the boards on, load them with the bitstream files. (which bitstream goes to which board is not important, they are the same bitstream)
4. Enjoy the game.

Using the external map configuration board:

Do NOT plug the PCB pins directly into the FPGA sockets. Please use the provided connector cable.

1. Connect the blue (male) end of the connector cable in the JD socket of any of the two FPGAs, with the arrow facing upward.
2. Connect the red (female) end of the connector cable to the PCB pins (located at the upper right corner) in the following manner:

top down view of the pcb pins, when they are at the top right corner:
[X][X][X][ ][ ][ ] | [X] -- the pin is connected           
[X][X][X][X][ ][ ] | [ ] -- the pin is unconnected and visible


