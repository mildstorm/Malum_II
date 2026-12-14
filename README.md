Malum II AppleWin
=================

국산 Apple II+ 호환기 **Malum II**(말룸 II)를 [AppleWin](https://github.com/AppleWin/AppleWin) 최신 소스에 새 기종으로 넣은 저장소입니다. 실기에서 직접 덤프한 롬만 더했고, 나머지는 원본 AppleWin과 같습니다.

![Malum II 실기](docs/malum2/malum2_machine.jpg)

![Malum II 에뮬레이터: Applesoft BASIC (소문자 입력이 대문자로, INVERSE 반전 글자)](docs/malum2/emu_basic.png)

## 실행

```
Release\AppleWin.exe -model malum2
```

또는 AppleWin 설정(F8) > Configuration에서 Model을 **Clone**으로 고르고, Advanced 탭의 Clone 목록에서 **Malum II**를 고릅니다. `-model malum`도 같습니다.

`-model`로 고른 기종은 AppleWin 설정(레지스트리)에 저장되어, 다음부터는 옵션 없이 실행해도 Malum II로 뜹니다.

## 빌드

Visual Studio 2026(v145 툴셋)에서 `AppleWin-VS2026.sln`을 **Release / Win32**로 빌드합니다. 결과는 `Release\AppleWin.exe`입니다.

```
MSBuild AppleWin-VS2026.sln /m /p:Configuration=Release /p:Platform=Win32
```

## 롬

[ROMReader](https://github.com/mildstorm/ROMReader)로 실기 보드에서 덤프한 롬(`rom/Malum/`)을 exe 리소스로 넣었습니다. 따로 받을 롬 파일은 없습니다.

| 보드 칩 | 덤프 | SHA-1 | 에뮬레이터 리소스 |
| --- | --- | --- | --- |
| ROM 1 (D0), 2732 | `D0.bin` 4 KB | `d17a15868dc875c67061c95ec53a6b2699d3a425` | `resource/Malum2.rom`의 `$D000–$DFFF` |
| ROM 3 (E0), 2732 | `E0.bin` 4 KB | `a2fd1223a3ca0cfee24a6afe66ea3c4c144dd98e` | `resource/Malum2.rom`의 `$E000–$EFFF` |
| ROM 5 (F0), 2732 | `F0.bin` 4 KB | `908acfba8d3086c5cc27f520b90d9cff7c37ba50` | `resource/Malum2.rom`의 `$F000–$FFFF` |
| KEY BOARD (ROM 7), 2716 | `KEY.bin` 2 KB | `7183002d14025a8836ce239e57b809f75affb8aa` | `resource/Malum2_Video.rom` (덤프 그대로) |

`Malum2.rom`(12 KB, SHA-1 `33a24f5489ba9195b44be77d9afb2252594cb5c7`)은 D0, E0, F0를 차례로 이어 붙인 파일입니다. 보드의 ROM 2, 4, 6 소켓은 비어 있습니다.

### 덤프에서 확인한 내용

* **메인 롬(D0/E0/F0):** Apple II+ 롬(Applesoft BASIC + 오토스타트 모니터)과 12 KB 전부가 바이트 단위로 같습니다.
  * 벡터: NMI `$03FB`, RESET `$FA62`, IRQ `$FA40`
  * `$FB09`에 시작 화면 글자 `APPLE ][`
  * `$D0D0`부터 Applesoft 명령어 표(`END FOR NEXT DATA INPUT …`)
  * 롬이 건드리는 입출력 주소는 키보드(`$C000`/`$C010`), 스피커(`$C030`), 카세트(`$C020`/`$C060`), 화면 전환(`$C050–$C057`), 게임 포트(`$C058–$C05F`, `$C064`, `$C070`)뿐입니다. II+에 없는 별도 장치는 쓰지 않습니다.
* **글자 롬(KEY BOARD, ROM 7):** 보드 실크는 "KEY BOARD"지만 내용은 화면 글자 롬입니다.
  * 글자는 64개(`@ A–Z [ \ ] ^ _`, 공백, 기호, 숫자)뿐이고 **소문자와 한글 글꼴은 없습니다.** (키캡의 한글은 아래 "한글" 참고)
  * 한 줄의 5점이 비트 3–7에 있고 왼쪽 점이 비트 3입니다. II+ 글자 롬(341-0036)과 좌우가 반대이며, 좌우를 되돌리면 64글자 모두 II+와 똑같습니다.
  * 비트 0은 `$40–$7F` 구간에서만 1이고, 깜빡임 글자 표시로 쓰입니다.
  * 에뮬레이터는 이 롬을 II+ 배치(`$00–$3F` 반전, `$40–$7F` 깜빡임, `$80–$FF` 보통)로 바꿔 씁니다(`source/NTSC_CharSet.cpp`의 `VideoRomForMalum2`).
* **CPU:** 보드의 CPU는 NMOS 6502(MOS 6502)입니다. AppleWin도 Malum II를 6502로 돌립니다.

## 사용법

Malum II는 롬이 II+와 같아서, 쓰는 법도 Apple II+(오토스타트 롬)와 같습니다. 아래 내용은 모두 덤프한 롬 코드에서 확인했습니다.

### 키보드

![Malum II 키보드 (키캡 앞면에 두벌식 한글)](docs/malum2/malum2_keyboard.jpg)

실기 키보드는 II+ 배열이고, 키캡 앞면에 두벌식 한글 자모가 인쇄되어 있습니다(아래 "한글" 참고). 에뮬레이터에서는 PC 키를 이렇게 씁니다.

| 실기 키 | PC 키 | 설명 |
| --- | --- | --- |
| RESET | Ctrl+Break 또는 Ctrl+F2 | 리셋. 아래 "켜기와 리셋" 참고 |
| (전원 다시 켜기) | F2 | 재부팅 |
| CTRL | Ctrl | 예: Ctrl+C로 BASIC 프로그램 멈춤 |
| ESC | Esc | 화면 편집. 아래 표 참고 |
| ← | ← | 한 글자 지움(커서 왼쪽) |
| → | → | 커서 밑 글자를 입력한 것으로 다시 읽음(화면의 줄을 고칠 때 씀) |
| REPT | (키를 누르고 있기) | 반복 입력. PC 키를 누르고 있으면 반복됩니다 |
| RETURN | Enter | |

* **대문자만 씁니다.** 소문자로 쳐도 대문자로 들어갑니다. `` ` `` `{` `|` `}` `~`는 실기 키보드에 없어 입력되지 않습니다.
* 위/아래 화살표 키는 실기에 없습니다.

### 화면 편집(ESC)

ESC를 누른 뒤 다음 글자를 누릅니다(롬 `$FC2C`의 ESC 처리에서 확인).

| 키 | 동작 |
| --- | --- |
| ESC A | 커서 오른쪽 |
| ESC B | 커서 왼쪽 |
| ESC C | 커서 아래 |
| ESC D | 커서 위 |
| ESC E | 커서부터 줄 끝까지 지움 |
| ESC F | 커서부터 화면 끝까지 지움 |
| ESC @ | 화면 지우고 커서를 맨 위로 |

ESC 뒤에는 한 번만 움직입니다. 다시 움직이려면 ESC를 또 누릅니다. 프로그램 줄을 고칠 때는 ESC A–D로 커서를 고칠 줄의 맨 앞에 두고 →로 글자를 다시 읽어 가며 고친 다음 RETURN을 누릅니다.

### 켜기와 리셋

* **전원을 켜면** 화면 맨 위에 `APPLE ][`가 나오고, 롬이 슬롯 7부터 1까지 차례로 디스크 컨트롤러를 찾아 첫 번째 것으로 부팅합니다(`$FAB4`부터). 디스크가 없으면 Applesoft의 `]` 프롬프트로 갑니다.
  * 에뮬레이터는 슬롯 6에 Disk II가 꽂혀 있습니다. 디스크 없이 바로 BASIC으로 가려면 `-s6 empty`를 붙여 실행합니다.
* **RESET:** 롬은 `$03F3`의 값과 `$A5`를 XOR한 값이 `$03F4`(파워업 바이트)와 같은지 봅니다(`$FA85`부터).
  * 같으면 이미 켜져 있던 것으로 보고 `$03F2–$03F3`의 리셋 벡터로 갑니다. 보통은 BASIC의 `]`로 돌아가고 프로그램은 남아 있습니다.
  * 다르면 전원을 처음 켠 것으로 보고 디스크부터 다시 찾습니다.
* 디스크로 다시 부팅하려면 `PR#6`(BASIC) 또는 `C600G`(모니터)를 입력합니다.

### Applesoft BASIC

롬에 Applesoft가 들어 있어 켜자마자 `]` 프롬프트에서 씁니다. Integer BASIC은 롬에 없습니다.

```
]10 PRINT "MALUM II"
]20 GOTO 10
]RUN
```

멈출 때는 Ctrl+C 또는 RESET을 씁니다. 그래픽은 `GR`(저해상도), `HGR`/`HGR2`(고해상도), 글자 화면으로 돌아올 때는 `TEXT`입니다. `INVERSE`, `FLASH`, `NORMAL`로 반전·깜빡임 글자를 씁니다.

### 모니터

`CALL -151`로 들어가면 `*` 프롬프트가 나옵니다. II+ 오토스타트 모니터와 같습니다.

| 명령 | 동작 |
| --- | --- |
| `300` | `$300`의 값 보기 |
| `300.31F` | 범위 보기 |
| `300:A9 C1 20 ED FD 60` | 메모리에 쓰기 |
| `300L` | 역어셈블(20줄) |
| `300G` | `$300`부터 실행 |
| `2000<1000.1FFFM` | `$1000–$1FFF`를 `$2000`으로 옮기기 |
| `2000<1000.1FFFV` | 두 범위 비교 |
| `I` / `N` | 반전 글자 / 보통 글자 |
| Ctrl+E | 레지스터 보기 |
| `6` Ctrl+P / `6` Ctrl+K | 출력(`PR#6`) / 입력(`IN#6`) 슬롯 바꾸기 |
| Ctrl+C | BASIC으로(프로그램 유지) |
| Ctrl+B | BASIC으로(프로그램 지움) |
| `3D0G` | DOS가 올라와 있으면 DOS로 |

오토스타트 롬이라 옛 Apple II 모니터의 한 단계 실행(S/T)과 미니 어셈블러는 없습니다.

### 한글

#### 키캡의 한글 자판

키캡 앞면(영문 아래)에 인쇄된 자모입니다. 표준 두벌식과 같고, II+ 키보드에는 Shift+글자가 따로 없어서 ㅒ와 ㅖ가 `,`와 `;` 키에 있습니다.

| 줄 | 키 → 자모 |
| --- | --- |
| 윗줄 | Q ㅂ · W ㅈ · E ㄷ · R ㄱ · T ㅅ · Y ㅛ · U ㅕ · I ㅑ · O ㅐ · P ㅔ |
| 가운데 줄 | A ㅁ · S ㄴ · D ㅇ · F ㄹ · G ㅎ · H ㅗ · J ㅓ · K ㅏ · L ㅣ · `;` ㅖ |
| 아랫줄 | Z ㅋ · X ㅌ · C ㅊ · V ㅍ · B ㅠ · N ㅜ · M ㅡ · `,` ㅒ |

숫자 줄과 ESC, CTRL, REPT, RETURN, ←, →, `.`, `/` 키에는 한글이 없습니다. ㄲ, ㄸ, ㅃ, ㅆ, ㅉ와 한/영 전환 키도 키캡에 따로 표시되어 있지 않습니다.

#### 롬 덤프로 확인한 한글 처리

키캡에는 한글이 있지만, **롬에는 한글을 처리하는 부분이 없습니다.**

* 메인 롬(D0/E0/F0)은 II+ 롬과 12 KB가 바이트 단위로 같습니다. 키 입력은 `$C000`에서 영문 코드를 그대로 읽어 쓰고, 자모로 바꾸는 코드가 없습니다.
* 롬 4개 모두에서 키캡 배열대로 된 변환표(예: 자음 순서 `R S E F A Q T D W C Z X V G`, 모음 순서 `K O , I J P ; U H Y N B M L`)를 찾아봤지만 없습니다. 최상위 비트를 켠 Apple 코드로도 찾아봤습니다.
* 글자 롬의 글자는 64개(깜빡임 비트까지 128패턴)이고 모두 영문 대문자·숫자·기호입니다. 한글 글꼴이 없습니다.

즉 키보드는 키캡의 영문 글자 코드만 보내고, 한글 조합과 한글 표시는 **디스크로 읽어 들이는 한글 프로그램**이 했습니다. 그런 프로그램은 보통 고해상도 그래픽 화면(HGR)에 한글을 그립니다. 한/영 전환 방법과 겹자음 입력 방법은 그 프로그램이 정하므로 롬 덤프만으로는 알 수 없습니다.

#### 에뮬레이터에서 한글 쓰기

* 당시 한글 프로그램의 디스크 이미지를 드라이브 1에 넣고(F3) 부팅하면, 그 프로그램의 한글 입력이 실기와 똑같이 동작합니다. 롬이나 에뮬레이터 쪽에 따로 할 것은 없습니다.
* 자모는 위 표의 **영문 키**로 칩니다. PC 키보드도 두벌식이라 위치가 같습니다.
* PC의 한글 입력기(IME)는 **영문 상태**로 두세요. 한글 상태면 Windows가 자모를 조합해 버려 에뮬레이터에 영문 코드가 들어가지 않습니다.

## 바뀐 소스

원본 AppleWin에 더한 것은 다음뿐입니다.

* `source/Common.h`: 기종 `A2TYPE_MALUM2`(II+ 계열 클론), `IsMalum2()`
* `source/Memory.cpp`: Malum II 롬 리소스 읽기
* `source/NTSC_CharSet.cpp`, `NTSC.cpp`: 글자 롬 변환과 사용
* `source/Keyboard.cpp`: II+와 같은 키 제한
* `source/CmdLine.cpp`, `Configuration/`, `SaveState.cpp`, `Utilities.cpp`: `-model malum2`, 설정 메뉴, 상태 저장, 창 제목
* `resource/`: 롬 2개와 리소스 등록
* `AppleWin-VS2026.vcxproj`: 라이브러리 참조를 VS2026용 프로젝트로 고침(원본은 VS2022용을 가리켜 VS2026만 깔린 PC에서 빌드가 안 됨)

## 라이선스

AppleWin과 같이 GNU GPL v2입니다(`LICENSE`). 원본 AppleWin의 설명서와 소스 정보는 [AppleWin 저장소](https://github.com/AppleWin/AppleWin)를 보세요.
