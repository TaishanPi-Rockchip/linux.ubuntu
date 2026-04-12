package tui

import (
	"io"
	"os"
	"time"

	"golang.org/x/sys/unix"
)

// EscReader wraps stdin with select()-based coalescing for escape sequences.
// After each read(), if the buffer might contain an incomplete escape sequence,
// it polls for more data with a short timeout — exactly like ncurses ESCDELAY.
// This fixes arrow key splitting on ADB TCP and slow serial connections.
type EscReader struct {
	fd      int
	timeout time.Duration
}

// NewEscReader creates an EscReader wrapping the given file.
func NewEscReader(f *os.File, timeout time.Duration) *EscReader {
	return &EscReader{
		fd:      int(f.Fd()),
		timeout: timeout,
	}
}

func (e *EscReader) Read(p []byte) (int, error) {
	// blocking read (same as normal stdin read)
	n, err := unix.Read(e.fd, p)
	if n <= 0 || err != nil {
		if err == nil {
			err = io.EOF
		}
		return n, err
	}

	// coalesce: keep reading while more data arrives within timeout
	for n < len(p) {
		ready, pollErr := fdPoll(e.fd, e.timeout)
		if pollErr != nil || !ready {
			break
		}
		n2, readErr := unix.Read(e.fd, p[n:])
		if n2 <= 0 || readErr != nil {
			break
		}
		n += n2
	}

	return n, nil
}

// fdPoll checks if fd has data ready within timeout using ppoll.
func fdPoll(fd int, timeout time.Duration) (bool, error) {
	fds := []unix.PollFd{
		{Fd: int32(fd), Events: unix.POLLIN},
	}
	ts := unix.NsecToTimespec(timeout.Nanoseconds())
	n, err := unix.Ppoll(fds, &ts, nil)
	if err != nil {
		return false, err
	}
	return n > 0, nil
}

// SetRawMode puts the terminal into raw mode and returns a restore function.
func SetRawMode(fd int) (restore func(), err error) {
	old, err := unix.IoctlGetTermios(fd, unix.TCGETS)
	if err != nil {
		return nil, err
	}

	raw := *old
	// same flags as cfmakeraw()
	raw.Iflag &^= unix.IGNBRK | unix.BRKINT | unix.PARMRK | unix.ISTRIP | unix.INLCR | unix.IGNCR | unix.ICRNL | unix.IXON
	raw.Oflag &^= unix.OPOST
	raw.Lflag &^= unix.ECHO | unix.ECHONL | unix.ICANON | unix.ISIG | unix.IEXTEN
	raw.Cflag &^= unix.CSIZE | unix.PARENB
	raw.Cflag |= unix.CS8
	raw.Cc[unix.VMIN] = 1
	raw.Cc[unix.VTIME] = 0

	if err := unix.IoctlSetTermios(fd, unix.TCSETS, &raw); err != nil {
		return nil, err
	}

	return func() {
		unix.IoctlSetTermios(fd, unix.TCSETS, old)
	}, nil
}
