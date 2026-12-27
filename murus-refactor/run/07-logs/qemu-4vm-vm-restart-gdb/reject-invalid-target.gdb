set pagination off
set confirm off
target remote localhost:1234
break *0x40087fb8
continue
set *(unsigned int*)0x40c9947c = 1
set *(unsigned int*)0x40c99480 = 7
set *(unsigned int*)0x40c99484 = 1
set *(unsigned int*)0x40c99478 = 1
delete breakpoints
detach
quit
