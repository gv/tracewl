#!/usr/sbin/dtrace -C -F -s

BEGIN {
	printf("Tracing AirPortBrcmNIC...\n");
#if LIMIT
	numPackets = LIMIT;
#endif
}

fbt:com.apple.driver.AirPort.BrcmNIC:wlc_sendpkt:entry {
	/* First 16 bytes = 0 */
	this->data = *((int64_t*)(arg1+16));
	this->len =  *((uint16_t*)(arg1+24));
	printf("size=%x", this->len);

	/* 6 bytes destination MAC, then 6 bytes source MAC, then... */
	tracemem(this->data, 80);
#if TCALLS
	self->inside = 1;
#endif
#if LIMIT
	if (--numPackets <= 0)
		exit(0);
#endif
}

fbt:com.apple.driver.AirPort.BrcmNIC:osl_dma_map:entry /1 == arg3/ {
	printf("direction=%d size=%x", arg3, arg2);
	tracemem(arg1, 200);
}

#if TCALLS
fbt:com.apple.driver.AirPort.BrcmNIC:wlc_sendpkt:return {
	self->inside = 0;
}

fbt:com.apple.driver.AirPort.BrcmNIC::entry,fbt:com.apple.driver.AirPort.BrcmNIC::return /self->inside/ {}
#else
/* Fix level for -F */
fbt:com.apple.driver.AirPort.BrcmNIC:wlc_sendpkt:return,
	fbt:com.apple.driver.AirPort.BrcmNIC:osl_dma_map:return /1 == arg3/ {}
#endif
