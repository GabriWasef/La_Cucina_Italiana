// =====================================================
// VARIABILI GLOBALI
// =====================================================
let currentUser = null;
let ricetteData = [];
let generiData = [];
let carrelloData = [];
let ricettaCorrente = null;

// =====================================================
// INIZIALIZZAZIONE
// =====================================================
document.addEventListener('DOMContentLoaded', function() {
	checkAuthStatus();
});

// =====================================================
// AUTENTICAZIONE
// =====================================================
async function checkAuthStatus() {
	try {
		const response = await fetch('/api/auth/status');
		const data = await response.json();
        
		if (data.authenticated) {
			currentUser = data.user;
			showRicetteSection();
		} else {
			showLoginSection();
		}
	} catch (error) {
		console.error('Errore verifica autenticazione:', error);
		showLoginSection();
	}
}

async function login() {
	const email = document.getElementById('loginEmail').value;
	const password = document.getElementById('loginPassword').value;
    
	if (!email || !password) {
		showNotification('Inserisci email e password', 'error');
		return;
	}
    
	try {
		const response = await fetch('/api/login', {
			method: 'POST',
			headers: {'Content-Type': 'application/json'},
			body: JSON.stringify({email, password})
		});
        
		const data = await response.json();
        
		if (data.success) {
			currentUser = data.user;
			showNotification('Benvenuto, ' + currentUser.nome + '!');
			showRicetteSection();
		} else {
			showNotification(data.message, 'error');
		}
	} catch (error) {
		console.error('Errore login:', error);
		showNotification('Errore durante il login', 'error');
	}
}

async function logout() {
	try {
		await fetch('/api/logout', {method: 'POST'});
		currentUser = null;
		carrelloData = [];
		showNotification('Logout effettuato');
		showLoginSection();
	} catch (error) {
		console.error('Errore logout:', error);
	}
}

function showLoginSection() {
	document.getElementById('loginSection').classList.remove('hidden');
	document.getElementById('ricetteSection').classList.add('hidden');
	updateUserSection();
}

function showRicetteSection() {
	document.getElementById('loginSection').classList.add('hidden');
	document.getElementById('ricetteSection').classList.remove('hidden');
	updateUserSection();
	loadGeneri();
	loadRicette();
	loadCarrello();
}

function updateUserSection() {
	const userSection = document.getElementById('userSection');
    
	if (currentUser) {
		userSection.innerHTML = `
			<div class="user-info">
				👤 ${currentUser.nome}
			</div>
			<button class="btn btn-primary" onclick="logout()">Logout</button>
		`;
	} else {
		userSection.innerHTML = `
			<button class="btn btn-primary" onclick="showLoginSection()">Accedi</button>
		`;
	}
}

// =====================================================
// CARICAMENTO DATI
// =====================================================
async function loadGeneri() {
	try {
		const response = await fetch('/api/generi');
		const data = await response.json();
        
		if (data.success) {
			generiData = data.generi;
            
			const select = document.getElementById('genereFilter');
			select.innerHTML = '<option value="">Tutti i generi</option>';
            
			generiData.forEach(genere => {
				select.innerHTML += `<option value="${genere.idGenere}">${genere.nomeGenere}</option>`;
			});
		}
	} catch (error) {
		console.error('Errore caricamento generi:', error);
	}
}

async function loadRicette() {
	try {
		const genereId = document.getElementById('genereFilter').value;
		const url = genereId ? `/api/ricette?genere_id=${genereId}` : '/api/ricette';
        
		const response = await fetch(url);
		const data = await response.json();
        
		if (data.success) {
			ricetteData = data.ricette;
			renderRicette();
		}
	} catch (error) {
		console.error('Errore caricamento ricette:', error);
	}
}

function renderRicette() {
	const grid = document.getElementById('ricetteGrid');
    
	if (ricetteData.length === 0) {
		grid.innerHTML = `
			<div class="empty-state">
				<div class="empty-state-icon">🍽️</div>
				<h3>Nessuna ricetta trovata</h3>
				<p>Prova a cambiare i filtri di ricerca</p>
			</div>
		`;
		return;
	}
    
	grid.innerHTML = '';
    
	ricetteData.forEach(ricetta => {
		const card = document.createElement('div');
		card.className = 'ricetta-card';
		card.onclick = () => openDettaglioRicetta(ricetta.idRicetta);
        
		const generi = ricetta.generi ? ricetta.generi.split(', ').map(g => 
			`<span class="badge">${g}</span>`
		).join('') : '';
        
		card.innerHTML = `
			<img src="${ricetta.immagine || '/static/img/ricetta-card.svg'}" 
				 alt="${ricetta.titolo}" class="ricetta-img">
			<div class="ricetta-body">
				<h3 class="ricetta-title">${ricetta.titolo}</h3>
				<div class="ricetta-generi">${generi}</div>
				<div class="ricetta-info">
					<span>⏱️ ${ricetta.tempoCottura} min</span>
					<span>👥 ${ricetta.personeBase} persone</span>
					<span>📊 ${ricetta.difficolta}</span>
				</div>
				<div class="ricetta-prezzo">
					€${ricetta.costoPerPersona.toFixed(2)} / persona
				</div>
				<button class="btn btn-secondary" style="width: 100%; justify-content: center;" 
						onclick="event.stopPropagation(); openDettaglioRicetta(${ricetta.idRicetta})">
					Visualizza Dettagli
				</button>
			</div>
		`;
        
		grid.appendChild(card);
	});
}

// =====================================================
// MODAL DETTAGLIO RICETTA
// =====================================================
async function openDettaglioRicetta(idRicetta) {
	try {
		const response = await fetch(`/api/ricette/${idRicetta}`);
		const data = await response.json();
        
		if (data.success) {
			ricettaCorrente = data;
			renderDettaglioModal(data);
			document.getElementById('dettaglioModal').style.display = 'block';
		}
	} catch (error) {
		console.error('Errore caricamento dettaglio:', error);
		showNotification('Errore caricamento ricetta', 'error');
	}
}

function renderDettaglioModal(data) {
	const {ricetta, ingredienti, vini} = data;
    
	document.getElementById('modalTitolo').textContent = ricetta.titolo;
    
	const viniOptions = vini.map(v => 
		`<option value="${v.idVino}">${v.nomeVino} - €${v.prezzo.toFixed(2)} (${v.tipo}, ${v.regione})</option>`
	).join('');
    
	const ingredientiList = ingredienti.map(ing => 
		`<li>
			<span><strong>${ing.nomeIngrediente}</strong></span>
			<span>${ing.quantita} ${ing.unitaMisura}</span>
		</li>`
	).join('');
    
	document.getElementById('modalBody').innerHTML = `
		<img src="${ricetta.immagine || '/static/img/ricetta-modal.svg'}" 
			 alt="${ricetta.titolo}" class="modal-img">
        
		<div class="ricetta-info">
			<span>⏱️ Tempo: ${ricetta.tempoCottura} min</span>
			<span>👥 Persone base: ${ricetta.persone}</span>
			<span>📊 Difficoltà: ${ricetta.difficolta}</span>
		</div>
        
		<h3>📝 Preparazione</h3>
		<p>${ricetta.descrizionePreparazione}</p>
        
		<h3>🥘 Ingredienti (per ${ricetta.persone} persone)</h3>
		<ul class="ingredienti-list">${ingredientiList}</ul>
        
		${viniOptions ? `
			<div class="vino-select">
				<h3>🍷 Vino abbinato (opzionale)</h3>
				<select id="vinoSelect">
					<option value="">Nessun vino</option>
					${viniOptions}
				</select>
			</div>
		` : ''}
        
		<div class="form-group">
			<label for="numeroPersone">👥 Per quante persone vuoi preparare questa ricetta?</label>
			<input type="number" id="numeroPersone" class="input-number" 
				   value="${ricetta.persone}" min="1" max="50">
		</div>
        
		<div class="costo-calcolato" id="costoCalcolato">
			<h3>💰 Riepilogo Costi</h3>
			<p><strong>Costo ricetta:</strong> €<span id="costoRicettaCalc">0.00</span></p>
			<p id="costoVinoRow" class="hidden"><strong>Costo vino:</strong> €<span id="costoVinoCalc">0.00</span></p>
			<hr>
			<p style="font-size: 1.3rem;"><strong>TOTALE:</strong> €<span id="costoTotaleCalc">0.00</span></p>
		</div>
        
		${currentUser ? `
			<button class="btn btn-secondary" style="width: 100%; justify-content: center; font-size: 1.2rem;" 
					onclick="aggiungiAlCarrello()">
				🛒 Aggiungi al Carrello
			</button>
		` : `
			<div style="background: #fff3cd; padding: 1rem; border-radius: 8px; text-align: center;">
				<p><strong>⚠️ Devi effettuare il login per acquistare ricette</strong></p>
			</div>
		`}
	`;
    
	// FIX: Aggiungi event listeners DOPO che il DOM è stato creato
	// Usa oninput invece di onchange per aggiornamento in tempo reale
	const numeroPersoneInput = document.getElementById('numeroPersone');
	if (numeroPersoneInput) {
		// FIX: 'input' si attiva ad ogni modifica (digitazione, frecce, ecc.)
		numeroPersoneInput.addEventListener('input', calcolaCosto);
		// FIX: 'change' come fallback per browser più vecchi
		numeroPersoneInput.addEventListener('change', calcolaCosto);
	}
	
	const vinoSelect = document.getElementById('vinoSelect');
	if (vinoSelect) {
		vinoSelect.addEventListener('change', calcolaCosto);
	}
    
	// FIX: Calcola costo iniziale immediatamente (senza setTimeout)
	calcolaCosto();
}

async function calcolaCosto() {
	// FIX: Verifica che ricettaCorrente esista e abbia la struttura corretta
	if (!ricettaCorrente || !ricettaCorrente.ricetta) {
		console.warn('calcolaCosto: ricettaCorrente non disponibile');
		return;
	}
    
	// FIX: Validazione robusta del numero persone
	const numeroPersoneInput = document.getElementById('numeroPersone');
	if (!numeroPersoneInput) {
		console.error('calcolaCosto: elemento numeroPersone non trovato');
		return;
	}
	
	// FIX: Usa Number() invece di parseInt() per gestire meglio i decimali e valida il risultato
	let numeroPersone = parseInt(numeroPersoneInput.value, 10);
	if (isNaN(numeroPersone) || numeroPersone < 1) {
		numeroPersone = 1;
		numeroPersoneInput.value = 1; // FIX: Aggiorna anche l'UI con il valore corretto
	}
	
	// FIX: Gestione robusta del vino - evita NaN
	const vinoSelect = document.getElementById('vinoSelect');
	let idVino = null;
	if (vinoSelect && vinoSelect.value && vinoSelect.value !== '') {
		const parsedVino = parseInt(vinoSelect.value, 10);
		// FIX: Assicurati che sia un numero valido > 0
		if (!isNaN(parsedVino) && parsedVino > 0) {
			idVino = parsedVino;
		}
	}
	
	// FIX: includiVino è true SOLO se idVino è un numero valido
	const includiVino = idVino !== null && idVino > 0;
    
	try {
		const response = await fetch(`/api/ricette/${ricettaCorrente.ricetta.idRicetta}/calcola-costo`, {
			method: 'POST',
			headers: {'Content-Type': 'application/json'},
			body: JSON.stringify({
				numeroPersone,
				includiVino,
				idVino
			})
		});
        
		const data = await response.json();
        
		if (data.success) {
			// FIX: Verifica che gli elementi esistano prima di modificarli
			const costoRicettaEl = document.getElementById('costoRicettaCalc');
			const costoVinoEl = document.getElementById('costoVinoCalc');
			const costoTotaleEl = document.getElementById('costoTotaleCalc');
			const vinoRow = document.getElementById('costoVinoRow');
			
			if (costoRicettaEl) costoRicettaEl.textContent = data.costoRicetta.toFixed(2);
			if (costoVinoEl) costoVinoEl.textContent = data.costoVino.toFixed(2);
			if (costoTotaleEl) costoTotaleEl.textContent = data.costoTotale.toFixed(2);
            
			if (vinoRow) {
				if (data.costoVino > 0) {
					vinoRow.classList.remove('hidden');
				} else {
					vinoRow.classList.add('hidden');
				}
			}
		} else {
			// FIX: Gestione errore dal server
			console.error('Errore calcolo costo dal server:', data.message);
		}
	} catch (error) {
		console.error('Errore calcolo costo:', error);
	}
}

function closeModal() {
	document.getElementById('dettaglioModal').style.display = 'none';
	ricettaCorrente = null;
}

// =====================================================
// CARRELLO
// =====================================================
async function aggiungiAlCarrello() {
	if (!currentUser) {
		showNotification('Devi effettuare il login', 'error');
		return;
	}
    
	// FIX: Stessa validazione robusta usata in calcolaCosto
	const numeroPersoneInput = document.getElementById('numeroPersone');
	let numeroPersone = parseInt(numeroPersoneInput?.value, 10);
	if (isNaN(numeroPersone) || numeroPersone < 1) {
		numeroPersone = 1;
	}
	
	// FIX: Gestione robusta del vino
	const vinoSelect = document.getElementById('vinoSelect');
	let idVino = null;
	if (vinoSelect && vinoSelect.value && vinoSelect.value !== '') {
		const parsedVino = parseInt(vinoSelect.value, 10);
		if (!isNaN(parsedVino) && parsedVino > 0) {
			idVino = parsedVino;
		}
	}
    
	try {
		const response = await fetch('/api/carrello/aggiungi', {
			method: 'POST',
			headers: {'Content-Type': 'application/json'},
			body: JSON.stringify({
				idRicetta: ricettaCorrente.ricetta.idRicetta,
				numeroPersone,
				idVino
			})
		});
        
		const data = await response.json();
        
		if (data.success) {
			showNotification('✅ Ricetta aggiunta al carrello!');
			closeModal();
			loadCarrello();
		} else {
			showNotification(data.message, 'error');
		}
	} catch (error) {
		console.error('Errore aggiunta carrello:', error);
		showNotification('Errore aggiunta al carrello', 'error');
	}
}

async function loadCarrello() {
	if (!currentUser) return;
    
	try {
		const response = await fetch('/api/carrello');
		const data = await response.json();
        
		if (data.success) {
			carrelloData = data.carrello;
			document.getElementById('carrelloCount').textContent = carrelloData.length;
			renderCarrello();
		}
	} catch (error) {
		console.error('Errore caricamento carrello:', error);
	}
}

function renderCarrello() {
	const body = document.getElementById('carrelloBody');
	const totale = carrelloData.reduce((sum, item) => sum + item.costoTotale, 0);
    
	document.getElementById('totaleCarrello').textContent = totale.toFixed(2);
    
	if (carrelloData.length === 0) {
		body.innerHTML = `
			<div class="empty-state">
				<div class="empty-state-icon">🛒</div>
				<h3>Carrello vuoto</h3>
				<p>Aggiungi delle ricette per iniziare!</p>
			</div>
		`;
		return;
	}
    
	body.innerHTML = '';
    
	carrelloData.forEach((item, index) => {
		const itemDiv = document.createElement('div');
		itemDiv.className = 'carrello-item';
        
		itemDiv.innerHTML = `
			<img src="${item.immagine || '/static/img/ricetta-thumb.svg'}" 
				 alt="${item.titolo}" class="carrello-item-img">
			<div class="carrello-item-info">
				<strong>${item.titolo}</strong>
				<div style="font-size: 0.9rem; color: var(--text-secondary); margin-top: 0.3rem;">
					👥 ${item.numeroPersone} persone
					${item.vino ? `<br>🍷 ${item.vino.nomeVino}` : ''}
				</div>
				<div style="font-size: 1.2rem; font-weight: bold; color: var(--secondary-color); margin-top: 0.5rem;">
					€${item.costoTotale.toFixed(2)}
				</div>
			</div>
			<button class="btn btn-danger" onclick="rimuoviDalCarrello(${index})" 
					style="padding: 0.5rem; height: fit-content;">❌</button>
		`;
        
		body.appendChild(itemDiv);
	});
}

async function rimuoviDalCarrello(index) {
	try {
		const response = await fetch(`/api/carrello/rimuovi/${index}`, {
			method: 'DELETE'
		});
        
		const data = await response.json();
        
		if (data.success) {
			showNotification('Elemento rimosso dal carrello');
			loadCarrello();
		}
	} catch (error) {
		console.error('Errore rimozione carrello:', error);
		showNotification('Errore rimozione elemento', 'error');
	}
}

function openCarrello() {
	document.getElementById('carrelloSidebar').classList.add('open');
}

function closeCarrello() {
	document.getElementById('carrelloSidebar').classList.remove('open');
}

async function checkout() {
	if (carrelloData.length === 0) {
		showNotification('Carrello vuoto', 'error');
		return;
	}
    
	if (!confirm('Confermare l\'ordine? Gli ingredienti saranno consegnati a casa tua!')) {
		return;
	}
    
	try {
		const response = await fetch('/api/checkout', {
			method: 'POST'
		});
        
		const data = await response.json();
        
		if (data.success) {
			showNotification(`🎉 ${data.message}`);
			closeCarrello();
			loadCarrello();
		} else {
			showNotification(data.message, 'error');
		}
	} catch (error) {
		console.error('Errore checkout:', error);
		showNotification('Errore durante il checkout', 'error');
	}
}

// =====================================================
// NOTIFICHE
// =====================================================
function showNotification(message, type = 'success') {
	const notification = document.getElementById('notification');
	notification.textContent = message;
	notification.className = `notification show ${type}`;
    
	setTimeout(() => {
		notification.classList.remove('show');
	}, 4000);
}

// Chiudi modal cliccando fuori
window.onclick = function(event) {
	const modal = document.getElementById('dettaglioModal');
	if (event.target === modal) {
		closeModal();
	}
};
