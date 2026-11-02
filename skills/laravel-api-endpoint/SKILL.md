---
name: laravel-api-endpoint
description: >-
  Laravel 프로젝트에 새 REST API 엔드포인트를 추가할 때 사용.
  "API 추가", "엔드포인트 만들어", "컨트롤러 생성", "v1 API" 같은 요청에서 트리거.
  라우트 → FormRequest(검증) → 얇은 Controller → Service(비즈니스 로직) → API Resource(응답) 계층으로 만들고 Feature 테스트까지 작성한다.
---

# Laravel API 엔드포인트

컨트롤러는 HTTP만, 비즈니스 로직은 서비스에, 응답 모양은 리소스에 둔다.
그래야 로직을 테스트하기 쉽고 응답 형식이 엔드포인트마다 흔들리지 않는다.

## 시작 전
- **저장소의 기존 패턴이 우선이다.** 비슷한 엔드포인트 1~2개를 읽고 디렉터리·네임스페이스·응답 형식·에러 처리 방식을 그대로 따른다.
  아래 구조는 기존 패턴이 없을 때의 기본값이다.
- API 버전 접두사(`/api/v1`)와 인증 미들웨어가 어떻게 걸려 있는지 `routes/api.php`에서 확인한다.

## 기본 구조
| 계층 | 위치 | 책임 |
|---|---|---|
| Route | `routes/api.php` | 경로·HTTP 메서드·미들웨어 |
| FormRequest | `app/Http/Requests/V1/{Action}{Name}Request.php` | 입력 검증, 권한(`authorize`) |
| Controller | `app/Http/Controllers/Api/V1/{Name}Controller.php` | 요청 → 서비스 호출 → 리소스 반환. 로직 없음 |
| Service | `app/Services/{Name}Service.php` | 비즈니스 로직, 트랜잭션, 도메인 예외 |
| Resource | `app/Http/Resources/V1/{Name}Resource.php` | 응답 필드 선택·이름·형식 |
| Test | `tests/Feature/Api/V1/{Name}Test.php` | 성공·검증 실패·권한·없음 케이스 |

## 템플릿
```php
// Controller — 검증은 FormRequest가, 로직은 Service가 한다
final class OrderController extends Controller
{
    public function __construct(private readonly OrderService $orders) {}

    public function store(StoreOrderRequest $request): OrderResource
    {
        $order = $this->orders->place($request->user(), $request->validated());

        return OrderResource::make($order); // 201은 ->response()->setStatusCode(201)
    }
}
```
```php
// Service — HTTP를 모른다. 여러 쓰기는 트랜잭션으로 묶는다
final class OrderService
{
    public function place(User $user, array $data): Order
    {
        return DB::transaction(function () use ($user, $data) {
            $order = $user->orders()->create($data);
            OrderPlaced::dispatch($order);

            return $order;
        });
    }
}
```
```php
// Feature test — 최소 4가지 케이스
it('creates an order', fn () => actingAs($user)->postJson('/api/v1/orders', $payload)->assertCreated());
it('rejects invalid input', fn () => actingAs($user)->postJson('/api/v1/orders', [])->assertUnprocessable());
it('requires auth', fn () => postJson('/api/v1/orders', $payload)->assertUnauthorized());
```

## 규칙
- 검증 규칙은 컨트롤러에 쓰지 않는다 → FormRequest.
- 모델을 그대로 반환하지 않는다 → Resource로 필요한 필드만 (비밀번호·내부 id 노출 방지).
- 목록은 페이지네이션하고, 관계는 `with()`로 미리 불러 N+1을 막는다.
- 도메인 실패는 의미 있는 예외로 던지고, 예외 → HTTP 상태 매핑은 한곳(`bootstrap/app.php`의 `withExceptions` 또는 Handler)에서.
- 에러 응답 형식은 저장소 전체에서 하나로 통일한다.

## 완료 조건
- `php artisan route:list --path=<경로>`에 등록 확인.
- 새 테스트와 기존 테스트 통과 (`php artisan test`).
- 정적 분석·포매터가 있으면 통과 (`phpstan`, `pint`).
