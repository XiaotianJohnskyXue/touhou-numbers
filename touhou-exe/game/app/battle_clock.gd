extends RefCounted
## Presentation clock only; the worker remains the authority for rule time.
## 180 real microseconds equal one internal millisecond in the current pacing.
## Pauses and heavy worker requests are gated by Main before advance().
const USEC_PER_INTERNAL_MS: int = 180
var now_ms: int = 0
var remainder_usec: int = 0

## Return elapsed visual seconds. A rule boundary drops excess wall time;
## waiting for authority must never build a catch-up debt after it replies.
func advance(elapsed_usec: int, rule_boundary: int = -1) -> float:
	var previous: int = now_ms
	remainder_usec += maxi(0, elapsed_usec)
	@warning_ignore("integer_division")
	now_ms += remainder_usec / USEC_PER_INTERNAL_MS
	remainder_usec %= USEC_PER_INTERNAL_MS
	if rule_boundary >= 0:
		now_ms = mini(now_ms, maxi(previous, rule_boundary))
	return float(now_ms - previous) * USEC_PER_INTERNAL_MS / 1000000.0

## Captured paths can be ahead of a light interaction reply. Keep their clock
## monotonic until drained; a new session/phase accepts authority exactly.
func reconcile(authority_ms: int, preserve_ahead: bool, preserve_fraction: bool, drain_ms: int = -1) -> void:
	now_ms = maxi(now_ms, authority_ms) if preserve_ahead else authority_ms
	if drain_ms >= 0:
		now_ms = maxi(now_ms, drain_ms)
	if not preserve_fraction:
		remainder_usec = 0
