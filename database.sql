-- =====================================================
-- DATABASE: La Cucina Italiana
-- Versione: 2.0 (con e-commerce)
-- =====================================================

-- Usa il database defaultdb (o il tuo database Aiven)
USE defaultdb;

-- Drop tabelle se esistono (ordine inverso per vincoli FK)
DROP TABLE IF EXISTS OrdineDettaglio;
DROP TABLE IF EXISTS Ordine;
DROP TABLE IF EXISTS Preferito;
DROP TABLE IF EXISTS Valutazione;
DROP TABLE IF EXISTS Media;
DROP TABLE IF EXISTS RicettaVino;
DROP TABLE IF EXISTS RicettaIngrediente;
DROP TABLE IF EXISTS RicettaGenere;
DROP TABLE IF EXISTS Vino;
DROP TABLE IF EXISTS Ingrediente;
DROP TABLE IF EXISTS Genere;
DROP TABLE IF EXISTS Ricetta;
DROP TABLE IF EXISTS Utente;

-- =====================================================
-- TABELLA: Utente
-- =====================================================
CREATE TABLE Utente (
    idUtente INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    dataRegistrazione TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Ricetta
-- =====================================================
CREATE TABLE Ricetta (
    idRicetta INT AUTO_INCREMENT PRIMARY KEY,
    titolo VARCHAR(200) NOT NULL,
    descrizionePreparazione TEXT NOT NULL,
    tempoCottura INT DEFAULT 0 COMMENT 'Minuti',
    difficolta ENUM('facile', 'media', 'difficile') DEFAULT 'media',
    persone INT DEFAULT 4 COMMENT 'Numero persone base',
    dataCreazione TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Genere
-- =====================================================
CREATE TABLE Genere (
    idGenere INT AUTO_INCREMENT PRIMARY KEY,
    nomeGenere VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: RicettaGenere (Many-to-Many)
-- =====================================================
CREATE TABLE RicettaGenere (
    idRicetta INT NOT NULL,
    idGenere INT NOT NULL,
    PRIMARY KEY (idRicetta, idGenere),
    FOREIGN KEY (idRicetta) REFERENCES Ricetta(idRicetta) ON DELETE CASCADE,
    FOREIGN KEY (idGenere) REFERENCES Genere(idGenere) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Ingrediente (CON PREZZO!)
-- =====================================================
CREATE TABLE Ingrediente (
    idIngrediente INT AUTO_INCREMENT PRIMARY KEY,
    nomeIngrediente VARCHAR(150) NOT NULL UNIQUE,
    prezzoUnitario DECIMAL(10, 2) NOT NULL COMMENT 'Prezzo per unità di misura',
    unitaMisuraBase VARCHAR(20) NOT NULL COMMENT 'g, ml, pz, etc.',
    disponibile BOOLEAN DEFAULT TRUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: RicettaIngrediente (Many-to-Many con quantità)
-- =====================================================
CREATE TABLE RicettaIngrediente (
    idRicetta INT NOT NULL,
    idIngrediente INT NOT NULL,
    quantita DECIMAL(10, 2) NOT NULL,
    unitaMisura VARCHAR(20) NOT NULL,
    PRIMARY KEY (idRicetta, idIngrediente),
    FOREIGN KEY (idRicetta) REFERENCES Ricetta(idRicetta) ON DELETE CASCADE,
    FOREIGN KEY (idIngrediente) REFERENCES Ingrediente(idIngrediente) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Vino
-- =====================================================
CREATE TABLE Vino (
    idVino INT AUTO_INCREMENT PRIMARY KEY,
    nomeVino VARCHAR(200) NOT NULL,
    descrizione TEXT,
    tipo ENUM('Rosso', 'Bianco', 'Rosato', 'Spumante') NOT NULL,
    nazione VARCHAR(100) DEFAULT 'Italia',
    regione VARCHAR(100),
    prezzo DECIMAL(10, 2) DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: RicettaVino (Many-to-Many)
-- =====================================================
CREATE TABLE RicettaVino (
    idRicetta INT NOT NULL,
    idVino INT NOT NULL,
    annata INT DEFAULT NULL,
    PRIMARY KEY (idRicetta, idVino),
    FOREIGN KEY (idRicetta) REFERENCES Ricetta(idRicetta) ON DELETE CASCADE,
    FOREIGN KEY (idVino) REFERENCES Vino(idVino) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Media (Immagini)
-- =====================================================
CREATE TABLE Media (
    idMedia INT AUTO_INCREMENT PRIMARY KEY,
    idRicetta INT NOT NULL,
    tipo ENUM('immagine', 'video') DEFAULT 'immagine',
    url VARCHAR(500) NOT NULL,
    principale BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (idRicetta) REFERENCES Ricetta(idRicetta) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Valutazione
-- =====================================================
CREATE TABLE Valutazione (
    idUtente INT NOT NULL,
    idRicetta INT NOT NULL,
    punteggio INT NOT NULL CHECK (punteggio BETWEEN 1 AND 5),
    dataValutazione TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idUtente, idRicetta),
    FOREIGN KEY (idUtente) REFERENCES Utente(idUtente) ON DELETE CASCADE,
    FOREIGN KEY (idRicetta) REFERENCES Ricetta(idRicetta) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Preferito
-- =====================================================
CREATE TABLE Preferito (
    idUtente INT NOT NULL,
    idRicetta INT NOT NULL,
    dataAggiunta TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idUtente, idRicetta),
    FOREIGN KEY (idUtente) REFERENCES Utente(idUtente) ON DELETE CASCADE,
    FOREIGN KEY (idRicetta) REFERENCES Ricetta(idRicetta) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: Ordine (NUOVA - per checkout)
-- =====================================================
CREATE TABLE Ordine (
    idOrdine INT AUTO_INCREMENT PRIMARY KEY,
    idUtente INT NOT NULL,
    dataOrdine TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    totale DECIMAL(10, 2) NOT NULL,
    stato ENUM('in_preparazione', 'spedito', 'consegnato', 'annullato') DEFAULT 'in_preparazione',
    FOREIGN KEY (idUtente) REFERENCES Utente(idUtente) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABELLA: OrdineDettaglio (NUOVA - dettagli carrello)
-- =====================================================
CREATE TABLE OrdineDettaglio (
    idDettaglio INT AUTO_INCREMENT PRIMARY KEY,
    idOrdine INT NOT NULL,
    idRicetta INT NOT NULL,
    numeroPersone INT NOT NULL DEFAULT 1,
    costoRicetta DECIMAL(10, 2) NOT NULL,
    idVino INT DEFAULT NULL,
    costoVino DECIMAL(10, 2) DEFAULT 0.00,
    FOREIGN KEY (idOrdine) REFERENCES Ordine(idOrdine) ON DELETE CASCADE,
    FOREIGN KEY (idRicetta) REFERENCES Ricetta(idRicetta),
    FOREIGN KEY (idVino) REFERENCES Vino(idVino) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- POPOLAMENTO DATABASE
-- =====================================================

-- Inserimento Utenti
INSERT INTO Utente (nome, email, password) VALUES
('Mario Rossi', 'mario.rossi@email.it', 'password123'),
('Giulia Bianchi', 'giulia.bianchi@email.it', 'password456'),
('Luca Verdi', 'luca.verdi@email.it', 'password789');

-- Inserimento Generi
INSERT INTO Genere (nomeGenere) VALUES
('Primi Piatti'),
('Secondi Piatti'),
('Contorni'),
('Dolci'),
('Vegetariani'),
('Vegani'),
('Senza Glutine');

-- Inserimento Ingredienti CON PREZZI
INSERT INTO Ingrediente (nomeIngrediente, prezzoUnitario, unitaMisuraBase) VALUES
-- Pasta e cereali
('Spaghetti', 0.003, 'g'),           -- €3/kg
('Penne', 0.0025, 'g'),              -- €2.50/kg
('Riso Carnaroli', 0.008, 'g'),      -- €8/kg
('Farina 00', 0.001, 'g'),           -- €1/kg

-- Verdure
('Pomodorini', 0.004, 'g'),          -- €4/kg
('Zucchine', 0.0025, 'g'),           -- €2.50/kg
('Melanzane', 0.003, 'g'),           -- €3/kg
('Peperoni', 0.0035, 'g'),           -- €3.50/kg
('Cipolla', 0.0015, 'g'),            -- €1.50/kg
('Aglio', 0.01, 'g'),                -- €10/kg
('Basilico', 0.02, 'g'),             -- €20/kg (fresco)
('Prezzemolo', 0.015, 'g'),          -- €15/kg

-- Proteine
('Petto di Pollo', 0.012, 'g'),      -- €12/kg
('Salmone Fresco', 0.025, 'g'),      -- €25/kg
('Gamberoni', 0.035, 'g'),           -- €35/kg
('Guanciale', 0.018, 'g'),           -- €18/kg
('Pancetta', 0.015, 'g'),            -- €15/kg

-- Formaggi
('Parmigiano Reggiano', 0.025, 'g'), -- €25/kg
('Pecorino Romano', 0.020, 'g'),     -- €20/kg
('Mozzarella', 0.008, 'g'),          -- €8/kg
('Ricotta', 0.006, 'g'),             -- €6/kg

-- Condimenti
('Olio EVO', 0.012, 'ml'),           -- €12/litro
('Burro', 0.010, 'g'),               -- €10/kg
('Sale', 0.001, 'g'),                -- €1/kg
('Pepe Nero', 0.030, 'g'),           -- €30/kg

-- Uova e latte
('Uova', 0.30, 'pz'),                -- €0.30/uovo
('Panna Fresca', 0.005, 'ml'),       -- €5/litro
('Latte Intero', 0.0015, 'ml'),      -- €1.50/litro

-- Vino da cucina
('Vino Bianco', 0.004, 'ml'),        -- €4/litro
('Passata di Pomodoro', 0.003, 'ml'),-- €3/litro

-- Dolci
('Zucchero', 0.0015, 'g'),           -- €1.50/kg
('Mascarpone', 0.012, 'g'),          -- €12/kg
('Cacao Amaro', 0.015, 'g'),         -- €15/kg
('Savoiardi', 0.008, 'g'),           -- €8/kg
('Caffè Espresso', 0.20, 'ml');      -- €0.20/tazzina

-- Inserimento Ricette
INSERT INTO Ricetta (titolo, descrizionePreparazione, tempoCottura, difficolta, persone) VALUES
(
    'Spaghetti alla Carbonara',
    'Portare a ebollizione abbondante acqua salata. Cuocere gli spaghetti al dente. Nel frattempo, rosolare il guanciale tagliato a cubetti in una padella senza aggiungere olio. In una ciotola, sbattere le uova con il pecorino grattugiato e il pepe nero. Scolare la pasta e mantenerla al caldo. Togliere la padella dal fuoco, aggiungere la pasta e mescolare. Versare il composto di uova e formaggio, amalgamando velocemente per evitare che le uova si rapprendano. Servire immediatamente con una spolverata di pecorino e pepe.',
    15,
    'media',
    4
),
(
    'Risotto alla Milanese',
    'In una casseruola, portare a bollore il brodo e mantenerlo caldo. In un tegame, far sciogliere il burro e rosolare la cipolla tritata finemente. Aggiungere il riso e tostarlo per 2 minuti. Sfumare con il vino bianco. Aggiungere un mestolo di brodo alla volta, mescolando continuamente e lasciando assorbire prima di aggiungere altro liquido. A metà cottura, sciogliere lo zafferano in poco brodo caldo e aggiungerlo al riso. Continuare la cottura per circa 18-20 minuti. Mantecare con burro freddo e parmigiano grattugiato. Lasciare riposare 2 minuti prima di servire.',
    25,
    'media',
    4
),
(
    'Petto di Pollo alla Griglia con Verdure',
    'Marinare il petto di pollo con olio, sale, pepe, aglio e prezzemolo per almeno 30 minuti. Nel frattempo, tagliare le zucchine, i peperoni e le melanzane a fette spesse. Scaldare una griglia o una piastra. Cuocere il petto di pollo per 6-7 minuti per lato, fino a doratura. Grigliare anche le verdure fino a che non siano morbide e leggermente caramellate. Servire il pollo affettato accompagnato dalle verdure grigliate, condite con olio extravergine, sale e basilico fresco.',
    20,
    'facile',
    4
),
(
    'Salmone al Forno con Pomodorini',
    'Preriscaldare il forno a 180°C. Disporre i filetti di salmone in una teglia foderata con carta da forno. Lavare e tagliare a metà i pomodorini. Distribuirli intorno al salmone insieme a spicchi d''aglio, basilico fresco e un filo d''olio extravergine. Salare e pepare. Infornare per 15-18 minuti, fino a quando il salmone risulta cotto ma ancora morbido. Servire caldo con un''insalata verde o patate al forno.',
    20,
    'facile',
    4
),
(
    'Tiramisù Classico',
    'Preparare il caffè e lasciarlo raffreddare. Separare i tuorli dagli albumi. Montare i tuorli con lo zucchero fino a ottenere un composto chiaro e spumoso. Aggiungere il mascarpone e mescolare delicatamente. Montare gli albumi a neve ferma e incorporarli al composto di mascarpone con movimenti dal basso verso l''alto. Inzuppare velocemente i savoiardi nel caffè e disporli in uno strato sul fondo di una pirofila. Coprire con uno strato di crema al mascarpone. Ripetere con un secondo strato di savoiardi e crema. Livellare la superficie e spolverare con cacao amaro. Lasciare riposare in frigorifero per almeno 4 ore prima di servire.',
    20,
    'media',
    6
);

-- Associazione Ricette-Generi
INSERT INTO RicettaGenere (idRicetta, idGenere) VALUES
(1, 1), -- Carbonara -> Primi
(2, 1), -- Risotto -> Primi
(3, 2), -- Pollo -> Secondi
(3, 5), -- Pollo -> Vegetariano (no, ma aggiungiamo contorno vegetariano)
(4, 2), -- Salmone -> Secondi
(5, 4); -- Tiramisù -> Dolci

-- Associazione Ricette-Ingredienti con quantità
-- Carbonara (4 persone)
INSERT INTO RicettaIngrediente (idRicetta, idIngrediente, quantita, unitaMisura) VALUES
(1, 1, 400, 'g'),    -- Spaghetti
(1, 16, 200, 'g'),   -- Guanciale
(1, 25, 4, 'pz'),    -- Uova
(1, 19, 100, 'g'),   -- Pecorino Romano
(1, 24, 5, 'g');     -- Pepe Nero

-- Risotto alla Milanese (4 persone)
INSERT INTO RicettaIngrediente (idRicetta, idIngrediente, quantita, unitaMisura) VALUES
(2, 3, 320, 'g'),    -- Riso Carnaroli
(2, 9, 50, 'g'),     -- Cipolla
(2, 22, 60, 'g'),    -- Burro
(2, 18, 80, 'g'),    -- Parmigiano
(2, 29, 100, 'ml'),  -- Vino Bianco
(2, 23, 2, 'g');     -- Sale

-- Pollo alla Griglia (4 persone)
INSERT INTO RicettaIngrediente (idRicetta, idIngrediente, quantita, unitaMisura) VALUES
(3, 13, 600, 'g'),   -- Petto di Pollo
(3, 6, 300, 'g'),    -- Zucchine
(3, 8, 200, 'g'),    -- Peperoni
(3, 7, 200, 'g'),    -- Melanzane
(3, 21, 50, 'ml'),   -- Olio EVO
(3, 10, 10, 'g'),    -- Aglio
(3, 12, 10, 'g'),    -- Prezzemolo
(3, 23, 5, 'g');     -- Sale

-- Salmone al Forno (4 persone)
INSERT INTO RicettaIngrediente (idRicetta, idIngrediente, quantita, unitaMisura) VALUES
(4, 14, 600, 'g'),   -- Salmone Fresco
(4, 5, 300, 'g'),    -- Pomodorini
(4, 10, 15, 'g'),    -- Aglio
(4, 11, 20, 'g'),    -- Basilico
(4, 21, 40, 'ml'),   -- Olio EVO
(4, 23, 5, 'g'),     -- Sale
(4, 24, 3, 'g');     -- Pepe

-- Tiramisù (6 persone)
INSERT INTO RicettaIngrediente (idRicetta, idIngrediente, quantita, unitaMisura) VALUES
(5, 25, 6, 'pz'),    -- Uova
(5, 31, 500, 'g'),   -- Mascarpone
(5, 30, 100, 'g'),   -- Zucchero
(5, 33, 300, 'g'),   -- Savoiardi
(5, 34, 200, 'ml'),  -- Caffè
(5, 32, 30, 'g');    -- Cacao Amaro

-- Inserimento Vini
INSERT INTO Vino (nomeVino, descrizione, tipo, nazione, regione, prezzo) VALUES
(
    'Chianti Classico DOCG',
    'Vino rosso toscano corposo con note di ciliegia e spezie. Perfetto per primi piatti con sughi di carne.',
    'Rosso',
    'Italia',
    'Toscana',
    12.50
),
(
    'Franciacorta Brut',
    'Spumante elegante e raffinato prodotto in Lombardia con metodo classico. Ideale come aperitivo o con risotti.',
    'Spumante',
    'Italia',
    'Lombardia',
    25.00
),
(
    'Vermentino di Sardegna DOC',
    'Vino bianco fresco e aromatico con sentori di agrumi e fiori bianchi. Perfetto con pesce e frutti di mare.',
    'Bianco',
    'Italia',
    'Sardegna',
    10.00
),
(
    'Pinot Grigio Alto Adige DOC',
    'Vino bianco delicato e minerale. Ottimo abbinamento con piatti di pesce al forno e carni bianche.',
    'Bianco',
    'Italia',
    'Trentino-Alto Adige',
    11.50
),
(
    'Vin Santo del Chianti DOC',
    'Vino dolce da dessert con note di frutta secca e miele. Tradizionalmente servito con biscotti o dolci al cucchiaio.',
    'Bianco',
    'Italia',
    'Toscana',
    18.00
);

-- Abbinamento Ricette-Vini
INSERT INTO RicettaVino (idRicetta, idVino, annata) VALUES
(1, 1, 2021), -- Carbonara -> Chianti
(2, 2, 2020), -- Risotto -> Franciacorta
(3, 4, 2022), -- Pollo -> Pinot Grigio
(4, 3, 2023), -- Salmone -> Vermentino
(5, 5, 2019); -- Tiramisù -> Vin Santo

-- Inserimento Media (Immagini)
INSERT INTO Media (idRicetta, tipo, url, principale) VALUES
(1, 'immagine', 'https://www.lacucinaitaliana.it/content/lacucinaitaliana/it/ricette/carbonara/_jcr_content/header-par/image-single.img.jpg', TRUE),
(2, 'immagine', 'https://www.lacucinaitaliana.it/content/lacucinaitaliana/it/ricette/risotto-alla-milanese/_jcr_content/header-par/image-single.img.jpg', TRUE),
(3, 'immagine', 'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?w=800', TRUE),
(4, 'immagine', 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?w=800', TRUE),
(5, 'immagine', 'https://www.lacucinaitaliana.it/content/lacucinaitaliana/it/ricette/tiramisu-classico/_jcr_content/header-par/image-single.img.jpg', TRUE);

-- Inserimento Valutazioni di esempio
INSERT INTO Valutazione (idUtente, idRicetta, punteggio) VALUES
(1, 1, 5),
(1, 2, 4),
(2, 1, 5),
(2, 5, 5),
(3, 3, 4),
(3, 4, 5);

-- Inserimento Preferiti di esempio
INSERT INTO Preferito (idUtente, idRicetta) VALUES
(1, 1),
(1, 5),
(2, 2),
(3, 4);

-- =====================================================
-- QUERY UTILI PER TESTING
-- =====================================================

-- 1. Visualizza tutte le ricette con costo per persona
SELECT 
    r.idRicetta,
    r.titolo,
    r.persone AS personeBase,
    SUM(ri.quantita * i.prezzoUnitario) AS costoTotale,
    SUM(ri.quantita * i.prezzoUnitario) / r.persone AS costoPerPersona
FROM Ricetta r
JOIN RicettaIngrediente ri ON r.idRicetta = ri.idRicetta
JOIN Ingrediente i ON ri.idIngrediente = i.idIngrediente
GROUP BY r.idRicetta, r.titolo, r.persone
ORDER BY r.titolo;

-- 2. Ricette con generi e ingredienti
SELECT 
    r.titolo AS ricetta,
    GROUP_CONCAT(DISTINCT g.nomeGenere SEPARATOR ', ') AS generi,
    GROUP_CONCAT(DISTINCT CONCAT(i.nomeIngrediente, ' ', ri.quantita, ri.unitaMisura) SEPARATOR ', ') AS ingredienti
FROM Ricetta r
LEFT JOIN RicettaGenere rg ON r.idRicetta = rg.idRicetta
LEFT JOIN Genere g ON rg.idGenere = g.idGenere
LEFT JOIN RicettaIngrediente ri ON r.idRicetta = ri.idRicetta
LEFT JOIN Ingrediente i ON ri.idIngrediente = i.idIngrediente
GROUP BY r.idRicetta, r.titolo;

-- 3. Vini abbinati alle ricette
SELECT 
    r.titolo AS ricetta,
    v.nomeVino,
    v.tipo,
    v.prezzo AS prezzoVino,
    rv.annata
FROM Ricetta r
JOIN RicettaVino rv ON r.idRicetta = rv.idRicetta
JOIN Vino v ON rv.idVino = v.idVino;

-- 4. Calcolo costo ricetta per N persone (esempio: Carbonara per 6 persone)
SELECT 
    r.titolo,
    r.persone AS personeBase,
    6 AS personeRichieste,
    SUM(ri.quantita * i.prezzoUnitario) AS costoBase,
    SUM(ri.quantita * i.prezzoUnitario) * (6 / r.persone) AS costoPerNPersone
FROM Ricetta r
JOIN RicettaIngrediente ri ON r.idRicetta = ri.idRicetta
JOIN Ingrediente i ON ri.idIngrediente = i.idIngrediente
WHERE r.idRicetta = 1
GROUP BY r.idRicetta, r.titolo, r.persone;

-- 5. Statistiche utenti
SELECT 
    u.nome,
    u.email,
    COUNT(DISTINCT v.idRicetta) AS ricetteValutate,
    COUNT(DISTINCT p.idRicetta) AS ricettePreferite,
    COUNT(DISTINCT o.idOrdine) AS ordiniEffettuati
FROM Utente u
LEFT JOIN Valutazione v ON u.idUtente = v.idUtente
LEFT JOIN Preferito p ON u.idUtente = p.idUtente
LEFT JOIN Ordine o ON u.idUtente = o.idUtente
GROUP BY u.idUtente, u.nome, u.email;

-- 6. Ricette per genere con media valutazioni
SELECT 
    g.nomeGenere,
    r.titolo,
    COALESCE(AVG(v.punteggio), 0) AS mediaValutazioni,
    COUNT(v.punteggio) AS numeroValutazioni
FROM Genere g
JOIN RicettaGenere rg ON g.idGenere = rg.idGenere
JOIN Ricetta r ON rg.idRicetta = r.idRicetta
LEFT JOIN Valutazione v ON r.idRicetta = v.idRicetta
GROUP BY g.idGenere, g.nomeGenere, r.idRicetta, r.titolo
ORDER BY g.nomeGenere, mediaValutazioni DESC;

-- 7. Ingredienti più costosi
SELECT 
    nomeIngrediente,
    prezzoUnitario,
    unitaMisuraBase,
    CONCAT('€', FORMAT(prezzoUnitario, 3)) AS prezzoFormattato
FROM Ingrediente
ORDER BY prezzoUnitario DESC
LIMIT 10;

-- =====================================================
-- FINE SCRIPT SQL
-- =====================================================