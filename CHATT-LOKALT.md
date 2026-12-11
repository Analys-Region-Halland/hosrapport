# Chatten i rapporten: köra lokalt

Chatten "✦ Fråga" svarar på frågor om kapitlet med Claude Haiku 5.5. Den fungerar bara i dev-servern på din egen dator. API-nyckeln ligger i `app/.env.local` och kommer aldrig in i git eller i webbläsaren.

## 1. Skapa API-nyckeln (en gång)

1. Gå till **platform.claude.com**, välj **API Keys** och sedan **Create Key**. Kopiera nyckeln. Kontot behöver krediter under **Billing**.
2. Tryck **Win+R**, klistra in raden nedan och tryck Enter. Svara **Ja** när Anteckningar frågar om den ska skapa filen.
   ```
   notepad "C:\Users\rrn508\OneDrive - Region Halland\Robin\projekt2026\hosrapport\app\.env.local"
   ```
3. Skriv in den här raden med din nyckel efter `=`, spara med Ctrl+S och stäng:
   ```
   ANTHROPIC_API_KEY=sk-ant-...
   ```

Klistra aldrig in nyckeln i en chatt, ett mejl eller en fil som checkas in.

## 2. Starta dev-servern

```
cd "C:\Users\rrn508\OneDrive - Region Halland\Robin\projekt2026\hosrapport\app"
npm run dev
```

Öppna http://localhost:5173/#/kapitel/tillganglighet?vy=manad och klicka på **✦ Fråga** uppe till höger. Knappen finns på alla kapitelsidor.

- Stäng servern med Ctrl+C.
- Servern läser nyckeln när den startar. Om du ändrar `.env.local` måste servern startas om.
- Varje svar ger en rad i terminalen med antal tokens och ungefärlig kostnad i dollar. En första fråga om ett kapitel kostar ungefär 0,3 cent, och följdfrågor kostar ungefär en tiondel av det.

## Om något går fel

| Meddelandet i panelen | Gör så här |
|---|---|
| "Chattservern saknar API-nyckel" | Kontrollera att filen heter `.env.local` (inte `.env.local.txt`) och ligger i `app`. Starta om servern. |
| "Chattservern har ingen giltig API-nyckel" | Nyckeln är fel eller borttagen. Skapa en ny. |
| "Chattservern når inte Claude just nu" | Regionens nätverk eller proxy stoppar troligen anropet till Anthropic. |

## Var koden finns

| Fil | Vad |
|---|---|
| `app/server/chatt.ts` | Serverdelen: anropet till Claude och instruktionerna till boten |
| `app/server/chattVite.ts` | Kopplar serverdelen till dev-servern på `/api/chatt` |
| `app/src/chatt/kontext.ts` | Gör kapitlets data till text som boten svarar ur |
| `app/src/chatt/Chatt.tsx` | Panelen |
