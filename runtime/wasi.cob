>>SOURCE FORMAT IS FREE
*> =====================================================================
*> wasi.cob -- the WASI preview1 "operating system", in COBOL.
*>
*> wasi-libc is a real C library (musl underneath). It bottoms out in a
*> handful of imports from the host. Normally the host is a WebAssembly
*> runtime. Here, the host is COBOL. printf() formats a string in C,
*> compiled to COBOL, then calls fd_write, which is this file, which
*> DISPLAYs it. Every byte of "Hello, world" passes through here.
*>
*> Args arrive in CC-ARG, pointers index CC-MEM, the result is an errno
*> in CC-RET (0 = success). Program names are the C names, plus c_.
*> Files and stdin/stdout live in W-FS, at the end; ENOSYS stubs after it.
*> =====================================================================

*> argv and the environment. COBOL can read its arguments (DISPLAY n UPON
*> ARGUMENT-NUMBER positions the cursor, ACCEPT ... FROM ARGUMENT-VALUE
*> reads argv[n]) but cannot list its environment, so environ holds only
*> the variables named in $COBOLC_ENV (space-separated, default: none).
*> Arguments lose trailing spaces; PIC X has no other way to say "shorter".
*> One program, one ENTRY per call, so the walk is written once.
IDENTIFICATION DIVISION.
PROGRAM-ID. W-ARGV.
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
01 WA-MODE    PIC X.
01 WA-WHAT    PIC X.
01 WA-N       USAGE BINARY-LONG SIGNED.
01 WA-I       USAGE BINARY-LONG SIGNED.
01 WA-L       USAGE BINARY-LONG SIGNED.
01 WA-COUNT   USAGE BINARY-LONG SIGNED.
01 WA-BYTES   USAGE BINARY-LONG SIGNED.
01 WA-PV      USAGE BINARY-DOUBLE SIGNED.
01 WA-BUF     USAGE BINARY-DOUBLE SIGNED.
01 WA-TXT     PIC X(8192).
01 WA-NAMES   PIC X(1024).
01 WA-NAME    PIC X(256).
01 WA-VAL     PIC X(7900).
01 WA-PTR     USAGE BINARY-LONG SIGNED.
01 WA-OK      PIC X.
PROCEDURE DIVISION.
    GOBACK.

ENTRY "c___imported_wasi_snapshot_preview1_args_sizes_get".
    MOVE "A" TO WA-WHAT. MOVE "S" TO WA-MODE. PERFORM WALK. GOBACK.
ENTRY "c___imported_wasi_snapshot_preview1_args_get".
    MOVE "A" TO WA-WHAT. MOVE "G" TO WA-MODE. PERFORM WALK. GOBACK.
ENTRY "c___imported_wasi_snapshot_preview1_environ_sizes_get".
    MOVE "E" TO WA-WHAT. MOVE "S" TO WA-MODE. PERFORM WALK. GOBACK.
ENTRY "c___imported_wasi_snapshot_preview1_environ_get".
    MOVE "E" TO WA-WHAT. MOVE "G" TO WA-MODE. PERFORM WALK. GOBACK.

*> sizes: CC-ARG(1) <- count, CC-ARG(2) <- bytes. get: CC-ARG(1) is the
*> pointer array (4-byte wasm32 pointers), CC-ARG(2) the string buffer.
WALK.
    MOVE 0 TO WA-COUNT WA-BYTES
    MOVE CC-ARG(1) TO WA-PV
    MOVE CC-ARG(2) TO WA-BUF
    IF WA-WHAT = "A"
        ACCEPT WA-N FROM ARGUMENT-NUMBER
        PERFORM VARYING WA-I FROM 0 BY 1 UNTIL WA-I > WA-N
            DISPLAY WA-I UPON ARGUMENT-NUMBER
            MOVE SPACES TO WA-TXT
            ACCEPT WA-TXT FROM ARGUMENT-VALUE
            PERFORM PUT-STRING
        END-PERFORM
    ELSE
        MOVE SPACES TO WA-NAMES
        ACCEPT WA-NAMES FROM ENVIRONMENT "COBOLC_ENV"
            ON EXCEPTION MOVE SPACES TO WA-NAMES
        END-ACCEPT
        MOVE 1 TO WA-PTR
        PERFORM UNTIL WA-PTR > 1024
            MOVE SPACES TO WA-NAME
            UNSTRING WA-NAMES DELIMITED BY ALL SPACE INTO WA-NAME
                WITH POINTER WA-PTR
            END-UNSTRING
            IF WA-NAME NOT = SPACES
                MOVE "Y" TO WA-OK
                MOVE SPACES TO WA-VAL
                ACCEPT WA-VAL FROM ENVIRONMENT WA-NAME
                    ON EXCEPTION MOVE "N" TO WA-OK
                END-ACCEPT
                IF WA-OK = "Y"
                    MOVE SPACES TO WA-TXT
                    STRING FUNCTION TRIM(WA-NAME) "=" DELIMITED BY SIZE
                        WA-VAL DELIMITED BY SIZE INTO WA-TXT
                    END-STRING
                    PERFORM PUT-STRING
                END-IF
            END-IF
        END-PERFORM
    END-IF
    IF WA-MODE = "S"
        MOVE WA-COUNT TO T32
        MOVE T32B TO CC-MEM(CC-ARG(1) + 1:4)
        MOVE WA-BYTES TO T32
        MOVE T32B TO CC-MEM(CC-ARG(2) + 1:4)
    END-IF
    MOVE 0 TO CC-RET.

*> WA-TXT (trailing spaces trimmed) as one NUL-terminated string
PUT-STRING.
    IF WA-TXT = SPACES
        MOVE 0 TO WA-L
    ELSE
        COMPUTE WA-L = FUNCTION LENGTH(FUNCTION TRIM(WA-TXT TRAILING))
    END-IF
    IF WA-MODE = "G"
        MOVE WA-BUF TO T32
        MOVE T32B TO CC-MEM(WA-PV + 1:4)
        ADD 4 TO WA-PV
        IF WA-L > 0
            MOVE WA-TXT(1:WA-L) TO CC-MEM(WA-BUF + 1:WA-L)
        END-IF
        MOVE X"00" TO CC-MEM(WA-BUF + WA-L + 1:1)
        COMPUTE WA-BUF = WA-BUF + WA-L + 1
    END-IF
    ADD 1 TO WA-COUNT
    COMPUTE WA-BYTES = WA-BYTES + WA-L + 1.
END PROGRAM W-ARGV.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-RANDOM-GET AS "c___imported_wasi_snapshot_preview1_random_get".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
01 I      USAGE BINARY-DOUBLE SIGNED.
01 B      USAGE BINARY-LONG SIGNED.
01 T8U    USAGE BINARY-CHAR UNSIGNED.
01 T8UB REDEFINES T8U PIC X.
PROCEDURE DIVISION.
    *> random_get(buf, len): stack-protector canaries, mostly
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > CC-ARG(2)
        COMPUTE B = FUNCTION RANDOM * 256
        MOVE B TO T8U
        MOVE T8UB TO CC-MEM(CC-ARG(1) + I:1)
    END-PERFORM
    MOVE 0 TO CC-RET
    GOBACK.
END PROGRAM W-RANDOM-GET.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-CLOCK-TIME-GET AS "c___imported_wasi_snapshot_preview1_clock_time_get".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
01 NOW.
   05 NOW-DATE                PIC 9(8).
   05 NOW-HH                  PIC 99.
   05 NOW-MI                  PIC 99.
   05 NOW-SS                  PIC 99.
   05 NOW-CC                  PIC 99.
   05 NOW-SIGN                PIC X.
   05 NOW-OFF-HH              PIC 99.
   05 NOW-OFF-MI              PIC 99.
01 EPOCH-DAYS                 PIC S9(9) COMP-5.
01 OFFSET-SECS                PIC S9(9) COMP-5.
PROCEDURE DIVISION.
    *> Every clock is the calendar: nanoseconds since 1970-01-01 UTC, to the hundredth of a
    *> second, from CURRENT-DATE and its offset from Greenwich. Programs that keep time in
    *> files (PostgreSQL stamps its WAL and its checkpoints) need a real date.
    MOVE FUNCTION CURRENT-DATE TO NOW
    COMPUTE EPOCH-DAYS = FUNCTION INTEGER-OF-DATE(NOW-DATE)
                       - FUNCTION INTEGER-OF-DATE(19700101)
    COMPUTE OFFSET-SECS = NOW-OFF-HH * 3600 + NOW-OFF-MI * 60
    IF NOW-SIGN = "-"
        COMPUTE OFFSET-SECS = 0 - OFFSET-SECS
    END-IF
    COMPUTE T64 = (EPOCH-DAYS * 86400 + NOW-HH * 3600 + NOW-MI * 60 + NOW-SS
                   - OFFSET-SECS) * 1000000000 + NOW-CC * 10000000
    MOVE T64B TO CC-MEM(CC-ARG(3) + 1:8)
    MOVE 0 TO CC-RET
    GOBACK.
END PROGRAM W-CLOCK-TIME-GET.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-POLL-ONEOFF AS "c___imported_wasi_snapshot_preview1_poll_oneoff".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
PROCEDURE DIVISION.
    MOVE 52 TO CC-RET
    GOBACK.
END PROGRAM W-POLL-ONEOFF.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-SCHED-YIELD AS "c___imported_wasi_snapshot_preview1_sched_yield".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
PROCEDURE DIVISION.
    MOVE 0 TO CC-RET
    GOBACK.
END PROGRAM W-SCHED-YIELD.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-PROC-EXIT AS "c___imported_wasi_snapshot_preview1_proc_exit".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
01 EXIT-CODE USAGE BINARY-LONG SIGNED.
PROCEDURE DIVISION.
    *> close first: a CALL overwrites RETURN-CODE with the callee's
    CALL "cobolc_stdin_close"
    MOVE CC-ARG(1) TO RETURN-CODE EXIT-CODE
>>IF COBOLC-WASM IS DEFINED
    *> In WebAssembly, STOP RUN cancels every program through a pointer with no
    *> prototype, called with one argument; a call's type has to match its target's
    *> there, and a program that takes USING parameters doesn't. So flush what
    *> DISPLAY wrote and leave.
    CALL "fflush" USING BY VALUE 0
    CALL "_Exit" USING BY VALUE EXIT-CODE RETURNING OMITTED
>>END-IF
    STOP RUN
    GOBACK.
END PROGRAM W-PROC-EXIT.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-FD-RENUMBER AS "c___imported_wasi_snapshot_preview1_fd_renumber".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
PROCEDURE DIVISION.
    MOVE 8 TO CC-RET
    GOBACK.
END PROGRAM W-FD-RENUMBER.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-FD-FDSTAT-SET-FLAGS AS "c___imported_wasi_snapshot_preview1_fd_fdstat_set_flags".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
PROCEDURE DIVISION.
    MOVE 0 TO CC-RET
    GOBACK.
END PROGRAM W-FD-FDSTAT-SET-FLAGS.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-CLOCK AS "c_clock".
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
PROCEDURE DIVISION.
    *> clock(): CPU time is not a concept we have. Always the dawn of time.
    MOVE 0 TO CC-RET
    GOBACK.
END PROGRAM W-CLOCK.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-FS AS "cobolc_wasi_fs".
*> ---------------------------------------------------------------------
*> The file system: every WASI call that touches a file descriptor or a
*> path is an ENTRY into this one program, so they share its working
*> storage (the fd table, and stdin) without any EXTERNAL plumbing.
*>
*>   fd 0       stdin: /dev/stdin as one-byte records (byte-exact, pipes ok)
*>   fd 1, 2    stdout, stderr: DISPLAY
*>   fd 3       the preopened directory ".": every relative path. With
*>              COBOLC_ROOT=1 in the environment it is "/" instead, so an
*>              absolute path names a file under the current directory
*>              (PostgreSQL finds its share/ beside its bin/ that way)
*>   fd 4..255  files, via GnuCOBOL's byte-stream routines (CBL_OPEN_FILE,
*>              CBL_READ_FILE, ...), at an offset we track ourselves, and
*>              directories: a path, listed by fd_readdir with the C
*>              library's opendir/readdir (COBOL can make directories and
*>              delete them, but has never been able to list one)
*>
*> Measured facts about the CBL_ routines this relies on:
*>   access 2 (write) creates AND truncates; 3 (read/write) does neither.
*>   Names of ONE character fail ("a"); "./a" works. Paths get "./".
*>   A read crossing end of file returns the partial bytes but no count,
*>   and one wholly past it returns status 10, so reads are clamped to
*>   the size (CBL_READ_FILE flag 128 asks for it).
*> WASI errno: 2 EACCES, 8 EBADF, 20 EEXIST, 28 EINVAL, 29 EIO, 31 EISDIR,
*> 33 EMFILE, 37 ENAMETOOLONG, 44 ENOENT, 54 ENOTDIR, 55 ENOTEMPTY,
*> 58 ENOTSUP, 70 ESPIPE.
*> ---------------------------------------------------------------------
ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT STDIN-F ASSIGN TO DYNAMIC STDIN-PATH
        ORGANIZATION IS SEQUENTIAL
        FILE STATUS IS STDIN-ST.
DATA DIVISION.
FILE SECTION.
FD STDIN-F.
01 STDIN-BYTE PIC X.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
01 STDIN-PATH PIC X(16) VALUE "/dev/stdin".
01 STDIN-ST   PIC XX.
01 STDIN-STATE PIC X VALUE "C".
   88 STDIN-CLOSED VALUE "C".
   88 STDIN-OPEN   VALUE "O".
   88 STDIN-EOF    VALUE "E".
*> the fd table: entry fd + 1
01 FD-TABLE.
   05 WF OCCURS 256.
      10 WF-USED          PIC X VALUE "N".
      10 WF-HND           PIC X(4).
      10 WF-HNDN REDEFINES WF-HND USAGE BINARY-LONG SIGNED.
      10 WF-DIR           PIC X VALUE "N".
      10 WF-PATH          PIC X(1100).
      10 WF-POS           USAGE BINARY-DOUBLE SIGNED.
      10 WF-R             PIC X.
      10 WF-W             PIC X.
      10 WF-APP           PIC X.
01 IX      USAGE BINARY-LONG SIGNED.
01 FDX     USAGE BINARY-LONG SIGNED.
01 ERRNO   USAGE BINARY-LONG SIGNED.
*> CBL_ routine parameters, in their documented shapes
01 C-ACC   PIC X COMP-X.
01 C-DNY   PIC X COMP-X VALUE 0.
01 C-DEV   PIC X COMP-X VALUE 0.
01 C-HND   PIC X(4).
01 C-OFS   PIC X(8) COMP-X.
01 C-CNT   PIC X(4) COMP-X.
01 C-FLG   PIC X COMP-X VALUE 0.
01 C-INFO.
   05 C-SZ    PIC X(8) COMP-X.
   05 FILLER  PIC X(8).
*> paths: (pointer, length) in CC-MEM -> space-terminated text
01 P-PTR   USAGE BINARY-DOUBLE SIGNED.
01 P-LEN   USAGE BINARY-DOUBLE SIGNED.
01 PATH-A  PIC X(1100).
01 INO-PATH PIC X(1100).
01 INO      USAGE BINARY-DOUBLE SIGNED.
01 INO-K    USAGE BINARY-LONG.
01 INO-N    USAGE BINARY-LONG.
01 INO-H2   USAGE BINARY-DOUBLE SIGNED.
01 PATH-B  PIC X(1100).
01 PATH-D  PIC X(1104).
01 EXISTS  PIC X.
01 ISDIR   PIC X.
01 FSZ     USAGE BINARY-DOUBLE SIGNED.
01 NEWPOS  USAGE BINARY-DOUBLE SIGNED.
01 OFL     USAGE BINARY-DOUBLE SIGNED.
01 FDFL    USAGE BINARY-DOUBLE SIGNED.
01 RIGHTS  PIC S9(38) COMP-3.
01 IS-R    PIC X.
01 IS-W    PIC X.
01 I       USAGE BINARY-LONG SIGNED.
01 IOV     USAGE BINARY-DOUBLE SIGNED.
01 BUF     USAGE BINARY-DOUBLE SIGNED.
01 LEN     USAGE BINARY-DOUBLE SIGNED.
01 J       USAGE BINARY-DOUBLE SIGNED.
01 NB      USAGE BINARY-DOUBLE SIGNED.
01 TOTAL   USAGE BINARY-DOUBLE SIGNED.
01 DONE    PIC X.
*> fd_readdir: the C library's DIR, one entry at a time
01 RD-Z    PIC X(1104).
01 RD-DH   USAGE POINTER.
01 RD-DP   USAGE POINTER.
01 RD-N    USAGE BINARY-DOUBLE SIGNED.
01 RD-COOKIE USAGE BINARY-DOUBLE SIGNED.
01 RD-LEN  USAGE BINARY-DOUBLE SIGNED.
01 RD-USED USAGE BINARY-DOUBLE SIGNED.
01 RD-NL   USAGE BINARY-LONG SIGNED.
01 RD-K    USAGE BINARY-LONG SIGNED.
01 RD-ENT  PIC X(300).
01 RD-NAME PIC X(256).
01 SAVE-POS USAGE BINARY-DOUBLE SIGNED.
01 ROOT-ENV PIC X(8).
*> where struct dirent keeps d_name (1-based): glibc on x86-64 and
*> aarch64 put it after d_ino, d_off, d_reclen and d_type; wasi-libc,
*> under the browser builds (cobc -D COBOLC-WASM), after d_ino and d_type
>>IF COBOLC-WASM IS DEFINED
01 DNAME-AT USAGE BINARY-LONG SIGNED VALUE 10.
>>ELSE
01 DNAME-AT USAGE BINARY-LONG SIGNED VALUE 20.
>>END-IF
LINKAGE SECTION.
01 L-DIRENT PIC X(300).
PROCEDURE DIVISION.
FS-MAIN.
    GOBACK.

*> fd_read(fd, iovs, iovs_len, *nread)
E-FD-READ.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_read"
    MOVE 0 TO TOTAL
    MOVE "N" TO DONE
    IF CC-ARG(1) = 0
        PERFORM READ-STDIN
    ELSE
        PERFORM FIND-READ-FD
        IF ERRNO NOT = 0
            MOVE ERRNO TO CC-RET
            GOBACK
        END-IF
        PERFORM READ-IOVS
        IF ERRNO NOT = 0
            MOVE ERRNO TO CC-RET
            GOBACK
        END-IF
    END-IF
    MOVE TOTAL TO T32
    MOVE T32B TO CC-MEM(CC-ARG(4) + 1:4)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_pread(fd, iovs, iovs_len, offset, *nread): a read at an offset that
*> leaves the file position where it was (PostgreSQL reads pages this way)
E-FD-PREAD.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_pread"
    MOVE 0 TO TOTAL
    MOVE "N" TO DONE
    PERFORM FIND-READ-FD
    IF ERRNO = 0 AND CC-ARG(4) < 0
        MOVE 28 TO ERRNO
    END-IF
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    MOVE WF-POS(IX) TO SAVE-POS
    MOVE CC-ARG(4) TO WF-POS(IX)
    PERFORM READ-IOVS
    MOVE SAVE-POS TO WF-POS(IX)
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    MOVE TOTAL TO T32
    MOVE T32B TO CC-MEM(CC-ARG(5) + 1:4)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_pwrite(fd, iovs, iovs_len, offset, *nwritten): and the same for writes
E-FD-PWRITE.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_pwrite"
    MOVE 0 TO TOTAL
    PERFORM FIND-WRITE-FD
    IF ERRNO = 0 AND CC-ARG(4) < 0
        MOVE 28 TO ERRNO
    END-IF
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    MOVE WF-POS(IX) TO SAVE-POS
    MOVE CC-ARG(4) TO WF-POS(IX)
    PERFORM WRITE-IOVS-AT
    MOVE SAVE-POS TO WF-POS(IX)
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    MOVE TOTAL TO T32
    MOVE T32B TO CC-MEM(CC-ARG(5) + 1:4)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_filestat_set_size(fd, size): ftruncate. The handle CBL_OPEN_FILE
*> gives back is the C file descriptor, so the C library can do it.
E-FD-FILESTAT-SET-SIZE.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_filestat_set_size"
    PERFORM FIND-WRITE-FD
    IF ERRNO = 0 AND CC-ARG(2) < 0
        MOVE 28 TO ERRNO
    END-IF
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    MOVE CC-ARG(2) TO NEWPOS
    CALL "ftruncate" USING BY VALUE WF-HNDN(IX) BY VALUE SIZE 8 NEWPOS
    IF RETURN-CODE NOT = 0
        MOVE 29 TO CC-RET
        GOBACK
    END-IF
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_advise: advice, taken under consideration
E-FD-ADVISE.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_advise"
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_readdir(fd, buf, buf_len, cookie, *bufused): entries from number
*> cookie on, each a 24-byte header (d_next, d_ino, d_namlen, d_type) and
*> the name, as many as fit; the last may be cut short, and the C library
*> asks again with a bigger buffer. The directory is listed afresh each
*> time, so the cookie is just how many entries to skip.
E-FD-READDIR.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_readdir"
    PERFORM FIND-FILE-FD
    IF ERRNO = 0 AND WF-DIR(IX) NOT = "Y"
        MOVE 54 TO ERRNO
    END-IF
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    MOVE CC-ARG(2) TO BUF
    MOVE CC-ARG(3) TO RD-LEN
    MOVE CC-ARG(4) TO RD-COOKIE
    MOVE SPACES TO RD-Z
    STRING WF-PATH(IX) DELIMITED BY SPACE X"00" DELIMITED BY SIZE INTO RD-Z
    CALL "opendir" USING BY REFERENCE RD-Z RETURNING RD-DH
    IF RD-DH = NULL
        MOVE 44 TO CC-RET
        GOBACK
    END-IF
    MOVE 0 TO RD-N RD-USED
    MOVE "N" TO DONE
    PERFORM UNTIL DONE = "Y"
        CALL "readdir" USING BY VALUE RD-DH RETURNING RD-DP
        IF RD-DP = NULL
            MOVE "Y" TO DONE
        ELSE
            ADD 1 TO RD-N
            IF RD-N > RD-COOKIE
                PERFORM PUT-DIRENT
                IF RD-USED >= RD-LEN
                    MOVE "Y" TO DONE
                END-IF
            END-IF
        END-IF
    END-PERFORM
    CALL "closedir" USING BY VALUE RD-DH
    MOVE RD-USED TO T32
    MOVE T32B TO CC-MEM(CC-ARG(5) + 1:4)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_write(fd, iovs, iovs_len, *nwritten)
E-FD-WRITE.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_write"
    MOVE 0 TO TOTAL
    EVALUATE CC-ARG(1)
        WHEN 1
        WHEN 2
            PERFORM VARYING I FROM 0 BY 1 UNTIL I >= CC-ARG(3)
                PERFORM GET-IOV
                IF LEN > 0
                    IF CC-ARG(1) = 1
                        DISPLAY CC-MEM(BUF + 1:LEN) WITH NO ADVANCING
                    ELSE
                        DISPLAY CC-MEM(BUF + 1:LEN) UPON SYSERR WITH NO ADVANCING
                    END-IF
                    ADD LEN TO TOTAL
                END-IF
            END-PERFORM
        WHEN OTHER
            PERFORM FIND-WRITE-FD
            IF ERRNO NOT = 0
                MOVE ERRNO TO CC-RET
                GOBACK
            END-IF
            PERFORM VARYING I FROM 0 BY 1 UNTIL I >= CC-ARG(3)
                PERFORM GET-IOV
                IF LEN > 0
                    IF WF-APP(IX) = "Y"
                        PERFORM FILE-SIZE
                        MOVE FSZ TO WF-POS(IX)
                    END-IF
                    PERFORM WRITE-ONE
                    IF ERRNO NOT = 0
                        MOVE ERRNO TO CC-RET
                        GOBACK
                    END-IF
                END-IF
            END-PERFORM
    END-EVALUATE
    MOVE TOTAL TO T32
    MOVE T32B TO CC-MEM(CC-ARG(4) + 1:4)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_seek(fd, offset, whence, *newoffset)
E-FD-SEEK.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_seek"
    IF CC-ARG(1) >= 0 AND CC-ARG(1) <= 3
        MOVE 70 TO CC-RET
        GOBACK
    END-IF
    PERFORM FIND-FILE-FD
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    EVALUATE CC-ARG(3)
        WHEN 0
            MOVE CC-ARG(2) TO NEWPOS
        WHEN 1
            COMPUTE NEWPOS = WF-POS(IX) + CC-ARG(2)
        WHEN 2
            PERFORM FILE-SIZE
            COMPUTE NEWPOS = FSZ + CC-ARG(2)
        WHEN OTHER
            MOVE -1 TO NEWPOS
    END-EVALUATE
    IF NEWPOS < 0
        MOVE 28 TO CC-RET
        GOBACK
    END-IF
    MOVE NEWPOS TO WF-POS(IX) T64
    MOVE T64B TO CC-MEM(CC-ARG(4) + 1:8)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_tell(fd, *offset)
E-FD-TELL.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_tell"
    PERFORM FIND-FILE-FD
    IF ERRNO NOT = 0
        MOVE 70 TO CC-RET
        GOBACK
    END-IF
    MOVE WF-POS(IX) TO T64
    MOVE T64B TO CC-MEM(CC-ARG(2) + 1:8)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_close(fd)
E-FD-CLOSE.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_close"
    IF CC-ARG(1) >= 0 AND CC-ARG(1) <= 3
        MOVE 0 TO CC-RET
        GOBACK
    END-IF
    PERFORM FIND-FILE-FD
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    IF WF-DIR(IX) NOT = "Y"
        CALL "CBL_CLOSE_FILE" USING WF-HND(IX)
    END-IF
    MOVE "N" TO WF-USED(IX) WF-DIR(IX)
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_sync / fd_datasync: CBL_WRITE_FILE writes through; nothing to flush
E-FD-SYNC.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_sync"
    ENTRY "c___imported_wasi_snapshot_preview1_fd_datasync"
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_fdstat_get(fd, *fdstat): u8 filetype, u16 flags, u64 rights x2
E-FD-FDSTAT-GET.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_fdstat_get"
    MOVE CC-ARG(1) TO FDX
    EVALUATE TRUE
        WHEN FDX >= 0 AND FDX <= 2
            *> character devices with no seek/tell rights: a tty.
            *> (So musl line-buffers stdout, like a terminal.)
            MOVE LOW-VALUES TO CC-MEM(CC-ARG(2) + 1:24)
            MOVE 2 TO T8
            MOVE T8B TO CC-MEM(CC-ARG(2) + 1:1)
        WHEN FDX = 3
            MOVE LOW-VALUES TO CC-MEM(CC-ARG(2) + 1:8)
            MOVE ALL X"FF" TO CC-MEM(CC-ARG(2) + 9:16)
            MOVE 3 TO T8
            MOVE T8B TO CC-MEM(CC-ARG(2) + 1:1)
        WHEN OTHER
            PERFORM FIND-FILE-FD
            IF ERRNO NOT = 0
                MOVE ERRNO TO CC-RET
                GOBACK
            END-IF
            MOVE LOW-VALUES TO CC-MEM(CC-ARG(2) + 1:8)
            MOVE ALL X"FF" TO CC-MEM(CC-ARG(2) + 9:16)
            MOVE 4 TO T8
            IF WF-DIR(IX) = "Y"
                MOVE 3 TO T8
            END-IF
            MOVE T8B TO CC-MEM(CC-ARG(2) + 1:1)
            IF WF-APP(IX) = "Y"
                MOVE 1 TO T8
                MOVE T8B TO CC-MEM(CC-ARG(2) + 3:1)
            END-IF
    END-EVALUATE
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_filestat_get(fd, *filestat)
E-FD-FILESTAT-GET.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_filestat_get"
    MOVE CC-ARG(1) TO FDX
    MOVE 0 TO FSZ
    EVALUATE TRUE
        WHEN FDX >= 0 AND FDX <= 2
            MOVE 2 TO T8
        WHEN FDX = 3
            MOVE 3 TO T8
        WHEN OTHER
            PERFORM FIND-FILE-FD
            IF ERRNO NOT = 0
                MOVE ERRNO TO CC-RET
                GOBACK
            END-IF
            IF WF-DIR(IX) = "Y"
                MOVE 3 TO T8
            ELSE
                PERFORM FILE-SIZE
                MOVE 4 TO T8
            END-IF
    END-EVALUATE
    MOVE CC-ARG(2) TO BUF
    IF FDX <= 3
        MOVE SPACES TO INO-PATH
        MOVE FDX TO INO-PATH(1:1)
    ELSE
        MOVE WF-PATH(IX) TO INO-PATH
    END-IF
    PERFORM PUT-FILESTAT
    MOVE 0 TO CC-RET
    GOBACK.

*> fd_prestat_get(fd, *prestat): fd 3 is the directory "."
E-FD-PRESTAT-GET.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_prestat_get"
    IF CC-ARG(1) NOT = 3
        MOVE 8 TO CC-RET
        GOBACK
    END-IF
    MOVE LOW-VALUES TO CC-MEM(CC-ARG(2) + 1:8)
    MOVE 1 TO T32
    MOVE T32B TO CC-MEM(CC-ARG(2) + 5:4)
    MOVE 0 TO CC-RET
    GOBACK.

E-FD-PRESTAT-DIR-NAME.
    ENTRY "c___imported_wasi_snapshot_preview1_fd_prestat_dir_name"
    IF CC-ARG(1) NOT = 3 OR CC-ARG(3) < 1
        MOVE 8 TO CC-RET
        GOBACK
    END-IF
    MOVE "." TO CC-MEM(CC-ARG(2) + 1:1)
    ACCEPT ROOT-ENV FROM ENVIRONMENT "COBOLC_ROOT"
    IF ROOT-ENV = "1"
        MOVE "/" TO CC-MEM(CC-ARG(2) + 1:1)
    END-IF
    MOVE 0 TO CC-RET
    GOBACK.

*> path_open(dirfd, dirflags, path, path_len, oflags, rights_base,
*>           rights_inheriting, fdflags, *fd)
E-PATH-OPEN.
    ENTRY "c___imported_wasi_snapshot_preview1_path_open"
    MOVE CC-ARG(3) TO P-PTR
    MOVE CC-ARG(4) TO P-LEN
    PERFORM GET-PATH
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    MOVE CC-ARG(5) TO OFL
    MOVE CC-ARG(8) TO FDFL
    *> rights are a u64 that may arrive negative; read bits 1 and 6
    COMPUTE RIGHTS = FUNCTION MOD(CC-ARG(6), 18446744073709551616)
    MOVE "N" TO IS-R IS-W
    IF FUNCTION MOD(FUNCTION INTEGER(RIGHTS / 2), 2) = 1
        MOVE "Y" TO IS-R
    END-IF
    IF FUNCTION MOD(FUNCTION INTEGER(RIGHTS / 64), 2) = 1
        MOVE "Y" TO IS-W
    END-IF
    PERFORM STAT-PATH
    IF ISDIR = "N" AND FUNCTION MOD(FUNCTION INTEGER(OFL / 2), 2) = 1
        MOVE 54 TO CC-RET
        GOBACK
    END-IF
    IF ISDIR = "Y" AND IS-W = "Y"
        MOVE 31 TO CC-RET
        GOBACK
    END-IF
    *> the C library turns fopen("") into a path of "." (its *at calls take
    *> no empty names), and an empty name must find nothing: so the current
    *> directory itself opens only as a directory (O_DIRECTORY, as opendir
    *> asks). Lua's package.searchpath tries "" for an empty template.
    IF ISDIR = "Y" AND FDX = 3 AND P-LEN = 1
       AND CC-MEM(P-PTR + 1:1) = "."
       AND FUNCTION MOD(FUNCTION INTEGER(OFL / 2), 2) = 0
        MOVE 31 TO CC-RET
        GOBACK
    END-IF
    *> a free fd, 4..255 (PostgreSQL keeps up to max_files_per_process open)
    MOVE 0 TO IX
    PERFORM VARYING J FROM 5 BY 1 UNTIL J > 256 OR IX > 0
        IF WF-USED(J) NOT = "Y"
            MOVE J TO IX
        END-IF
    END-PERFORM
    IF IX = 0
        MOVE 33 TO CC-RET
        GOBACK
    END-IF
    *> a directory is a path: fd_readdir lists it, and paths under it
    *> start from it (openat)
    IF ISDIR = "Y"
        MOVE "Y" TO WF-USED(IX) WF-DIR(IX)
        MOVE PATH-A TO WF-PATH(IX)
        MOVE 0 TO WF-POS(IX)
        MOVE "N" TO WF-R(IX) WF-W(IX) WF-APP(IX)
        COMPUTE T32 = IX - 1
        MOVE T32B TO CC-MEM(CC-ARG(9) + 1:4)
        MOVE 0 TO CC-RET
        GOBACK
    END-IF
    IF IS-W = "Y"
        MOVE 3 TO C-ACC
    ELSE
        MOVE 1 TO C-ACC
    END-IF
    EVALUATE TRUE
        WHEN EXISTS = "N" AND FUNCTION MOD(OFL, 2) = 0
            MOVE 44 TO CC-RET
            GOBACK
        WHEN EXISTS = "Y" AND FUNCTION MOD(OFL, 2) = 1
             AND FUNCTION MOD(FUNCTION INTEGER(OFL / 4), 2) = 1
            MOVE 20 TO CC-RET
            GOBACK
        WHEN EXISTS = "N"
        WHEN FUNCTION MOD(FUNCTION INTEGER(OFL / 8), 2) = 1
            *> O_CREAT of a new file, or O_TRUNC: create (truncates)
            MOVE 3 TO C-ACC
            CALL "CBL_CREATE_FILE" USING PATH-A C-ACC C-DNY C-DEV C-HND
        WHEN OTHER
            CALL "CBL_OPEN_FILE" USING PATH-A C-ACC C-DNY C-DEV C-HND
    END-EVALUATE
    IF RETURN-CODE NOT = 0
        MOVE 2 TO CC-RET
        GOBACK
    END-IF
    MOVE "Y" TO WF-USED(IX)
    MOVE "N" TO WF-DIR(IX)
    MOVE C-HND TO WF-HND(IX)
    MOVE 0 TO WF-POS(IX)
    MOVE IS-R TO WF-R(IX)
    MOVE IS-W TO WF-W(IX)
    MOVE "N" TO WF-APP(IX)
    IF FUNCTION MOD(FDFL, 2) = 1
        MOVE "Y" TO WF-APP(IX)
    END-IF
    COMPUTE T32 = IX - 1
    MOVE T32B TO CC-MEM(CC-ARG(9) + 1:4)
    MOVE 0 TO CC-RET
    GOBACK.

*> path_filestat_get(dirfd, lookupflags, path, path_len, *filestat)
E-PATH-FILESTAT-GET.
    ENTRY "c___imported_wasi_snapshot_preview1_path_filestat_get"
    MOVE CC-ARG(3) TO P-PTR
    MOVE CC-ARG(4) TO P-LEN
    PERFORM GET-PATH
    IF ERRNO = 0
        PERFORM STAT-PATH
        IF EXISTS = "N"
            MOVE 44 TO ERRNO
        END-IF
    END-IF
    IF ERRNO NOT = 0
        MOVE ERRNO TO CC-RET
        GOBACK
    END-IF
    IF ISDIR = "Y"
        MOVE 3 TO T8
        MOVE 0 TO FSZ
    ELSE
        MOVE 4 TO T8
    END-IF
    MOVE CC-ARG(5) TO BUF
    MOVE PATH-A TO INO-PATH
    PERFORM PUT-FILESTAT
    MOVE 0 TO CC-RET
    GOBACK.

*> path_readlink(dirfd, path, path_len, buf, buf_len, *used): this file system has no
*> links of its own to show (STAT-PATH follows the host's), so a path that is there is
*> "not a link", EINVAL, as the C library's realpath() expects, and one that isn't is ENOENT
E-PATH-READLINK.
    ENTRY "c___imported_wasi_snapshot_preview1_path_readlink"
    MOVE CC-ARG(2) TO P-PTR
    MOVE CC-ARG(3) TO P-LEN
    PERFORM GET-PATH
    IF ERRNO = 0
        PERFORM STAT-PATH
        IF EXISTS = "N"
            MOVE 44 TO ERRNO
        ELSE
            MOVE 28 TO ERRNO
        END-IF
    END-IF
    MOVE ERRNO TO CC-RET
    GOBACK.

*> path_unlink_file(dirfd, path, path_len)
E-PATH-UNLINK-FILE.
    ENTRY "c___imported_wasi_snapshot_preview1_path_unlink_file"
    MOVE CC-ARG(2) TO P-PTR
    MOVE CC-ARG(3) TO P-LEN
    PERFORM GET-PATH
    IF ERRNO = 0
        PERFORM STAT-PATH
        EVALUATE TRUE
            WHEN EXISTS = "N"
                MOVE 44 TO ERRNO
            WHEN ISDIR = "Y"
                MOVE 31 TO ERRNO
            WHEN OTHER
                CALL "CBL_DELETE_FILE" USING PATH-A
                IF RETURN-CODE NOT = 0
                    MOVE 2 TO ERRNO
                END-IF
        END-EVALUATE
    END-IF
    MOVE ERRNO TO CC-RET
    GOBACK.

*> path_create_directory(dirfd, path, path_len)
E-PATH-CREATE-DIRECTORY.
    ENTRY "c___imported_wasi_snapshot_preview1_path_create_directory"
    MOVE CC-ARG(2) TO P-PTR
    MOVE CC-ARG(3) TO P-LEN
    PERFORM GET-PATH
    IF ERRNO = 0
        PERFORM STAT-PATH
        IF EXISTS = "Y"
            MOVE 20 TO ERRNO
        ELSE
            CALL "CBL_CREATE_DIR" USING PATH-A
            IF RETURN-CODE NOT = 0
                MOVE 2 TO ERRNO
            END-IF
        END-IF
    END-IF
    MOVE ERRNO TO CC-RET
    GOBACK.

*> path_remove_directory(dirfd, path, path_len)
E-PATH-REMOVE-DIRECTORY.
    ENTRY "c___imported_wasi_snapshot_preview1_path_remove_directory"
    MOVE CC-ARG(2) TO P-PTR
    MOVE CC-ARG(3) TO P-LEN
    PERFORM GET-PATH
    IF ERRNO = 0
        PERFORM STAT-PATH
        EVALUATE TRUE
            WHEN EXISTS = "N"
                MOVE 44 TO ERRNO
            WHEN ISDIR = "N"
                MOVE 54 TO ERRNO
            WHEN OTHER
                CALL "CBL_DELETE_DIR" USING PATH-A
                IF RETURN-CODE NOT = 0
                    MOVE 55 TO ERRNO
                END-IF
        END-EVALUATE
    END-IF
    MOVE ERRNO TO CC-RET
    GOBACK.

*> path_rename(dirfd, old, old_len, new_dirfd, new, new_len)
E-PATH-RENAME.
    ENTRY "c___imported_wasi_snapshot_preview1_path_rename"
    MOVE CC-ARG(5) TO P-PTR
    MOVE CC-ARG(6) TO P-LEN
    MOVE CC-ARG(4) TO FDX
    PERFORM GET-PATH-AT
    MOVE PATH-A TO PATH-B
    IF ERRNO = 0
        MOVE CC-ARG(2) TO P-PTR
        MOVE CC-ARG(3) TO P-LEN
        PERFORM GET-PATH
    END-IF
    IF ERRNO = 0
        PERFORM STAT-PATH
        IF EXISTS = "N"
            MOVE 44 TO ERRNO
        ELSE
            CALL "CBL_RENAME_FILE" USING PATH-A PATH-B
            IF RETURN-CODE NOT = 0
                MOVE 2 TO ERRNO
            END-IF
        END-IF
    END-IF
    MOVE ERRNO TO CC-RET
    GOBACK.

*> proc_exit calls this, so libcob doesn't warn about an "implicit CLOSE"
*> of stdin when a program exits before reading all of it.
E-STDIN-CLOSE.
    ENTRY "cobolc_stdin_close"
    IF STDIN-OPEN
        CLOSE STDIN-F
        SET STDIN-CLOSED TO TRUE
    END-IF
    GOBACK.

*> ---- helpers -------------------------------------------------------
*> stdin, byte-exact. ACCEPT (and ASSIGN TO KEYBOARD) are line-oriented:
*> they eat newlines, CRs and a final unterminated line. A record-
*> sequential file of ONE-BYTE RECORDS on /dev/stdin hands over every
*> byte as it is, and never seeks, so pipes work too. A read returns after
*> a newline (a short read, as POSIX allows), so an interactive program
*> gets its line without waiting for a full buffer.
READ-STDIN.
    IF STDIN-CLOSED
        OPEN INPUT STDIN-F
        IF STDIN-ST NOT = "00"
            SET STDIN-EOF TO TRUE
        ELSE
            SET STDIN-OPEN TO TRUE
        END-IF
    END-IF
    PERFORM VARYING I FROM 0 BY 1 UNTIL I >= CC-ARG(3) OR DONE = "Y"
        PERFORM GET-IOV
        PERFORM VARYING J FROM 0 BY 1 UNTIL J >= LEN OR DONE = "Y"
            IF NOT STDIN-OPEN
                MOVE "Y" TO DONE
            ELSE
                READ STDIN-F
                    AT END
                        CLOSE STDIN-F
                        SET STDIN-EOF TO TRUE
                        MOVE "Y" TO DONE
                    NOT AT END
                        MOVE STDIN-BYTE TO CC-MEM(BUF + J + 1:1)
                        ADD 1 TO TOTAL
                        IF STDIN-BYTE = X"0A"
                            MOVE "Y" TO DONE
                        END-IF
                END-READ
            END-IF
        END-PERFORM
    END-PERFORM.

*> iovec I of CC-ARG(2) -> BUF, LEN
GET-IOV.
    COMPUTE IOV = CC-ARG(2) + I * 8
    MOVE CC-MEM(IOV + 1:4) TO T32B
    MOVE T32 TO BUF
    MOVE CC-MEM(IOV + 5:4) TO T32B
    MOVE T32 TO LEN.

*> CC-ARG(1) -> IX, or ERRNO 8
FIND-FILE-FD.
    MOVE 0 TO ERRNO
    MOVE CC-ARG(1) TO FDX
    IF FDX < 4 OR FDX > 255
        MOVE 8 TO ERRNO
    ELSE
        COMPUTE IX = FDX + 1
        IF WF-USED(IX) NOT = "Y"
            MOVE 8 TO ERRNO
        END-IF
    END-IF.

*> WF-HND(IX) -> FSZ
FILE-SIZE.
    MOVE 128 TO C-FLG
    MOVE 0 TO C-OFS C-CNT
    CALL "CBL_READ_FILE" USING WF-HND(IX) C-OFS C-CNT C-FLG C-INFO
    MOVE C-OFS TO FSZ
    MOVE 0 TO C-FLG.

*> P-PTR, P-LEN, relative to the directory fd in CC-ARG(1) -> PATH-A
GET-PATH.
    MOVE CC-ARG(1) TO FDX
    PERFORM GET-PATH-AT.

GET-PATH-AT.
    MOVE 0 TO ERRNO
    MOVE SPACES TO PATH-A
    MOVE 0 TO IX
    IF FDX >= 4 AND FDX <= 255
        IF WF-USED(FDX + 1) = "Y" AND WF-DIR(FDX + 1) = "Y"
            COMPUTE IX = FDX + 1
        END-IF
    END-IF
    EVALUATE TRUE
        WHEN IX > 0 AND P-LEN <= 0
            MOVE WF-PATH(IX) TO PATH-A
        WHEN IX > 0 AND P-LEN <= 1024
            *> under a directory fd: its path, "/", the name
            MOVE 1 TO J
            STRING WF-PATH(IX) DELIMITED BY SPACE "/" DELIMITED BY SIZE
                INTO PATH-A WITH POINTER J
            IF J + P-LEN > 1100
                MOVE 37 TO ERRNO
            ELSE
                MOVE CC-MEM(P-PTR + 1:P-LEN) TO PATH-A(J:P-LEN)
            END-IF
        WHEN FDX NOT = 3
            MOVE 8 TO ERRNO
        WHEN P-LEN > 1024
            MOVE 37 TO ERRNO
        WHEN P-LEN <= 0
            MOVE "./." TO PATH-A
        WHEN OTHER
            *> Always "./" + path. libcob's CBL_ file routines fail on any
            *> ONE-character name ("a", "d"): measured, CBL_CHECK_FILE_EXIST
            *> says 35 for an existing "a" and 0 for "./a". The prefix means
            *> the same file and dodges it.
            MOVE "./" TO PATH-A(1:2)
            MOVE CC-MEM(P-PTR + 1:P-LEN) TO PATH-A(3:P-LEN)
    END-EVALUATE.

*> FIND-FILE-FD for reading: a directory is EISDIR, write-only EBADF
FIND-READ-FD.
    PERFORM FIND-FILE-FD
    IF ERRNO = 0 AND WF-DIR(IX) = "Y"
        MOVE 31 TO ERRNO
    END-IF
    IF ERRNO = 0 AND WF-R(IX) NOT = "Y"
        MOVE 8 TO ERRNO
    END-IF.

FIND-WRITE-FD.
    PERFORM FIND-FILE-FD
    IF ERRNO = 0 AND WF-DIR(IX) = "Y"
        MOVE 31 TO ERRNO
    END-IF
    IF ERRNO = 0 AND WF-W(IX) NOT = "Y"
        MOVE 8 TO ERRNO
    END-IF.

*> the iovecs of CC-ARG(2), CC-ARG(3) from WF-POS(IX) on: TOTAL bytes read,
*> stopping short at end of file (ERRNO 29 if the read fails)
READ-IOVS.
    MOVE 0 TO ERRNO
    PERFORM FILE-SIZE
    PERFORM VARYING I FROM 0 BY 1 UNTIL I >= CC-ARG(3) OR DONE = "Y"
        PERFORM GET-IOV
        COMPUTE NB = FSZ - WF-POS(IX)
        IF NB > LEN
            MOVE LEN TO NB
        END-IF
        IF NB > 0
            MOVE WF-POS(IX) TO C-OFS
            MOVE NB TO C-CNT
            MOVE 0 TO C-FLG
            CALL "CBL_READ_FILE" USING WF-HND(IX) C-OFS C-CNT C-FLG
                 CC-MEM(BUF + 1:NB)
            IF RETURN-CODE NOT = 0 AND RETURN-CODE NOT = 10
                MOVE 29 TO ERRNO
                EXIT PERFORM
            END-IF
            ADD NB TO WF-POS(IX) TOTAL
        END-IF
        IF NB < LEN
            MOVE "Y" TO DONE
        END-IF
    END-PERFORM.

*> the iovecs at WF-POS(IX), for pwrite (never appends)
WRITE-IOVS-AT.
    MOVE 0 TO ERRNO
    PERFORM VARYING I FROM 0 BY 1 UNTIL I >= CC-ARG(3) OR ERRNO NOT = 0
        PERFORM GET-IOV
        IF LEN > 0
            PERFORM WRITE-ONE
        END-IF
    END-PERFORM.

*> CC-MEM(BUF + 1:LEN) at WF-POS(IX); a write past the end leaves zeros
*> between, as a POSIX file would
WRITE-ONE.
    MOVE 0 TO ERRNO
    MOVE WF-POS(IX) TO C-OFS
    MOVE LEN TO C-CNT
    MOVE 0 TO C-FLG
    CALL "CBL_WRITE_FILE" USING WF-HND(IX) C-OFS C-CNT C-FLG
         CC-MEM(BUF + 1:LEN)
    IF RETURN-CODE NOT = 0
        MOVE 29 TO ERRNO
    ELSE
        ADD LEN TO WF-POS(IX) TOTAL
    END-IF.

*> the readdir entry at RD-DP, number RD-N, into CC-MEM at BUF + RD-USED:
*> as much of its header and name as RD-LEN leaves room for
PUT-DIRENT.
    SET ADDRESS OF L-DIRENT TO RD-DP
    MOVE 0 TO RD-NL
    INSPECT L-DIRENT(DNAME-AT:256) TALLYING RD-NL FOR CHARACTERS BEFORE INITIAL X"00"
    MOVE SPACES TO RD-NAME
    IF RD-NL > 0
        MOVE L-DIRENT(DNAME-AT:RD-NL) TO RD-NAME(1:RD-NL)
    END-IF
    MOVE LOW-VALUES TO RD-ENT(1:24)
    MOVE RD-N TO T64
    MOVE T64B TO RD-ENT(1:8)
    MOVE T64B TO RD-ENT(9:8)
    MOVE RD-NL TO T32
    MOVE T32B TO RD-ENT(17:4)
    *> the type: "." and ".." are directories; anything else, ask
    IF RD-NAME = "." OR RD-NAME = ".."
        MOVE 3 TO T8
    ELSE
        MOVE SPACES TO PATH-A
        STRING WF-PATH(IX) DELIMITED BY SPACE "/" DELIMITED BY SIZE
               RD-NAME(1:RD-NL) DELIMITED BY SIZE INTO PATH-A
        PERFORM STAT-PATH
        MOVE 4 TO T8
        IF ISDIR = "Y"
            MOVE 3 TO T8
        END-IF
    END-IF
    MOVE T8B TO RD-ENT(21:1)
    IF RD-NL > 0
        MOVE RD-NAME(1:RD-NL) TO RD-ENT(25:RD-NL)
    END-IF
    COMPUTE RD-K = 24 + RD-NL
    IF RD-K > RD-LEN - RD-USED
        COMPUTE RD-K = RD-LEN - RD-USED
    END-IF
    IF RD-K > 0
        MOVE RD-ENT(1:RD-K) TO CC-MEM(BUF + RD-USED + 1:RD-K)
        ADD RD-K TO RD-USED
    END-IF.

*> PATH-A -> EXISTS, ISDIR, FSZ. "x/." exists only if x is a directory.
STAT-PATH.
    MOVE "N" TO EXISTS ISDIR
    MOVE 0 TO FSZ
    CALL "CBL_CHECK_FILE_EXIST" USING PATH-A C-INFO
    IF RETURN-CODE = 0
        MOVE "Y" TO EXISTS
        MOVE C-SZ TO FSZ
        MOVE SPACES TO PATH-D
        STRING PATH-A DELIMITED BY SPACE "/." DELIMITED BY SIZE INTO PATH-D
        CALL "CBL_CHECK_FILE_EXIST" USING PATH-D C-INFO
        IF RETURN-CODE = 0
            MOVE "Y" TO ISDIR
        END-IF
    END-IF.

*> a 64-byte filestat at BUF: filetype (T8) at 16, nlink 1, size FSZ
PUT-FILESTAT.
    MOVE LOW-VALUES TO CC-MEM(BUF + 1:64)
    PERFORM INO-OF
    MOVE INO TO T64
    MOVE T64B TO CC-MEM(BUF + 9:8)
    MOVE T8B TO CC-MEM(BUF + 17:1)
    MOVE 1 TO T64
    MOVE T64B TO CC-MEM(BUF + 25:8)
    MOVE FSZ TO T64
    MOVE T64B TO CC-MEM(BUF + 33:8).

*> an inode number for INO-PATH: a hash of the path. Two names for one file get two numbers,
*> but two files never share one, which is what a program that compares them needs
*> (PostgreSQL loads a library once per inode).
INO-OF.
    MOVE 7 TO INO INO-H2
    MOVE FUNCTION LENGTH(FUNCTION TRIM(INO-PATH TRAILING)) TO INO-N
    PERFORM VARYING INO-K FROM 1 BY 1 UNTIL INO-K > INO-N
        IF INO-PATH(INO-K:1) = LOW-VALUE
            EXIT PERFORM
        END-IF
        COMPUTE INO = FUNCTION MOD(INO * 31 + FUNCTION ORD(INO-PATH(INO-K:1)), 1000000007)
        COMPUTE INO-H2 = FUNCTION MOD(INO-H2 * 131 + FUNCTION ORD(INO-PATH(INO-K:1)), 998244353)
    END-PERFORM
    COMPUTE INO = INO * 4294967296 + INO-H2 + 1.
END PROGRAM W-FS.

IDENTIFICATION DIVISION.
PROGRAM-ID. W-ENOSYS AS "cobolc_wasi_enosys".
*> The rest of WASI preview1: present, so linking never fails, and honest
*> about it. 52 = ENOSYS.
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY "cobolc-abi.cpy".
PROCEDURE DIVISION.
ENOSYS-MAIN.
    ENTRY "c___imported_wasi_snapshot_preview1_clock_res_get"
    ENTRY "c___imported_wasi_snapshot_preview1_fd_allocate"
    ENTRY "c___imported_wasi_snapshot_preview1_fd_fdstat_set_rights"
    ENTRY "c___imported_wasi_snapshot_preview1_fd_filestat_set_times"
    ENTRY "c___imported_wasi_snapshot_preview1_path_filestat_set_times"
    ENTRY "c___imported_wasi_snapshot_preview1_path_link"
    ENTRY "c___imported_wasi_snapshot_preview1_path_symlink"
    ENTRY "c___imported_wasi_snapshot_preview1_proc_raise"
    ENTRY "c___imported_wasi_snapshot_preview1_sock_accept"
    ENTRY "c___imported_wasi_snapshot_preview1_sock_recv"
    ENTRY "c___imported_wasi_snapshot_preview1_sock_send"
    ENTRY "c___imported_wasi_snapshot_preview1_sock_shutdown"
    MOVE 52 TO CC-RET
    GOBACK.
END PROGRAM W-ENOSYS.
