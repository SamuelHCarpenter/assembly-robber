.386
.model flat,stdcall
.stack 4096
ExitProcess proto,dwExitCode:dword
includelib C:\Irvine\Irvine32.lib
INCLUDE C:\Irvine\Irvine32.inc

;--------------------------------------------------
;ASMRobber
;By Samuel Carpenter
;
;Left Arrow to move left
;Right Arrow to move right
;Spacebar to jump
;"F" key to plant bomb
;
;Collect all 9 coins to win!
;------------------------------------------------------
DrawChar PROTO,
	inChar:BYTE

DrawMap PROTO,
	inputString:PTR BYTE

FindCharAt PROTO,
	row:WORD,
	col:WORD

ExplodeCharAt PROTO,
	row:WORD,
	col:WORD

KillZoneAt PROTO,
	position:COORD

MAPNUMCHARS = 17952

.data
	consoleOutHandle DWORD ?
	buffSize COORD <271, 66>
	winSize SMALL_RECT <0, 0, 26, 132>

	; keyState is updated every tick. Each bit represents the current state of a key (0 = unpressed, 1 = pressed)
	; Bit 7: Move Left (Left Arrow), Bit 6: Move Right (Right Arrow), Bit 5: Jump (Space), Bit 4: Plant Bomb (F)
	keyState BYTE 0
	delayTime WORD 50									;delay time between frames
	mapFileName BYTE "map.txt",0						;name and/or location of map file to load
	fileHandle DWORD ?									;file handle
	mapString BYTE MAPNUMCHARS DUP(0),0					;empty map string which will hold the loaded file characters
	cursorPos COORD <0,0>								;generic cursor variable for various operations
	winMsg BYTE "You Win!",0
	loseMsg BYTE "You Died!",0
	contMsg BYTE "Press any key to continue.",0			
	allCoinsCollected BYTE 0							;indicates whether or not the player has collected all coins

	;Player Data
	playerPos COORD <18,14>								;current player position
	jumpCounter BYTE 0									;indicates whether or not the player is jumping and for how long
	onGround BYTE 1										;indicates whether the player is above a "solid" char
	playerRVel BYTE 0									;indicates whether the player is doing a longjump to the right
	playerLVel BYTE 0									;indicates whether the player is doing a longjump to the left
	isAlive BYTE 1										;indicates whether the player has died

	;Bomb Data
	bombPos COORD <0,0>									;indicates the location of the player's bomb
	bombCounter BYTE 0									;indicates whether a bomb is currently planted and the stage of its sequence

	;Coin Data
	initCoins WORD 38,17,106,5,192,9,162,23,208,38,7,57,35,57,55,57,75,57,0,0	;initial value of coins array saved to repopulate on game restart
	coins WORD 20 DUP(0)								;each pair of WORDs represents an XY coordinate. 0,0 if coin no longer exists
	
.code
main PROC
MStart:
	call Initialize					;initialize game variables and draw the map from file
MLoop:
	call frameDelay					;frame delay
	call UpdateKeys					;update user input
	call UpdateCoins				;update coins
	call UpdateBomb					;update player bomb
	call UpdatePlayer				;update player

	cmp allCoinsCollected,1			;if player has collected all coins, game win
	jne M1
	call GameWin
	jmp MStart
M1:
	cmp isAlive,1					;if player dies (from own bomb), game lose
	je MLoop
	call GameLose
	jmp MStart						;restart game
	invoke ExitProcess,0
main endp

UpdateKeys PROC USES eax
	mov keyState,00000000b
UKLoop:
	call ReadKey
	jz UKEnd
	call UpdateKeyState
	jmp UKLoop
UKEnd:
	ret
UpdateKeys endp

UpdateKeyState PROC
	cmp ah,4Bh	;Is the key pressed Left Arrow?
	jne UKS1
	or keyState,10000000b	;Yes. Update state and unpress Right Arrow
	and keyState,10111111b
UKS1:
	cmp ah,4Dh	;Is the key pressed Right Arrow?
	jne UKS2
	or keyState,01000000b	;Yes. Update state and unpress Left Arrow
	and keyState,01111111b
	jmp UKSEnd
UKS2:
	cmp al,' '	;Is the key pressed Space?
	jne UKS3
	or keyState,00100000b	;Yes. Update state
	jmp UKSEnd
UKS3:
	cmp al,'f'	;Is the key pressed f?
	jne UKS4
	or keyState,00010000b	;Yes. Update state
	jmp UKSEnd
UKS4:
	cmp al,'g'	;Is the key pressed g?
	jne UKSEnd
	or keyState,00001000b	;Yes. Update state
	jmp UKSEnd
UKSEnd:
	ret
UpdateKeyState endp

DrawChar PROC USES eax,
	inChar:BYTE
	;this function colors and draws a character based on its input.  Used to relate specific characters to specific colors.
	
	mov eax,0
	cmp inChar,' '
	jne DC1
	mov al,0B0h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC1:
	cmp inChar,176
	jne DC2
	mov al,0FFh
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC2:
	cmp inChar,178
	jne DC3
	mov al,020h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC3:
	cmp inChar,180
	je DC3a
	cmp inChar,195
	je DC3a
	cmp inChar,197
	je DC3a
	cmp inChar,191
	je DC3a
	cmp inChar,192
	je DC3a
	cmp inChar,217
	je DC3a
	cmp inChar,218
	je DC3a
	cmp inChar,196
	je DC3a
	cmp inChar,179
	je DC3a
	cmp inChar,186
	je DC3a
	jmp DC4
DC3a:
	mov al,070h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC4:
	cmp inChar,188
	je DC4a
	cmp inChar,200
	je DC4a
	cmp inChar,205
	je DC4a
	jmp DC5
DC4a:
	mov al,0B0h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC5:
	cmp inChar,88
	je DC5a
	jmp DC6
DC5a:
	mov al,0ECh
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC6:
	cmp inChar,162
	je DC6a
	jmp DC7
DC6a:
	INVOKE FindCharAt, bombPos.X, bombPos.Y
	cmp al,32
	jne DC6b
	mov al,0B0h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC6b:
	mov al,080h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC7:
	cmp inChar,233
	jne DC8
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	cmp al,32
	je DC7a
	mov al,08Eh
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC7a:
	mov al,0BEh
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC8:
	cmp inChar,219
	jne DC9
	mov al,000h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
	jmp DCEnd
DC9:
	mov al,007h
	call SetTextColor
	mov eax,0
	mov al,inChar
	call WriteChar
DCEnd:
	mov al,00Eh
	call SetTextColor
	ret
DrawChar endp

DrawMap PROC USES esi ecx,
	inputString:PTR BYTE		;map array
	mov esi,inputString
	mov ecx,MAPNUMCHARS			;call DrawChar on each character in array to draw map with color
DMLoop:
	INVOKE DrawChar, [esi]
	inc esi
	Loop DMLoop
	ret
DrawMap endp

frameDelay PROC USES eax
	mov eax,0
	mov ax,delayTime
	call delay
	ret
frameDelay endp

UpdatePlayer PROC USES eax edx
	
	cmp isAlive,1					;if player is dead, zero out cursor and do nothing
	je UPAlive
	mov cursorPos.X,0
	mov cursorPos.Y,0
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	ret
UPAlive:
	INVOKE SetConsoleCursorPosition, consoleOutHandle, playerPos	;automatically draw over last player rendering
	INVOKE FindCharAt, playerPos.X, playerPos.Y
	INVOKE DrawChar, al

	mov onGround,0					;find out if player is on the ground
	mov ax,playerPos.Y
	inc ax
	INVOKE FindCharAt, playerPos.X, ax
	cmp al,32
	je UP0
	cmp al,177
	je UP0							;if player is on solid ground, cancel any longjumps
	mov onGround,1
	mov playerRVel,0
	mov playerLVel,0
UP0:
	test keyState,00100000b			;if user pressed space and player is currently on ground, set jump counter
	jz UP1
	cmp onGround,1
	jne UP1
	mov jumpCounter,5
UP1:
	cmp jumpCounter,0				;if jump counter is zero and player is not on the ground, decrement vertical position
	jne UP1a
	cmp onGround,1
	je UP2
	inc playerPos.Y
	jmp UP2
UP1a:								;jump counter is not zero. Decrement counter by one and initiate jump
	dec jumpCounter
	cmp playerPos.Y,0
	je UP2
	mov ax,playerPos.Y
	dec ax
	INVOKE FindCharAt, playerPos.X, ax
	cmp al,32						;if the player attempts to jump but there is solid ground overhead, zero out jump counter completely
	je UP1b
	cmp al,177
	je UP1b
	mov jumpCounter,0
	jmp UP2
UP1b:
	dec playerPos.Y					;clear space above, so increment vertical position
UP2:
	test keyState,10000000b			;if left key was pressed and there is clear space to the left, decrement X position
	jnz UP2b
	cmp playerLVel,1
	je UP2b
	jmp UP3
UP2b:
	mov playerLVel,1				;also set left longjump in case player is in the air (moves player quickly left in the air)
	mov ax,playerPos.X
	dec ax
	INVOKE FindCharAt, ax, playerPos.Y
	cmp al,32
	je UP2c
	cmp al,177
	je UP2c
	jmp UP3
UP2c:
	dec playerPos.X
UP3:
	test keyState,01000000b			;if right key was pressed and there is clear space to the right, increment X position
	jnz UP3b
	cmp playerRVel,1
	je UP3b
	jmp UP4
UP3b:
	mov playerRVel,1				;also set right longjump in case player is in the air (moves player quickly right in the air)
	mov ax,playerPos.X
	inc ax
	INVOKE FindCharAt, ax, playerPos.Y
	cmp al,32
	je UP3c
	cmp al,177
	je UP3c
	jmp UP4
UP3c:
	inc playerPos.X
UP4:
	test keyState,00010000b			;if plant bomb key was pressed, increment bomb counter and set bomb position to player position
	jz UP5
	cmp bombCounter,0
	jne UP5
	mov bombCounter,30
	mov ax,playerPos.X
	mov bombPos.X,ax
	mov ax,playerPos.Y
	mov bombPos.Y,ax
UP5:
UPEnd:								;finally, draw player and zero out screen cursor to move it out of sight
	INVOKE SetConsoleCursorPosition, consoleOutHandle, playerPos
	INVOKE DrawChar, 219
	mov cursorPos.X,0
	mov cursorPos.Y,0
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	cmp playerPos.Y,65
	jne UPFin
	mov isAlive,0
UPFin:
	ret
UpdatePlayer endp

UpdateBomb PROC USES eax
	cmp bombCounter,0				;if bomb counter is 0, do absolutely nothing
	jne UB1
	ret
UB1:
	cmp bombCounter,4				;if bomb counter is more than 4, simply draw the bomb
	jna UB2
	INVOKE SetConsoleCursorPosition, consoleOutHandle, bombPos
	INVOKE DrawChar,162
	jmp UBEnd
UB2:
	cmp bombCounter,4				;if bomb counter is 4, draw explosion anim 1, explode map chars and kill any player in the way
	jne UB3
	INVOKE SetConsoleCursorPosition, consoleOutHandle, bombPos
	INVOKE ExplodeCharAt, bombPos.X, bombPos.Y
	INVOKE KillZoneAt, bombPos
	INVOKE DrawChar,88
	jmp UBEnd
UB3:
	cmp bombCounter,3				;if bomb counter is 3, draw explosion anim 2, explode map chars and kill any player in the way
	jne UB4
	mov ax,bombPos.X
	mov cursorPos.X,ax
	mov ax,bombPos.Y
	mov cursorPos.Y,ax
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar, al
	
	inc cursorPos.Y
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	dec cursorPos.Y

	dec cursorPos.Y
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	inc cursorPos.Y

	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	inc cursorPos.X

	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	dec cursorPos.X
	jmp UBEnd
UB4:
	cmp bombCounter,2				;if bomb counter is 2, draw explosion anim 3, explode map chars and kill any player in the way
	jne UB5
	mov ax,bombPos.X
	mov cursorPos.X,ax
	mov ax,bombPos.Y
	mov cursorPos.Y,ax
	
	inc cursorPos.Y
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	dec cursorPos.X
	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	inc cursorPos.X
	dec cursorPos.Y

	dec cursorPos.Y
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	dec cursorPos.X
	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	inc cursorPos.X
	inc cursorPos.Y

	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	inc cursorPos.X
	inc cursorPos.X

	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE ExplodeCharAt, cursorPos.X, cursorPos.Y
	INVOKE KillZoneAt, cursorPos
	INVOKE DrawChar,88
	dec cursorPos.X
	dec cursorPos.X
	jmp UBEnd
UB5:								;bomb counter must be 1, so clean up any remaining explosion chars
	mov ax,bombPos.X
	mov cursorPos.X,ax
	mov ax,bombPos.Y
	mov cursorPos.Y,ax

	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	dec cursorPos.X
	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	inc cursorPos.Y
	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	inc cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	inc cursorPos.X
	dec cursorPos.Y
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	dec cursorPos.Y
	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
	dec cursorPos.X
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE FindCharAt, cursorPos.X, cursorPos.Y
	INVOKE DrawChar,al
UBEnd:
	dec bombCounter						;decrement the bomb counter after every update
	ret
UpdateBomb endp

UpdateCoins PROC USES edx eax ecx
	mov allCoinsCollected,1				;assume all coins are collected until proven otherwise
	mov ecx,10
	mov edx,OFFSET coins
UCLoop:									;if coin position is 0,0, the coin is collected. Otherwise draw coin.
	mov ax,[coins+(ecx*4)-4]
	mov cursorPos.X,ax
	mov ax,[coins+(ecx*4)-2]
	mov cursorPos.Y,ax
	cmp [coins+(ecx*4)-4],0
	je UC1
	mov allCoinsCollected,0				;valid coin found, set allCoinsCollected to 0 and draw
	pushad
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	popad
	INVOKE DrawChar,233
	mov ax,cursorPos.X					;if player position is the same as coin position, set coin position to 0,0 to indicate collection
	cmp ax,playerPos.X
	jne UC1
	mov ax,cursorPos.Y
	cmp ax,playerPos.Y
	jne UC1
	mov [coins+(ecx*4)-4],0
	mov [coins+(ecx*4)-2],0
UC1:
	Loop UCLoop
	ret
UpdateCoins endp

FindCharAt PROC USES edx,				;utility function finds the character indicated by input position and returns in al
	col:WORD,
	row:WORD
	mov eax,272
	mul row
	add ax,col
	mov edx, OFFSET mapString
	add edx,eax
	mov eax,0
	mov al,[edx]
	ret
FindCharAt endp

ExplodeCharAt PROC USES eax,			;Explodes the map char pointed to by input position by replacing it with background chars
	col:WORD,
	row:WORD
	mov eax,272
	mul row
	add ax,col
	cmp [mapString + eax],186			;map borders cannot be destroyed
	je ECEnd
	cmp row,14
	jna ECA1
	mov [mapString + eax],177			;if position is underground, replace with "inside" background char
	ret
ECA1:
	mov [mapString + eax],32			;if position is above ground, replace with sky
ECEnd:
	ret
ExplodeCharAt endp

KillZoneAt PROC USES eax,				;kills player at input position
	position:COORD
	mov ax,playerPos.X
	cmp position.X,ax
	jne KZAEnd
	mov ax,playerPos.Y
	cmp position.Y,ax
	jne KZAEnd
	mov isAlive,0
KZAEnd:
	ret
KillZoneAt endp

GameWin PROC USES edx					;display win message and pause
	mov cursorPos.X,132
	mov cursorPos.Y,33
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	mov edx,OFFSET winMsg
	call WriteString
	mov cursorPos.X,0
	mov cursorPos.Y,0
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE Sleep, 2000
	mov cursorPos.X,123
	mov cursorPos.Y,35
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	mov edx,OFFSET contMsg
	call WriteString
	mov cursorPos.X,0
	mov cursorPos.Y,0
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	call ReadKeyFlush
	call ReadChar
	ret
GameWin endp

GameLose PROC USES edx					;display lose message and pause
	mov cursorPos.X,132
	mov cursorPos.Y,33
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	mov edx,OFFSET loseMsg
	call WriteString
	mov cursorPos.X,0
	mov cursorPos.Y,0
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	INVOKE Sleep, 2000
	mov cursorPos.X,123
	mov cursorPos.Y,35
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	mov edx,OFFSET contMsg
	call WriteString
	mov cursorPos.X,0
	mov cursorPos.Y,0
	INVOKE SetConsoleCursorPosition, consoleOutHandle, cursorPos
	call ReadKeyFlush
	call ReadChar
	ret
GameLose endp

Initialize PROC			;initialize game variables and draw map from file
	pushad
	call Clrscr												;clear anything in console first
	
	INVOKE GetStdHandle, STD_OUTPUT_HANDLE					;get handle
	mov [consoleOutHandle],eax								;move handle from eax to handle
	popad
	mov eax,OFFSET winSize									;put winSize COORD into eax
	pushad
	INVOKE SetConsoleWindowInfo, consoleOutHandle, 1, eax	;feed winSize and set window size (sometimes windows decides not to anyways)
	popad

	call InitializeCoins		;fill coins with saved values
	mov keyState,0
	mov delayTime,50
	mov cursorPos.X,0
	mov cursorPos.Y,0
	mov playerPos.X,18
	mov playerPos.Y,14
	mov jumpCounter,0
	mov onGround,1
	mov playerRVel,0
	mov playerLVel,0
	mov isAlive,1
	mov bombPos.X,0
	mov bombPos.Y,0
	mov bombCounter,0

	mov edx,OFFSET mapFileName			;load map chars from file and draw
	call OpenInputFile
	mov fileHandle,eax
	mov ecx,MAPNUMCHARS
	mov edx,OFFSET mapString
	call ReadFromFile
	mov edx,OFFSET mapString
	;call WriteString
	INVOKE DrawMap, OFFSET mapString
	mov eax,fileHandle
	call CloseFile
	INVOKE Sleep, 100					;give console chance to draw before continuing (fixes some drawing glitches)
	ret
Initialize endp

InitializeCoins PROC USES ecx eax
	mov ecx,40
ICLoop:
	mov ax,[initCoins+ecx-1]
	mov [coins+ecx-1],ax
	loop ICLoop
	ret
InitializeCoins endp

end main