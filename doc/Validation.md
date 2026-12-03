# Release validation / Validação da release

Preview 1.0.8: user confirmed successful operation on Windows Server 2016. RC1 is not yet runtime-tested.

- [ ] Parse script with Windows PowerShell 5.1 parser.
- [ ] Run RC1 on Windows Server 2016, 2019, 2022 and 2025.
- [ ] Compare counts with native commands; test empty and unavailable sources.
- [ ] Test without IIS/DNS modules and with denied DNS access.
- [ ] Test locked IIS logs, event limits and retention warnings.
- [ ] Verify HTML language, theme, search, sort, pagination and print.
- [ ] Verify CSV/JSON exports and sensitive-data handling.
- [ ] Test high-volume logs and report performance.
- [ ] Sanitize screenshots and example report before publishing.

Static check performed: embedded JavaScript parsed by Node after PowerShell dollar escaping was removed. No Windows runtime available for this packaging step.
