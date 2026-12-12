# The HCI Science Behind HumanTyper

HumanTyper models keyboard input from empirical human-computer interaction (HCI) and motor-control research rather than uniform random delays.

## 1. Why `sleep(random(50, 150))` Looks Mechanical

Standard automation scripts emit strictly serial `keyDown → keyUp → wait → keyDown → keyUp` sequences with uniform timing intervals. Real human typing exhibits six distinct biomechanical and cognitive signatures:

1. **Right-Skewed Dwell & Flight Distributions**
   Key hold duration (*dwell time*) and inter-key interval (*IKI / flight time*) follow **log-normal** distributions rather than uniform or symmetric Gaussian distributions.
2. **Hand, Finger, and Bigram Biomechanics**
   As documented in *Observations on Typing from 136 Million Keystrokes* (Dhakal, Feit, Kristensson & Oulasvirta, CHI 2018), typing latency depends strongly on physical hand/finger geometry:
   - **Alternating hands** (e.g., `t-h`, `a-k`): fastest transitions (`~0.82×` baseline).
   - **Same hand, different finger**: baseline speed (`1.00×`).
   - **Same finger, different key** (e.g., `e-d`, `r-f`): slowest transitions (`~1.38×`).
   - **Per-finger dwell**: thumb taps (`Space`) are crisper than pinky reaches (`Shift`, `Return`, `Backspace`).
   - **Frequent bigrams**: high-frequency letter pairs accelerate into short motor bursts.
3. **Rollover Typing (Overlapping Keystrokes)**
   In Rumelhart & Norman's parallel cognitive-motor model (1982) and CHI 2018 empirical data, skilled typists regularly press the next key *before* releasing the previous key (`keyDown(A) → keyDown(B) → keyUp(A) → keyUp(B)`). HumanTyper schedules overlapping events and chronologically sorts the event queue before dispatch.
4. **Tempo Drift (AR(1) Autoregressive Speed)**
   Human typing speed fluctuates smoothly over time rather than jumping independently on every character. HumanTyper maintains an autoregressive `drift` state that gently accelerates during familiar runs and eases off naturally.
5. **Three-Mode Error & Correction Dynamics**
   Instead of random typos, HumanTyper models three realistic error patterns based on physical layout adjacency:
   - **Immediate neighbor slip** (`~45%`): press adjacent key → recognition delay → `Backspace` → intended key.
   - **Delayed overshoot** (`~30%`): press adjacent key, continue 1–2 letters before noticing → recognition delay → accelerating `Backspace` burst → retype cleanly.
   - **Letter transposition** (`~25%`): swap two adjacent lowercase letters (e.g. `teh`) → recognition delay → `Backspace × 2` → intended pair (`the`).
6. **Probabilistic Semantic Thinking Pauses**
   Humans pause intermittently at semantically meaningful boundaries—after block openers (`{`, `:`), assignments (`= `, `return `, `=> `), sentence boundaries, and occasional word transitions—governed by a refractory cooldown so pauses never feel mechanical or repetitive.

## 2. Built-In Cadence Telemetry

HumanTyper's `CadenceAnalyzer` evaluates any generated schedule (via `--dry-run` or `POST /api/preview`) across six quantitative dimensions:

| Metric | What It Measures |
| :--- | :--- |
| **Dwell Variance** | Coefficient of variation (CV) of key-hold durations against natural human range (`~0.16–0.32`). |
| **Flight Fit** | Right-skewness and dispersion (CV) of inter-key intervals. |
| **Timing Entropy** | Normalized Shannon entropy across quantized 25 ms IKI bins. |
| **Correction Ratio** | Natural proportion of realistic typo + backspace corrections. |
| **Burst Regularity** | Ratio of `p90 / p50` inter-key intervals reflecting motor bursts + cognitive pauses. |
| **Rollover Rate** | Presence of overlapping keypresses across alternating-hand transitions. |

## References

- Dhakal, V., Feit, A. M., Kristensson, P. O., & Oulasvirta, A. (2018). *Observations on Typing from 136 Million Keystrokes*. Proceedings of CHI 2018. [DOI: 10.1145/3173574.3174220](https://doi.org/10.1145/3173574.3174220)
- Feit, A. M., Weir, D., & Oulasvirta, A. (2016). *How We Type: Movement Strategies and Performance in Everyday Typing*. Proceedings of CHI 2016.
- Rumelhart, D. E., & Norman, D. A. (1982). *Simulating a Skilled Typist: A Study of Skilled Cognitive-Motor Performance*. Cognitive Science, 6(1), 1–36.
