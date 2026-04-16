# RealEstate Listings

Full-stack Java (Spring Boot + Thymeleaf + H2) app for property buy/sell flows with captcha verification.

## Run

```bash
mvn spring-boot:run
```

Then open `http://localhost:8080` and register a user to log in.

## Quick setup (no packages installed)
Use the OS-specific setup script to install Java 17 + Maven and build the app:
- macOS/Linux: `./setup.sh`
- Windows (PowerShell): `./setup.ps1`

## Notes
- Upload images directly in the sell form. Files are stored in the `uploads/` folder.
- Sample listings are preloaded into H2 on startup.
- Hyderabad area market-value-per-sq-ft rates are read from `src/main/resources/data/hyderabad_land_prices.json`.
