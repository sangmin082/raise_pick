"""게임 효과음·BGM 합성기.

외부 음원 없이 numpy 로 직접 만든다 (저작권 걱정 없음).
실행: python3 tool/gen_sounds.py  →  assets/sounds/*.wav
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')
rng = np.random.default_rng(42)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack=0.002, decay=8.0):
    x = np.arange(n) / SR
    a = np.clip(x / attack, 0, 1)
    return a * np.exp(-x * decay)


def save(name, sig, gain=0.8):
    sig = np.asarray(sig, dtype=np.float64)
    peak = np.max(np.abs(sig)) or 1
    sig = sig / peak * gain
    # 끝부분 클릭 방지
    fade = min(len(sig), int(SR * 0.01))
    sig[-fade:] *= np.linspace(1, 0, fade)
    data = (sig * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def lowpass(x, alpha):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def clink(base, length=0.14, decay=30):
    x = t(length)
    partials = [(1.0, 1.0), (2.76, 0.5), (5.4, 0.25), (8.9, 0.12)]
    s = sum(a * np.sin(2 * np.pi * base * r * x) for r, a in partials)
    noise = rng.standard_normal(len(x)) * np.exp(-x * 200) * 0.6
    return (s + noise) * env(len(x), 0.001, decay)


def thump(freq=90, length=0.25):
    x = t(length)
    f = freq * np.exp(-x * 8)
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase) * env(len(x), 0.002, 12)


def square(freq, x):
    return np.sign(np.sin(2 * np.pi * freq * x))


def triangle(freq, x):
    return 2 * np.abs(2 * ((x * freq) % 1) - 1) - 1


def note(freq, length, wave_fn=square, decay=4.0, vol=1.0):
    x = t(length)
    return wave_fn(freq, x) * env(len(x), 0.005, decay) * vol


def concat(*parts):
    return np.concatenate(parts)


def mix(*sigs):
    n = max(len(s) for s in sigs)
    out = np.zeros(n)
    for s in sigs:
        out[: len(s)] += s
    return out


def hz(semitones_from_a4):
    return 440.0 * 2 ** (semitones_from_a4 / 12)


def main():
    os.makedirs(OUT, exist_ok=True)

    # 탭: 금속성 "깡" 3종 (조금씩 다른 음높이)
    for i, base in enumerate([1650, 1850, 2050], 1):
        save(f'tap{i}', mix(clink(base), thump(160, 0.08) * 0.5), 0.55)

    # 치명타: 묵직한 타격 + 높은 "깡"
    save('crit', mix(thump(70, 0.35), clink(2400, 0.3, 12) * 0.8,
                     rng.standard_normal(int(SR * 0.3)) * env(int(SR * 0.3), 0.001, 25) * 0.4), 0.8)

    # 바위 파괴: 와르르 (저역 통과 노이즈 + 저음)
    n = int(SR * 0.5)
    rumble = lowpass(rng.standard_normal(n), 0.08) * env(n, 0.003, 7)
    debris = sum(np.roll(clink(900 + 300 * k, 0.12, 40) * 0.3,
                         int(SR * 0.04 * k)) for k in range(4))
    save('break', mix(rumble * 3, thump(60, 0.4), np.pad(debris, (0, n - len(debris)))), 0.85)

    # 코인: 두 음 "띠링"
    save('coin', concat(note(hz(15), 0.06, np.sin if False else triangle, 10),
                        note(hz(22), 0.16, triangle, 12)), 0.5)

    # 황금 바위 / 보물상자: 반짝이는 아르페지오
    arp = [hz(s) for s in (12, 16, 19, 24, 28, 31)]
    save('sparkle', concat(*[note(f, 0.07, triangle, 14) for f in arp]), 0.5)

    # 보스 등장: 낮게 내려가는 경고음
    x = t(0.9)
    f = 220 * np.exp(-x * 1.2)
    boss = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * env(len(x), 0.01, 2.5)
    save('boss', mix(boss * 0.6, thump(50, 0.9)), 0.7)

    # 진화 / 레벨업 팡파레
    fan = concat(note(hz(3), 0.12, square, 6, 0.6), note(hz(7), 0.12, square, 6, 0.6),
                 note(hz(10), 0.12, square, 6, 0.6), note(hz(15), 0.5, square, 3, 0.7))
    save('fanfare', mix(fan, concat(np.zeros(int(SR * 0.36)), note(hz(3), 0.5, triangle, 3))), 0.6)

    # 스킬 발동: 위로 올라가는 휘익
    x = t(0.45)
    f = 300 + 1500 * (x / x[-1]) ** 2
    whoosh = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(x), 0.05, 4)
    air = lowpass(rng.standard_normal(len(x)), 0.3) * np.sin(np.pi * x / x[-1])
    save('skill', mix(whoosh * 0.6, air * 0.8), 0.6)

    # 피버: 빠른 상승 아르페지오 2회
    fever = [hz(s) for s in (0, 4, 7, 12, 16, 19, 24)]
    save('fever', concat(*[note(f, 0.05, square, 10, 0.5) for f in fever * 2]), 0.5)

    # 실패
    save('fail', concat(note(hz(-2), 0.18, square, 6), note(hz(-6), 0.4, square, 3)), 0.5)

    # UI 버튼
    save('click', note(hz(19), 0.04, triangle, 40), 0.35)

    # BGM: 펜타토닉 칩튠 루프 (BPM 112, 8마디)
    bpm = 112
    beat = 60 / bpm
    scale = [0, 2, 4, 7, 9, 12, 14, 16]  # C 메이저 펜타토닉 (A4 기준 -9 = C4)
    melody = [0, 2, 4, 2, 5, 4, 2, -1, 0, 2, 4, 5, 6, 5, 4, -1,
              4, 5, 6, 5, 4, 2, 1, -1, 2, 1, 0, 1, 2, 1, 0, -1]
    lead = []
    for m in melody:
        if m < 0:
            lead.append(np.zeros(int(SR * beat)))
        else:
            lead.append(note(hz(scale[m] - 9), beat, square, 5, 0.18))
    lead = concat(*lead)
    bass_notes = [-21, -21, -16, -16, -19, -19, -14, -21]  # C, C, F, F, D, D, G, C (낮은 옥타브)
    bass = concat(*[concat(note(hz(b), beat * 2, triangle, 1.5, 0.5),
                           note(hz(b + 12), beat * 2, triangle, 1.5, 0.35)) for b in bass_notes])
    n = len(bass)
    hats = np.zeros(n)
    for k in range(int(n / (SR * beat / 2))):
        i = int(k * SR * beat / 2)
        h = rng.standard_normal(int(SR * 0.03)) * env(int(SR * 0.03), 0.001, 120) * 0.08
        hats[i:i + len(h)] += h[: max(0, min(len(h), n - i))]
    bgm = mix(np.pad(lead, (0, max(0, n - len(lead))))[:n], bass, hats)
    save('bgm', bgm, 0.45)

    print('sounds written to', os.path.abspath(OUT))


if __name__ == '__main__':
    main()
