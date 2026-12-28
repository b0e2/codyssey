# Mini Git

브랜치로 커밋 흐름을 나누고, 부모 관계를 따라 이력을 조회하는 Python CLI입니다. 커밋 메타데이터만 메모리에 저장하며, 파일 이력과 원격 저장소는 다루지 않습니다.

[빠른 시작](#빠른-시작) · [명령](#명령) · [구조](#구조) · [테스트와 벤치마크](#테스트와-벤치마크)

![Mini Git 실행 화면: 브랜치 병합, 커밋 간 최단 경로 조회, 메시지 구문 검색](assets/cli-preview.jpg)

## 빠른 시작

Python 3.9 이상이 필요하며, 별도 패키지는 설치하지 않아도 됩니다. `python`이 Python 3를 실행하는 환경에서는 `python3` 대신 사용할 수 있습니다.

`codyssey` 저장소 루트에서 프로젝트 폴더로 이동해 실행합니다.

```bash
cd b/b5/b5-2
python3 main.py
```

새 `mini-git>` 세션에서 `main`과 `feature`를 분기한 뒤 병합합니다.

```text
init Alice
commit "Initial commit"
branch feature
switch feature
commit "Add login feature"
switch main
commit "Add payment feature"
merge feature
path 00000002 00000003
search "login feature"
```

`PATH`는 `02 → 01 → 03`과 `02 → 04 → 03` 중 ID 경로의 사전순으로 앞선 `02 → 01 → 03`을 반환합니다. `SEARCH`는 `00000002`를 반환합니다. 화살표 예시의 `02`는 `00000002`의 축약입니다.

## 명령

명령 이름은 대소문자를 구분하지 않습니다. 공백이 들어간 인자는 `COMMIT "Add login feature"`처럼 따옴표로 묶습니다.

### 저장소와 브랜치

| 명령 | 동작 |
| --- | --- |
| `INIT <user>` | `main`을 만들고 HEAD가 `main`을 가리키도록 설정합니다. 초기 `main`에는 커밋이 없으며 이후 커밋의 작성자는 `<user>`입니다. |
| `BRANCH <name>` / `SWITCH <name>` | 현재 커밋을 가리키는 새 브랜치를 만들거나 HEAD가 가리킬 브랜치를 바꿉니다. |
| `COMMIT <message>` | 현재 HEAD 커밋을 부모로 새 커밋을 만들고, 현재 브랜치의 끝과 토큰·작성자 색인을 갱신합니다. 첫 커밋은 부모가 없습니다. |
| `MERGE <branch>` | 현재 브랜치와 대상 브랜치의 끝을 두 부모로 갖는 커밋을 만듭니다. 파일은 병합하지 않습니다. |

`INIT`을 다시 실행하면 이력과 색인은 비워지지만 같은 세션에서 발급한 커밋 ID는 재사용하지 않습니다. `EXIT` 또는 `QUIT`으로 종료하면 상태는 남지 않습니다.

### 탐색과 로그

| 명령 | 동작 |
| --- | --- |
| `LOG` | 저장소의 모든 커밋을 출력합니다. 모든 부모가 그 자식보다 먼저 나옵니다. |
| `PATH <from> <to>` | 부모·자식 연결을 무방향으로 보고 간선 수가 가장 적은 경로를 찾습니다. 최단 경로가 여러 개면 `id1->id2->...` 문자열의 사전순으로 고릅니다. 두 ID가 존재하지만 연결되지 않았으면 `No path`, ID가 없으면 `Unknown commit`입니다. |
| `ANCESTORS <id>` | 부모 링크만 따라가 도달 가능한 조상을 중복 없이 출력합니다. 시작 커밋은 제외합니다. |

### 검색과 정렬

| 명령 | 동작 |
| --- | --- |
| `SEARCH <keyword>` | 메시지를 소문자로 바꾸고 공백 단위로 나눈 토큰을 검색합니다. 여러 단어를 따옴표로 묶으면 연속된 구문을 찾습니다. |
| `SEARCH --author=<name>` | 대소문자를 포함해 작성자 이름이 정확히 일치하는 커밋을 찾습니다. |
| `LOG --sort-by=date` / `LOG --sort-by=author` | 시간·작성자 기준으로 오름차순 정렬합니다. 같은 키는 기존 순서를 유지하며, 이 모드에서는 부모가 먼저 나온다는 보장이 없습니다. |

`DIFF <before> <after>`는 두 UTF-8 텍스트 파일의 공통·삭제·추가 줄을 비교합니다. 커밋에 파일을 저장하는 기능과는 별개입니다.

## 구조

![저장소 명령 처리 흐름: 엔트리 포인트에서 CLI와 Repository를 거쳐 그래프, 정렬, 역색인을 호출](assets/architecture.svg)

- **[저장소](mini_git/core/repository.py):** 커밋은 ID를 키로 하는 `dict`에 한 번만 저장합니다. 브랜치는 끝 커밋의 ID만 저장하며, HEAD가 가리키는 현재 커밋은 현재 브랜치에서 읽습니다. [커밋](mini_git/core/models.py)은 ID·메시지·작성자·시각·부모 ID를 보관합니다. 이미 존재하는 커밋만 부모로 연결하고 부모 참조를 바꾸지 않으므로 그래프는 DAG로 유지됩니다.
- **[그래프 탐색](mini_git/algorithms/graph.py):** 기본 로그는 Kahn 위상 정렬로 남은 부모가 없는 커밋부터 출력합니다. `PATH`는 도착점부터 BFS로 거리를 구한 뒤 거리 1이 줄어드는 후보 중 가장 작은 ID를 선택해 복원합니다. `ANCESTORS`는 스택으로 부모만 따라갑니다.
- **[역색인](mini_git/core/index.py)과 [정렬](mini_git/algorithms/sorting.py):** 커밋을 추가할 때 토큰·작성자별 ID 집합을 갱신해, 검색 시 전체 이력을 훑지 않고 후보만 확인합니다. 정렬 옵션에는 직접 구현한 안정 병합 정렬을 사용합니다.

커밋 ID는 같은 세션 안에서 유일한 증가 카운터의 16진수 표현입니다. 파일 내용에서 계산한 해시는 아닙니다.

## 테스트와 벤치마크

프로젝트 폴더(`codyssey/b/b5/b5-2`)에서 실행합니다.

```bash
python3 -m unittest discover -s tests
python3 -m benchmarks.sort_benchmark
```

![입력 크기별 병합 정렬과 삽입 정렬의 평균 실행 시간 비교](benchmarks/sort-benchmark.svg)

고정 시드로 생성한 동일 입력에서 병합 정렬과 삽입 정렬을 각각 5회 실행한 평균입니다. 입력 생성 시간은 제외합니다. 그래프는 macOS arm64, Python 3.15.3에서 측정한 예입니다.

두 정렬 모두 같은 키의 순서를 유지합니다. 평균·최악 시간복잡도는 병합 정렬이 `O(n log n)`, 삽입 정렬이 `O(n²)`입니다.
