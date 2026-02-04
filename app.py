# =====================================================
# LA CUCINA ITALIANA - Flask Backend
# File: app.py
# =====================================================

from flask import Flask, render_template, request, jsonify, session, redirect, url_for
import mysql.connector
from mysql.connector import Error
from decimal import Decimal
import os
from dotenv import load_dotenv
from functools import wraps

# Carica variabili d'ambiente
load_dotenv()

app = Flask(__name__)
app.secret_key = os.getenv('SECRET_KEY', 'chiave_segreta_molto_sicura_cambiamela')

# =====================================================
# CONFIGURAZIONE DATABASE AIVEN
# =====================================================
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'your-aiven-mysql-host.aivencloud.com'),
    'port': int(os.getenv('DB_PORT', 00000)),
    'user': os.getenv('DB_USER', 'your_db_user'),
    'password': os.getenv('DB_PASSWORD', 'your_db_password'),
    'database': os.getenv('DB_NAME', 'your_db_name'),
    'ssl_disabled': False,
    'ssl_ca': None  # Aiven gestisce SSL automaticamente
}

# =====================================================
# UTILITY: Connessione Database
# =====================================================
def get_db_connection():
    """
    Crea e restituisce una connessione al database MySQL.
    Gestisce automaticamente SSL per Aiven.
    """
    try:
        connection = mysql.connector.connect(**DB_CONFIG)
        if connection.is_connected():
            return connection
    except Error as e:
        print(f"❌ Errore connessione database: {e}")
        return None

def convert_decimal(obj):
    """
    Converte oggetti Decimal in float per JSON serialization.
    """
    if isinstance(obj, Decimal):
        return float(obj)
    raise TypeError

# =====================================================
# DECORATOR: Richiede Autenticazione
# =====================================================
def login_required(f):
    """
    Decorator per proteggere le route che richiedono login.
    """
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session:
            return jsonify({'success': False, 'message': 'Autenticazione richiesta'}), 401
        return f(*args, **kwargs)
    return decorated_function

# =====================================================
# ROUTE: Homepage
# =====================================================
@app.route('/')
def index():
    """
    Pagina principale della web app.
    """
    return render_template('index.html')

# =====================================================
# API: Login
# =====================================================
@app.route('/api/login', methods=['POST'])
def login():
    """
    Autentica l'utente e crea una sessione.
    
    Body JSON:
    {
        "email": "mario.rossi@email.it",
        "password": "password123"
    }
    
    Risposta:
    {
        "success": true,
        "user": {"id": 1, "nome": "Mario Rossi", "email": "..."}
    }
    """
    try:
        data = request.get_json()
        email = data.get('email')
        password = data.get('password')
        
        if not email or not password:
            return jsonify({'success': False, 'message': 'Email e password richiesti'}), 400
        
        connection = get_db_connection()
        if not connection:
            return jsonify({'success': False, 'message': 'Errore connessione database'}), 500
        
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            "SELECT idUtente, nome, email FROM Utente WHERE email = %s AND password = %s",
            (email, password)
        )
        user = cursor.fetchone()
        
        cursor.close()
        connection.close()
        
        if user:
            # Crea sessione
            session['user_id'] = user['idUtente']
            session['user_nome'] = user['nome']
            session['user_email'] = user['email']
            
            return jsonify({
                'success': True,
                'user': {
                    'id': user['idUtente'],
                    'nome': user['nome'],
                    'email': user['email']
                }
            })
        else:
            return jsonify({'success': False, 'message': 'Credenziali non valide'}), 401
            
    except Exception as e:
        print(f"❌ Errore login: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# API: Logout
# =====================================================
@app.route('/api/logout', methods=['POST'])
def logout():
    """
    Distrugge la sessione utente.
    """
    session.clear()
    return jsonify({'success': True, 'message': 'Logout effettuato'})

# =====================================================
# API: Stato Autenticazione
# =====================================================
@app.route('/api/auth/status', methods=['GET'])
def auth_status():
    """
    Verifica se l'utente è autenticato.
    
    Risposta:
    {
        "authenticated": true,
        "user": {"id": 1, "nome": "Mario", "email": "..."}
    }
    """
    if 'user_id' in session:
        return jsonify({
            'authenticated': True,
            'user': {
                'id': session['user_id'],
                'nome': session['user_nome'],
                'email': session['user_email']
            }
        })
    else:
        return jsonify({'authenticated': False})

# =====================================================
# API: Lista Generi
# =====================================================
@app.route('/api/generi', methods=['GET'])
def get_generi():
    """
    Restituisce tutti i generi di ricette.
    
    Risposta:
    {
        "success": true,
        "generi": [{"idGenere": 1, "nomeGenere": "Primi Piatti"}, ...]
    }
    """
    try:
        connection = get_db_connection()
        if not connection:
            return jsonify({'success': False, 'message': 'Errore connessione database'}), 500
        
        cursor = connection.cursor(dictionary=True)
        cursor.execute("SELECT idGenere, nomeGenere FROM Genere ORDER BY nomeGenere")
        generi = cursor.fetchall()
        
        cursor.close()
        connection.close()
        
        return jsonify({'success': True, 'generi': generi})
        
    except Exception as e:
        print(f"❌ Errore recupero generi: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# API: Lista Ricette (con filtro genere opzionale)
# =====================================================
@app.route('/api/ricette', methods=['GET'])
def get_ricette():
    """
    Restituisce tutte le ricette con costo per persona.
    Query parameter opzionale: genere_id
    
    Esempio: /api/ricette?genere_id=1
    
    Risposta:
    {
        "success": true,
        "ricette": [
            {
                "idRicetta": 1,
                "titolo": "Carbonara",
                "descrizione": "...",
                "costoPerPersona": 3.50,
                "immagine": "https://...",
                "generi": "Primi Piatti",
                "tempoCottura": 15,
                "difficolta": "media"
            },
            ...
        ]
    }
    """
    try:
        genere_id = request.args.get('genere_id', type=int)
        
        connection = get_db_connection()
        if not connection:
            return jsonify({'success': False, 'message': 'Errore connessione database'}), 500
        
        cursor = connection.cursor(dictionary=True)
        
        # FIX: Query corretta - calcolo costo separato dai generi per evitare duplicazioni
        # Il problema era che JOIN con RicettaGenere duplicava le righe quando una ricetta
        # ha più generi, causando un costo moltiplicato per il numero di generi
        query = """
            SELECT 
                r.idRicetta,
                r.titolo,
                r.descrizionePreparazione,
                r.tempoCottura,
                r.difficolta,
                r.persone AS personeBase,
                (SELECT SUM(ri2.quantita * i2.prezzoUnitario) 
                 FROM RicettaIngrediente ri2 
                 JOIN Ingrediente i2 ON ri2.idIngrediente = i2.idIngrediente 
                 WHERE ri2.idRicetta = r.idRicetta) AS costoTotale,
                (SELECT SUM(ri2.quantita * i2.prezzoUnitario) / r.persone 
                 FROM RicettaIngrediente ri2 
                 JOIN Ingrediente i2 ON ri2.idIngrediente = i2.idIngrediente 
                 WHERE ri2.idRicetta = r.idRicetta) AS costoPerPersona,
                (SELECT GROUP_CONCAT(DISTINCT g2.nomeGenere SEPARATOR ', ') 
                 FROM RicettaGenere rg2 
                 JOIN Genere g2 ON rg2.idGenere = g2.idGenere 
                 WHERE rg2.idRicetta = r.idRicetta) AS generi,
                (SELECT url FROM Media WHERE idRicetta = r.idRicetta AND principale = TRUE LIMIT 1) AS immagine
            FROM Ricetta r
        """
        
        # Filtro genere se specificato
        if genere_id:
            query += f" WHERE r.idRicetta IN (SELECT idRicetta FROM RicettaGenere WHERE idGenere = {genere_id})"
        
        query += " ORDER BY r.titolo"
        
        cursor.execute(query)
        ricette = cursor.fetchall()
        
        # Converti Decimal in float
        for ricetta in ricette:
            ricetta['costoTotale'] = float(ricetta['costoTotale']) if ricetta['costoTotale'] else 0.0
            ricetta['costoPerPersona'] = float(ricetta['costoPerPersona']) if ricetta['costoPerPersona'] else 0.0
        
        cursor.close()
        connection.close()
        
        return jsonify({'success': True, 'ricette': ricette})
        
    except Exception as e:
        print(f"❌ Errore recupero ricette: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# API: Dettaglio Ricetta
# =====================================================
@app.route('/api/ricette/<int:ricetta_id>', methods=['GET'])
def get_ricetta_dettaglio(ricetta_id):
    """
    Restituisce i dettagli completi di una ricetta.
    
    Risposta include:
    - Informazioni base ricetta
    - Lista ingredienti con quantità
    - Vini abbinati
    - Costo per persona
    """
    try:
        connection = get_db_connection()
        if not connection:
            return jsonify({'success': False, 'message': 'Errore connessione database'}), 500
        
        cursor = connection.cursor(dictionary=True)
        
        # Informazioni base ricetta
        cursor.execute("""
            SELECT 
                r.*,
                (SELECT url FROM Media WHERE idRicetta = r.idRicetta AND principale = TRUE LIMIT 1) AS immagine,
                GROUP_CONCAT(DISTINCT g.nomeGenere SEPARATOR ', ') AS generi
            FROM Ricetta r
            LEFT JOIN RicettaGenere rg ON r.idRicetta = rg.idRicetta
            LEFT JOIN Genere g ON rg.idGenere = g.idGenere
            WHERE r.idRicetta = %s
            GROUP BY r.idRicetta
        """, (ricetta_id,))
        ricetta = cursor.fetchone()
        
        if not ricetta:
            return jsonify({'success': False, 'message': 'Ricetta non trovata'}), 404
        
        # Ingredienti
        cursor.execute("""
            SELECT 
                i.nomeIngrediente,
                ri.quantita,
                ri.unitaMisura,
                i.prezzoUnitario,
                ri.quantita * i.prezzoUnitario AS costoIngrediente
            FROM RicettaIngrediente ri
            JOIN Ingrediente i ON ri.idIngrediente = i.idIngrediente
            WHERE ri.idRicetta = %s
        """, (ricetta_id,))
        ingredienti = cursor.fetchall()
        
        # Converti Decimal
        for ing in ingredienti:
            ing['prezzoUnitario'] = float(ing['prezzoUnitario'])
            ing['costoIngrediente'] = float(ing['costoIngrediente'])
        
        # Calcola costo totale
        costoTotale = sum(ing['costoIngrediente'] for ing in ingredienti)
        costoPerPersona = costoTotale / ricetta['persone'] if ricetta['persone'] > 0 else 0
        
        # Vini abbinati
        cursor.execute("""
            SELECT 
                v.idVino,
                v.nomeVino,
                v.descrizione,
                v.tipo,
                v.regione,
                v.prezzo,
                rv.annata
            FROM RicettaVino rv
            JOIN Vino v ON rv.idVino = v.idVino
            WHERE rv.idRicetta = %s
        """, (ricetta_id,))
        vini = cursor.fetchall()
        
        # Converti Decimal per vini
        for vino in vini:
            vino['prezzo'] = float(vino['prezzo']) if vino['prezzo'] else 0.0
        
        cursor.close()
        connection.close()
        
        return jsonify({
            'success': True,
            'ricetta': ricetta,
            'ingredienti': ingredienti,
            'vini': vini,
            'costoTotale': float(costoTotale),
            'costoPerPersona': float(costoPerPersona)
        })
        
    except Exception as e:
        print(f"❌ Errore dettaglio ricetta: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# API: Calcola Costo Ricetta per N Persone
# =====================================================
@app.route('/api/ricette/<int:ricetta_id>/calcola-costo', methods=['POST'])
def calcola_costo(ricetta_id):
    """
    Calcola il costo di una ricetta per un numero specifico di persone.
    
    Body JSON:
    {
        "numeroPersone": 6,
        "includiVino": true,
        "idVino": 2
    }
    
    Risposta:
    {
        "success": true,
        "costoRicetta": 21.00,
        "costoVino": 25.00,
        "costoTotale": 46.00,
        "numeroPersone": 6
    }
    """
    try:
        data = request.get_json()
        
        # FIX: Validazione robusta di numero_persone
        numero_persone_raw = data.get('numeroPersone', 1)
        try:
            numero_persone = int(numero_persone_raw)
        except (TypeError, ValueError):
            numero_persone = 1
        
        # FIX: Assicurati che sia almeno 1
        if numero_persone < 1:
            numero_persone = 1
        
        includi_vino = data.get('includiVino', False)
        
        # FIX: Validazione robusta di id_vino
        id_vino_raw = data.get('idVino')
        id_vino = None
        if id_vino_raw is not None:
            try:
                id_vino = int(id_vino_raw)
                if id_vino < 1:
                    id_vino = None
            except (TypeError, ValueError):
                id_vino = None
        
        connection = get_db_connection()
        if not connection:
            return jsonify({'success': False, 'message': 'Errore connessione database'}), 500
        
        cursor = connection.cursor(dictionary=True)
        
        # Costo base ricetta
        cursor.execute("""
            SELECT 
                r.persone AS personeBase,
                SUM(ri.quantita * i.prezzoUnitario) AS costoBase
            FROM Ricetta r
            JOIN RicettaIngrediente ri ON r.idRicetta = ri.idRicetta
            JOIN Ingrediente i ON ri.idIngrediente = i.idIngrediente
            WHERE r.idRicetta = %s
            GROUP BY r.idRicetta, r.persone
        """, (ricetta_id,))
        
        result = cursor.fetchone()
        
        if not result:
            cursor.close()
            connection.close()
            return jsonify({'success': False, 'message': 'Ricetta non trovata'}), 404
        
        # FIX: Gestione robusta dei valori dal database
        persone_base = result.get('personeBase')
        costo_base_raw = result.get('costoBase')
        
        # FIX: Validazione persone_base
        if persone_base is None or persone_base < 1:
            persone_base = 1
        else:
            persone_base = int(persone_base)
        
        # FIX: Validazione costo_base (può essere Decimal)
        if costo_base_raw is None:
            costo_base = 0.0
        else:
            costo_base = float(costo_base_raw)
        
        # FIX: Calcola costo proporzionale con divisione float esplicita
        costo_ricetta = costo_base * (float(numero_persone) / float(persone_base))
        
        # Costo vino (opzionale)
        costo_vino = 0.0
        # FIX: Verifica sia includi_vino che id_vino valido
        if includi_vino and id_vino is not None and id_vino > 0:
            cursor.execute("SELECT prezzo FROM Vino WHERE idVino = %s", (id_vino,))
            vino = cursor.fetchone()
            if vino and vino.get('prezzo') is not None:
                costo_vino = float(vino['prezzo'])
        
        costo_totale = costo_ricetta + costo_vino
        
        cursor.close()
        connection.close()
        
        return jsonify({
            'success': True,
            'costoRicetta': round(costo_ricetta, 2),
            'costoVino': round(costo_vino, 2),
            'costoTotale': round(costo_totale, 2),
            'numeroPersone': numero_persone
        })
        
    except Exception as e:
        print(f"❌ Errore calcolo costo: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# API: Aggiungi al Carrello (Sessione Temporanea)
# =====================================================
@app.route('/api/carrello/aggiungi', methods=['POST'])
@login_required
def aggiungi_carrello():
    """
    Aggiunge una ricetta al carrello dell'utente (in sessione).
    
    Body JSON:
    {
        "idRicetta": 1,
        "numeroPersone": 4,
        "idVino": 2 (opzionale)
    }
    """
    try:
        data = request.get_json()
        id_ricetta = data.get('idRicetta')
        numero_persone = data.get('numeroPersone', 1)
        id_vino = data.get('idVino')
        
        if not id_ricetta or numero_persone < 1:
            return jsonify({'success': False, 'message': 'Dati non validi'}), 400
        
        # Inizializza carrello in sessione se non esiste
        if 'carrello' not in session:
            session['carrello'] = []
        
        # Calcola costi
        connection = get_db_connection()
        cursor = connection.cursor(dictionary=True)
        
        # Info ricetta e costo
        cursor.execute("""
            SELECT 
                r.idRicetta,
                r.titolo,
                r.persone AS personeBase,
                SUM(ri.quantita * i.prezzoUnitario) AS costoBase,
                (SELECT url FROM Media WHERE idRicetta = r.idRicetta AND principale = TRUE LIMIT 1) AS immagine
            FROM Ricetta r
            JOIN RicettaIngrediente ri ON r.idRicetta = ri.idRicetta
            JOIN Ingrediente i ON ri.idIngrediente = i.idIngrediente
            WHERE r.idRicetta = %s
            GROUP BY r.idRicetta
        """, (id_ricetta,))
        ricetta = cursor.fetchone()
        
        if not ricetta:
            return jsonify({'success': False, 'message': 'Ricetta non trovata'}), 404
        
        persone_base = ricetta['personeBase']
        costo_base = float(ricetta['costoBase'])
        costo_ricetta = costo_base * (numero_persone / persone_base)
        
        # Info vino se richiesto
        vino_info = None
        costo_vino = 0.0
        if id_vino:
            cursor.execute("SELECT idVino, nomeVino, prezzo FROM Vino WHERE idVino = %s", (id_vino,))
            vino = cursor.fetchone()
            if vino:
                vino_info = {
                    'idVino': vino['idVino'],
                    'nomeVino': vino['nomeVino']
                }
                costo_vino = float(vino['prezzo'])
        
        cursor.close()
        connection.close()
        
        # Aggiungi al carrello
        item_carrello = {
            'idRicetta': id_ricetta,
            'titolo': ricetta['titolo'],
            'immagine': ricetta['immagine'],
            'numeroPersone': numero_persone,
            'costoRicetta': round(costo_ricetta, 2),
            'vino': vino_info,
            'costoVino': round(costo_vino, 2),
            'costoTotale': round(costo_ricetta + costo_vino, 2)
        }
        
        session['carrello'].append(item_carrello)
        session.modified = True
        
        return jsonify({
            'success': True,
            'message': 'Ricetta aggiunta al carrello',
            'carrello': session['carrello']
        })
        
    except Exception as e:
        print(f"❌ Errore aggiunta carrello: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# API: Visualizza Carrello
# =====================================================
@app.route('/api/carrello', methods=['GET'])
@login_required
def get_carrello():
    """
    Restituisce il contenuto del carrello dell'utente.
    
    Risposta:
    {
        "success": true,
        "carrello": [...],
        "totale": 123.50
    }
    """
    carrello = session.get('carrello', [])
    totale = sum(item['costoTotale'] for item in carrello)
    
    return jsonify({
        'success': True,
        'carrello': carrello,
        'totale': round(totale, 2)
    })

# =====================================================
# API: Rimuovi dal Carrello
# =====================================================
@app.route('/api/carrello/rimuovi/<int:index>', methods=['DELETE'])
@login_required
def rimuovi_carrello(index):
    """
    Rimuove un elemento dal carrello per indice.
    """
    try:
        carrello = session.get('carrello', [])
        
        if 0 <= index < len(carrello):
            carrello.pop(index)
            session['carrello'] = carrello
            session.modified = True
            
            return jsonify({
                'success': True,
                'message': 'Elemento rimosso',
                'carrello': carrello
            })
        else:
            return jsonify({'success': False, 'message': 'Indice non valido'}), 400
            
    except Exception as e:
        print(f"❌ Errore rimozione carrello: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# API: Checkout - Conferma Ordine
# =====================================================
@app.route('/api/checkout', methods=['POST'])
@login_required
def checkout():
    """
    Conferma l'ordine, registra nel database e svuota il carrello.
    
    Risposta:
    {
        "success": true,
        "idOrdine": 123,
        "message": "Ordine confermato!"
    }
    """
    try:
        carrello = session.get('carrello', [])
        
        if not carrello:
            return jsonify({'success': False, 'message': 'Carrello vuoto'}), 400
        
        # Calcola totale
        totale = sum(item['costoTotale'] for item in carrello)
        
        connection = get_db_connection()
        if not connection:
            return jsonify({'success': False, 'message': 'Errore connessione database'}), 500
        
        cursor = connection.cursor()
        
        # Inserisci ordine
        cursor.execute("""
            INSERT INTO Ordine (idUtente, totale, stato)
            VALUES (%s, %s, 'in_preparazione')
        """, (session['user_id'], totale))
        
        id_ordine = cursor.lastrowid
        
        # Inserisci dettagli ordine
        for item in carrello:
            id_vino = item['vino']['idVino'] if item['vino'] else None
            costo_vino = item['costoVino'] if item['vino'] else 0.0
            
            cursor.execute("""
                INSERT INTO OrdineDettaglio 
                (idOrdine, idRicetta, numeroPersone, costoRicetta, idVino, costoVino)
                VALUES (%s, %s, %s, %s, %s, %s)
            """, (
                id_ordine,
                item['idRicetta'],
                item['numeroPersone'],
                item['costoRicetta'],
                id_vino,
                costo_vino
            ))
        
        connection.commit()
        cursor.close()
        connection.close()
        
        # Svuota carrello
        session['carrello'] = []
        session.modified = True
        
        return jsonify({
            'success': True,
            'idOrdine': id_ordine,
            'totale': round(totale, 2),
            'message': f'Ordine #{id_ordine} confermato! Il corriere consegnerà gli ingredienti a breve.'
        })
        
    except Exception as e:
        print(f"❌ Errore checkout: {e}")
        return jsonify({'success': False, 'message': 'Errore durante il checkout'}), 500

# =====================================================
# API: Storico Ordini Utente
# =====================================================
@app.route('/api/ordini', methods=['GET'])
@login_required
def get_ordini():
    """
    Restituisce lo storico degli ordini dell'utente autenticato.
    """
    try:
        connection = get_db_connection()
        if not connection:
            return jsonify({'success': False, 'message': 'Errore connessione database'}), 500
        
        cursor = connection.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT 
                o.idOrdine,
                o.dataOrdine,
                o.totale,
                o.stato,
                COUNT(od.idDettaglio) AS numeroRicette
            FROM Ordine o
            LEFT JOIN OrdineDettaglio od ON o.idOrdine = od.idOrdine
            WHERE o.idUtente = %s
            GROUP BY o.idOrdine
            ORDER BY o.dataOrdine DESC
        """, (session['user_id'],))
        
        ordini = cursor.fetchall()
        
        # Converti Decimal
        for ordine in ordini:
            ordine['totale'] = float(ordine['totale'])
        
        cursor.close()
        connection.close()
        
        return jsonify({'success': True, 'ordini': ordini})
        
    except Exception as e:
        print(f"❌ Errore storico ordini: {e}")
        return jsonify({'success': False, 'message': 'Errore interno'}), 500

# =====================================================
# AVVIO APPLICAZIONE
# =====================================================
if __name__ == '__main__':
    print("=" * 60)
    print("🍝 LA CUCINA ITALIANA - Web App")
    print("=" * 60)
    print("✅ Server Flask avviato")
    print("📍 URL: http://localhost:5000")
    print("🔑 Credenziali test:")
    print("   Email: mario.rossi@email.it")
    print("   Password: password123")
    print("=" * 60)
    
    app.run(debug=True, host='0.0.0.0', port=5000)
