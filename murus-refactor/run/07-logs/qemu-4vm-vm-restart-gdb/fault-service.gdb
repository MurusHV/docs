set pagination off
set confirm off
target remote localhost:1234
break *0x40087fb8
continue
set *(unsigned int*)0x80d0200 = 0x8000
delete breakpoints
detach
quit
