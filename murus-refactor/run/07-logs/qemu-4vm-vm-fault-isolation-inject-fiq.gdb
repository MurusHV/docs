set pagination off
set confirm off
target remote localhost:1234
break *0x400871b4
continue
set *(unsigned int*)0x80b0200 = 0x8000
delete breakpoints
detach
quit
