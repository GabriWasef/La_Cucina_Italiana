# 🍝 La Cucina Italiana - Web App E-commerce Ricette

> **Web application Flask per la vendita di ricette complete con ingredienti**

## 📋 Descrizione Progetto

La Cucina Italiana è una piattaforma e-commerce che permette agli utenti di:
- Consultare un catalogo di ricette italiane autentiche
- Visualizzare ingredienti necessari e costi per persona
- Acquistare ricette complete (tutti gli ingredienti nelle quantità corrette)
- Personalizzare il numero di persone
- Abbinare vini consigliati (opzionale)
- Gestire un carrello e completare ordini

## 🎯 Funzionalità Implementate

### ✅ Autenticazione
- Login con email e password
- Sessione persistente
- Logout

### ✅ Visualizzazione Ricette
- Griglia responsive con card ricette
- Filtro per genere (Primi, Secondi, Dolci, etc.)
- Visualizzazione costo per persona
- Dettaglio completo: ingredienti, vini, preparazione

### ✅ Carrello Intelligente
- Aggiunta ricette con numero persone personalizzato
- Selezione vino abbinato (facoltativo)
- Calcolo automatico costi proporzionali
- Rimozione elementi
- Visualizzazione totale complessivo

### ✅ Checkout
- Conferma ordine
- Registrazione nel database
- Svuotamento carrello
- Storico ordini utente

### ✅ Accesso Non Autenticato
- Visualizzazione ricette senza login
- Costi visibili per persona
- Impossibilità di acquistare (richiesto login)

## 🗄️ Architettura Database

### Tabelle Principali
- **Ricetta**: ricette con descrizione e info
- **Genere**: categorie (Primi, Secondi, etc.)
- **Ingrediente**: ingredienti con PREZZO per unità
- **Vino**: vini con descrizione e prezzo
- **Utente**: utenti registrati con nome
- **Ordine**: ordini effettuati
- **OrdineDettaglio**: righe carrello con calcoli

### Modifiche allo Schema Originale
1. ✅ Aggiunta tabella `Ordine` per checkout
2. ✅ Aggiunta tabella `OrdineDettaglio` per dettagli carrello
3. ✅ Campo `prezzo` in `Ingrediente` (FONDAMENTALE)
4. ✅ Campo `prezzo` in `Vino`
5. ✅ Campo `nome` in `Utente` (per visualizzazione)
6. ✅ Campo `persone` in `Ricetta` (base calcolo)

## 🚀 Setup e Installazione

### Prerequisiti
- Python 3.8+
- MySQL (Aiven Cloud)
- Git

### 1. Clone Repository

```bash
git clone <repository-url>
cd la-cucina-italiana
