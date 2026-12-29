<p align="center">
  <img src="logo.jpg" alt="Risen pakiet" width="180">
</p>

# Risen - pakiet PL, grafika Ultra, UI i 3440x1440

Instalator dla **Risen** (Steam, wersja 64-bit z 2023 r.) na monitor **3440x1440 (21:9, 180 Hz)**.

Wersja 2 pobiera mody ze źródeł w trakcie instalacji. Plik instalatora jest mały (ok. 3 MB).

## Pobierz

Wersja gotowa do pobrania jest w zakładce **Releases**: `Risen_Instalator_v2.exe`.
Release buduje się automatycznie przez GitHub Actions z pliku `installer.iss`.

## Opcje ulepszeń (od v2.1)

Instalator ma stronę **Ulepszenia** z ptaszkami:

- **Mod graficzny rvk** - Vulkan, woda, cienie, światło, ray tracing.
- **Ostry obraz: FSR Native AA** - pełna rozdzielczość, ostry ruch, ale ok. 20 FPS na RTX 3070 Laptop.
  Domyślnie WYŁĄCZONE: FSR Quality 1.5x daje ok. 40-60 FPS.
- **Większe czcionki interfejsu** (RisenFontScale).
- **Poprawka 21:9** - HUD i proporcje (VirtalWidth 1820).
- **Kadr (FOV)**: 65 (21:9, domyślny), 75 (oryginalny) lub 60 (wąski).

Zmiana opcji bez deinstalacji: uruchom instalator ponownie. Zobaczy obecne ustawienia gry.
Odznacz lub zaznacz, co chcesz, i kliknij Dalej. Wyłączenie rvk lub czcionek usuwa ich pliki z gry.

## Co robi instalator

1. **Rozdzielczość 3440x1440**, pełny ekran, 180 Hz, FOV 65 (`%LOCALAPPDATA%\Risen\ConfigUser.xml`).
2. **Interfejs pod 21:9** - `VirtalWidth` 1820 w `Aspect16x9` (`data\ini\ConfigDefault*.xml`, `ConfigLocal.xml`).
3. **Polski język** - menu i napisy po polsku (oficjalne polskie napisy są w grze od stycznia 2023). Głos: angielski.
4. **Mod graficzny risen-enhanced-graphics (rvk)** - pobierany z GitHuba:
   nowy renderer Vulkan, lepsza woda, cienie i oświetlenie z ray tracingiem,
   FSR, poprawki fizyki przy wysokim FPS.
   Preset **Ultra** + ray tracing + FSR Quality + V-Sync 180 FPS w `bin\rvk\settings.toml`.
   `object_motion = "all"` - postacie i przedmioty są ostre w ruchu.
5. **Lepszy interfejs (czytelniejsze teksty)** - pobiera **RisenFontScale** (Kanadeforever)
   i **Ultimate ASI Loader** (ThirteenAG). Czcionki menu i opisów są większe i ostrzejsze
   na 3440x1440. Ustawienia: `bin\RisenFontScale.ini`.
6. **Audio** - Risen 2023 ma domyślnie ciche audio (Master 255 ze skali 0-1000).
   Instalator ustawia głośniejsze: Master 765, Effect 600, Music 500, Ambient 500, Speech 765.
7. **Polski dubbing (opcjonalnie)** - jeśli obok instalatora leży plik `*.pak` z dubbingiem,
   instalator wgrywa go do `data\compiled` (stary plik dostaje `.bak`).

## Jak zainstalować

1. Pobierz `Risen_Instalator_v2.exe` z Releases.
2. Uruchom go i wskaż folder gry (domyślnie `...\Steam\steamapps\common\Risen`).
3. Wybierz ulepszenia i kadr (FOV). Instalator sam pobierze mody z GitHuba.
4. Uruchom grę ze Steam. W grze **F11** otwiera panel ustawień rvk.
5. Pierwsze uruchomienie trwa dłużej (kompilacja shaderów).

Instalator robi kopie ustawień (`*.bak`) i ma deinstalator.

## Polski dubbing - status

- **Oficjalne polskie napisy**: tak, od aktualizacji Steam ze stycznia 2023.
- **Polski głos (dubbing)**: nie istnieje publiczny działający dubbing do wersji 2023.
  Gra ma głosy angielskie, a polski tekst (napisy i menu).
- **Dubbing AI (fanowski, kanał Risen-Spolszczenie)**: link do pobrania (mega.nz) nie działa,
  folder został usunięty.
- **Profesjonalny dubbing fanowski (Bractwo Spolszczenia)**: nagrania były gotowe w ok. 95%
  (lipiec 2026), premiera i pliki nie zostały jeszcze opublikowane.

Gdy dubbing się pojawi: połóż jego plik `.pak` obok instalatora i uruchom go ponownie.

## Ręczne włączanie / wyłączanie

| Element | Włącz | Wyłącz |
|---|---|---|
| Grafika rvk | `bin\d3d9.dll` + `bin\rvk\` | usuń te pliki |
| Większe czcionki | `Enabled=1` w `bin\RisenFontScale.ini` | `Enabled=0` lub usuń `RisenFontScale.asi`, `RisenFontScale.ini`, `dinput8.dll` |
| Interfejs 21:9 | `VirtalWidth="1820"` | `*.bak` w `data\ini` |
| FSR ostry/wydajny | `mode = "native_aa"` | `mode = "quality"` w `bin\rvk\settings.toml` |

## Źródła i licencje

- [kirides/rvk](https://github.com/kirides/rvk) (MIT) - renderer Vulkan i ulepszenia grafiki.
- [Kanadeforever/GameFixMods](https://github.com/Kanadeforever/GameFixMods) - RisenFontScale.
- [ThirteenAG/Ultimate-ASI-Loader](https://github.com/ThirteenAG/Ultimate-ASI-Loader) - loader wtyczek ASI.
- [Inno Setup](https://jrsoftware.org/isinfo.php) - kompilator instalatora.
- Logotyp: grafika generowana skryptem `files/make_icon.py`.

## Budowanie instalatora

Wymagany Inno Setup 7 (funkcje pobierania i rozpakowywania archiwów). Ikona powstaje z `logo.jpg`.

```powershell
iscc installer.iss
```

Wynik: `dist\Risen_Instalator_v2.exe`.
