; COMMON.INC - small string helpers shared by DESKPOP and SETUP
; Convention (same as the Windows API): preserve SI, DI, BP, DS;
; AX, BX, CX, DX, ES may change unless noted.

        section .text

; itoa: AX = unsigned value, BX = buffer.  Writes decimal + 0.
; Preserves CX, SI, DI.
itoa:
        push cx
        push di
        mov di, bx
        mov cx, 10
        xor bx, bx
.div:   xor dx, dx
        div cx
        push dx
        inc bx
        or ax, ax
        jnz .div
.out:   pop ax
        add al, '0'
        mov [di], al
        inc di
        dec bx
        jnz .out
        mov byte [di], 0
        pop di
        pop cx
        ret

; strcpyn: copy SI -> DI, at most CX-1 chars, always terminated.
; Preserves SI, DI, CX.
strcpyn:
        push si
        push di
        push cx
.l:     dec cx
        jle .z
        mov al, [si]
        or al, al
        jz .z
        mov [di], al
        inc si
        inc di
        jmp .l
.z:     mov byte [di], 0
        pop cx
        pop di
        pop si
        ret

; trim: SI -> SI past leading blanks; trailing blanks cut off in place.
trim:
.lead:  mov al, [si]
        cmp al, ' '
        je .skip
        cmp al, 9
        jne .end
.skip:  inc si
        jmp .lead
.end:   mov bx, si
.f:     cmp byte [bx], 0
        je .back
        inc bx
        jmp .f
.back:  cmp bx, si
        jbe .done
        mov al, [bx-1]
        cmp al, ' '
        je .cut
        cmp al, 9
        jne .done
.cut:   dec bx
        mov byte [bx], 0
        jmp .back
.done:  ret

; split: SI = "Title,cmd" or "Title>Sub".  BX = address of ',' / '>' or 0.
; Preserves SI.
split:
        mov bx, si
.l:     mov al, [bx]
        or al, al
        jz .none
        cmp al, ','
        je .r
        cmp al, '>'
        je .r
        inc bx
        jmp .l
.none:  xor bx, bx
.r:     ret

; skipstr: SI -> just past the next 0 byte
skipstr:
        lodsb
        or al, al
        jnz skipstr
        ret
