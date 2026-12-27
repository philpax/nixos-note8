/*
 * Restarts the phone into download mode, where heimdall can flash it.
 *
 * BusyBox reboot cannot pass an argument. The kernel's syscon-reboot-mode driver matches the
 * argument against the mode-* properties in the device tree and leaves the value for the bootloader.
 */
#include <linux/reboot.h>
#include <stdio.h>
#include <sys/syscall.h>
#include <unistd.h>

int main(void)
{
	sync();
	syscall(SYS_reboot, LINUX_REBOOT_MAGIC1, LINUX_REBOOT_MAGIC2,
		LINUX_REBOOT_CMD_RESTART2, "download");
	perror("reboot");
	return 1;
}
