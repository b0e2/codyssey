# Mini Redis

Python 표준 라이브러리 기반의 CLI 인메모리 키-값 저장소입니다. 문자열 데이터의 저장·조회와 함께 메모리 한도에 따른 LRU 퇴출, TTL 만료, 채널 기반 Pub/Sub을 지원합니다.

Redis의 일부 명령을 대화형 CLI에서 실행하는 프로젝트로, 별도 Redis 서버나 외부 패키지 없이 동작합니다.

## 주요 기능

- **문자열 저장소**: 키-값 저장, 조회, 삭제 및 키 목록 확인
- **메모리 관리**: 저장 용량 제한과 LRU(Least Recently Used) 정책에 따른 키 제거
- **만료 관리**: 키별 TTL 설정과 명령 실행 시 만료된 데이터 정리
- **Pub/Sub**: 채널 구독, 메시지 발행, 구독자별 FIFO 우편함 조회
- **자료구조 모듈**: 해시맵, 이중 연결 리스트, 동적 배열, 최소 힙, 이진 트리, 이진 탐색 트리

## 시작하기

### 실행 환경

- Python 3.8 이상
- 외부 패키지 설치 불필요

`codyssey` 저장소 루트에서 다음 명령을 실행합니다.

```bash
cd b/b5/b5-1
python3 -m mini_redis
```

### 기본 사용 예시

```text
mini-redis> SET greeting "hello world"
OK
mini-redis> GET greeting
"hello world"
mini-redis> EXISTS greeting
(integer) 1
mini-redis> DEL greeting
(integer) 1
mini-redis> GET greeting
(nil)
```

공백이 포함된 값은 따옴표로 묶습니다. 명령어는 대소문자를 구분하지 않으며, `exit` 또는 `quit`으로 종료합니다. 데이터는 현재 프로세스의 메모리에만 저장되므로 종료하면 사라집니다.

## 지원 명령어

| 구분 | 명령어 | 설명 |
| --- | --- | --- |
| 저장 | `SET key value` | 문자열 저장 또는 덮어쓰기 |
| 조회 | `GET key` | 값 조회, 키가 없으면 `(nil)` 반환 |
| 삭제 | `DEL key` | 키 삭제, 삭제 여부를 0 또는 1로 반환 |
| 존재 확인 | `EXISTS key` | 키의 존재 여부를 0 또는 1로 반환 |
| 키 개수 | `DBSIZE` | 만료되지 않은 키 개수 조회 |
| 키 목록 | `KEYS` | 전체 키 목록 조회 |
| 메모리 설정 | `CONFIG SET maxmemory bytes` | 메모리 한도 설정, 0은 무제한 |
| 메모리 조회 | `INFO memory` | 사용량, 한도, LRU 퇴출 횟수 조회 |
| 만료 설정 | `EXPIRE key seconds` | 키의 만료 시간 설정 |
| 만료 조회 | `TTL key` | 남은 만료 시간(초) 조회 |
| 구독 | `SUBSCRIBE channel subscriber` | 구독자 등록, 해당 채널의 구독자 수 반환 |
| 발행 | `PUBLISH channel message` | 현재 구독자에게 메시지 전달, 전달한 구독자 수 반환 |
| 수신 | `POLL subscriber` | 구독자의 가장 오래된 메시지 한 건을 꺼내 반환 |

`KEYS`는 패턴 인자 없이 사용하며, 반환 순서는 보장하지 않습니다.

## 동작 방식

### 키 저장과 LRU

키 조회에는 체이닝 해시맵을, 최근 사용 순서 관리에는 이중 연결 리스트를 사용합니다. `GET`과 성공한 `SET`은 해당 키를 최근 사용 위치로 옮깁니다.

`SET` 처리 후 메모리 한도를 초과하면 가장 오래 사용하지 않은 키부터 제거합니다. 예를 들어 아래에서는 `a`를 조회한 뒤 `c`를 저장하므로 `b`가 먼저 제거됩니다.

```text
mini-redis> CONFIG SET maxmemory 12
OK
mini-redis> SET a one
OK
mini-redis> SET b two
OK
mini-redis> GET a
"one"
mini-redis> SET c three
OK
mini-redis> GET b
(nil)
mini-redis> INFO memory
used_memory:10
maxmemory:12
evicted_keys:1
```

메모리 관련 수치는 다음 기준으로 계산합니다.

- `used_memory`: 저장된 문자열 키와 값의 UTF-8 바이트 길이 합계. Python 객체나 자료구조의 메모리 사용량은 포함하지 않습니다.
- `maxmemory`: 바이트 단위의 저장 한도. 새 항목 하나의 크기가 한도를 넘으면 해당 `SET`을 거절합니다.
- `evicted_keys`: LRU 정책으로 제거된 키의 누적 개수. 일반 삭제나 TTL 만료는 포함하지 않습니다.

한도를 낮추는 것만으로는 LRU 퇴출을 수행하지 않으며, 다음 `SET` 처리 시 한도를 적용합니다.

### TTL 만료

만료 예약은 최소 힙에 만료 시각 순으로 보관합니다. 별도 백그라운드 타이머 대신 문자열 저장소 관련 명령을 처리할 때 만료된 키를 정리합니다.

- `EXPIRE`는 설정에 성공하면 1, 키가 없으면 0을 반환합니다.
- 만료 시간을 0 이하로 지정하면 해당 키를 즉시 삭제합니다.
- `TTL`은 남은 시간을 정수 초로 반환합니다. 키가 없으면 `-2`, 만료 설정이 없으면 `-1`을 반환합니다.
- 기존 키에 `SET`을 실행하면 이전 만료 설정은 해제됩니다.

### Pub/Sub 메시징

채널에 구독자 이름을 등록하면, 메시지 발행 시점에 등록된 구독자들의 우편함으로 메시지가 전달됩니다. `POLL`은 우편함에서 가장 먼저 도착한 메시지 한 건을 꺼냅니다.

```text
mini-redis> SUBSCRIBE news alice
(integer) 1
mini-redis> PUBLISH news "hello world"
(integer) 1
mini-redis> POLL alice
1. "news"
2. "hello world"
mini-redis> POLL alice
(nil)
```

같은 채널에 같은 구독자를 중복 등록하지 않습니다. 여러 채널을 구독한 경우에도 메시지는 구독자별 우편함에 도착 순서대로 쌓입니다. 우편함은 문자열 저장소의 메모리 한도, LRU, TTL과 별도로 관리합니다.

## 프로젝트 구조

```text
b/b5/b5-1/
├── mini_redis/
│   ├── __init__.py
│   ├── __main__.py           # 대화형 입력 및 출력
│   ├── cli.py                # 명령 검증, 실행 및 결과 형식
│   ├── store.py              # 문자열 저장소, 메모리, LRU, TTL
│   ├── pubsub.py             # 채널 구독 및 구독자별 우편함
│   └── structures/
│       ├── __init__.py
│       ├── hash_map.py       # 체이닝 해시맵
│       ├── linked_list.py    # 이중 연결 리스트
│       ├── dynamic_array.py  # 동적 배열
│       ├── min_heap.py       # 최소 힙
│       ├── binary_tree.py    # 이진 트리 및 순회
│       └── bst.py            # 이진 탐색 트리
├── tests/                    # unittest 기반 테스트
├── docs/
│   └── STACK_QUEUE_DEQUE.md  # 스택·큐·덱 설명
└── README.md
```

입력은 `__main__.py`에서 `shlex`로 분리하고, `cli.execute()`가 명령과 인자를 검증한 뒤 `MiniRedis`에 전달합니다. 저장소와 메시징 모듈은 `structures/`의 자료구조를 사용합니다.

이진 트리와 이진 탐색 트리는 CLI 명령과 별도로 사용할 수 있습니다.

```python
from mini_redis.structures.binary_tree import BinaryTree, BinaryTreeNode
from mini_redis.structures.bst import BinarySearchTree

tree = BinaryTree(BinaryTreeNode("A", BinaryTreeNode("B"), BinaryTreeNode("C")))
print(tree.preorder())  # ['A', 'B', 'C']

bst = BinarySearchTree()
for value in (3, 1, 4, 2):
    bst.insert(value)
print(bst.inorder())  # [1, 2, 3, 4]
```

## 테스트

프로젝트 폴더(`codyssey/b/b5/b5-1`)에서 전체 테스트를 실행합니다.

```bash
python3 -m unittest discover -s tests -v
```

테스트 코드는 `tests/`에 있으며, 저장소·CLI·Pub/Sub·자료구조 관련 테스트로 나뉩니다.

## 사용 범위

이 프로그램은 Redis 서버에 접속하는 클라이언트나 네트워크 서버가 아닙니다. 하나의 프로세스 안에서 명령을 실행하며, Redis의 전체 명령이나 프로토콜 호환성을 제공하지 않습니다. Pub/Sub 역시 연결된 클라이언트로 메시지를 밀어주는 방식이 아니라, 구독자 이름과 `POLL` 명령으로 메시지를 확인하는 방식입니다.
