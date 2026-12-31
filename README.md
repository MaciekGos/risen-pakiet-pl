<p align="center">
  <img src="logo.jpg" alt="Risen pakiet" width="180">
</p>

# Risen - pakiet PL, grafika Ultra, UI i 3440x1440

Instalator dla **Risen** (Steam, wersja 64-bit z 2023 r.) na monitor **3440x1440 (21:9, 180 Hz)**.

Wersja 2.3 pobiera mody ze źródeł w trakcie instalacji. Plik instalatora jest mały (ok. 3 MB).

## Pobierz

Wersja gotowa do pobrania jest w zakładce **Releases**: `Risen_Instalator_v2.exe`.
Release buduje się automatycznie przez GitHub Actions z pliku `installer.iss`.

## Opcje ulepszen

Instalator ma strone **Ulepszenia** z ptaszkami:

- **Mod graficzny rvk** - Vulkan, woda, cienie, swiatlo, ray tracing.
- **Ostry obraz: FSR Native AA** - pelna rozdzielczosc, ostry ruch, ale ok. 20 FPS na RTX 3070 Laptop.
  Domyslnie WYLACZONE: FSR Quality 1.5x daje ok. 40-60 FPS.
- **Wieksze czcionki interfejsu** (RisenFontScale).
- **Poprawka 21:9** - HUD i proporcje (VirtalWidth 1835).
- **Polski dubbing (AI)** - polskie glosy postaci (kanal Risen-Spolszczenie). Pobiera ok. 455 MB z MEGA.
- **Kadr (FOV)**: 65 (21:9, domyslny), 75 (oryginalny) lub 60 (waski).

Zmiana opcji bez deinstalacji: uruchom instalator ponownie. Zobaczy obecne ustawienia gry.
Odznacz lub zaznacz, co chcesz, i kliknij Dalej. Wylaczenie rvk, czcionek albo dubbingu usuwa ich pliki z gry.

## Co robi instalator

1. **Rozdzielczość 3440x1440**, pełny ekran, 180 Hz (`%LOCALAPPDATA%\Risen\ConfigUser.xml`).
   Włącza też **V-Sync** i **limit 60 FPS** (`Vsync="true"`, `Timer MaxFPS="60"`).
   To usuwa drgający obraz przy 180 Hz: trawę ciemniejącą w ruchu i kamerę podskakującą przy chodzeniu.
2. **Interfejs pod 21:9** - `VirtalWidth` 1835 w `Aspect16x9` (`data\ini\ConfigDefault*.xml`, `ConfigLocal.xml`).
3. **Polski język** - menu i napisy po polsku (oficjalne polskie napisy są w grze od stycznia 2023).
   Z polskim dubbingiem (AI) głos jest polski, a napisy polskie.
4. **Mod graficzny risen-enhanced-graphics (rvk)** - pobierany z GitHuba:
   nowy renderer Vulkan, lepsza woda, cienie i oświetlenie z ray tracingiem,
   FSR, poprawki fizyki przy wysokim FPS.
   Preset **Ultra** + ray tracing + FSR Quality + V-Sync 180 FPS w `bin\rvk\settings.toml`.
5. **Lepszy interfejs (czytelniejsze teksty)** - pobiera **RisenFontScale** (Kanadeforever)
   i **Ultimate ASI Loader** (ThirteenAG). Czcionki menu i opisów są większe i ostrzejsze
   na 3440x1440. Ustawienia: `bin\RisenFontScale.ini`.
6. **Audio** - Risen 2023 ma domyslnie ciche audio (Master 255 ze skali 0-1000).
   Instalator ustawia glosniejsze: Master 765, Effect 600, Music 500, Ambient 500, Speech 765.
7. **Polski dubbing (AI)** - pobiera z MEGA `strings.p00` i `speech_english.p00` (ok. 455 MB)
   i wgrywa je do `data\compiled` (pomocnik `MegaGet.exe` pobiera i odszyfrowuje pliki).
   Dubbing wykonał fan (kanał YouTube **Risen-Spolszczenie**) przy pomocy sztucznej inteligencji.
   Jeśli obok instalatora leży dodatkowy plik `*.pak` z dubbingiem, też zostanie wgrany.

## Jak zainstalować

1. Pobierz `Risen_Instalator_v2.exe` z Releases.
2. Uruchom go i wskaż folder gry (domyślnie `...\Steam\steamapps\common\Risen`).
3. Instalator sam pobierze mody (potrzebny internet).
4. Uruchom grę ze Steam. W grze **F11** otwiera panel ustawień rvk.
5. Pierwsze uruchomienie trwa dłużej (kompilacja shaderów).

Instalator robi kopie ustawień (`*.bak`) i ma deinstalator.

## Polski dubbing - status

- **Oficjalne polskie napisy**: tak, od aktualizacji Steam ze stycznia 2023.
- **Dubbing AI (fanowski, kanał Risen-Spolszczenie)**: tak, istnieje i jest w instalatorze
  jako opcja (domyślnie włączona). Mowa postaci jest po polsku.
- **Profesjonalny dubbing fanowski (Bractwo Spolszczenia)**: nagrania były gotowe w ok. 95%
  (lipiec 2026), premiera i pliki nie zostały jeszcze opublikowane.

## Recznie wlaczanie / wylaczanie

| Element | Wlacz | Wylacz |
|---|---|---|
| Grafika rvk | `bin\d3d9.dll` + `bin\rvk\` | usun te pliki |
| Wieksze czcionki | `Enabled=1` w `bin\RisenFontScale.ini` | `Enabled=0` lub usun `RisenFontScale.asi`, `RisenFontScale.ini`, `dinput8.dll` |
| Interfejs 21:9 | `VirtalWidth="1835"` | `*.bak` w `data\ini` |
| Dubbing AI | pliki `strings.p00` i `speech_english.p00` w `data\compiled` | usun te pliki |

## Znany problem

Napisy i etykiety obiektów w świecie gry (np. nazwy przedmiotów) są rozciągnięte w poziomie
na 21:9 (ok. 1,34x). To wada silnika gry: tekst jest rysowany w natywnym rozmiarze i rozciągany
w poziomie. Nie da się jej poprawić plikami konfiguracyjnymi. Opcja „Poprawka 21:9” poprawia HUD i menu.

## Zrodla i licencje

- [kirides/rvk](https://github.com/kirides/rvk) (MIT) - renderer Vulkan i ulepszenia grafiki.
- [Kanadeforever/GameFixMods](https://github.com/Kanadeforever/GameFixMods) - RisenFontScale.
- [ThirteenAG/Ultimate-ASI-Loader](https://github.com/ThirteenAG/Ultimate-ASI-Loader) - loader wtyczek ASI.
- [Risen-Spolszczenie](https://www.youtube.com/@Risen-Spolszczenie) - polski dubbing AI (glosy generowane przez AI).
- [Inno Setup](https://jrsoftware.org/isinfo.php) - kompilator instalatora.
- Logotyp: grafika wygenerowana na potrzeby projektu.

## Budowanie instalatora

Wymagany Inno Setup 7 (funkcje pobierania i rozpakowywania archiwow). Ikona powstaje z `logo.jpg`.
Pomocnik `files\MegaGet.exe` buduje sie z `files\MegaGet.cs` (csc.exe z .NET Framework 4).

```powershell
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /optimize+ /out:files\MegaGet.exe files\MegaGet.cs
iscc installer.iss
```

Wynik: `dist\Risen_Instalator_v2.exe`.
