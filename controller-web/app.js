const CLIENT_WEB_VERSION = 147;

const screens = {
    connection: document.getElementById('connection-screen'),
    join: document.getElementById('join-screen'),
    characterSelect: document.getElementById('character-select-screen'),
    quiz: document.getElementById('quiz-screen'),
    buzzer: document.getElementById('buzzer-screen'),
    minigame10sec: document.getElementById('minigame-10sec-screen'),
    minigameCookieClickers: document.getElementById('minigame-cookie-clickers-screen') || document.getElementById('minigame-tip-fast-screen'),
    minigameTipFast: document.getElementById('minigame-cookie-clickers-screen') || document.getElementById('minigame-tip-fast-screen'),
    feEquip: document.getElementById('fe-equip-screen'),
    feTurn: document.getElementById('fe-turn-screen'),
    iceClimbers: document.getElementById('ice-climbers-screen'),
    betBuddy: document.getElementById('bet-buddy-screen'),
    sizeItUp: document.getElementById('size-it-up-screen'),
    sudoku: document.getElementById('sudoku-screen'),
    wanted: document.getElementById('wanted-screen'),
    feuerWasser: document.getElementById('feuer-wasser-screen'),
    frageKuerzen: document.getElementById('frage-kuerzen-screen'),
    smallBlind: document.getElementById('small-blind-screen'),
    safariZone: document.getElementById('safari-zone-screen'),
    terraformingMars: document.getElementById('terraforming-mars-screen'),
    rhythmusEcho: document.getElementById('rhythmus-echo-screen'),
    bombDefusal: document.getElementById('bomb-defusal-screen'),
    wellenlaenge: document.getElementById('wellenlaenge-screen'),
    waiting: document.getElementById('waiting-screen'),
};

const statusText = document.getElementById('status-text');
const btnJoin = document.getElementById('btn-join');
const playerNameInput = document.getElementById('player-name');
const btnSubmitAnswer = document.getElementById('btn-submit-answer');
const quizInput = document.getElementById('quiz-answer');
const btnBuzzer = document.getElementById('btn-buzzer');
const btn10secHold = document.getElementById('btn-10sec-hold');
const btnCookieClickersMash = document.getElementById('btn-cookie-clickers-mash') || document.getElementById('btn-tip-fast-mash');
const btnTipFastMash = btnCookieClickersMash;

let socket = null;
let myPlayerId = parseInt(localStorage.getItem('playerId') || "-1");
let myPlayerName = localStorage.getItem('playerName') || "";
let myTeamColor = localStorage.getItem('playerTeamColor') || "";
let myTeamName = localStorage.getItem('playerTeamName') || "";
let myGameSessionId = parseInt(localStorage.getItem('gameSessionId') || "0");
let reconnectTimeout = null;

if (playerNameInput && myPlayerName) {
    playerNameInput.value = myPlayerName;
}

let cookieClickersClicks = 0;
let cookieClickersInterval = null;
let tipFastClicks = 0;
let tipFastInterval = null;
let isCookieClickerEnabled = false;
let isIceClimbersEnabled = false;

// Fire Emblem Controller State
let feSelectedRps = "scissors";
let feSelectedRole = "tank";
let feTurnState = null; // Vom Server empfangenes State-Objekt
let fePlannedPath = []; // [{x, y}, ...]
let feAttackDir = "up";
let feMeteorPos = { x: 5, y: 5 };
let feSwapRpsChoice = "scissors";

// Standardized Pixel-Art Icon Helper (sizes: 's', 'm', 'l')
function pxIconHtml(name, size = 's') {
    const safeName = (name || 'question').replace(/[^a-z0-9_]/gi, '');
    return `<img class="px-icon px-icon--${size}" src="assets/icons/${safeName}.svg" alt="">`;
}

const FE_RPS_NAMES = {
    scissors: "Schere",
    rock: "Stein",
    paper: "Papier"
};

const FE_RPS_ICON_KEYS = {
    scissors: "scissors",
    rock: "rock",
    paper: "paper"
};

const wsTextDecoder = (typeof TextDecoder !== 'undefined') ? new TextDecoder('utf-8') : null;
const WS_QUIET_LOG_TYPES = new Set(['fw_state', 'sudoku_partner_cursor', 'bet_buddy_timer_update', 'buzzer_timer_sync', 'pong']);
const DEBUG_LOG_MAX = 100;
const debugLogBuffer = [];
let wsKeepaliveInterval = null;
let wsLastRxMs = 0;
let wsLastGlobalSv = 0;
let wsLastPlayerSv = 0;
let wsSyncReqLastMs = 0;
let wsReconnectAttempts = 0;
let wsConnectTimeout = null;
let pendingJoinTimer = null;
let pendingJoinName = "";
let pendingJoinAttempts = 0;
let icLocalCountdownTimer = null;
let icLocalCountdownEndMs = 0;
let ccLocalCountdownTimer = null;
let ccLocalCountdownEndMs = 0;

function setJoinStatus(msgText) {
    const el = document.getElementById('join-status');
    if (!el) return;
    if (msgText) {
        el.textContent = msgText;
        el.style.display = 'block';
    } else {
        el.textContent = '';
        el.style.display = 'none';
    }
}

function clearPendingJoin(resetButton = false) {
    if (pendingJoinTimer) {
        clearTimeout(pendingJoinTimer);
        pendingJoinTimer = null;
    }
    pendingJoinName = "";
    pendingJoinAttempts = 0;
    if (resetButton && btnJoin) {
        btnJoin.disabled = false;
        btnJoin.innerText = "BEITRETEN";
    }
}

function scheduleWsReconnect() {
    if (reconnectTimeout) return;
    const delay = Math.min(2000, 350 + wsReconnectAttempts * 350);
    wsReconnectAttempts++;
    reconnectTimeout = setTimeout(() => {
        reconnectTimeout = null;
        initWebSocket();
    }, delay);
}

function attemptManualJoin() {
    if (!pendingJoinName) return;
    pendingJoinAttempts += 1;

    const sent = sendMessage({
        type: "join",
        name: pendingJoinName,
        game_session_id: 0,
        manual_join: true
    });

    if (!sent) {
        setJoinStatus("Verbindung wird aufgebaut...");
        if (!socket || socket.readyState === WebSocket.CLOSED || socket.readyState === WebSocket.CLOSING) {
            if (!reconnectTimeout) {
                initWebSocket();
            }
        }
    }

    if (btnJoin) {
        btnJoin.disabled = true;
        btnJoin.innerText = pendingJoinAttempts > 1 ? "Verbinde erneut..." : "Warte...";
    }

    if (pendingJoinTimer) {
        clearTimeout(pendingJoinTimer);
    }
    pendingJoinTimer = setTimeout(() => {
        pendingJoinTimer = null;
        if (!pendingJoinName) return;
        if (pendingJoinAttempts < 3) {
            if (socket && socket.readyState === WebSocket.OPEN && wsLastRxMs > 0 && (Date.now() - wsLastRxMs > 3000)) {
                try { socket.close(); } catch (e) { }
            }
            attemptManualJoin();
        } else {
            clearPendingJoin(true);
            setJoinStatus("Server antwortet nicht. Verbindung wird erneuert, bitte erneut tippen.");
            if (socket) {
                try { socket.close(); } catch (e) { }
            } else {
                initWebSocket();
            }
        }
    }, 2000);
}

function logDebug(msg) {
    const line = `[${new Date().toLocaleTimeString()}] ${msg}`;
    debugLogBuffer.push(line);
    if (debugLogBuffer.length > DEBUG_LOG_MAX) {
        debugLogBuffer.shift();
    }
    const el = document.getElementById('debug-log');
    if (el && el.style.display === 'block') {
        const isNearBottom = (el.scrollHeight - el.scrollTop - el.clientHeight) < 50;
        while (el.childElementCount >= DEBUG_LOG_MAX && el.firstElementChild) {
            el.removeChild(el.firstElementChild);
        }
        const div = document.createElement('div');
        div.textContent = line;
        el.appendChild(div);
        if (isNearBottom) {
            el.scrollTop = el.scrollHeight;
        }
    }
}

function renderDebugLogBuffer() {
    const el = document.getElementById('debug-log');
    if (!el) return;
    el.innerHTML = '';
    const frag = document.createDocumentFragment();
    for (const line of debugLogBuffer) {
        const div = document.createElement('div');
        div.textContent = line;
        frag.appendChild(div);
    }
    el.appendChild(frag);
    el.scrollTop = el.scrollHeight;
}

function updateScore(score) {
    const scoreDisplay = document.getElementById('score-display');
    const playerScoreSpan = document.getElementById('player-score');
    if (scoreDisplay && playerScoreSpan) {
        playerScoreSpan.innerText = score;
        logDebug("Score updated: " + score);
    }
}

function setMyTeamInfo(teamColor, teamName) {
    const cleanCol = (typeof teamColor === 'string' && /^#[0-9a-fA-F]{6}$/.test(teamColor.trim())) ? teamColor.trim() : "";
    const cleanName = (typeof teamName === 'string') ? teamName.trim() : "";
    myTeamColor = cleanCol;
    myTeamName = cleanName;
    if (cleanCol) {
        localStorage.setItem('playerTeamColor', cleanCol);
    } else {
        localStorage.removeItem('playerTeamColor');
    }
    if (cleanName) {
        localStorage.setItem('playerTeamName', cleanName);
    } else {
        localStorage.removeItem('playerTeamName');
    }
    updateUserBadge();
}

function updateUserBadge(currentScreen) {
    const userBadge = document.getElementById('user-badge');
    const userBadgeName = document.getElementById('user-badge-name');
    const teamSwatch = document.getElementById('user-team-swatch');
    if (!userBadge || !userBadgeName) return;

    if (myPlayerName) {
        userBadgeName.textContent = myPlayerName;
    }

    if (myTeamColor) {
        userBadge.style.boxShadow = `inset 0 0 0 2px ${myTeamColor}, 0 3px 0 #000`;
        userBadge.style.color = myTeamColor;
        userBadgeName.style.color = myTeamColor;
        if (teamSwatch) {
            teamSwatch.style.backgroundColor = myTeamColor;
            teamSwatch.style.display = 'inline-block';
        }
        userBadge.title = myTeamName ? `${myTeamName} | Klicken zum Abmelden / Name ändern` : "Klicken zum Abmelden / Name ändern";
    } else {
        userBadge.style.boxShadow = '';
        userBadge.style.color = '';
        userBadgeName.style.color = '';
        if (teamSwatch) {
            teamSwatch.style.backgroundColor = '';
            teamSwatch.style.display = 'none';
        }
        userBadge.title = "Klicken zum Abmelden / Name ändern";
    }

    let activeScreen = currentScreen;
    if (!activeScreen) {
        for (const key in screens) {
            if (screens[key] && screens[key].classList.contains('active')) {
                activeScreen = key;
                break;
            }
        }
    }

    // Nicht anzeigen, wenn noch kein Name gewählt oder auf dem Join-/Connection-Screen
    if (!myPlayerName || activeScreen === 'join' || activeScreen === 'connection') {
        userBadge.style.display = 'none';
    } else {
        userBadge.style.display = 'flex';
    }
}
updateUserBadge();

function showScreen(screenName) {
    // Wenn 'waiting' aufgerufen wird, aber noch gar kein Spielername existiert,
    // darf der Spieler nicht im 'Warten'-Screen feststecken, sondern muss den Namen wählen!
    if (screenName === 'waiting' && !myPlayerName) {
        screenName = 'join';
    }

    logDebug("Switching to: " + screenName);

    if (screenName !== 'terraformingMars' && typeof tmCloseCatalogModal === 'function') {
        tmCloseCatalogModal();
    }

    // Clear Cookie Clickers click batching if switching away
    if (screenName !== 'minigameCookieClickers' && screenName !== 'minigameTipFast') {
        stopCookieClickersLocalCountdown();
        if (cookieClickersClicks > 0 || cookieTotalClicks > 0) {
            sendMessage({
                type: "cookie_clickers_clicks_batch",
                clicks: cookieClickersClicks,
                total_clicks: cookieTotalClicks,
                is_final: true
            });
        }
        if (cookieClickersInterval) {
            clearInterval(cookieClickersInterval);
            cookieClickersInterval = null;
        }
        if (tipFastInterval) {
            clearInterval(tipFastInterval);
            tipFastInterval = null;
        }
        cookieClickersClicks = 0;
        tipFastClicks = 0;
        setCookieClickerState(false, "READY");
    }

    if (screenName !== 'iceClimbers') {
        stopIceClimbersLocalCountdown();
        resetIceClimbersInput();
        isIceClimbersEnabled = false;
    }

    if (screenName !== 'buzzer') {
        stopBuzzerCountdown(false);
    }

    if (screenName !== 'terraformingMars') {
        tmClearSubmitPending();
    }

    if (screenName !== 'betBuddy') {
        const bbInputSec = document.getElementById('bet-buddy-input-section');
        const bbSubmittedBox = document.getElementById('bet-buddy-submitted-box');
        const bbSpectatorBox = document.getElementById('bet-buddy-spectator-box');
        const bbTopicTitle = document.getElementById('bet-buddy-topic-title');
        const bbSpecPlayer = document.getElementById('bet-buddy-spec-player');
        const bbSpecCount = document.getElementById('bet-buddy-spec-count');
        const bbBtnSubmit = document.getElementById('btn-submit-bet');
        if (bbInputSec) bbInputSec.style.display = 'flex';
        if (bbSubmittedBox) bbSubmittedBox.style.display = 'none';
        if (bbSpectatorBox) bbSpectatorBox.style.display = 'none';
        if (bbTopicTitle) bbTopicTitle.textContent = "Thema lädt...";
        if (bbSpecPlayer) bbSpecPlayer.textContent = "";
        if (bbSpecCount) bbSpecCount.textContent = "";
        if (bbBtnSubmit) {
            bbBtnSubmit.disabled = false;
            bbBtnSubmit.textContent = "WETTE EINLOGGEN";
        }
    }

    const wasAlreadyOnScreen = Boolean(screens[screenName] && screens[screenName].classList.contains('active'));

    Object.values(screens).forEach(s => {
        if (s) s.classList.remove('active');
    });
    if (screens[screenName]) {
        screens[screenName].classList.add('active');
    } else {
        logDebug("ERROR: Screen not found: " + screenName);
        console.error("Screen nicht gefunden: " + screenName);
    }

    // Score-Anzeige auf dem Handy nicht anzeigen
    const scoreDisplay = document.getElementById('score-display');
    if (scoreDisplay) {
        scoreDisplay.style.display = 'none';
    }

    // Ice Climbers Eingaben nur beim echten Screen-Wechsel zurücksetzen
    if (!wasAlreadyOnScreen) {
        resetIceClimbersInput();
    }

    if (screenName === 'feuerWasser') {
        document.body.classList.add('fw-active');
    } else {
        document.body.classList.remove('fw-active');
        fwCleanupOnLeave();
    }

    // Benutzeranzeige oben rechts aktualisieren
    updateUserBadge(screenName);

    // Abmelden-Button nur auf dem Join- oder Connection-Screen ausblenden.
    // Auf ALLEN anderen Screens (auch 'waiting') ist er stets sichtbar!
    if (btnLogout) {
        if (screenName === 'join' || screenName === 'connection') {
            btnLogout.style.display = 'none';
        } else {
            btnLogout.style.display = 'block';
        }
    }
}

function initWebSocket() {
    // URL parameters to get Godot IP (e.g. ?ip=192.168.1.50)
    const urlParams = new URLSearchParams(window.location.search);
    const ip = urlParams.get('ip') || window.location.hostname || 'localhost'; // fallback to current host

    statusText.innerText = `Verbinde zu ${ip}...`;

    if (wsKeepaliveInterval) {
        clearInterval(wsKeepaliveInterval);
        wsKeepaliveInterval = null;
    }
    if (wsConnectTimeout) {
        clearTimeout(wsConnectTimeout);
        wsConnectTimeout = null;
    }

    if (socket) {
        try {
            socket.onopen = null;
            socket.onmessage = null;
            socket.onclose = null;
            socket.onerror = null;
            socket.close();
        } catch (e) { }
    }

    socket = new WebSocket(`ws://${ip}:8080`);
    socket.binaryType = 'arraybuffer';

    wsConnectTimeout = setTimeout(() => {
        wsConnectTimeout = null;
        if (socket && socket.readyState === WebSocket.CONNECTING) {
            logDebug("WS Handshake Timeout (>4.5s). Verbinde neu...");
            try {
                socket.onopen = null;
                socket.onmessage = null;
                socket.onclose = null;
                socket.onerror = null;
                socket.close();
            } catch (e) { }
            if (pendingJoinName) {
                setJoinStatus("Verbindung wird aufgebaut...");
            }
            scheduleWsReconnect();
        }
    }, 4500);

    socket.onopen = function (e) {
        if (wsConnectTimeout) {
            clearTimeout(wsConnectTimeout);
            wsConnectTimeout = null;
        }
        statusText.innerText = "Verbunden!";
        wsLastRxMs = Date.now();
        wsReconnectAttempts = 0;
        logDebug("WS Connected.");
        if (reconnectTimeout) {
            clearTimeout(reconnectTimeout);
            reconnectTimeout = null;
        }
        if (wsKeepaliveInterval) {
            clearInterval(wsKeepaliveInterval);
        }
        wsKeepaliveInterval = setInterval(() => {
            if (!socket || socket.readyState !== WebSocket.OPEN) return;
            if (wsLastRxMs > 0 && Date.now() - wsLastRxMs > 5500) {
                logDebug("WS Stall erkannt (>5.5s ohne Antwort). Verbinde neu...");
                try { socket.close(); } catch (err) { }
                return;
            }
            if (socket.bufferedAmount < 4096) {
                sendMessage({ type: "ping", t: Date.now() });
            }
        }, 2500);

        if (pendingJoinName) {
            logDebug("Sending pending manual join as: " + pendingJoinName);
            sendMessage({ type: "join", name: pendingJoinName, game_session_id: 0, manual_join: true });
        } else if (myPlayerName) {
            logDebug("Auto-rejoining as: " + myPlayerName);
            sendMessage({ type: "join", name: myPlayerName, game_session_id: myGameSessionId });
        } else {
            setJoinStatus("");
            if (btnJoin) {
                btnJoin.disabled = false;
                btnJoin.innerText = "BEITRETEN";
            }
            showScreen('join');
        }
    };

    socket.onmessage = function (event) {
        wsLastRxMs = Date.now();
        const rawData = event.data;
        let textData = '';
        if (typeof rawData === 'string') {
            textData = rawData;
        } else if (rawData instanceof ArrayBuffer && wsTextDecoder) {
            textData = wsTextDecoder.decode(rawData);
        } else {
            return;
        }

        let msg;
        try {
            msg = JSON.parse(textData);
            if (!WS_QUIET_LOG_TYPES.has(msg.type) && !(msg.type === 'fw_event' && msg.event === 'sfx')) {
                logDebug("RCV: " + msg.type + (msg.state ? " state=" + msg.state : ""));
            }
        } catch (e) {
            logDebug("ERR: Invalid JSON");
            console.error("Invalid JSON from server", textData);
            return;
        }

        handleServerMessage(msg);
    };

    socket.onclose = function (event) {
        logDebug("WS Closed: " + event.code);
        if (wsConnectTimeout) {
            clearTimeout(wsConnectTimeout);
            wsConnectTimeout = null;
        }
        if (wsKeepaliveInterval) {
            clearInterval(wsKeepaliveInterval);
            wsKeepaliveInterval = null;
        }
        if (myPlayerName) {
            statusText.innerText = "Verbindung verloren. Verbinde erneut...";
        } else {
            statusText.innerText = "Verbindung unterbrochen. Verbinde erneut...";
        }
        if (pendingJoinName) {
            setJoinStatus("Verbindung wird aufgebaut...");
        }
        scheduleWsReconnect();
    };

    socket.onerror = function (error) {
        logDebug("WS Error");
        console.error("WebSocket Error: ", error);
        if (wsConnectTimeout) {
            clearTimeout(wsConnectTimeout);
            wsConnectTimeout = null;
        }
        statusText.innerText = "Verbindungsfehler. Verbinde erneut...";
        if (pendingJoinName) {
            setJoinStatus("Verbindung wird aufgebaut...");
        }
        scheduleWsReconnect();
    };
}

function triggerImmediateResync() {
    if (!socket || socket.readyState !== WebSocket.OPEN) {
        if (!reconnectTimeout) {
            initWebSocket();
        }
        return;
    }
    if (Date.now() - wsLastRxMs > 2500) {
        sendMessage({ type: "ping", t: Date.now() });
    }
    if (myPlayerId !== -1 && Date.now() - wsSyncReqLastMs > 800) {
        wsSyncReqLastMs = Date.now();
        sendMessage({ type: "sync_request" });
    }
}

document.addEventListener('visibilitychange', () => {
    if (!document.hidden) triggerImmediateResync();
});
window.addEventListener('pageshow', triggerImmediateResync);
window.addEventListener('online', triggerImmediateResync);

function sendMessage(msgObj) {
    if (socket && socket.readyState === WebSocket.OPEN) {
        // Always include our ID if we have one
        if (myPlayerId !== -1) {
            msgObj.player_id = myPlayerId;
        }
        try {
            socket.send(JSON.stringify(msgObj));
            return true;
        } catch (err) {
            return false;
        }
    }
    return false;
}

function checkControllerWebVersion(msg) {
    if (!msg || msg.web_version === undefined || msg.web_version === null) return false;
    const serverVer = Number(msg.web_version);
    if (!Number.isFinite(serverVer) || serverVer === CLIENT_WEB_VERSION) return false;
    try {
        if (sessionStorage.getItem('arcaders_reloaded_v') === String(serverVer)) {
            return false;
        }
        sessionStorage.setItem('arcaders_reloaded_v', String(serverVer));
    } catch (e) { }
    logDebug(`Neue Controller-Version v${serverVer} erkannt (alt: v${CLIENT_WEB_VERSION}). Lade neu...`);
    const url = new URL(window.location.href);
    url.searchParams.set('_v', String(serverVer));
    url.searchParams.set('_t', String(Date.now()));
    window.location.replace(url.toString());
    return true;
}

function handleServerMessage(msg) {
    if (msg && msg.type === "pong") {
        const svBehind = (msg.sv !== undefined && Number(msg.sv) > wsLastGlobalSv);
        const psvBehind = (msg.psv !== undefined && Number(msg.psv) > wsLastPlayerSv);
        if (myPlayerId !== -1 && (svBehind || psvBehind) && (Date.now() - wsSyncReqLastMs > 800)) {
            wsSyncReqLastMs = Date.now();
            logDebug(`Sync-Lücke erkannt (sv=${msg.sv}/${wsLastGlobalSv}, psv=${msg.psv}/${wsLastPlayerSv}) -> sync_request`);
            sendMessage({ type: "sync_request" });
        }
        return;
    }
    if (msg && msg.sv !== undefined) {
        wsLastGlobalSv = Math.max(wsLastGlobalSv, Number(msg.sv));
    }
    if (msg && msg.psv !== undefined) {
        wsLastPlayerSv = Math.max(wsLastPlayerSv, Number(msg.psv));
    }
    if (checkControllerWebVersion(msg)) {
        return;
    }
    // Example: Server tells us to switch state
    if (msg.type === "state_change") {
        if (msg.state === "waiting" || msg.state === "inactive") {
            stopCookieClickersLocalCountdown();
            isCookieClickerEnabled = false;
            const waitTitle = document.getElementById('waiting-title');
            const waitMsg = document.getElementById('waiting-message');
            if (waitTitle) waitTitle.innerText = msg.title || (msg.state === "inactive" ? "DEATHMATCH" : "Warten...");
            if (waitMsg) waitMsg.innerText = msg.message || "Bitte schau auf den Hauptbildschirm.";
            showScreen('waiting');
        }
        else if (msg.state === "character_select") showScreen('characterSelect');
        else if (msg.state === "quiz") {
            document.getElementById('quiz-question').innerText = msg.question || "Neue Frage!";
            quizInput.value = "";
            showScreen('quiz');
        }
        else if (msg.state === "buzzer") {
            setupBuzzerScreen(msg);
        }
        else if (msg.state === "minigame_10sec") {
            // Button zurücksetzen
            if (btn10secHold) {
                btn10secHold.classList.remove('active-hold');
                btn10secHold.innerText = "HALTEN";
                btn10secHold.disabled = false;
            }
            showScreen('minigame10sec');
        }
        else if (msg.state === "minigame_cookie_clickers" || msg.state === "cookie_clickers" || msg.state === "coockie_clickers" || msg.state === "minigame_tip_fast") {
            const isEnabled = msg.enabled !== false;
            const wasAlreadyPlayingCc = Boolean(screens.minigameCookieClickers && screens.minigameCookieClickers.classList.contains('active') && isCookieClickerEnabled);
            if (isEnabled) {
                stopCookieClickersLocalCountdown();
                if (!wasAlreadyPlayingCc) {
                    setCookieClickerState(true, msg.countdown_text || "GO!");
                }
            } else {
                const cdText = msg.countdown_text || "READY";
                setCookieClickerState(false, cdText);
                if (cdText === "STOP!" || cdText === "ZEIT UM!") {
                    stopCookieClickersLocalCountdown();
                } else if (msg.remaining_ms !== undefined && Number(msg.remaining_ms) > 0) {
                    syncCookieClickersLocalCountdown(Number(msg.remaining_ms));
                }
            }
            showScreen('minigameCookieClickers');
        }
        else if (msg.state === "fire_emblem_equip") {
            const btnEquipSubmit = document.getElementById('btn-fe-equip-submit');
            if (btnEquipSubmit) {
                btnEquipSubmit.disabled = false;
                btnEquipSubmit.innerText = "AUSRÜSTUNG EINLOGGEN";
            }
            showScreen('feEquip');
        }
        else if (msg.state === "fire_emblem_turn") {
            setupFireEmblemTurn(msg);
        }
        else if (msg.state === "ice_climbers") {
            const isEnabled = msg.enabled !== false;
            const wasAlreadyPlayingIc = Boolean(screens.iceClimbers && screens.iceClimbers.classList.contains('active') && isIceClimbersEnabled);
            if (isEnabled) {
                stopIceClimbersLocalCountdown();
                if (!wasAlreadyPlayingIc) {
                    setIceClimbersState(true, msg.countdown_text || "GO!", msg.banner_text);
                }
            } else {
                setIceClimbersState(false, msg.countdown_text || "READY", msg.banner_text);
                if (msg.remaining_ms !== undefined && Number(msg.remaining_ms) > 0) {
                    syncIceClimbersLocalCountdown(Number(msg.remaining_ms));
                }
            }
            showScreen('iceClimbers');
        }
        else if (msg.state === "bet_buddy_bet") {
            setupBetBuddyScreen(msg);
        }
        else if (msg.state === "bet_buddy_spectate") {
            setupBetBuddySpectate(msg);
        }
        else if (msg.state === "size_it_up") {
            setupSizeItUpScreen(msg);
        }
        else if (msg.state === "sudoku") {
            setupSudokuScreen(msg);
        }
        else if (msg.state === "wanted") {
            setupWantedScreen(msg);
        }
        else if (msg.state === "feuer_wasser") {
            setupFeuerWasserScreen(msg);
        }
        else if (msg.state === "frage_kuerzen_cut") {
            setupFrageKuerzenCut(msg);
        }
        else if (msg.state === "frage_kuerzen_answer") {
            setupFrageKuerzenAnswer(msg);
        }
        else if (msg.state === "small_blind") {
            setupSmallBlindScreen(msg);
        }
        else if (msg.state === "safari_zone") {
            setupSafariZoneScreen(msg);
        }
        else if (msg.state === "terraforming_mars") {
            setupTerraformingMarsScreen(msg);
        }
        else if (msg.state === "rhythmus_echo") {
            setupRhythmusEchoScreen(msg);
        }
        else if (msg.state === "bomb_defusal") {
            setupBombDefusalScreen(msg);
        }
        else if (msg.state === "wellenlaenge") {
            setupWellenlaengeScreen(msg);
        }
    }
    else if (msg.type === "tm_action_rejected") {
        tmClearSubmitPending();
        tmState.locked = false;
        tmState.submitNotice = String(msg.reason || 'Aktion konnte nicht eingeloggt werden. Bitte erneut versuchen.');
        tmRenderPlanningUI();
    }
    else if (msg.type === "join_accept") {
        clearPendingJoin(false);
        setJoinStatus("");
        myPlayerId = msg.player_id;
        localStorage.setItem('playerId', myPlayerId);
        if (msg.name) {
            myPlayerName = msg.name;
        }
        localStorage.setItem('playerName', myPlayerName);
        setMyTeamInfo(msg.team_color || "", msg.team_name || "");
        resetRhythmusEchoClientState();
        resetWellenlaengeClientState();
        if (btnJoin) {
            btnJoin.disabled = false;
            btnJoin.innerText = "BEITRETEN";
        }
        if (btnLogout) btnLogout.style.display = 'block';

        if (msg.game_session_id !== undefined) {
            myGameSessionId = parseInt(msg.game_session_id);
            localStorage.setItem('gameSessionId', myGameSessionId);
        }

        // Aktualisiere sofort den Punktestand (z.B. nach Reload/Reconnect)
        if (msg.score !== undefined) {
            updateScore(msg.score);
        }

        // Wenn der Server uns mitteilt, dass das Spiel schon einen bestimmten Screen hat
        if (msg.current_state === "character_select") showScreen('characterSelect');
        else if (msg.current_state === "quiz") {
            const el = document.getElementById('quiz-question');
            if (el) el.innerText = msg.question || "Neue Frage!";
            if (quizInput) quizInput.value = "";
            showScreen('quiz');
        }
        else if (msg.current_state === "buzzer") {
            setupBuzzerScreen(msg);
        }
        else if (msg.current_state === "minigame_10sec") showScreen('minigame10sec');
        else if (msg.current_state === "minigame_cookie_clickers" || msg.current_state === "cookie_clickers" || msg.current_state === "coockie_clickers" || msg.current_state === "minigame_tip_fast") {
            const isEnabled = msg.enabled !== false;
            setCookieClickerState(isEnabled, isEnabled ? "GO!" : "READY");
            showScreen('minigameCookieClickers');
        }
        else if (msg.current_state === "fire_emblem_equip") {
            showScreen('feEquip');
        }
        else if (msg.current_state === "ice_climbers") {
            const isEnabled = msg.enabled !== false;
            setIceClimbersState(isEnabled, msg.countdown_text || (isEnabled ? "GO!" : "READY"), msg.banner_text);
            showScreen('iceClimbers');
        }
        else if (msg.current_state === "bet_buddy_bet") {
            setupBetBuddyScreen(msg);
        }
        else if (msg.current_state === "bet_buddy_spectate") {
            setupBetBuddySpectate(msg);
        }
        else if (msg.current_state === "size_it_up") {
            setupSizeItUpScreen(msg);
        }
        else if (msg.current_state === "sudoku") {
            setupSudokuScreen(msg);
        }
        else if (msg.current_state === "wanted") {
            setupWantedScreen(msg);
        }
        else if (msg.current_state === "feuer_wasser") {
            setupFeuerWasserScreen(msg);
        }
        else if (msg.current_state === "frage_kuerzen_cut") {
            setupFrageKuerzenCut(msg);
        }
        else if (msg.current_state === "frage_kuerzen_answer") {
            setupFrageKuerzenAnswer(msg);
        }
        else if (msg.current_state === "small_blind") {
            setupSmallBlindScreen(msg);
        }
        else showScreen('waiting');
    }
    else if (msg.type === "new_game_started" || msg.type === "reset_to_join") {
        logDebug("New game started: resetting session.");
        clearPendingJoin(false);
        setJoinStatus("");
        myPlayerId = -1;
        myPlayerName = "";
        wsLastGlobalSv = 0;
        wsLastPlayerSv = 0;
        localStorage.removeItem('playerName');
        setMyTeamInfo("", "");
        resetRhythmusEchoClientState();
        resetWellenlaengeClientState();
        if (msg.game_session_id !== undefined) {
            myGameSessionId = parseInt(msg.game_session_id);
            localStorage.setItem('gameSessionId', myGameSessionId);
        }
        if (playerNameInput) playerNameInput.value = "";
        if (btnJoin) {
            btnJoin.disabled = false;
            btnJoin.innerText = "BEITRETEN";
        }
        if (btnLogout) btnLogout.style.display = 'none';
        showScreen('join');
    }
    else if (msg.type === "left_game_confirmed") {
        logDebug("Left game confirmed.");
        clearPendingJoin(false);
        setJoinStatus("");
        myPlayerId = -1;
        myPlayerName = "";
        localStorage.removeItem('playerName');
        setMyTeamInfo("", "");
        resetRhythmusEchoClientState();
        resetWellenlaengeClientState();
        if (playerNameInput) playerNameInput.value = "";
        if (btnJoin) {
            btnJoin.disabled = false;
            btnJoin.innerText = "BEITRETEN";
        }
        if (btnLogout) btnLogout.style.display = 'none';
        showScreen('join');
    }
    else if (msg.type === "team_update") {
        setMyTeamInfo(msg.team_color || "", msg.team_name || "");
    }
    else if (msg.type === "score_update") {
        updateScore(msg.score);
    }
    else if (msg.type === "cookie_clickers_countdown" || msg.type === "tip_fast_countdown") {
        if (isCookieClickerEnabled) return;
        const lockText = document.getElementById('cookie-lock-text');
        const lockBadge = document.getElementById('cookie-lock-badge');
        if (lockBadge) lockBadge.classList.remove('hidden', 'go');
        if (lockText) lockText.textContent = msg.countdown_text || "READY";
        if (msg.remaining_ms !== undefined && Number(msg.remaining_ms) > 0) {
            syncCookieClickersLocalCountdown(Number(msg.remaining_ms));
        }
    }
    else if (msg.type === "ice_climbers_countdown") {
        if (isIceClimbersEnabled) return;
        const lockText = document.getElementById('ic-lock-text');
        const lockBadge = document.getElementById('ic-lock-badge');
        if (lockBadge) lockBadge.classList.remove('hidden', 'go');
        if (lockText) lockText.textContent = msg.countdown_text || "READY";
        if (msg.remaining_ms !== undefined && Number(msg.remaining_ms) > 0) {
            syncIceClimbersLocalCountdown(Number(msg.remaining_ms));
        }
    }
    else if (msg.type === "buzzer_locked") {
        const buzzerLockedBadge = document.getElementById('buzzer-locked-badge');
        if (buzzerLockedBadge) {
            buzzerLockedBadge.innerText = (msg.player_name || "Jemand") + " hat gebuzzert!";
            buzzerLockedBadge.style.display = 'block';
        }
        if (btnBuzzer) {
            btnBuzzer.disabled = true;
            btnBuzzer.classList.add('buzzer-disabled');
        }
        stopBuzzerCountdown(true);
    }
    else if (msg.type === "buzzer_unlocked") {
        const buzzerLockedBadge = document.getElementById('buzzer-locked-badge');
        if (buzzerLockedBadge) buzzerLockedBadge.style.display = 'none';
        if (btnBuzzer) {
            btnBuzzer.disabled = false;
            btnBuzzer.classList.remove('buzzer-disabled');
        }
    }
    else if (msg.type === "buzzer_timer_sync") {
        // Handy zeigt laut Regel 9 keinen Timer
    }
    else if (msg.type === "bet_buddy_timer_update") {
        updateBetBuddySpectatorTimer(msg);
    }
    else if (msg.type === "size_it_up_team_sync") {
        handleSizeItUpTeamSync(msg);
    }
    else if (msg.type === "sudoku_team_sync") {
        handleSudokuTeamSync(msg);
    }
    else if (msg.type === "sudoku_partner_cursor") {
        handleSudokuPartnerCursor(msg);
    }
    else if (msg.type === "wanted_penalty") {
        handleWantedPenalty(msg);
    }
    else if (msg.type === "wanted_countdown") {
        handleWantedCountdown(msg);
    }
    else if (msg.type === "wanted_round_found") {
        handleWantedRoundFound(msg);
    }
    else if (msg.type === "fw_level") {
        handleFeuerWasserLevel(msg);
    }
    else if (msg.type === "fw_state") {
        handleFeuerWasserState(msg);
    }
    else if (msg.type === "fw_countdown") {
        handleFeuerWasserCountdown(msg);
    }
    else if (msg.type === "fw_event") {
        handleFeuerWasserEvent(msg);
    }
    else if (msg.type === "fk_countdown") {
        handleFrageKuerzenCountdown(msg);
    }
    else if (msg.type === "join_rejected") {
        // Name existiert im laufenden Spiel nicht -> zurueck zur Namenseingabe
        clearPendingJoin(false);
        setJoinStatus("");
        myPlayerName = "";
        myPlayerId = -1;
        localStorage.removeItem('playerName');
        setMyTeamInfo("", "");
        resetRhythmusEchoClientState();
        resetWellenlaengeClientState();
        if (btnJoin) {
            btnJoin.disabled = false;
            btnJoin.innerText = "BEITRETEN";
        }
        if (btnLogout) btnLogout.style.display = 'none';
        showScreen('join');
        alert(msg.reason || "Dieser Spieler existiert im aktuell laufenden Spiel nicht.");
    }
    else if (msg.type === "kicked") {
        alert("Du wurdest vom Spielleiter entfernt.");
        localStorage.removeItem('playerName');
        localStorage.removeItem('playerTeamColor');
        localStorage.removeItem('playerTeamName');
        location.reload();
    }
}

// =========================================================================
// FIRE EMBLEM MINIGAME LOGIC
// =========================================================================

const rpsButtons = document.querySelectorAll('#fe-rps-group .fe-choice-btn');
rpsButtons.forEach(btn => {
    btn.addEventListener('click', () => {
        rpsButtons.forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        feSelectedRps = btn.dataset.rps;
    });
});

const roleButtons = document.querySelectorAll('#fe-role-group .fe-role-btn');
roleButtons.forEach(btn => {
    btn.addEventListener('click', () => {
        roleButtons.forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        feSelectedRole = btn.dataset.role;
    });
});

const btnFeEquipSubmit = document.getElementById('btn-fe-equip-submit');
if (btnFeEquipSubmit) {
    btnFeEquipSubmit.addEventListener('click', () => {
        btnFeEquipSubmit.disabled = true;
        btnFeEquipSubmit.innerText = "GESENDET...";
        sendMessage({
            type: "fe_equip_submit",
            rps: feSelectedRps,
            role: feSelectedRole
        });
        showScreen('waiting');
    });
}

function isFeValidCell(x, y, state) {
    const size = state.grid_size || 11;
    const cx = state.center ? state.center.x : 5;
    const cy = state.center ? state.center.y : 5;
    const maxDist = state.max_arena_dist || 7;
    if (x < 0 || x >= size || y < 0 || y >= size) return false;
    return (Math.abs(x - cx) + Math.abs(y - cy)) <= maxDist;
}

function getFeArenaRingDist(x, y, state) {
    const cx = state.center ? state.center.x : 5;
    const cy = state.center ? state.center.y : 5;
    const dx = Math.abs(x - cx);
    const dy = Math.abs(y - cy);
    const manh = dx + dy;
    const cheb = Math.max(dx, dy);
    const clampCheb = Math.min(2, Math.max(0, cheb - 1));
    return Math.max(manh, cheb + clampCheb);
}

function isFeDangerZone(x, y, state) {
    const zoneDist = state.zone_max_dist !== undefined ? state.zone_max_dist : 7;
    return getFeArenaRingDist(x, y, state) > zoneDist;
}

const FE_CELL_PX = 52;
const FE_CELL_GAP = 3;
const FE_GRID_PAD = 10;
let fePanOffset = { x: 0, y: 0 };
let feDragActive = false;
let feDragMoved = false;
let feDragStartPt = { x: 0, y: 0 };
let feDragStartPan = { x: 0, y: 0 };

function applyFePanTransform(animate = false) {
    const zoomGrid = document.getElementById('fe-zoom-grid');
    const vp = document.getElementById('fe-map-viewport');
    if (!zoomGrid || !vp) return;

    const vpW = vp.clientWidth || 286;
    const vpH = vp.clientHeight || 286;
    const totalPx = 13 * FE_CELL_PX + 12 * FE_CELL_GAP + FE_GRID_PAD * 2;
    const minX = Math.min(0, vpW - totalPx);
    const minY = Math.min(0, vpH - totalPx);

    fePanOffset.x = Math.max(minX, Math.min(0, fePanOffset.x));
    fePanOffset.y = Math.max(minY, Math.min(0, fePanOffset.y));

    zoomGrid.style.transition = animate ? 'transform 0.24s cubic-bezier(0.22, 1, 0.36, 1)' : 'none';
    zoomGrid.style.transform = `translate(${Math.round(fePanOffset.x)}px, ${Math.round(fePanOffset.y)}px)`;
}

function centerFeCameraOnCell(cx, cy, animate = true) {
    const vp = document.getElementById('fe-map-viewport');
    const vpW = (vp && vp.clientWidth) ? vp.clientWidth : 286;
    const vpH = (vp && vp.clientHeight) ? vp.clientHeight : 286;
    const col = cx + 1;
    const row = cy + 1;
    const cellCenterX = FE_GRID_PAD + col * (FE_CELL_PX + FE_CELL_GAP) + FE_CELL_PX * 0.5;
    const cellCenterY = FE_GRID_PAD + row * (FE_CELL_PX + FE_CELL_GAP) + FE_CELL_PX * 0.5;
    fePanOffset.x = vpW * 0.5 - cellCenterX;
    fePanOffset.y = vpH * 0.5 - cellCenterY;
    applyFePanTransform(animate);
}

(function initFeViewportDrag() {
    const vp = document.getElementById('fe-map-viewport');
    if (!vp) return;

    const onStart = (clientX, clientY) => {
        feDragActive = true;
        feDragMoved = false;
        feDragStartPt = { x: clientX, y: clientY };
        feDragStartPan = { x: fePanOffset.x, y: fePanOffset.y };
    };

    const onMove = (clientX, clientY) => {
        if (!feDragActive) return;
        const dx = clientX - feDragStartPt.x;
        const dy = clientY - feDragStartPt.y;
        if (Math.hypot(dx, dy) > 7) {
            feDragMoved = true;
        }
        if (feDragMoved) {
            fePanOffset.x = feDragStartPan.x + dx;
            fePanOffset.y = feDragStartPan.y + dy;
            applyFePanTransform(false);
        }
    };

    const onEnd = () => {
        feDragActive = false;
    };

    vp.addEventListener('touchstart', (e) => {
        if (e.touches.length === 1) {
            onStart(e.touches[0].clientX, e.touches[0].clientY);
        }
    }, { passive: true });

    vp.addEventListener('touchmove', (e) => {
        if (!feDragActive || e.touches.length !== 1) return;
        onMove(e.touches[0].clientX, e.touches[0].clientY);
        if (feDragMoved && e.cancelable) {
            e.preventDefault();
        }
    }, { passive: false });

    vp.addEventListener('touchend', onEnd);
    vp.addEventListener('touchcancel', onEnd);

    vp.addEventListener('mousedown', (e) => {
        if (e.button !== 0) return;
        onStart(e.clientX, e.clientY);
    });
    window.addEventListener('mousemove', (e) => {
        if (feDragActive) onMove(e.clientX, e.clientY);
    });
    window.addEventListener('mouseup', onEnd);

    const btnCenter = document.getElementById('btn-fe-center-cam');
    if (btnCenter) {
        btnCenter.addEventListener('click', (e) => {
            e.stopPropagation();
            const endPos = getFeCurrentEndPos();
            centerFeCameraOnCell(endPos.x, endPos.y, true);
        });
    }
})();

function getFeCurrentEndPos() {
    if (!feTurnState || !feTurnState.me) return { x: 5, y: 5 };
    if (fePlannedPath.length > 0) {
        return fePlannedPath[fePlannedPath.length - 1];
    }
    return { x: feTurnState.me.x, y: feTurnState.me.y };
}

function getFeAttackTargetCell() {
    const endPos = getFeCurrentEndPos();
    if (feAttackDir === "up") return { x: endPos.x, y: endPos.y - 1 };
    if (feAttackDir === "down") return { x: endPos.x, y: endPos.y + 1 };
    if (feAttackDir === "left") return { x: endPos.x - 1, y: endPos.y };
    if (feAttackDir === "right") return { x: endPos.x + 1, y: endPos.y };
    return { x: endPos.x, y: endPos.y - 1 };
}

function getCharSpritePath(charId) {
    const map = {
        Aaron: "sprites/spr_aaron_idle_1.png",
        Anna: "sprites/spr_anna_idle_1.png",
        Cedi: "sprites/spr_cedric_idle_1.png",
        Cedric: "sprites/spr_cedric_idle_1.png",
        Fenna: "sprites/spr_fenna_idle_1.png",
        Finnja: "sprites/spr_finnja_idle_1.png",
        Halank: "sprites/spr_halank_idle_1.png",
        Ida: "sprites/spr_ida_idle_1.png",
        Jan: "sprites/spr_jan_idle_1.png",
        Janek: "sprites/spr_janek_idle_1.png",
        Joshua: "sprites/spr_joshua_idle_1.png",
        Leonie: "sprites/spr_leonie_idle_1.png",
        Lia: "sprites/spr_lia_idle_1.png",
        Luca: "sprites/spr_luca_idle_1.png",
        Marius: "sprites/spr_marius_idle_1.png",
        Mikka: "sprites/spr_mikka_idle_1.png",
        Miles: "sprites/spr_miles_idle_1.png",
        Paul: "sprites/spr_paul_idle_1.png",
        Philippe: "sprites/spr_philippe_idle_1.png",
        Simon: "sprites/spr_simon_idle_1.png",
        Timo: "sprites/spr_timo_idle_1.png",
        Yannick: "sprites/spr_yannick_idle_1.png"
    };
    return `assets/characters/${map[charId] || map["Cedi"]}?v=${CLIENT_WEB_VERSION}`;
}

function setupFireEmblemTurn(msg) {
    feTurnState = msg;
    fePlannedPath = [];
    feAttackDir = "up";

    if (!msg.me || !msg.me.alive || msg.me.turn_ready) {
        showScreen('waiting');
        return;
    }

    const btnTurnSubmit = document.getElementById('btn-fe-turn-submit');
    if (btnTurnSubmit) {
        btnTurnSubmit.disabled = false;
        btnTurnSubmit.innerText = "ZUG BESTÄTIGEN";
    }

    document.querySelectorAll('#fe-atk-group .fe-atk-btn').forEach(b => {
        b.classList.toggle('selected', b.dataset.atk === feAttackDir);
    });

    // Standard-Auswahl für Typ-Wechsel-Feld (nächster Typ im Zyklus)
    const rpsOrder = ["scissors", "rock", "paper"];
    const currIdx = rpsOrder.indexOf(msg.me.rps || "rock");
    feSwapRpsChoice = rpsOrder[(currIdx + 1) % rpsOrder.length];
    document.querySelectorAll('#fe-swap-group .fe-swap-btn').forEach(b => {
        b.classList.toggle('selected', b.dataset.swapRps === feSwapRpsChoice);
    });

    // Standard-Ziel für Meteor (+ Bereich): nächster lebender Gegner oder Kartenmitte
    feMeteorPos = { x: msg.center ? msg.center.x : 5, y: msg.center ? msg.center.y : 5 };
    let bestDist = 999;
    (msg.units || []).forEach(u => {
        if (u.team_index !== msg.me.team_index) {
            const d = Math.abs(u.x - msg.me.x) + Math.abs(u.y - msg.me.y);
            if (d < bestDist) {
                bestDist = d;
                feMeteorPos = { x: u.x, y: u.y };
            }
        }
    });

    renderFireEmblemZoomGrid();
    showScreen('feTurn');
    requestAnimationFrame(() => {
        centerFeCameraOnCell(msg.me.x, msg.me.y, false);
    });
}

function tryAddFeStep(nx, ny) {
    if (!feTurnState || !feTurnState.me) return;
    const maxSteps = feTurnState.me.steps || 2;

    // Wenn man auf das vorletzte Feld tippt -> Schritt rückgängig machen
    if (fePlannedPath.length >= 2) {
        const prev = fePlannedPath[fePlannedPath.length - 2];
        if (prev.x === nx && prev.y === ny) {
            fePlannedPath.pop();
            renderFireEmblemZoomGrid();
            centerFeCameraOnCell(nx, ny, true);
            return;
        }
    } else if (fePlannedPath.length === 1) {
        if (feTurnState.me.x === nx && feTurnState.me.y === ny) {
            fePlannedPath.pop();
            renderFireEmblemZoomGrid();
            centerFeCameraOnCell(nx, ny, true);
            return;
        }
    }

    if (fePlannedPath.length >= maxSteps) return;
    if (!isFeValidCell(nx, ny, feTurnState)) return;

    const curr = getFeCurrentEndPos();
    const dist = Math.abs(nx - curr.x) + Math.abs(ny - curr.y);
    if (dist !== 1) return;

    fePlannedPath.push({ x: nx, y: ny });
    renderFireEmblemZoomGrid();
    centerFeCameraOnCell(nx, ny, true);
}

function renderFireEmblemZoomGrid() {
    if (!feTurnState || !feTurnState.me) return;
    const me = feTurnState.me;
    const maxSteps = me.steps || 2;

    const hpEl = document.getElementById('fe-hud-hp');
    const typeEl = document.getElementById('fe-hud-type');
    const stepsEl = document.getElementById('fe-hud-steps');
    if (hpEl) hpEl.innerHTML = `${pxIconHtml('heart', 's')} ${me.hp}/${me.max_hp} (${pxIconHtml('sword', 's')}${me.dmg})`;
    if (typeEl) {
        const rpsKey = FE_RPS_ICON_KEYS[me.rps] || 'rock';
        const rpsName = FE_RPS_NAMES[me.rps] || 'Stein';
        typeEl.innerHTML = `${pxIconHtml(rpsKey, 's')} ${rpsName}`;
    }
    if (stepsEl) stepsEl.innerHTML = `${pxIconHtml('boots', 's')} ${fePlannedPath.length}/${maxSteps}`;

    const zoomGrid = document.getElementById('fe-zoom-grid');
    if (!zoomGrid) return;
    zoomGrid.innerHTML = '';

    const endPos = getFeCurrentEndPos();
    const atkCell = getFeAttackTargetCell();
    const gridSize = feTurnState.grid_size || 11;
    const roundNum = feTurnState.round || 1;
    const zoneDist = feTurnState.zone_max_dist !== undefined ? feTurnState.zone_max_dist : 7;
    const turnsUntilShrink = 2 - ((roundNum - 1) % 2);

    // Prüfe ob der Endpunkt auf einem Wechsel-Feld liegt
    const landsOnSwap = (feTurnState.specials || []).some(
        s => s.type === "type_swap" && s.x === endPos.x && s.y === endPos.y
    );
    const swapBox = document.getElementById('fe-swap-box');
    if (swapBox) {
        swapBox.style.display = landsOnSwap ? 'flex' : 'none';
    }

    // Prüfe ob der Endpunkt auf einem Meteor-Schrein liegt
    const landsOnMeteor = (feTurnState.specials || []).some(
        s => s.type === "meteor" && s.x === endPos.x && s.y === endPos.y
    );
    const meteorBox = document.getElementById('fe-meteor-box');
    if (meteorBox) {
        const wasHidden = (meteorBox.style.display === 'none' || !meteorBox.style.display);
        meteorBox.style.display = landsOnMeteor ? 'flex' : 'none';
        if (landsOnMeteor) {
            renderFireEmblemMeteorGrid();
            if (wasHidden) {
                setTimeout(() => {
                    meteorBox.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                }, 60);
            }
        }
    }

    // Rendere das vollständige 13x13 Schlachtfeld inkl. äußerem Feuerring (cx/cy von -1 bis gridSize)
    for (let cy = -1; cy <= gridSize; cy++) {
        for (let cx = -1; cx <= gridSize; cx++) {
            const cellDiv = document.createElement('div');
            cellDiv.className = 'fe-cell';
            const rDist = getFeArenaRingDist(cx, cy, feTurnState);
            const isValid = isFeValidCell(cx, cy, feTurnState);

            if (!isValid) {
                if (rDist === 8) {
                    cellDiv.classList.add('perim-fire-cell');
                    const fireLayer = document.createElement('div');
                    const firePhase = ((cx * 3 + cy * 5) % 4 + 4) % 4;
                    fireLayer.className = `fe-cell-fire fe-fire-p${firePhase}`;
                    cellDiv.appendChild(fireLayer);
                } else {
                    cellDiv.classList.add('void');
                }
                zoomGrid.appendChild(cellDiv);
                continue;
            }

            const inDanger = rDist > zoneDist;
            const isNextRing = (!inDanger && zoneDist > 1 && rDist === zoneDist && turnsUntilShrink === 1);
            const isChecker = ((cx + cy) % 2) === 0;
            const terrainHash = (cx * 17 + cy * 31 + cx * cy * 7) % 10;
            const isBareDirt = terrainHash < 5;

            if (isBareDirt) {
                cellDiv.classList.add(isChecker ? 'terrain-dirt' : 'terrain-dirt-alt');
            } else if (!isChecker) {
                cellDiv.classList.add('terrain-grass-alt');
            }
            if (isNextRing) {
                cellDiv.classList.add('next-ring');
                const emberLayer = document.createElement('div');
                const emberPhase = ((cx * 3 + cy * 5) % 2 + 2) % 2;
                emberLayer.className = `fe-cell-ember fe-ember-p${emberPhase}`;
                cellDiv.appendChild(emberLayer);
            }

            // Sonderfeld exakt wie auf dem Hauptbildschirm einfärben + zentriertes M-Icon
            const spec = (feTurnState.specials || []).find(s => s.x === cx && s.y === cy);
            if (spec && !inDanger) {
                cellDiv.classList.add(`special-${spec.type}`);
                const centerIcon = document.createElement('span');
                centerIcon.className = 'fe-cell-special-center';
                centerIcon.innerHTML = pxIconHtml(spec.icon || 'question', 'm');
                cellDiv.appendChild(centerIcon);
            }

            if (inDanger) {
                cellDiv.classList.add('danger');
                const fireLayer = document.createElement('div');
                const firePhase = ((cx * 3 + cy * 5) % 4 + 4) % 4;
                fireLayer.className = `fe-cell-fire fe-fire-p${firePhase}`;
                cellDiv.appendChild(fireLayer);
            }

            // Ist das Feld direkt vom aktuellen Endpunkt aus erreichbar?
            const distFromEnd = Math.abs(cx - endPos.x) + Math.abs(cy - endPos.y);
            if (distFromEnd === 1 && fePlannedPath.length < maxSteps) {
                cellDiv.classList.add('reachable');
            }

            // Ist das Feld im geplanten Pfad? -> Blau färben!
            let stepIndex = -1;
            for (let i = 0; i < fePlannedPath.length; i++) {
                if (fePlannedPath[i].x === cx && fePlannedPath[i].y === cy) {
                    stepIndex = i + 1;
                }
            }
            if (stepIndex !== -1 || (fePlannedPath.length > 0 && cx === me.x && cy === me.y)) {
                cellDiv.classList.add('in-path');
            }

            // Liegt das Feld im gewählten + Bereich des Meteors?
            if (landsOnMeteor && (Math.abs(cx - feMeteorPos.x) + Math.abs(cy - feMeteorPos.y)) <= 1) {
                cellDiv.classList.add('meteor-impact');
            }

            // Ist das Feld das gewählte Schlag-Zielfeld?
            const isAtkTarget = (cx === atkCell.x && cy === atkCell.y);
            if (isAtkTarget) {
                cellDiv.classList.add('attack-target');
            }

            // Einheit auf diesem Feld? (gleicher Aufbau wie auf dem Hauptbildschirm)
            const unit = (feTurnState.units || []).find(u => u.x === cx && u.y === cy);
            if (unit) {
                const isAlly = (unit.team_index === me.team_index);
                const tColor = unit.team_color || (isAlly ? '#4caf50' : '#ef5350');

                const ring = document.createElement('div');
                ring.className = 'fe-cell-team-ring';
                ring.style.borderColor = tColor;
                ring.style.backgroundColor = `${tColor}44`;
                cellDiv.appendChild(ring);

                const img = document.createElement('img');
                img.className = 'fe-cell-unit-img';
                img.src = getCharSpritePath(unit.character);
                cellDiv.appendChild(img);

                const uBadge = document.createElement('span');
                uBadge.className = 'fe-cell-badge';
                const rpsKey = FE_RPS_ICON_KEYS[unit.rps] || 'rock';
                const boostHtml = unit.dmg_boost ? pxIconHtml('bolt', 's') : '';
                uBadge.innerHTML = `${pxIconHtml(rpsKey, 's')}${boostHtml}`;
                cellDiv.appendChild(uBadge);

                const hpSpan = document.createElement('span');
                hpSpan.className = 'fe-cell-hp';
                const hpRatio = (unit.hp || 0) / Math.max(1, unit.max_hp || 8);
                hpSpan.style.color = hpRatio > 0.5 ? '#59ff73' : (hpRatio > 0.25 ? '#ffd940' : '#ff5959');
                hpSpan.innerHTML = `${unit.hp}${pxIconHtml('heart', 's')}`;
                cellDiv.appendChild(hpSpan);

                const nameSpan = document.createElement('span');
                nameSpan.className = 'fe-cell-name';
                nameSpan.innerText = unit.name || '';
                cellDiv.appendChild(nameSpan);
            }

            // Schlag-Icon auf dem Angriffsziel
            if (isAtkTarget) {
                const numSpan = document.createElement('span');
                numSpan.className = 'fe-cell-step-num';
                numSpan.innerHTML = pxIconHtml('sword', 's');
                cellDiv.appendChild(numSpan);
            }

            cellDiv.addEventListener('click', () => {
                if (feDragMoved) return;
                tryAddFeStep(cx, cy);
            });

            zoomGrid.appendChild(cellDiv);
        }
    }

    // Zeichne durchgehenden weißen Pfeil über die geplanten Schritte auf dem 13x13 Feld
    if (fePlannedPath.length > 0) {
        const pitch = FE_CELL_PX + FE_CELL_GAP;
        const half = FE_CELL_PX * 0.5;
        const innerSpan = 13 * FE_CELL_PX + 12 * FE_CELL_GAP;
        const pathCoords = [{ x: me.x, y: me.y }, ...fePlannedPath];
        const svgPts = pathCoords.map(p => ({
            x: (p.x + 1) * pitch + half,
            y: (p.y + 1) * pitch + half
        }));

        if (svgPts.length >= 2) {
            const last = svgPts[svgPts.length - 1];
            const prev = svgPts[svgPts.length - 2];
            const dx = last.x - prev.x;
            const dy = last.y - prev.y;
            const len = Math.hypot(dx, dy) || 1;
            const ux = dx / len;
            const uy = dy / len;
            const px = -uy;
            const py = ux;

            const linePts = svgPts.map((pt, idx) => {
                if (idx === svgPts.length - 1) {
                    return `${(pt.x - ux * 10).toFixed(1)},${(pt.y - uy * 10).toFixed(1)}`;
                }
                return `${pt.x.toFixed(1)},${pt.y.toFixed(1)}`;
            }).join(' ');

            const tipX = last.x + ux * 4;
            const tipY = last.y + uy * 4;
            const baseLX = last.x - ux * 13 + px * 9.5;
            const baseLY = last.y - uy * 13 + py * 9.5;
            const baseRX = last.x - ux * 13 - px * 9.5;
            const baseRY = last.y - uy * 13 - py * 9.5;
            const headPoints = `${tipX.toFixed(1)},${tipY.toFixed(1)} ${baseLX.toFixed(1)},${baseLY.toFixed(1)} ${baseRX.toFixed(1)},${baseRY.toFixed(1)}`;

            const svgEl = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
            svgEl.setAttribute('class', 'fe-path-svg');
            svgEl.setAttribute('viewBox', `0 0 ${innerSpan} ${innerSpan}`);
            svgEl.setAttribute('preserveAspectRatio', 'none');
            svgEl.innerHTML = `
                <polyline points="${linePts}" fill="none" stroke="rgba(0,0,0,0.78)" stroke-width="11" stroke-linecap="round" stroke-linejoin="round" />
                <polyline points="${linePts}" fill="none" stroke="#ffffff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" />
                <polygon points="${headPoints}" fill="#ffffff" stroke="rgba(0,0,0,0.78)" stroke-width="2.5" stroke-linejoin="round" />
            `;
            zoomGrid.appendChild(svgEl);
        }
    }

    applyFePanTransform(false);
}

function renderFireEmblemMeteorGrid() {
    const mGrid = document.getElementById('fe-meteor-grid');
    if (!mGrid || !feTurnState || !feTurnState.me) return;
    mGrid.innerHTML = '';
    const gridSize = feTurnState.grid_size || 11;
    const me = feTurnState.me;

    for (let y = 0; y < gridSize; y++) {
        for (let x = 0; x < gridSize; x++) {
            const cell = document.createElement('div');
            cell.className = 'fe-meteor-cell';
            if (!isFeValidCell(x, y, feTurnState)) {
                cell.classList.add('void');
                mGrid.appendChild(cell);
                continue;
            }
            if (isFeDangerZone(x, y, feTurnState)) {
                cell.classList.add('danger');
            }
            const dist = Math.abs(x - feMeteorPos.x) + Math.abs(y - feMeteorPos.y);
            if (dist === 0) {
                cell.classList.add('plus-center');
            } else if (dist === 1) {
                cell.classList.add('plus-area');
            }

            const unit = (feTurnState.units || []).find(u => u.x === x && u.y === y);
            if (unit) {
                const dot = document.createElement('span');
                dot.className = 'fe-meteor-dot ' + (unit.team_index === me.team_index ? 'ally' : 'enemy');
                cell.appendChild(dot);
            }

            cell.addEventListener('click', () => {
                feMeteorPos = { x, y };
                renderFireEmblemZoomGrid();
            });
            mGrid.appendChild(cell);
        }
    }
}

document.querySelectorAll('.fe-step-btn[data-dir]').forEach(btn => {
    btn.addEventListener('click', () => {
        const dir = btn.dataset.dir;
        const curr = getFeCurrentEndPos();
        if (dir === "up") tryAddFeStep(curr.x, curr.y - 1);
        else if (dir === "down") tryAddFeStep(curr.x, curr.y + 1);
        else if (dir === "left") tryAddFeStep(curr.x - 1, curr.y);
        else if (dir === "right") tryAddFeStep(curr.x + 1, curr.y);
    });
});

const btnFeUndo = document.getElementById('btn-fe-undo-step');
if (btnFeUndo) {
    btnFeUndo.addEventListener('click', () => {
        if (fePlannedPath.length > 0) {
            fePlannedPath.pop();
            renderFireEmblemZoomGrid();
        }
    });
}

document.querySelectorAll('#fe-atk-group .fe-atk-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        document.querySelectorAll('#fe-atk-group .fe-atk-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        feAttackDir = btn.dataset.atk;
        renderFireEmblemZoomGrid();
    });
});

document.querySelectorAll('#fe-swap-group .fe-swap-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        document.querySelectorAll('#fe-swap-group .fe-swap-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        feSwapRpsChoice = btn.dataset.swapRps;
    });
});

const btnFeTurnSubmit = document.getElementById('btn-fe-turn-submit');
if (btnFeTurnSubmit) {
    btnFeTurnSubmit.addEventListener('click', () => {
        btnFeTurnSubmit.disabled = true;
        btnFeTurnSubmit.innerText = "ZUG GESENDET";

        sendMessage({
            type: "fe_turn_submit",
            path: fePlannedPath,
            attack_dir: feAttackDir,
            meteor_pos: feMeteorPos,
            swap_rps: feSwapRpsChoice
        });
        showScreen('waiting');
    });
}

// UI Event Listeners
const btnLogout = document.getElementById('btn-logout');
const btnToggleDebug = document.getElementById('btn-toggle-debug');
const btnReload = document.getElementById('btn-reload');
const debugLog = document.getElementById('debug-log');

if (btnToggleDebug && debugLog) {
    btnToggleDebug.addEventListener('click', () => {
        const isHidden = debugLog.style.display === 'none' || getComputedStyle(debugLog).display === 'none';
        debugLog.style.display = isHidden ? 'block' : 'none';
        if (isHidden) {
            renderDebugLogBuffer();
        }
    });
}

if (btnReload) {
    btnReload.addEventListener('click', () => {
        btnReload.classList.add('is-spinning');
        setTimeout(() => {
            const url = new URL(window.location.href);
            url.searchParams.set('_r', String(Date.now()));
            window.location.replace(url.toString());
        }, 120);
    });
}

function performLogout() {
    if (confirm("Möchtest du dich abmelden und den Spieler wechseln?")) {
        sendMessage({ type: "leave_game" });
        clearPendingJoin(true);
        setJoinStatus("");
        localStorage.removeItem('playerName');
        localStorage.removeItem('playerId');
        localStorage.removeItem('gameSessionId');
        myPlayerName = "";
        myPlayerId = -1;
        myGameSessionId = 0;
        setMyTeamInfo("", "");
        resetRhythmusEchoClientState();
        resetWellenlaengeClientState();
        if (playerNameInput) playerNameInput.value = "";
        if (btnLogout) btnLogout.style.display = 'none';
        if (btnJoin) {
            btnJoin.disabled = false;
            btnJoin.innerText = "BEITRETEN";
        }
        showScreen('join');
    }
}

if (btnLogout) {
    btnLogout.addEventListener('click', performLogout);

    if (myPlayerName) {
        btnLogout.style.display = 'block';
    }
}

const userBadgeElement = document.getElementById('user-badge');
if (userBadgeElement) {
    userBadgeElement.style.cursor = 'pointer';
    userBadgeElement.title = "Klicken zum Abmelden / Name ändern";
    userBadgeElement.addEventListener('click', performLogout);
}

if (btnJoin && playerNameInput) {
    btnJoin.addEventListener('click', () => {
        const name = playerNameInput.value.trim();
        logDebug("Click Beitreten: " + name);
        if (name) {
            myPlayerName = name;
            localStorage.setItem('playerName', name);
            updateUserBadge();
            if (btnLogout) btnLogout.style.display = 'block';
            pendingJoinName = name;
            pendingJoinAttempts = 0;
            setJoinStatus("");
            btnJoin.disabled = true;
            btnJoin.innerText = "Warte...";
            attemptManualJoin();
        }
    });

    playerNameInput.addEventListener('keydown', (e) => {
        if (e.key === 'Enter') {
            btnJoin.click();
        }
    });
}

if (btnSubmitAnswer && quizInput) {
    btnSubmitAnswer.addEventListener('click', () => {
        const answer = quizInput.value.trim();
        if (answer) {
            sendMessage({ type: "quiz_answer", answer: answer });
            showScreen('waiting'); // wait for others
        }
    });
}

let buzzerCountdownTimer = null;
let buzzerSecondsLeft = 30;

function updateBuzzerTimerDisplay(sec, isPaused) {
    const badge = document.getElementById('buzzer-timer-badge');
    const secEl = document.getElementById('buzzer-timer-sec');
    if (!badge) return;

    badge.classList.remove('warning', 'paused');
    if (isPaused) {
        badge.classList.add('paused');
        badge.innerHTML = "⏱ PAUSIERT";
    } else {
        badge.innerHTML = `⏱ <span id="buzzer-timer-sec">${sec}</span>s`;
        if (sec <= 5) {
            badge.classList.add('warning');
        }
    }
}

function startBuzzerCountdown(sec = 30) {
    if (buzzerCountdownTimer) clearInterval(buzzerCountdownTimer);
    buzzerSecondsLeft = sec;
    updateBuzzerTimerDisplay(buzzerSecondsLeft, false);

    buzzerCountdownTimer = setInterval(() => {
        buzzerSecondsLeft--;
        if (buzzerSecondsLeft <= 0) {
            buzzerSecondsLeft = 0;
            clearInterval(buzzerCountdownTimer);
            buzzerCountdownTimer = null;
        }
        updateBuzzerTimerDisplay(buzzerSecondsLeft, false);
    }, 1000);
}

function stopBuzzerCountdown(isPaused = false) {
    if (buzzerCountdownTimer) {
        clearInterval(buzzerCountdownTimer);
        buzzerCountdownTimer = null;
    }
    if (isPaused) {
        updateBuzzerTimerDisplay(buzzerSecondsLeft, true);
    }
}

function setupBuzzerScreen(info) {
    const buzzerHeader = document.getElementById('buzzer-header');
    const buzzerGameTitle = document.getElementById('buzzer-game-title');
    const buzzerTargetVal = document.getElementById('buzzer-target-value');
    const buzzerTargetContainer = document.getElementById('buzzer-target-container');
    const buzzerLockedBadge = document.getElementById('buzzer-locked-badge');

    if (info && info.game === "schmierig") {
        if (buzzerHeader) buzzerHeader.style.display = 'flex';
        if (buzzerGameTitle) buzzerGameTitle.innerText = "SCHMIERIG";
        if (buzzerTargetContainer) buzzerTargetContainer.style.display = 'none';
    } else if (info && info.game === "anagramm") {
        if (buzzerHeader) buzzerHeader.style.display = 'flex';
        if (buzzerGameTitle) buzzerGameTitle.innerText = "ANAGRAMM";
        if (buzzerTargetContainer) buzzerTargetContainer.style.display = 'none';
    } else if (info && info.game === "kahlung_mit_luca") {
        if (buzzerHeader) buzzerHeader.style.display = 'flex';
        if (buzzerGameTitle) buzzerGameTitle.innerText = "KAHLUNG MIT LUCA";
        if (buzzerTargetContainer) buzzerTargetContainer.style.display = 'none';
    } else if (info && info.target_sum) {
        if (buzzerHeader) buzzerHeader.style.display = 'flex';
        if (buzzerGameTitle) buzzerGameTitle.innerText = "HEXAGON";
        if (buzzerTargetContainer) buzzerTargetContainer.style.display = 'flex';
        if (buzzerTargetVal) buzzerTargetVal.innerText = info.target_sum;
    } else {
        if (buzzerHeader) buzzerHeader.style.display = 'none';
    }
    stopBuzzerCountdown(false);

    if (buzzerLockedBadge) buzzerLockedBadge.style.display = 'none';
    if (btnBuzzer) {
        btnBuzzer.disabled = false;
        btnBuzzer.classList.remove('buzzer-disabled');
    }
    showScreen('buzzer');
}

if (btnBuzzer) {
    btnBuzzer.addEventListener('touchstart', (e) => {
        e.preventDefault(); // prevent mouse emulation
        sendMessage({ type: "buzz" });
    });
    btnBuzzer.addEventListener('mousedown', () => {
        sendMessage({ type: "buzz" });
    });
}

// Logic for Minigame 10 Seconds
if (btn10secHold) {
    let holdStartTime = 0;
    let holdActive = false;

    const startHold = (e) => {
        // Ignoriere Events, falls Knopf deaktiviert
        if (btn10secHold.disabled) return;
        if (e) e.preventDefault();

        holdActive = true;
        holdStartTime = performance.now();
        btn10secHold.classList.add('active-hold');
        btn10secHold.innerText = "LÄUFT...";
        logDebug("Hold started");
    };

    const endHold = (e) => {
        if (!holdActive) return;
        if (e) e.preventDefault();

        holdActive = false;
        const holdEndTime = performance.now();
        const timeInSeconds = (holdEndTime - holdStartTime) / 1000.0;

        btn10secHold.classList.remove('active-hold');
        btn10secHold.innerText = "GESENDET";
        btn10secHold.disabled = true; // Sperren, damit man nur einmal drücken kann

        logDebug("Hold ended: " + timeInSeconds.toFixed(2) + "s");
        sendMessage({ type: "minigame_10sec_result", time: timeInSeconds });

        // Zurück zum Wait Screen wechseln
        showScreen('waiting');
    };

    // Touch
    btn10secHold.addEventListener('touchstart', startHold);
    btn10secHold.addEventListener('touchend', endHold);
    btn10secHold.addEventListener('touchcancel', endHold);

    // Mouse (Fallback für Desktop/Browser Tests)
    btn10secHold.addEventListener('mousedown', startHold);
    btn10secHold.addEventListener('mouseup', endHold);
    btn10secHold.addEventListener('mouseleave', endHold);
}

// Logic for Minigame Cookie Clickers
let cookieTotalClicks = 0;

function stopCookieClickersLocalCountdown() {
    if (ccLocalCountdownTimer) {
        clearInterval(ccLocalCountdownTimer);
        ccLocalCountdownTimer = null;
    }
}

function syncCookieClickersLocalCountdown(remainingMs) {
    stopCookieClickersLocalCountdown();
    const rem = Math.max(0, Number(remainingMs));
    ccLocalCountdownEndMs = performance.now() + rem;
    if (rem <= 0) {
        if (!isCookieClickerEnabled) {
            setCookieClickerState(true, "GO!");
        }
        return;
    }
    ccLocalCountdownTimer = setInterval(() => {
        if (isCookieClickerEnabled) {
            stopCookieClickersLocalCountdown();
            return;
        }
        const leftMs = ccLocalCountdownEndMs - performance.now();
        const lockText = document.getElementById('cookie-lock-text');
        if (leftMs <= 0) {
            stopCookieClickersLocalCountdown();
            setCookieClickerState(true, "GO!");
        } else if (lockText) {
            const secTxt = String(Math.min(3, Math.ceil(leftMs / 1000)));
            if (lockText.textContent !== secTxt) {
                lockText.textContent = secTxt;
            }
        }
    }, 100);
}

function setCookieClickerState(enabled, statusText) {
    isCookieClickerEnabled = enabled;
    const mashArea = document.getElementById('btn-cookie-clickers-mash') || document.getElementById('btn-tip-fast-mash');
    const lockBadge = document.getElementById('cookie-lock-badge');
    const lockText = document.getElementById('cookie-lock-text');
    const lockIcon = document.getElementById('cookie-lock-icon');
    const subtitle = document.getElementById('cookie-subtitle');

    if (enabled) {
        if (mashArea) mashArea.classList.remove('disabled');
        if (lockBadge) {
            lockBadge.classList.remove('hidden');
            lockBadge.classList.add('go');
            if (lockIcon) lockIcon.textContent = '⚡';
            if (lockText) lockText.textContent = statusText || 'GO!';
            setTimeout(() => {
                if (isCookieClickerEnabled && lockBadge) {
                    lockBadge.classList.add('hidden');
                }
            }, 650);
        }
        if (subtitle) subtitle.textContent = "LOS GEHT'S! KLICKEN!";

        cookieClickersClicks = 0;
        tipFastClicks = 0;
        cookieTotalClicks = 0;
        const cookieCounter = document.getElementById('cookie-click-count');
        if (cookieCounter) cookieCounter.textContent = "0";

        if (cookieClickersInterval) clearInterval(cookieClickersInterval);
        if (tipFastInterval) clearInterval(tipFastInterval);
        cookieClickersInterval = setInterval(() => {
            if (cookieClickersClicks > 0) {
                sendMessage({
                    type: "cookie_clickers_clicks_batch",
                    clicks: cookieClickersClicks,
                    total_clicks: cookieTotalClicks
                });
                cookieClickersClicks = 0;
                tipFastClicks = 0;
            }
        }, 120);
        tipFastInterval = cookieClickersInterval;
    } else {
        const isStop = (statusText === 'STOP!' || statusText === 'ZEIT UM!');
        if (mashArea) mashArea.classList.add('disabled');
        if (lockBadge) {
            lockBadge.classList.remove('hidden', 'go');
            if (lockIcon) lockIcon.textContent = '🔒';
            if (lockText) lockText.textContent = statusText || 'STOP!';
        }
        if (subtitle) {
            subtitle.textContent = isStop ? "Zeit abgelaufen!" : "Bereit machen... Warten auf GO!";
        }

        // Vor dem Stoppen: Letzte gepufferte Klicks mit dem verbindlichen Gesamtzähler senden!
        if (isStop && (cookieTotalClicks > 0 || cookieClickersClicks > 0)) {
            sendMessage({
                type: "cookie_clickers_clicks_batch",
                clicks: cookieClickersClicks,
                total_clicks: cookieTotalClicks,
                is_final: true
            });
            cookieClickersClicks = 0;
            tipFastClicks = 0;
        } else if (!isStop) {
            cookieClickersClicks = 0;
            tipFastClicks = 0;
            cookieTotalClicks = 0;
            const cookieCounter = document.getElementById('cookie-click-count');
            if (cookieCounter) cookieCounter.textContent = "0";
        }

        if (cookieClickersInterval) {
            clearInterval(cookieClickersInterval);
            cookieClickersInterval = null;
        }
        if (tipFastInterval) {
            clearInterval(tipFastInterval);
            tipFastInterval = null;
        }
    }
}

function spawnCookiePopFx() {
    const container = document.getElementById('cookie-click-particles');
    if (!container) return;
    const plusOne = document.createElement('div');
    plusOne.className = 'cookie-pop-plusone';
    plusOne.textContent = '+1';

    // Zufälliger leichter horizontaler / vertikaler Versatz vom Keks-Zentrum
    const offsetX = (Math.random() - 0.5) * 80;
    const offsetY = (Math.random() - 0.5) * 40;
    plusOne.style.left = `calc(50% + ${offsetX}px)`;
    plusOne.style.top = `calc(50% + ${offsetY}px)`;

    container.appendChild(plusOne);
    setTimeout(() => {
        if (plusOne.parentNode) plusOne.parentNode.removeChild(plusOne);
    }, 550);
}

const mashTargetBtn = btnCookieClickersMash || btnTipFastMash;
if (mashTargetBtn) {
    const handleMash = (e) => {
        if (e && e.cancelable) e.preventDefault(); // Prevent double calls or zooming
        if (!isCookieClickerEnabled) {
            // Noch im Countdown gesperrt -> Klicks ignorieren
            return;
        }

        // Haptic feedback (vibrate for 40ms)
        if (navigator.vibrate) {
            try { navigator.vibrate(40); } catch (err) { }
        }

        // Bouncy cookie pop animation
        const cookieGraphic = document.getElementById('cookie-graphic');
        if (cookieGraphic) {
            cookieGraphic.classList.add('pop');
            setTimeout(() => cookieGraphic.classList.remove('pop'), 50);
        }

        // Arcade floating "+1" FX
        spawnCookiePopFx();

        cookieTotalClicks++;
        const cookieCounter = document.getElementById('cookie-click-count');
        if (cookieCounter) {
            cookieCounter.textContent = cookieTotalClicks;
        }

        logDebug("Cookie Clicked! Total: " + cookieTotalClicks);
        cookieClickersClicks++; // Increment locally, will be batch-sent by interval
        tipFastClicks = cookieClickersClicks;
    };

    mashTargetBtn.addEventListener('touchstart', handleMash, { passive: false });
    mashTargetBtn.addEventListener('mousedown', handleMash);
}

// Character Selection Logic
const charStatus = document.getElementById('char-status');
const charGrid = document.getElementById('char-grid');

const availableCharacters = [
    { id: "Aaron", file: "sprites/spr_aaron_idle_1.png" },
    { id: "Anna", file: "sprites/spr_anna_idle_1.png" },
    { id: "Cedi", file: "sprites/spr_cedric_idle_1.png" },
    { id: "Fenna", file: "sprites/spr_fenna_idle_1.png" },
    { id: "Finnja", file: "sprites/spr_finnja_idle_1.png" },
    { id: "Halank", file: "sprites/spr_halank_idle_1.png" },
    { id: "Ida", file: "sprites/spr_ida_idle_1.png" },
    { id: "Jan", file: "sprites/spr_jan_idle_1.png" },
    { id: "Janek", file: "sprites/spr_janek_idle_1.png" },
    { id: "Joshua", file: "sprites/spr_joshua_idle_1.png" },
    { id: "Leonie", file: "sprites/spr_leonie_idle_1.png" },
    { id: "Lia", file: "sprites/spr_lia_idle_1.png" },
    { id: "Luca", file: "sprites/spr_luca_idle_1.png" },
    { id: "Marius", file: "sprites/spr_marius_idle_1.png" },
    { id: "Mikka", file: "sprites/spr_mikka_idle_1.png" },
    { id: "Miles", file: "sprites/spr_miles_idle_1.png" },
    { id: "Paul", file: "sprites/spr_paul_idle_1.png" },
    { id: "Philippe", file: "sprites/spr_philippe_idle_1.png" },
    { id: "Simon", file: "sprites/spr_simon_idle_1.png" },
    { id: "Timo", file: "sprites/spr_timo_idle_1.png" },
    { id: "Yannick", file: "sprites/spr_yannick_idle_1.png" }
];

if (charGrid) {
    charGrid.innerHTML = '';
    availableCharacters.forEach(char => {
        const btn = document.createElement('button');
        btn.className = 'char-btn';
        btn.dataset.char = char.id;

        const img = document.createElement('img');
        img.src = `assets/characters/${char.file}?v=${CLIENT_WEB_VERSION}`;
        img.alt = char.id;
        img.className = 'char-img';

        const span = document.createElement('span');
        span.innerText = char.id;

        btn.appendChild(img);
        btn.appendChild(span);

        btn.addEventListener('click', () => {
            logDebug("Character selected: " + char.id);
            if (charStatus) charStatus.innerText = "Ausgewählt: " + char.id + ". Warte auf andere Spieler...";

            document.querySelectorAll('.char-btn').forEach(b => b.classList.remove('selected'));
            btn.classList.add('selected');

            const charNameLower = char.id.toLowerCase() === "cedi" ? "cedric" : char.id.toLowerCase();
            const playJumpFallback = () => {
                const jumpAudio = document.getElementById('audio-jump');
                if (jumpAudio) {
                    jumpAudio.currentTime = 0;
                    jumpAudio.play().catch(e => console.log("Fallback audio failed:", e));
                }
            };

            const tryPlay = (url, fallback) => {
                const audio = new Audio(url);
                audio.play().catch(e => fallback());
            };

            // Vorerst deaktivierte Charakter-Auswahlstimmen nutzen den Standard-Sprungsound
            const disabledSelectVoices = new Set(["jan"]);
            if (disabledSelectVoices.has(charNameLower)) {
                playJumpFallback();
            } else {
                // Try _select.wav -> _select.mp3 -> generic jump
                tryPlay(`assets/audio/sfx/characters/${charNameLower}_select.wav`, () => {
                    tryPlay(`assets/audio/sfx/characters/${charNameLower}_select.mp3`, () => {
                        playJumpFallback();
                    });
                });
            }

            sendMessage({
                type: "select_character",
                character: char.id,
                player_id: myPlayerId
            });
        });

        charGrid.appendChild(btn);
    });
}

// =========================================================================
// ICE CLIMBERS REAL-TIME CONTROLLER (ARCADE RETRO D-PAD & JUMP BUTTON)
// =========================================================================
let icState = { left: false, right: false, jump: false, dir: 0 };

function stopIceClimbersLocalCountdown() {
    if (icLocalCountdownTimer) {
        clearInterval(icLocalCountdownTimer);
        icLocalCountdownTimer = null;
    }
}

function syncIceClimbersLocalCountdown(remainingMs) {
    stopIceClimbersLocalCountdown();
    const rem = Math.max(0, Number(remainingMs));
    icLocalCountdownEndMs = performance.now() + rem;
    if (rem <= 0) {
        if (!isIceClimbersEnabled) {
            setIceClimbersState(true, "GO!");
        }
        return;
    }
    icLocalCountdownTimer = setInterval(() => {
        if (isIceClimbersEnabled) {
            stopIceClimbersLocalCountdown();
            return;
        }
        const leftMs = icLocalCountdownEndMs - performance.now();
        const lockText = document.getElementById('ic-lock-text');
        if (leftMs <= 0) {
            stopIceClimbersLocalCountdown();
            setIceClimbersState(true, "GO!");
        } else if (lockText) {
            const secTxt = String(Math.min(3, Math.ceil(leftMs / 1000)));
            if (lockText.textContent !== secTxt) {
                lockText.textContent = secTxt;
            }
        }
    }, 100);
}

function setIceClimbersState(enabled, statusText, customBannerText) {
    isIceClimbersEnabled = enabled;
    const gamepad = document.getElementById('ic-gamepad-bottom');
    const lockBadge = document.getElementById('ic-lock-badge');
    const lockText = document.getElementById('ic-lock-text');
    const bannerText = document.getElementById('ic-banner-text');

    if (enabled) {
        if (gamepad) gamepad.classList.remove('disabled');
        if (lockBadge) {
            if (statusText === 'TEST') {
                lockBadge.classList.add('hidden');
                lockBadge.classList.remove('go');
            } else {
                lockBadge.classList.remove('hidden');
                lockBadge.classList.add('go');
                if (lockText) lockText.textContent = statusText || 'GO!';
                setTimeout(() => {
                    if (isIceClimbersEnabled && lockBadge) {
                        lockBadge.classList.add('hidden');
                    }
                }, 650);
            }
        }
        if (bannerText) bannerText.textContent = customBannerText || "Klettere nach oben! Nicht abstürzen!";
    } else {
        resetIceClimbersInput();
        if (gamepad) gamepad.classList.add('disabled');
        if (lockBadge) {
            lockBadge.classList.remove('hidden', 'go');
            if (lockText) lockText.textContent = statusText || '3';
        }
        if (bannerText) bannerText.textContent = customBannerText || "Bereithalten... Countdown läuft!";
    }
}

const IC_INPUT_MIN_INTERVAL_MS = 35;
let icLastSendTs = 0;
let icSendTimer = null;

function resetIceClimbersInput() {
    if (icSendTimer) {
        clearTimeout(icSendTimer);
        icSendTimer = null;
    }
    icState.left = false;
    icState.right = false;
    icState.jump = false;
    icState.dir = 0;
    const knob = document.getElementById('ic-joystick-knob');
    if (knob) {
        knob.style.transition = 'transform 0.15s cubic-bezier(0.175, 0.885, 0.32, 1.275)';
        knob.style.transform = 'translateX(0px)';
        knob.classList.remove('active-touch');
    }
    const arrowLeft = document.querySelector('.ic-guide-left');
    const arrowRight = document.querySelector('.ic-guide-right');
    if (arrowLeft) arrowLeft.classList.remove('active');
    if (arrowRight) arrowRight.classList.remove('active');
    const btnJump = document.getElementById('ic-btn-jump');
    if (btnJump) btnJump.classList.remove('active-touch');
}

function sendIceClimbersInput(forceImmediate = false) {
    if (!isIceClimbersEnabled) return;
    const now = performance.now();
    const elapsed = now - icLastSendTs;
    if (forceImmediate || elapsed >= IC_INPUT_MIN_INTERVAL_MS) {
        if (icSendTimer) {
            clearTimeout(icSendTimer);
            icSendTimer = null;
        }
        icLastSendTs = now;
        sendMessage({
            type: "ice_climbers_input",
            dir: icState.dir,
            jump: icState.jump,
            player_id: myPlayerId
        });
    } else if (!icSendTimer) {
        icSendTimer = setTimeout(() => {
            icSendTimer = null;
            if (!isIceClimbersEnabled) return;
            icLastSendTs = performance.now();
            sendMessage({
                type: "ice_climbers_input",
                dir: icState.dir,
                jump: icState.jump,
                player_id: myPlayerId
            });
        }, IC_INPUT_MIN_INTERVAL_MS - elapsed);
    }
}

function setupIceClimbersControls() {
    const track = document.getElementById('ic-joystick-track');
    const knob = document.getElementById('ic-joystick-knob');
    const arrowLeft = document.querySelector('.ic-guide-left');
    const arrowRight = document.querySelector('.ic-guide-right');
    const btnJump = document.getElementById('ic-btn-jump');

    if (!track || !knob || !btnJump) return;

    let joystickTouchId = null;
    let isMouseDragging = false;
    let lastVibratedDir = 0;

    function updateJoystickPosition(clientX) {
        if (!isIceClimbersEnabled) return;
        const rect = track.getBoundingClientRect();
        const centerX = rect.left + rect.width * 0.5;
        const knobWidth = knob.offsetWidth || 66;
        const maxDist = Math.max(30, (rect.width - knobWidth) * 0.5 - 4);

        const deltaX = Math.max(-maxDist, Math.min(maxDist, clientX - centerX));
        knob.style.transition = 'none';
        knob.style.transform = `translateX(${deltaX}px)`;
        knob.classList.add('active-touch');

        const normX = deltaX / maxDist; // -1.0 bis +1.0
        let dir = 0.0;
        if (Math.abs(normX) >= 0.15) {
            // Nach Überwindung der Deadzone (15%) sanfte Skalierung bis zum Vollausschlag ab 60%
            if (Math.abs(normX) >= 0.60) {
                dir = Math.sign(normX) * 1.0;
            } else {
                dir = Math.sign(normX) * ((Math.abs(normX) - 0.15) / (0.60 - 0.15));
                dir = Math.round(dir * 10) / 10;
            }
        }

        const activeDirSign = (dir < -0.1) ? -1 : (dir > 0.1 ? 1 : 0);
        if (arrowLeft) arrowLeft.classList.toggle('active', activeDirSign === -1);
        if (arrowRight) arrowRight.classList.toggle('active', activeDirSign === 1);

        if (activeDirSign !== 0 && activeDirSign !== lastVibratedDir) {
            lastVibratedDir = activeDirSign;
            if (navigator.vibrate) try { navigator.vibrate(10); } catch (e) { }
        } else if (activeDirSign === 0) {
            lastVibratedDir = 0;
        }

        const prevDir = icState.dir;
        const changed = (prevDir !== dir);
        icState.dir = dir;
        icState.left = dir < -0.1;
        icState.right = dir > 0.1;
        track.setAttribute('aria-valuenow', String(dir));

        if (changed) {
            const edgeChange = (prevDir === 0 || dir === 0 || Math.sign(prevDir) !== Math.sign(dir));
            sendIceClimbersInput(edgeChange);
        }
    }

    function releaseJoystick() {
        joystickTouchId = null;
        isMouseDragging = false;
        lastVibratedDir = 0;
        knob.style.transition = 'transform 0.15s cubic-bezier(0.175, 0.885, 0.32, 1.275)';
        knob.style.transform = 'translateX(0px)';
        knob.classList.remove('active-touch');
        if (arrowLeft) arrowLeft.classList.remove('active');
        if (arrowRight) arrowRight.classList.remove('active');
        track.setAttribute('aria-valuenow', '0');

        const changed = (icState.dir !== 0.0);
        icState.dir = 0.0;
        icState.left = false;
        icState.right = false;

        if (changed) {
            sendIceClimbersInput(true);
        }
    }

    // Touch Handling (Multi-touch fähig: Links Joystick, Rechts Jump)
    track.addEventListener('touchstart', (e) => {
        if (e.cancelable) e.preventDefault();
        if (joystickTouchId !== null) return;
        const touch = e.changedTouches[0];
        joystickTouchId = touch.identifier;
        updateJoystickPosition(touch.clientX);
    }, { passive: false });

    track.addEventListener('touchmove', (e) => {
        if (e.cancelable) e.preventDefault();
        for (let i = 0; i < e.changedTouches.length; i++) {
            if (e.changedTouches[i].identifier === joystickTouchId) {
                updateJoystickPosition(e.changedTouches[i].clientX);
                break;
            }
        }
    }, { passive: false });

    const onTouchEnd = (e) => {
        if (e.cancelable) e.preventDefault();
        for (let i = 0; i < e.changedTouches.length; i++) {
            if (e.changedTouches[i].identifier === joystickTouchId) {
                releaseJoystick();
                break;
            }
        }
    };
    track.addEventListener('touchend', onTouchEnd, { passive: false });
    track.addEventListener('touchcancel', onTouchEnd, { passive: false });

    // Maus-Handling (für PC / Browser-Tests)
    track.addEventListener('mousedown', (e) => {
        e.preventDefault();
        isMouseDragging = true;
        updateJoystickPosition(e.clientX);
    });

    window.addEventListener('mousemove', (e) => {
        if (isMouseDragging) {
            updateJoystickPosition(e.clientX);
        }
    });

    window.addEventListener('mouseup', () => {
        if (isMouseDragging) {
            releaseJoystick();
        }
    });

    // Jump Button Handling
    function setJump(active) {
        if (!isIceClimbersEnabled && active) return;
        const changed = (icState.jump !== active);
        icState.jump = active;
        btnJump.classList.toggle('active-touch', active);
        if (changed) {
            sendIceClimbersInput(true);
            if (active && navigator.vibrate) {
                try { navigator.vibrate(25); } catch (e) { }
            }
        }
    }

    btnJump.addEventListener('touchstart', (e) => {
        if (e.cancelable) e.preventDefault();
        setJump(true);
    }, { passive: false });
    btnJump.addEventListener('touchend', (e) => {
        if (e.cancelable) e.preventDefault();
        setJump(false);
    }, { passive: false });
    btnJump.addEventListener('touchcancel', (e) => {
        if (e.cancelable) e.preventDefault();
        setJump(false);
    }, { passive: false });

    btnJump.addEventListener('mousedown', (e) => {
        e.preventDefault();
        setJump(true);
    });
    btnJump.addEventListener('mouseup', (e) => {
        e.preventDefault();
        setJump(false);
    });
    btnJump.addEventListener('mouseleave', () => {
        if (icState.jump) {
            setJump(false);
        }
    });
}

// =========================================================================
// BET BUDDY EXTREME LOGIC
// =========================================================================
const betBuddyTopicTitle = document.getElementById('bet-buddy-topic-title');
const betBuddyPartnerName = document.getElementById('bet-buddy-partner-name');
const betBuddyInput = document.getElementById('bet-buddy-input');
const btnBetMinus = document.getElementById('btn-bet-minus');
const btnBetPlus = document.getElementById('btn-bet-plus');
const btnSubmitBet = document.getElementById('btn-submit-bet');
const betBuddyInputSec = document.getElementById('bet-buddy-input-section');
const betBuddySubmittedBox = document.getElementById('bet-buddy-submitted-box');
const betBuddyLockedVal = document.getElementById('bet-buddy-locked-value');
const betBuddySpectatorBox = document.getElementById('bet-buddy-spectator-box');
const betBuddySpecPlayer = document.getElementById('bet-buddy-spec-player');
const betBuddySpecCount = document.getElementById('bet-buddy-spec-count');

function setupBetBuddyScreen(msg) {
    if (betBuddyTopicTitle) betBuddyTopicTitle.textContent = msg.topic || "Thema";
    if (betBuddyPartnerName) betBuddyPartnerName.textContent = msg.partner_name || "Partner";

    if (msg.already_submitted) {
        if (betBuddyInputSec) betBuddyInputSec.style.display = 'none';
        if (betBuddySubmittedBox) {
            betBuddySubmittedBox.style.display = 'flex';
            if (betBuddyLockedVal) betBuddyLockedVal.textContent = msg.bet_val || 1;
        }
        if (betBuddySpectatorBox) betBuddySpectatorBox.style.display = 'none';
    } else {
        if (betBuddyInput) betBuddyInput.value = (msg.bet_val !== undefined && msg.bet_val > 0) ? msg.bet_val : "1";
        if (betBuddyInputSec) betBuddyInputSec.style.display = 'flex';
        if (betBuddySubmittedBox) betBuddySubmittedBox.style.display = 'none';
        if (betBuddySpectatorBox) betBuddySpectatorBox.style.display = 'none';
        if (btnSubmitBet) {
            btnSubmitBet.disabled = false;
            btnSubmitBet.textContent = "WETTE EINLOGGEN";
        }
    }
    showScreen('betBuddy');
}

function setupBetBuddySpectate(msg) {
    if (betBuddyTopicTitle) betBuddyTopicTitle.textContent = msg.topic || "Thema";
    if (betBuddyInputSec) betBuddyInputSec.style.display = 'none';
    if (betBuddySubmittedBox) betBuddySubmittedBox.style.display = 'none';
    if (betBuddySpectatorBox) betBuddySpectatorBox.style.display = 'flex';

    if (betBuddySpecPlayer) betBuddySpecPlayer.textContent = (msg.player_name || "Jemand") + " zählt auf!";
    if (betBuddySpecCount) betBuddySpecCount.textContent = "Noch " + (msg.remaining !== undefined ? msg.remaining : "") + " Begriffe";
    showScreen('betBuddy');
}

function updateBetBuddySpectatorTimer(msg) {
    if (betBuddySpecCount && msg.remaining !== undefined) {
        betBuddySpecCount.textContent = "Noch " + msg.remaining + " Begriffe";
    }
}

if (btnBetMinus && betBuddyInput) {
    btnBetMinus.addEventListener('click', () => {
        let val = parseInt(betBuddyInput.value) || 1;
        if (val > 1) betBuddyInput.value = val - 1;
    });
}
if (btnBetPlus && betBuddyInput) {
    btnBetPlus.addEventListener('click', () => {
        let val = parseInt(betBuddyInput.value) || 1;
        if (val < 99) betBuddyInput.value = val + 1;
    });
}
if (btnSubmitBet && betBuddyInput) {
    btnSubmitBet.addEventListener('click', () => {
        const val = Math.max(1, parseInt(betBuddyInput.value) || 1);
        sendMessage({
            type: "bet_buddy_submit",
            bet: val
        });
        if (btnSubmitBet) {
            btnSubmitBet.disabled = true;
            btnSubmitBet.textContent = "EINGELOGGT";
        }
        if (betBuddyInputSec) betBuddyInputSec.style.display = 'none';
        if (betBuddySubmittedBox) {
            betBuddySubmittedBox.style.display = 'flex';
            if (betBuddyLockedVal) betBuddyLockedVal.textContent = val;
        }
    });
}

setupIceClimbersControls();
setupSizeItUpControls();
setupSudokuControls();

// =========================================================================
// SIZE IT UP (TEAM LIVE SCALING CONTROLLER)
// =========================================================================
let siuCurrentRatio = 1.0;
let siuIsDragging = false;
let siuSendTimer = null;
let siuLastSentAt = 0;
let siuSyncTimeout = null;
let siuAspectA = 1.0;
let siuAspectB = 1.0;
let siuSubmitted = false;

function siuClampRatio(r) {
    return Math.max(0.125, Math.min(8.0, Number.isFinite(r) ? r : 1.0));
}

function siuSliderToRatio(val) {
    const norm = (Number(val) - 500) / 500;
    return siuClampRatio(Math.pow(8.0, norm));
}

function siuRatioToSlider(r) {
    const clamped = siuClampRatio(r);
    return Math.round(500 + 500 * (Math.log(clamped) / Math.log(8.0)));
}

function setupSizeItUpScreen(msg) {
    const metricEl = document.getElementById('siu-metric-label');
    const syncEl = document.getElementById('siu-sync-status');
    const nameA = document.getElementById('siu-name-a');
    const nameB = document.getElementById('siu-name-b');
    const imgA = document.getElementById('siu-img-a');
    const imgB = document.getElementById('siu-img-b');
    const slider = document.getElementById('siu-slider');
    const submitBtn = document.getElementById('btn-siu-submit');

    siuSubmitted = false;
    siuIsDragging = false;
    siuCurrentRatio = siuClampRatio(msg.ratio !== undefined ? Number(msg.ratio) : 1.0);

    if (metricEl) metricEl.textContent = "Verglichen wird: " + (msg.metric || "Höhe");
    if (syncEl) {
        syncEl.textContent = "Skaliert gemeinsam im Team!";
        syncEl.classList.remove('syncing');
    }
    if (nameA) nameA.textContent = msg.a_name || "Referenz";
    if (nameB) nameB.textContent = msg.b_name || "Zielobjekt";
    if (slider) slider.value = String(siuRatioToSlider(siuCurrentRatio));
    if (submitBtn) {
        submitBtn.disabled = false;
        submitBtn.textContent = "ANTWORT EINLOGGEN";
    }

    siuAspectA = 1.0;
    siuAspectB = 1.0;

    if (imgA) {
        imgA.onload = () => {
            if (imgA.naturalWidth > 0 && imgA.naturalHeight > 0) {
                siuAspectA = imgA.naturalWidth / imgA.naturalHeight;
            }
            renderSizeItUpStage();
        };
        imgA.src = `assets/size_it_up/${encodeURIComponent(msg.a_id || 'mensch')}.svg?v=4`;
        if (imgA.complete && imgA.naturalWidth > 0 && imgA.naturalHeight > 0) {
            siuAspectA = imgA.naturalWidth / imgA.naturalHeight;
        }
    }
    if (imgB) {
        imgB.onload = () => {
            if (imgB.naturalWidth > 0 && imgB.naturalHeight > 0) {
                siuAspectB = imgB.naturalWidth / imgB.naturalHeight;
            }
            renderSizeItUpStage();
        };
        imgB.src = `assets/size_it_up/${encodeURIComponent(msg.b_id || 'giraffe')}.svg?v=4`;
        if (imgB.complete && imgB.naturalWidth > 0 && imgB.naturalHeight > 0) {
            siuAspectB = imgB.naturalWidth / imgB.naturalHeight;
        }
    }

    showScreen('sizeItUp');
    requestAnimationFrame(() => renderSizeItUpStage());
}

function renderSizeItUpStage() {
    const stage = document.getElementById('siu-stage');
    const floor = document.getElementById('siu-floor');
    const objA = document.getElementById('siu-obj-a');
    const objB = document.getElementById('siu-obj-b');
    if (!stage || !floor || !objA || !objB) return;

    const w = stage.clientWidth || 320;
    const h = stage.clientHeight || 240;
    const padX = Math.max(14, w * 0.05);
    const padTop = 18;
    const padBottom = 34;
    const floorY = h - padBottom;
    const floorYInt = Math.round(floorY);
    const availW = Math.max(40, w - padX * 2);
    const availH = Math.max(40, floorY - padTop);
    const gap = Math.max(12, Math.min(28, w * 0.06));

    floor.style.top = `${floorYInt}px`;

    const r = siuClampRatio(siuCurrentRatio);
    const arA = Math.max(0.25, siuAspectA);
    const arB = Math.max(0.25, siuAspectB);

    const sH = availH / Math.max(1.0, r);
    const sW = (availW - gap) / Math.max(0.2, arA + r * arB);
    const s = Math.min(sH, sW);

    const hA = s;
    const wA = s * arA;
    const hB = s * r;
    const wB = s * r * arB;

    const hAInt = Math.max(4, Math.round(hA));
    const hBInt = Math.max(4, Math.round(hB));

    const totalW = wA + gap + wB;
    const startX = (w - totalW) * 0.5;
    const aX = startX;
    const bX = startX + wA + gap;

    objA.style.left = `${Math.round(aX)}px`;
    objA.style.top = `${floorYInt - hAInt}px`;
    objA.style.width = `${Math.max(4, Math.round(wA))}px`;
    objA.style.height = `${hAInt}px`;

    objB.style.left = `${Math.round(bX)}px`;
    objB.style.top = `${floorYInt - hBInt}px`;
    objB.style.width = `${Math.max(4, Math.round(wB))}px`;
    objB.style.height = `${hBInt}px`;
}

function sendSizeItUpScale(immediate = false) {
    if (siuSubmitted) return;
    const now = Date.now();
    const doSend = () => {
        siuLastSentAt = Date.now();
        sendMessage({
            type: "size_it_up_scale",
            ratio: Number(siuCurrentRatio.toFixed(4))
        });
    };

    if (immediate || (now - siuLastSentAt >= 75)) {
        if (siuSendTimer) {
            clearTimeout(siuSendTimer);
            siuSendTimer = null;
        }
        doSend();
    } else if (!siuSendTimer) {
        siuSendTimer = setTimeout(() => {
            siuSendTimer = null;
            doSend();
        }, 75 - (now - siuLastSentAt));
    }
}

function handleSizeItUpTeamSync(msg) {
    if (!screens.sizeItUp || !screens.sizeItUp.classList.contains('active')) return;
    if (siuIsDragging || siuSubmitted) return;

    siuCurrentRatio = siuClampRatio(Number(msg.ratio));
    const slider = document.getElementById('siu-slider');
    if (slider) slider.value = String(siuRatioToSlider(siuCurrentRatio));
    renderSizeItUpStage();

    const syncEl = document.getElementById('siu-sync-status');
    if (syncEl) {
        const partner = msg.from_name || "Teampartner";
        syncEl.textContent = `${partner} passt an...`;
        syncEl.classList.add('syncing');
        if (siuSyncTimeout) clearTimeout(siuSyncTimeout);
        siuSyncTimeout = setTimeout(() => {
            if (syncEl) {
                syncEl.textContent = "Skaliert gemeinsam im Team!";
                syncEl.classList.remove('syncing');
            }
        }, 1200);
    }
}

function setupSizeItUpControls() {
    const slider = document.getElementById('siu-slider');
    const stage = document.getElementById('siu-stage');
    const btnSmaller = document.getElementById('btn-siu-smaller');
    const btnBigger = document.getElementById('btn-siu-bigger');
    const submitBtn = document.getElementById('btn-siu-submit');

    if (slider) {
        const startDrag = () => { siuIsDragging = true; };
        const endDrag = () => {
            siuIsDragging = false;
            sendSizeItUpScale(true);
        };
        slider.addEventListener('pointerdown', startDrag);
        slider.addEventListener('touchstart', startDrag, { passive: true });
        slider.addEventListener('mousedown', startDrag);
        slider.addEventListener('input', () => {
            siuCurrentRatio = siuSliderToRatio(slider.value);
            renderSizeItUpStage();
            sendSizeItUpScale(false);
        });
        slider.addEventListener('change', endDrag);
        slider.addEventListener('pointerup', endDrag);
        slider.addEventListener('touchend', endDrag);
        slider.addEventListener('mouseup', endDrag);
    }

    const nudge = (deltaSlider) => {
        if (!slider || siuSubmitted) return;
        const nextVal = Math.max(0, Math.min(1000, Number(slider.value) + deltaSlider));
        slider.value = String(nextVal);
        siuCurrentRatio = siuSliderToRatio(nextVal);
        renderSizeItUpStage();
        sendSizeItUpScale(true);
    };

    if (btnSmaller) btnSmaller.addEventListener('click', () => nudge(-28));
    if (btnBigger) btnBigger.addEventListener('click', () => nudge(28));

    // Direktes vertikales Ziehen auf der Blueprint-Bühne
    if (stage) {
        let stageStartY = 0;
        let stageStartSlider = 500;
        let stageTouchId = null;

        const onStageStart = (y) => {
            if (siuSubmitted || !slider) return;
            siuIsDragging = true;
            stageStartY = y;
            stageStartSlider = Number(slider.value);
        };
        const onStageMove = (y) => {
            if (!siuIsDragging || siuSubmitted || !slider) return;
            const dy = stageStartY - y; // Nach oben ziehen = größer
            const nextVal = Math.max(0, Math.min(1000, Math.round(stageStartSlider + dy * 2.2)));
            slider.value = String(nextVal);
            siuCurrentRatio = siuSliderToRatio(nextVal);
            renderSizeItUpStage();
            sendSizeItUpScale(false);
        };
        const onStageEnd = () => {
            if (siuIsDragging) {
                siuIsDragging = false;
                stageTouchId = null;
                sendSizeItUpScale(true);
            }
        };

        stage.addEventListener('touchstart', (e) => {
            if (e.cancelable) e.preventDefault();
            if (stageTouchId !== null) return;
            stageTouchId = e.changedTouches[0].identifier;
            onStageStart(e.changedTouches[0].clientY);
        }, { passive: false });
        stage.addEventListener('touchmove', (e) => {
            if (e.cancelable) e.preventDefault();
            for (let i = 0; i < e.changedTouches.length; i++) {
                if (e.changedTouches[i].identifier === stageTouchId) {
                    onStageMove(e.changedTouches[i].clientY);
                    break;
                }
            }
        }, { passive: false });
        stage.addEventListener('touchend', onStageEnd, { passive: false });
        stage.addEventListener('touchcancel', onStageEnd, { passive: false });

        let mouseStageActive = false;
        stage.addEventListener('mousedown', (e) => {
            e.preventDefault();
            mouseStageActive = true;
            onStageStart(e.clientY);
        });
        window.addEventListener('mousemove', (e) => {
            if (mouseStageActive) onStageMove(e.clientY);
        });
        window.addEventListener('mouseup', () => {
            if (mouseStageActive) {
                mouseStageActive = false;
                onStageEnd();
            }
        });
    }

    if (submitBtn) {
        submitBtn.addEventListener('click', () => {
            if (siuSubmitted) return;
            siuSubmitted = true;
            siuIsDragging = false;
            if (siuSendTimer) {
                clearTimeout(siuSendTimer);
                siuSendTimer = null;
            }
            submitBtn.disabled = true;
            submitBtn.textContent = "EINGELOGGT";
            sendMessage({
                type: "size_it_up_submit",
                ratio: Number(siuCurrentRatio.toFixed(4))
            });
        });
    }

    window.addEventListener('resize', () => {
        if (screens.sizeItUp && screens.sizeItUp.classList.contains('active')) {
            renderSizeItUpStage();
        }
    });
}

// =========================================================================
// SUDOKU (ECHTZEIT TEAM KOOP)
// =========================================================================
let sudokuPuzzle = new Array(81).fill(0);
let sudokuBoard = new Array(81).fill(0);
let sudokuNotes = new Array(81).fill(0);
let sudokuSelectedIdx = -1;
let sudokuNotesMode = false;
let sudokuPartnerCursors = {};
let sudokuSyncTimer = null;
let sudokuCellsBuilt = false;
const sudokuCellEls = [];

function sudokuEnsureGridBuilt() {
    if (sudokuCellsBuilt) return;
    const grid = document.getElementById('sudoku-board');
    if (!grid) return;
    grid.innerHTML = '';
    sudokuCellEls.length = 0;

    for (let i = 0; i < 81; i++) {
        const r = Math.floor(i / 9);
        const c = i % 9;

        const cell = document.createElement('button');
        cell.type = 'button';
        cell.className = 'sudoku-cell';
        if (c === 8) cell.classList.add('sudoku-cell--col-last');
        else if (c === 2 || c === 5) cell.classList.add('sudoku-cell--box-right');
        if (r === 8) cell.classList.add('sudoku-cell--row-last');
        else if (r === 2 || r === 5) cell.classList.add('sudoku-cell--box-bottom');

        cell.dataset.index = String(i);
        cell.addEventListener('click', () => {
            sudokuSelectedIdx = i;
            renderSudokuBoard();
            sendMessage({ type: "sudoku_cursor", index: i });
        });

        grid.appendChild(cell);
        sudokuCellEls.push(cell);
    }
    sudokuCellsBuilt = true;
}

function setSudokuStatus(text, mode = "normal") {
    const statusEl = document.getElementById('sudoku-status');
    if (!statusEl) return;
    statusEl.textContent = text;
    statusEl.classList.remove('sudoku-status--sync', 'sudoku-status--error');
    if (mode === "sync") statusEl.classList.add('sudoku-status--sync');
    else if (mode === "error") statusEl.classList.add('sudoku-status--error');

    if (sudokuSyncTimer) {
        clearTimeout(sudokuSyncTimer);
        sudokuSyncTimer = null;
    }
    if (mode === "sync") {
        sudokuSyncTimer = setTimeout(() => {
            if (statusEl) {
                statusEl.textContent = "Arbeitet gemeinsam im Team!";
                statusEl.classList.remove('sudoku-status--sync');
            }
        }, 1600);
    }
}

function updateSudokuNotesButton() {
    const btnNotes = document.getElementById('btn-sudoku-notes');
    if (!btnNotes) return;
    btnNotes.classList.toggle('active', sudokuNotesMode);
    btnNotes.textContent = sudokuNotesMode ? "NOTIZEN: AN" : "NOTIZEN: AUS";
}

function setupSudokuScreen(msg) {
    sudokuEnsureGridBuilt();
    const pArr = Array.isArray(msg.puzzle) && msg.puzzle.length === 81 ? msg.puzzle : new Array(81).fill(0);
    const bArr = Array.isArray(msg.board) && msg.board.length === 81 ? msg.board : pArr.slice();
    const nArr = Array.isArray(msg.notes) && msg.notes.length === 81 ? msg.notes : new Array(81).fill(0);

    sudokuPuzzle = pArr.map((v) => Number(v) || 0);
    sudokuBoard = bArr.map((v) => Number(v) || 0);
    sudokuNotes = nArr.map((v) => Number(v) || 0);
    sudokuSelectedIdx = -1;
    sudokuNotesMode = false;
    sudokuPartnerCursors = {};

    updateSudokuNotesButton();
    if (msg.status_msg) {
        setSudokuStatus(msg.status_msg, "error");
    } else {
        setSudokuStatus("Arbeitet gemeinsam im Team!", "normal");
    }

    renderSudokuBoard();
    showScreen('sudoku');
}

function renderSudokuBoard() {
    sudokuEnsureGridBuilt();
    const partnerIndices = new Set(Object.values(sudokuPartnerCursors));
    let emptyCount = 0;

    for (let i = 0; i < 81; i++) {
        const cell = sudokuCellEls[i];
        if (!cell) continue;

        const isFixed = sudokuPuzzle[i] > 0;
        const val = sudokuBoard[i];
        const noteMask = sudokuNotes[i];
        if (val === 0) emptyCount++;

        const isSelected = (i === sudokuSelectedIdx);
        const isPartner = partnerIndices.has(i) && !isSelected;

        cell.classList.toggle('sudoku-cell--fixed', isFixed);
        cell.classList.toggle('sudoku-cell--partner', isPartner);
        cell.classList.toggle('sudoku-cell--selected', isSelected);

        if (val > 0) {
            if (cell.dataset.rendered !== `v:${val}`) {
                cell.textContent = String(val);
                cell.dataset.rendered = `v:${val}`;
            }
        } else if (noteMask > 0) {
            if (cell.dataset.rendered !== `n:${noteMask}`) {
                let html = '<span class="sudoku-notes">';
                for (let d = 1; d <= 9; d++) {
                    const active = (noteMask & (1 << (d - 1))) !== 0;
                    html += `<span class="sudoku-note-digit${active ? ' active' : ''}">${d}</span>`;
                }
                html += '</span>';
                cell.innerHTML = html;
                cell.dataset.rendered = `n:${noteMask}`;
            }
        } else {
            if (cell.dataset.rendered !== 'e') {
                cell.textContent = '';
                cell.dataset.rendered = 'e';
            }
        }
    }

    const remEl = document.getElementById('sudoku-remaining');
    if (remEl) {
        remEl.textContent = `Freie Felder: ${emptyCount}`;
    }
}

function clearSudokuPeerNotes(cellIdx, digit) {
    const bitClear = ~(1 << (digit - 1));
    const r = Math.floor(cellIdx / 9);
    const c = cellIdx % 9;
    const br = Math.floor(r / 3) * 3;
    const bc = Math.floor(c / 3) * 3;
    for (let k = 0; k < 9; k++) {
        sudokuNotes[r * 9 + k] &= bitClear;
        sudokuNotes[k * 9 + c] &= bitClear;
        sudokuNotes[(br + Math.floor(k / 3)) * 9 + (bc + (k % 3))] &= bitClear;
    }
}

function handleSudokuDigitInput(digit) {
    if (!screens.sudoku || !screens.sudoku.classList.contains('active')) return;
    if (sudokuSelectedIdx < 0 || sudokuSelectedIdx >= 81) {
        setSudokuStatus("Wähle zuerst ein freies Feld aus.", "error");
        return;
    }
    if (sudokuPuzzle[sudokuSelectedIdx] !== 0) {
        return;
    }

    if (sudokuNotesMode) {
        if (sudokuBoard[sudokuSelectedIdx] !== 0) {
            setSudokuStatus("Leere das Feld zuerst für Notizen.", "error");
            return;
        }
        sudokuNotes[sudokuSelectedIdx] ^= (1 << (digit - 1));
        renderSudokuBoard();
        sendMessage({
            type: "sudoku_toggle_note",
            index: sudokuSelectedIdx,
            digit: digit
        });
    } else {
        sudokuBoard[sudokuSelectedIdx] = digit;
        sudokuNotes[sudokuSelectedIdx] = 0;
        clearSudokuPeerNotes(sudokuSelectedIdx, digit);
        renderSudokuBoard();
        sendMessage({
            type: "sudoku_set_cell",
            index: sudokuSelectedIdx,
            value: digit
        });
    }
}

function handleSudokuClearInput() {
    if (!screens.sudoku || !screens.sudoku.classList.contains('active')) return;
    if (sudokuSelectedIdx < 0 || sudokuSelectedIdx >= 81) return;
    if (sudokuPuzzle[sudokuSelectedIdx] !== 0) return;

    const prevVal = sudokuBoard[sudokuSelectedIdx];
    sudokuBoard[sudokuSelectedIdx] = 0;
    if (prevVal === 0) {
        sudokuNotes[sudokuSelectedIdx] = 0;
    }
    renderSudokuBoard();
    sendMessage({
        type: "sudoku_set_cell",
        index: sudokuSelectedIdx,
        value: 0
    });
}

function handleSudokuTeamSync(msg) {
    if (!screens.sudoku || !screens.sudoku.classList.contains('active')) return;
    if (Array.isArray(msg.board) && msg.board.length === 81) {
        sudokuBoard = msg.board.map((v) => Number(v) || 0);
    }
    if (Array.isArray(msg.notes) && msg.notes.length === 81) {
        sudokuNotes = msg.notes.map((v) => Number(v) || 0);
    }
    renderSudokuBoard();

    if (msg.status_kind === "error" && msg.status_msg) {
        setSudokuStatus(msg.status_msg, "error");
    } else if (msg.from_id !== undefined && Number(msg.from_id) !== myPlayerId && msg.status_msg) {
        setSudokuStatus(msg.status_msg, "sync");
    } else {
        setSudokuStatus("Arbeitet gemeinsam im Team!", "normal");
    }
}

function handleSudokuPartnerCursor(msg) {
    if (!screens.sudoku || !screens.sudoku.classList.contains('active')) return;
    const fromId = String(msg.from_id ?? '');
    if (!fromId || Number(fromId) === myPlayerId) return;
    const idx = Number(msg.index);
    if (idx >= 0 && idx < 81) {
        sudokuPartnerCursors[fromId] = idx;
    } else {
        delete sudokuPartnerCursors[fromId];
    }
    renderSudokuBoard();
}

function setupSudokuControls() {
    const btnNotes = document.getElementById('btn-sudoku-notes');
    const btnClear = document.getElementById('btn-sudoku-clear');
    const digitKeys = document.querySelectorAll('.sudoku-key[data-digit]');

    if (btnNotes) {
        btnNotes.addEventListener('click', () => {
            sudokuNotesMode = !sudokuNotesMode;
            updateSudokuNotesButton();
        });
    }

    if (btnClear) {
        btnClear.addEventListener('click', () => {
            handleSudokuClearInput();
        });
    }

    digitKeys.forEach((btn) => {
        btn.addEventListener('click', () => {
            const digit = parseInt(btn.dataset.digit || "0", 10);
            if (digit >= 1 && digit <= 9) {
                handleSudokuDigitInput(digit);
            }
        });
    });

    window.addEventListener('keydown', (e) => {
        if (!screens.sudoku || !screens.sudoku.classList.contains('active')) return;
        if (e.key >= '1' && e.key <= '9') {
            handleSudokuDigitInput(parseInt(e.key, 10));
        } else if (e.key === 'Backspace' || e.key === 'Delete' || e.key === '0') {
            handleSudokuClearInput();
        } else if (e.key === 'n' || e.key === 'N') {
            sudokuNotesMode = !sudokuNotesMode;
            updateSudokuNotesButton();
        } else if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(e.key)) {
            e.preventDefault();
            if (sudokuSelectedIdx < 0) sudokuSelectedIdx = 0;
            let r = Math.floor(sudokuSelectedIdx / 9);
            let c = sudokuSelectedIdx % 9;
            if (e.key === 'ArrowUp') r = (r + 8) % 9;
            else if (e.key === 'ArrowDown') r = (r + 1) % 9;
            else if (e.key === 'ArrowLeft') c = (c + 8) % 9;
            else if (e.key === 'ArrowRight') c = (c + 1) % 9;
            sudokuSelectedIdx = r * 9 + c;
            renderSudokuBoard();
            sendMessage({ type: "sudoku_cursor", index: sudokuSelectedIdx });
        }
    });
}

// =========================================================================
// WANTED (FIND LUIGI PRINZIP MIT PIXEL CHARAKTEREN)
// =========================================================================
const WANTED_CHARACTERS = [
    "Aaron", "Anna", "Cedric", "Fenna", "Finnja", "Halank", "Ida", "Jan", "Janek", "Joshua", "Leonie",
    "Lia", "Luca", "Marius", "Mikka", "Miles", "Paul", "Philippe", "Simon", "Timo", "Yannick"
];
const wantedSpriteCache = {};

let wantedSubphase = "poster";
let wantedRoundId = 0;
let wantedTargetChar = "Marius";
let wantedTargetId = 0;
let wantedEntities = [];
let wantedBaseElapsed = 0;
let wantedStartPerfMs = 0;
let wantedFrozenElapsed = 0;
let wantedFoundColor = "#ffd866";
let wantedLockUntilMs = 0;
let wantedLockDurationMs = 5000;
let wantedRafId = null;
let wantedLastTapSentAt = 0;
let wantedCountdownFadeTimer = null;

function wantedHideCountdownImmediate() {
    if (wantedCountdownFadeTimer !== null) {
        clearTimeout(wantedCountdownFadeTimer);
        wantedCountdownFadeTimer = null;
    }
    const cdEl = document.getElementById('wanted-countdown-overlay');
    if (cdEl) {
        cdEl.style.display = 'none';
        cdEl.style.opacity = '1';
        cdEl.classList.remove('go');
    }
}

function wantedShowGoCountdown() {
    if (wantedCountdownFadeTimer !== null) {
        clearTimeout(wantedCountdownFadeTimer);
        wantedCountdownFadeTimer = null;
    }
    const cdEl = document.getElementById('wanted-countdown-overlay');
    if (!cdEl) return;
    cdEl.textContent = "GO!";
    cdEl.classList.add('go');
    cdEl.style.transition = 'none';
    cdEl.style.opacity = '1';
    cdEl.style.display = 'flex';
    void cdEl.offsetWidth;
    cdEl.style.transition = '';
    cdEl.style.opacity = '0';
    wantedCountdownFadeTimer = setTimeout(() => {
        wantedHideCountdownImmediate();
    }, 480);
}

function wantedEnsureSpritesPreloaded() {
    for (const name of WANTED_CHARACTERS) {
        if (!wantedSpriteCache[name]) {
            const img = new Image();
            img.onload = () => {
                if (screens.wanted && screens.wanted.classList.contains('active')) {
                    wantedRenderFrame();
                }
            };
            img.src = getCharSpritePath(name);
            wantedSpriteCache[name] = img;
        }
    }
}

function wantedEvalBounce(p0, v, t, lo, hi) {
    const span = hi - lo;
    if (span <= 0.0001) return lo;
    const period = span * 2.0;
    const raw = (p0 - lo) + v * t;
    const m = ((raw % period) + period) % period;
    return lo + (m <= span ? m : (period - m));
}

function wantedStopLoop() {
    if (wantedRafId !== null) {
        cancelAnimationFrame(wantedRafId);
        wantedRafId = null;
    }
}

function wantedStartLoop() {
    wantedStopLoop();
    const tick = () => {
        if (!screens.wanted || !screens.wanted.classList.contains('active')) {
            wantedRafId = null;
            return;
        }
        wantedRenderFrame();
        const isLocked = Date.now() < wantedLockUntilMs;
        if (wantedSubphase === "hunting" || isLocked) {
            wantedRafId = requestAnimationFrame(tick);
        } else {
            wantedRafId = null;
        }
    };
    wantedRafId = requestAnimationFrame(tick);
}

function setupWantedScreen(msg) {
    wantedEnsureSpritesPreloaded();

    const prevSubphase = wantedSubphase;
    wantedSubphase = msg.subphase || "poster";
    wantedRoundId = Number(msg.round_id || 0);
    wantedTargetChar = msg.target_char || "Marius";
    wantedTargetId = Number(msg.target_id !== undefined ? msg.target_id : 0);
    wantedEntities = Array.isArray(msg.entities) ? msg.entities : [];
    wantedBaseElapsed = Number(msg.elapsed || 0);
    wantedStartPerfMs = performance.now();
    wantedFrozenElapsed = wantedBaseElapsed;
    wantedFoundColor = msg.team_color || "#ffd866";
    wantedLastTapSentAt = 0;

    const penRem = Number(msg.penalty_remaining_ms || 0);
    if (penRem > 0) {
        wantedLockDurationMs = 5000;
        wantedLockUntilMs = Date.now() + penRem;
    } else if (wantedSubphase === "poster" || wantedSubphase === "countdown") {
        wantedLockUntilMs = 0;
    }

    const miniPoster = document.getElementById('wanted-mini-poster');
    const miniImg = document.getElementById('wanted-mini-img');
    const targetText = document.getElementById('wanted-target-text');
    const statusEl = document.getElementById('wanted-status');
    const posterOverlay = document.getElementById('wanted-poster-overlay');
    const posterImg = document.getElementById('wanted-poster-img');
    const posterName = document.getElementById('wanted-poster-name');
    const foundBanner = document.getElementById('wanted-found-banner');
    const cdOverlay = document.getElementById('wanted-countdown-overlay');

    const spritePath = getCharSpritePath(wantedTargetChar);
    if (miniImg) miniImg.src = spritePath;
    if (posterImg) posterImg.src = spritePath;
    if (posterName) posterName.textContent = wantedTargetChar;
    if (targetText) targetText.textContent = wantedTargetChar;

    if (wantedSubphase === "poster") {
        wantedHideCountdownImmediate();
        if (miniPoster) miniPoster.style.display = 'none';
        if (statusEl) statusEl.textContent = "Merke dir diese Person!";
        if (posterOverlay) posterOverlay.style.display = 'flex';
        if (foundBanner) foundBanner.style.display = 'none';
    } else if (wantedSubphase === "countdown") {
        if (miniPoster) miniPoster.style.display = 'flex';
        if (statusEl) statusEl.textContent = "Bereithalten! Gleich geht es los...";
        if (posterOverlay) posterOverlay.style.display = 'none';
        if (foundBanner) foundBanner.style.display = 'none';
        if (wantedCountdownFadeTimer !== null) {
            clearTimeout(wantedCountdownFadeTimer);
            wantedCountdownFadeTimer = null;
        }
        if (cdOverlay) {
            cdOverlay.textContent = String(msg.countdown_text || "3");
            cdOverlay.classList.remove('go');
            cdOverlay.style.opacity = '1';
            cdOverlay.style.display = 'flex';
        }
    } else if (wantedSubphase === "hunting") {
        if (miniPoster) miniPoster.style.display = 'flex';
        if (statusEl) statusEl.textContent = "Tippe die gesuchte Person im Schwarm an!";
        if (posterOverlay) posterOverlay.style.display = 'none';
        if (foundBanner) foundBanner.style.display = 'none';
        if (prevSubphase === "countdown") {
            wantedShowGoCountdown();
        } else {
            wantedHideCountdownImmediate();
        }
    } else if (wantedSubphase === "found") {
        wantedHideCountdownImmediate();
        if (miniPoster) miniPoster.style.display = 'flex';
        if (statusEl) statusEl.textContent = "Gefunden! Runde beendet.";
        if (posterOverlay) posterOverlay.style.display = 'none';
        if (foundBanner) {
            const fName = msg.finder_name || "Spieler";
            const tName = msg.team_name || "Team";
            foundBanner.textContent = `${fName} (${tName}) hat ${wantedTargetChar} gefunden!`;
            foundBanner.style.borderColor = wantedFoundColor;
            foundBanner.style.display = 'block';
        }
    }

    showScreen('wanted');
    wantedStartLoop();
}

function handleWantedCountdown(msg) {
    if (!screens.wanted || !screens.wanted.classList.contains('active')) return;
    if (msg.round_id !== undefined && Number(msg.round_id) !== wantedRoundId) return;
    if (wantedSubphase === "hunting" || wantedSubphase === "found") return;
    wantedSubphase = "countdown";
    const miniPoster = document.getElementById('wanted-mini-poster');
    if (miniPoster) miniPoster.style.display = 'flex';
    const statusEl = document.getElementById('wanted-status');
    if (statusEl) statusEl.textContent = "Bereithalten! Gleich geht es los...";
    const posterOverlay = document.getElementById('wanted-poster-overlay');
    if (posterOverlay) posterOverlay.style.display = 'none';
    if (wantedCountdownFadeTimer !== null) {
        clearTimeout(wantedCountdownFadeTimer);
        wantedCountdownFadeTimer = null;
    }
    const cdOverlay = document.getElementById('wanted-countdown-overlay');
    if (cdOverlay) {
        cdOverlay.textContent = String(msg.text || "");
        cdOverlay.classList.remove('go');
        cdOverlay.style.opacity = '1';
        cdOverlay.style.display = 'flex';
    }
}

function handleWantedPenalty(msg) {
    if (!screens.wanted || !screens.wanted.classList.contains('active')) return;
    const dur = Math.max(500, Number(msg.duration_ms || 5000));
    wantedLockDurationMs = dur;
    wantedLockUntilMs = Date.now() + dur;
    wantedStartLoop();
}

function handleWantedRoundFound(msg) {
    if (!screens.wanted || !screens.wanted.classList.contains('active')) return;
    if (msg.round_id !== undefined && Number(msg.round_id) !== wantedRoundId) return;

    wantedSubphase = "found";
    wantedLockUntilMs = 0;
    wantedHideCountdownImmediate();
    wantedFrozenElapsed = Number(msg.elapsed !== undefined ? msg.elapsed : wantedBaseElapsed);
    wantedTargetId = Number(msg.target_id !== undefined ? msg.target_id : wantedTargetId);
    wantedTargetChar = msg.target_char || wantedTargetChar;
    wantedFoundColor = msg.team_color || "#ffd866";

    const miniPoster = document.getElementById('wanted-mini-poster');
    const targetText = document.getElementById('wanted-target-text');
    const statusEl = document.getElementById('wanted-status');
    const posterOverlay = document.getElementById('wanted-poster-overlay');
    const lockOverlay = document.getElementById('wanted-lock-overlay');
    const foundBanner = document.getElementById('wanted-found-banner');

    if (miniPoster) miniPoster.style.display = 'flex';
    if (targetText) targetText.textContent = wantedTargetChar;
    if (statusEl) statusEl.textContent = "Gefunden! Runde beendet.";
    if (posterOverlay) posterOverlay.style.display = 'none';
    if (lockOverlay) lockOverlay.style.display = 'none';
    if (foundBanner) {
        const fName = msg.finder_name || "Spieler";
        const tName = msg.team_name || "Team";
        foundBanner.textContent = `${fName} (${tName}) hat ${wantedTargetChar} gefunden!`;
        foundBanner.style.borderColor = wantedFoundColor;
        foundBanner.style.display = 'block';
    }

    wantedStartLoop();
}

function wantedRenderFrame() {
    const canvas = document.getElementById('wanted-canvas');
    if (!canvas) return;

    const cssW = canvas.clientWidth || 320;
    const cssH = canvas.clientHeight || 320;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const targetW = Math.max(1, Math.round(cssW * dpr));
    const targetH = Math.max(1, Math.round(cssH * dpr));
    if (canvas.width !== targetW || canvas.height !== targetH) {
        canvas.width = targetW;
        canvas.height = targetH;
    }

    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    ctx.save();
    ctx.scale(dpr, dpr);
    ctx.imageSmoothingEnabled = false;

    const w = cssW;
    const h = cssH;
    const minDim = Math.min(w, h);

    // Dunkler Arena-Hintergrund identisch zur TV-Fläche
    ctx.fillStyle = '#0d1222';
    ctx.fillRect(0, 0, w, h);

    ctx.fillStyle = 'rgba(46, 62, 108, 0.18)';
    ctx.beginPath();
    ctx.arc(w * 0.22, h * 0.22, minDim * 0.28, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(w * 0.78, h * 0.78, minDim * 0.28, 0, Math.PI * 2);
    ctx.fill();

    if ((wantedSubphase === "hunting" || wantedSubphase === "found") && wantedEntities.length > 0) {
        const isFound = (wantedSubphase === "found");
        const t = isFound
            ? wantedFrozenElapsed
            : wantedBaseElapsed + (performance.now() - wantedStartPerfMs) / 1000.0;

        const drawEntity = (e, highlight, alpha) => {
            const sz = Number(e.sz || 0.105);
            const margin = Math.max(0.02, Math.min(0.4, sz * 0.5));
            const cx = wantedEvalBounce(Number(e.x0), Number(e.vx), t, margin, 1.0 - margin) * w;
            const cy = wantedEvalBounce(Number(e.y0), Number(e.vy), t, margin, 1.0 - margin) * h;
            const pxSz = sz * minDim;

            ctx.globalAlpha = alpha;
            if (highlight) {
                const ringR = pxSz * 0.85;
                ctx.fillStyle = 'rgba(255, 216, 102, 0.22)';
                ctx.beginPath();
                ctx.arc(cx, cy, ringR, 0, Math.PI * 2);
                ctx.fill();
                ctx.strokeStyle = wantedFoundColor || '#ffd866';
                ctx.lineWidth = 3;
                ctx.stroke();
            }

            const img = wantedSpriteCache[e.c];
            if (img && img.complete && img.naturalWidth > 0) {
                ctx.drawImage(img, cx - pxSz * 0.5, cy - pxSz * 0.5, pxSz, pxSz);
            } else {
                ctx.fillStyle = '#ffd866';
                ctx.fillRect(cx - pxSz * 0.5, cy - pxSz * 0.5, pxSz, pxSz);
            }
        };

        let targetEntity = null;
        for (let k = 0; k < wantedEntities.length; k++) {
            const e = wantedEntities[k];
            const eid = Number(e.id);
            if (isFound && eid === wantedTargetId) {
                targetEntity = e;
                continue;
            }
            drawEntity(e, false, isFound ? 0.72 : 1.0);
        }
        if (isFound && targetEntity) {
            drawEntity(targetEntity, true, 1.0);
        }
        ctx.globalAlpha = 1.0;
    }

    ctx.restore();

    // 5 Sekunden Sperr-Overlay aktualisieren
    const lockOverlay = document.getElementById('wanted-lock-overlay');
    const lockSub = document.getElementById('wanted-lock-sub');
    const lockBar = document.getElementById('wanted-lock-bar');
    const remMs = wantedLockUntilMs - Date.now();
    if (remMs > 0 && wantedSubphase === "hunting") {
        if (lockOverlay) lockOverlay.style.display = 'flex';
        const secLeft = Math.max(1, Math.ceil(remMs / 1000));
        if (lockSub) lockSub.textContent = `Noch ${secLeft} Sekunden gesperrt!`;
        if (lockBar) {
            const pct = Math.max(0, Math.min(1, remMs / Math.max(1, wantedLockDurationMs)));
            lockBar.style.transform = `scaleX(${pct.toFixed(4)})`;
        }
    } else if (lockOverlay && lockOverlay.style.display !== 'none') {
        lockOverlay.style.display = 'none';
    }
}

function setupWantedControls() {
    const canvas = document.getElementById('wanted-canvas');
    if (!canvas) return;

    canvas.addEventListener('pointerdown', (ev) => {
        if (!screens.wanted || !screens.wanted.classList.contains('active')) return;
        if (wantedSubphase !== "hunting") return;
        if (Date.now() < wantedLockUntilMs) return;
        if (!wantedEntities.length) return;
        if (performance.now() - wantedLastTapSentAt < 140) return;

        const rect = canvas.getBoundingClientRect();
        if (rect.width <= 0 || rect.height <= 0) return;
        const tapX = ev.clientX - rect.left;
        const tapY = ev.clientY - rect.top;
        const minDim = Math.min(rect.width, rect.height);

        const t = wantedBaseElapsed + (performance.now() - wantedStartPerfMs) / 1000.0;
        let targetHitId = -1;
        let fallbackHitId = -1;

        for (let k = wantedEntities.length - 1; k >= 0; k--) {
            const e = wantedEntities[k];
            const sz = Number(e.sz || 0.105);
            const margin = Math.max(0.02, Math.min(0.4, sz * 0.5));
            const cx = wantedEvalBounce(Number(e.x0), Number(e.vx), t, margin, 1.0 - margin) * rect.width;
            const cy = wantedEvalBounce(Number(e.y0), Number(e.vy), t, margin, 1.0 - margin) * rect.height;
            const halfPx = sz * minDim * 0.62;
            if (Math.abs(tapX - cx) <= halfPx && Math.abs(tapY - cy) <= halfPx) {
                if (fallbackHitId === -1) {
                    fallbackHitId = Number(e.id);
                }
                if (e.c === wantedTargetChar) {
                    targetHitId = Number(e.id);
                    break;
                }
            }
        }

        const hitId = targetHitId !== -1 ? targetHitId : fallbackHitId;

        if (hitId !== -1) {
            wantedLastTapSentAt = performance.now();
            sendMessage({
                type: "wanted_tap",
                round_id: wantedRoundId,
                entity_id: hitId
            });
        }
    });
}

setupWantedControls();

// =========================================================================
// FEUER & WASSER HOCHFORMAT CONTROLLER
// =========================================================================
const FW_WORLD_W = 800;
const FW_WORLD_H = 480;
const FW_PLAYER_W = 22;
const FW_PLAYER_H = 28;

const FW_CHANNEL_COLORS = {
    purple: "#a857fa",
    gold: "#ffe033",
    pink: "#ff61c2",
    white: "#f2f2fa",
    beige: "#dbc294"
};

const FW_SFX_SOURCES = {
    jump: 'assets/audio/sfx/jump.mp3',
    lever: 'assets/audio/sfx/button_press.mp3',
    button: 'assets/audio/sfx/button_press.mp3',
    gem: 'assets/audio/sfx/healing.mp3',
    die: 'assets/audio/sfx/fire_spread.mp3',
    level_clear: 'assets/audio/sfx/confetti-pop-sound-effect.mp3'
};
const FW_SFX_GAINS = {
    jump: 0.65,
    lever: 0.75,
    button: 0.45,
    gem: 0.72,
    die: 0.75,
    level_clear: 0.8
};
let fwAudioCtx = null;
const fwSfxBuffers = {};
const fwSfxFetching = {};
const fwSfxLastPlayMs = {};

function fwPreloadSfx() {
    if (!fwAudioCtx) return;
    const urls = new Set(Object.values(FW_SFX_SOURCES));
    urls.forEach((url) => {
        if (fwSfxBuffers[url] || fwSfxFetching[url]) return;
        fwSfxFetching[url] = true;
        fetch(url)
            .then((res) => {
                if (!res.ok) throw new Error('HTTP ' + res.status);
                return res.arrayBuffer();
            })
            .then((arrBuf) => fwAudioCtx.decodeAudioData(arrBuf))
            .then((audioBuf) => {
                fwSfxBuffers[url] = audioBuf;
            })
            .catch(() => { })
            .finally(() => {
                delete fwSfxFetching[url];
            });
    });
}

function fwUnlockAudio() {
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    if (!AudioCtx) return;
    if (!fwAudioCtx) {
        try {
            fwAudioCtx = new AudioCtx();
        } catch (_) {
            return;
        }
    }
    if (fwAudioCtx.state === 'suspended') {
        fwAudioCtx.resume().catch(() => { });
    }
    fwPreloadSfx();
}

function fwPlaySfx(sfxKey) {
    const url = FW_SFX_SOURCES[sfxKey];
    if (!url || !fwAudioCtx) return;
    const nowMs = performance.now();
    const minGap = (sfxKey === 'jump' || sfxKey === 'lever' || sfxKey === 'button') ? 60 : 0;
    if (minGap > 0 && nowMs - (fwSfxLastPlayMs[sfxKey] || 0) < minGap) return;
    fwSfxLastPlayMs[sfxKey] = nowMs;

    if (fwAudioCtx.state === 'suspended') {
        fwAudioCtx.resume().catch(() => { });
    }
    const buf = fwSfxBuffers[url];
    if (!buf) {
        fwPreloadSfx();
        return;
    }
    try {
        const src = fwAudioCtx.createBufferSource();
        src.buffer = buf;
        const gain = fwAudioCtx.createGain();
        gain.gain.value = FW_SFX_GAINS[sfxKey] !== undefined ? FW_SFX_GAINS[sfxKey] : 0.7;
        src.connect(gain);
        gain.connect(fwAudioCtx.destination);
        src.start(0);
    } catch (_) { }
}

const fwAnimSpriteCache = {};
const fwOutlineCache = {};

function fwNormalizeCharKey(name) {
    const raw = String(name || '').toLowerCase().trim();
    if (!raw || raw === 'unknown' || raw === 'cedi') return 'cedric';
    return raw;
}

function fwLoadAnimImg(src) {
    const img = new Image();
    img.src = src;
    return img;
}

function fwGetOutlineCanvas(img, role) {
    if (!img || !img.complete || img.naturalWidth <= 0) return null;
    const normRole = role === 'water' ? 'water' : 'fire';
    const key = `${img.src}|${normRole}`;
    if (fwOutlineCache[key]) return fwOutlineCache[key];

    try {
        const sw = img.naturalWidth;
        const sh = img.naturalHeight;
        const scratch = document.createElement('canvas');
        scratch.width = sw;
        scratch.height = sh;
        const sctx = scratch.getContext('2d');
        if (!sctx) return null;
        sctx.drawImage(img, 0, 0, sw, sh);
        const srcData = sctx.getImageData(0, 0, sw, sh).data;

        const ow = sw + 2;
        const oh = sh + 2;
        const outCanvas = document.createElement('canvas');
        outCanvas.width = ow;
        outCanvas.height = oh;
        const octx = outCanvas.getContext('2d');
        if (!octx) return null;
        const outImg = octx.createImageData(ow, oh);
        const dst = outImg.data;
        const r = normRole === 'water' ? 51 : 255;
        const g = normRole === 'water' ? 204 : 107;
        const b = normRole === 'water' ? 255 : 31;

        for (let y = 0; y < sh; y++) {
            for (let x = 0; x < sw; x++) {
                const a = srcData[(y * sw + x) * 4 + 3];
                if (a > 25) {
                    for (let dy = -1; dy <= 1; dy++) {
                        for (let dx = -1; dx <= 1; dx++) {
                            const idx = ((y + 1 + dy) * ow + (x + 1 + dx)) * 4;
                            dst[idx] = r;
                            dst[idx + 1] = g;
                            dst[idx + 2] = b;
                            dst[idx + 3] = 255;
                        }
                    }
                }
            }
        }
        octx.putImageData(outImg, 0, 0);
        fwOutlineCache[key] = outCanvas;
        return outCanvas;
    } catch (_) {
        return null;
    }
}

function fwEnsureAnimSprites(charName) {
    const key = fwNormalizeCharKey(charName);
    if (fwAnimSpriteCache[key]) return fwAnimSpriteCache[key];
    const entry = {
        idle: [
            fwLoadAnimImg(`assets/characters/${key}/idle/spr_${key}_idle_1.png?v=${CLIENT_WEB_VERSION}`),
            fwLoadAnimImg(`assets/characters/${key}/idle/spr_${key}_idle_2.png?v=${CLIENT_WEB_VERSION}`)
        ],
        run: [
            fwLoadAnimImg(`assets/characters/${key}/run/spr_${key}_run_1.png?v=${CLIENT_WEB_VERSION}`),
            fwLoadAnimImg(`assets/characters/${key}/run/spr_${key}_run_2.png?v=${CLIENT_WEB_VERSION}`),
            fwLoadAnimImg(`assets/characters/${key}/run/spr_${key}_run_3.png?v=${CLIENT_WEB_VERSION}`),
            null
        ],
        jump: [
            fwLoadAnimImg(`assets/characters/${key}/jump/spr_${key}_jump.png?v=${CLIENT_WEB_VERSION}`)
        ]
    };
    entry.run[3] = entry.run[1];
    fwAnimSpriteCache[key] = entry;
    return entry;
}

function fwResolveAnimFrame(charName, animCode, tSec) {
    const entry = fwEnsureAnimSprites(charName);
    let candidate = null;
    if (animCode === 'j') {
        candidate = entry.jump[0];
    } else if (animCode === 'r') {
        const idx = Math.floor(tSec * 8.0) % entry.run.length;
        candidate = entry.run[idx];
    } else {
        const idx = Math.floor(tSec * 2.0) % entry.idle.length;
        candidate = entry.idle[idx];
    }
    if (candidate && candidate.complete && candidate.naturalWidth > 0) {
        return candidate;
    }
    return wantedSpriteCache[charName] || entry.idle[0];
}

let fwEnabled = false;
let fwRole = "fire";
let fwCharName = "Cedric";
let fwIsSolo = false;
let fwTeamColor = "#ffd866";

let fwLevelData = null;
let fwPrevState = null;
let fwCurrState = null;
let fwPrevAtMs = 0;
let fwCurrAtMs = 0;
let fwLastFrameMs = 0;
let fwVisualPlayers = [];
let fwVisualMovers = [];
let fwVisualCrates = [];
let fwCtx = null;
let fwCanvasW = 0;
let fwCanvasH = 0;
let fwCanvasDpr = 1;
let fwCanvasNeedsResize = true;
let fwStaticCanvas = null;
let fwStaticDirty = true;
let fwRafId = null;
let fwHeartbeatInterval = null;
let fwBannerTimeout = null;
let fwDirPointerId = null;
let fwDpadRect = null;
let fwJumpPointerId = null;

const fwInputState = {
    dir: 0,
    jump: false,
    leftPressed: false,
    rightPressed: false
};
const fwKeyState = { left: false, right: false, jump: false };

function fwReleaseAllInputs() {
    const hadInput = (fwInputState.dir !== 0 || fwInputState.jump);
    fwDirPointerId = null;
    fwDpadRect = null;
    fwJumpPointerId = null;
    fwInputState.dir = 0;
    fwInputState.jump = false;
    fwInputState.leftPressed = false;
    fwInputState.rightPressed = false;
    fwKeyState.left = false;
    fwKeyState.right = false;
    fwKeyState.jump = false;
    const btnLeft = document.getElementById('btn-fw-left');
    const btnRight = document.getElementById('btn-fw-right');
    const btnJump = document.getElementById('btn-fw-jump');
    if (btnLeft) btnLeft.classList.remove('active');
    if (btnRight) btnRight.classList.remove('active');
    if (btnJump) btnJump.classList.remove('active');
    if (hadInput && fwEnabled) {
        sendMessage({ type: 'fw_input', dir: 0, jump: false });
    }
}

function fwCleanupOnLeave() {
    fwReleaseAllInputs();
    fwEnabled = false;
    fwLastFrameMs = 0;
    fwVisualPlayers = [];
    fwVisualMovers = [];
    fwVisualCrates = [];

    if (fwRafId !== null) {
        cancelAnimationFrame(fwRafId);
        fwRafId = null;
    }
    if (fwHeartbeatInterval !== null) {
        clearInterval(fwHeartbeatInterval);
        fwHeartbeatInterval = null;
    }
    if (fwBannerTimeout !== null) {
        clearTimeout(fwBannerTimeout);
        fwBannerTimeout = null;
    }
}

function fwUpdateRoleUi() {
    const badge = document.getElementById('fw-role-badge');
    const icon = document.getElementById('fw-role-icon');
    const label = document.getElementById('fw-role-label');
    const charEl = document.getElementById('fw-char-name');
    if (badge) {
        badge.classList.remove('fw-role-fire', 'fw-role-water');
        badge.classList.add(fwRole === 'water' ? 'fw-role-water' : 'fw-role-fire');
    }
    if (icon) icon.src = fwRole === 'water' ? 'assets/icons/water.svg' : 'assets/icons/fire.svg';
    if (label) label.textContent = fwRole === 'water' ? 'WASSER' : 'FEUER';
    if (charEl) charEl.textContent = fwCharName || '';
}

function setupFeuerWasserScreen(msg) {
    fwEnsureAnimSprites(msg.character || 'Cedric');
    fwPreloadSfx();
    fwEnabled = Boolean(msg.enabled);
    fwRole = msg.role || 'fire';
    fwCharName = msg.character || 'Cedric';
    fwIsSolo = Boolean(msg.is_solo);
    fwTeamColor = msg.team_color || '#ffd866';

    const teamBadge = document.getElementById('fw-team-badge');
    if (teamBadge) {
        teamBadge.textContent = msg.team_name || 'Team';
        teamBadge.style.borderColor = fwTeamColor;
        teamBadge.style.color = fwTeamColor;
    }

    const swapBtn = document.getElementById('btn-fw-swap');
    if (swapBtn) {
        swapBtn.style.display = fwIsSolo ? 'inline-flex' : 'none';
    }

    fwUpdateRoleUi();

    const bannerEl = document.getElementById('fw-banner-overlay');
    if (bannerEl) bannerEl.style.display = 'none';

    const cdEl = document.getElementById('fw-countdown-overlay');
    if (cdEl) {
        if (!fwEnabled) {
            cdEl.textContent = String(msg.countdown_text || '3');
            cdEl.style.display = 'flex';
        } else {
            cdEl.style.display = 'none';
        }
    }

    fwCanvasNeedsResize = true;
    fwStaticDirty = true;
    showScreen('feuerWasser');
    fwStartLoop();
    fwEnsureHeartbeat();
}

function handleFeuerWasserLevel(msg) {
    fwLevelData = msg;
    fwPrevState = null;
    fwCurrState = null;
    fwLastFrameMs = 0;
    fwVisualPlayers = [];
    fwVisualMovers = [];
    fwVisualCrates = [];
    fwCanvasNeedsResize = true;
    fwStaticDirty = true;
    const lvBadge = document.getElementById('fw-level-badge');
    if (lvBadge) {
        const lvNum = Math.min(3, Number(msg.level_index || 0) + 1);
        lvBadge.textContent = `LEVEL ${lvNum}/3`;
    }
    const bannerEl = document.getElementById('fw-banner-overlay');
    if (bannerEl) bannerEl.style.display = 'none';
}

function handleFeuerWasserState(msg) {
    fwPrevState = fwCurrState || msg;
    fwPrevAtMs = fwCurrAtMs || performance.now();
    fwCurrState = msg;
    fwCurrAtMs = performance.now();

    if (fwLevelData && msg.lv !== undefined && Number(msg.lv) !== Number(fwLevelData.level_index)) {
        const lvBadge = document.getElementById('fw-level-badge');
        if (lvBadge) lvBadge.textContent = `LEVEL ${Math.min(3, Number(msg.lv) + 1)}/3`;
    }
    if (fwCurrState && Array.isArray(fwCurrState.p)) {
        for (let i = 0; i < fwCurrState.p.length; i++) {
            const cKey = fwNormalizeCharKey(fwCurrState.p[i].c);
            if (!fwAnimSpriteCache[cKey]) {
                fwEnsureAnimSprites(fwCurrState.p[i].c);
            }
        }
    }
    if (fwIsSolo && fwCurrState && Array.isArray(fwCurrState.p)) {
        const idx = Number(fwCurrState.solo_idx || 0);
        if (fwCurrState.p[idx] && fwCurrState.p[idx].r !== fwRole) {
            fwRole = fwCurrState.p[idx].r;
            fwUpdateRoleUi();
        }
    }
}

function handleFeuerWasserCountdown(msg) {
    fwEnabled = Boolean(msg.enabled);
    const cdEl = document.getElementById('fw-countdown-overlay');
    if (!cdEl) return;
    if (fwEnabled && String(msg.text) === 'GO!') {
        cdEl.textContent = 'GO!';
        cdEl.style.display = 'flex';
        setTimeout(() => {
            if (cdEl) cdEl.style.display = 'none';
        }, 500);
    } else if (!fwEnabled) {
        cdEl.textContent = String(msg.text || '3');
        cdEl.style.display = 'flex';
    }
}

function handleFeuerWasserEvent(msg) {
    if (msg.sfx) {
        fwPlaySfx(msg.sfx);
    }
    if (msg.event === 'sfx') {
        return;
    }
    if (msg.event === 'role_swap') {
        fwRole = msg.role || fwRole;
        fwUpdateRoleUi();
        return;
    }
    const bannerEl = document.getElementById('fw-banner-overlay');
    if (!bannerEl) return;
    bannerEl.textContent = msg.message || '';
    bannerEl.style.borderColor = msg.event === 'die' ? '#ff5252' : '#4caf50';
    bannerEl.style.color = msg.event === 'die' ? '#ff8a80' : '#b9f6ca';
    bannerEl.style.display = 'block';
    if (fwBannerTimeout !== null) clearTimeout(fwBannerTimeout);
    fwBannerTimeout = setTimeout(() => {
        if (bannerEl) bannerEl.style.display = 'none';
    }, msg.event === 'die' ? 750 : 1350);
}

function fwEnsureHeartbeat() {
    if (fwHeartbeatInterval !== null) clearInterval(fwHeartbeatInterval);
    fwHeartbeatInterval = setInterval(() => {
        if (!screens.feuerWasser || !screens.feuerWasser.classList.contains('active')) return;
        if (!fwEnabled) return;
        if (socket && socket.bufferedAmount > 1024) return;
        if (fwInputState.dir !== 0 || fwInputState.jump) {
            fwSendInput();
        }
    }, 160);
}

function fwSendInput() {
    if (!fwEnabled) return;
    sendMessage({
        type: 'fw_input',
        dir: fwInputState.dir,
        jump: fwInputState.jump
    });
}

function fwStartLoop() {
    if (fwRafId !== null) {
        cancelAnimationFrame(fwRafId);
        fwRafId = null;
    }
    const tick = () => {
        if (!screens.feuerWasser || !screens.feuerWasser.classList.contains('active')) {
            fwRafId = null;
            return;
        }
        fwRenderFrame();
        fwRafId = requestAnimationFrame(tick);
    };
    fwRafId = requestAnimationFrame(tick);
}

function fwIsXBlockedForMoss(xPos, surfaceY) {
    if (!fwLevelData) return false;
    const pools = fwLevelData.pools || [];
    for (let i = 0; i < pools.length; i++) {
        const r = pools[i].r;
        if (Math.abs(r[1] - (surfaceY - 4)) <= 8 || Math.abs(r[1] - surfaceY) <= 8) {
            if (xPos >= r[0] - 8 && xPos <= r[0] + r[2] + 8) return true;
        }
    }
    const btns = fwLevelData.buttons_meta || [];
    for (let i = 0; i < btns.length; i++) {
        if (Math.abs(btns[i].y - surfaceY) <= 6 && Math.abs(xPos - btns[i].x) <= 24) return true;
    }
    const levers = fwLevelData.levers_meta || [];
    for (let i = 0; i < levers.length; i++) {
        if (Math.abs(levers[i].y - surfaceY) <= 6 && Math.abs(xPos - levers[i].x) <= 24) return true;
    }
    const doors = fwLevelData.doors || {};
    if (Array.isArray(doors.fire) && Math.abs(doors.fire[1] - surfaceY) <= 6 && Math.abs(xPos - doors.fire[0]) <= 24) return true;
    if (Array.isArray(doors.water) && Math.abs(doors.water[1] - surfaceY) <= 6 && Math.abs(xPos - doors.water[0]) <= 24) return true;
    return false;
}

function fwRebuildStaticCanvas(cssW, cssH, dpr, scale, dw, dh, ox, oy) {
    const targetW = Math.max(1, Math.round(cssW * dpr));
    const targetH = Math.max(1, Math.round(cssH * dpr));
    if (!fwStaticCanvas) fwStaticCanvas = document.createElement('canvas');
    if (fwStaticCanvas.width !== targetW || fwStaticCanvas.height !== targetH) {
        fwStaticCanvas.width = targetW;
        fwStaticCanvas.height = targetH;
    }
    const sctx = fwStaticCanvas.getContext('2d', { alpha: false });
    if (!sctx) return;

    sctx.save();
    sctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    sctx.imageSmoothingEnabled = false;

    sctx.fillStyle = '#121109';
    sctx.fillRect(0, 0, cssW, cssH);

    if (fwLevelData) {
        sctx.save();
        sctx.translate(ox, oy);
        sctx.scale(scale, scale);

        // 1. Warme olivbraune Tempelmauer im Hintergrund
        sctx.fillStyle = '#2b2715';
        sctx.fillRect(0, 0, FW_WORLD_W, FW_WORLD_H);
        const bgShades = ['#292514', '#302c18', '#242111', '#35301a'];
        const brickW = 32;
        const brickH = 16;
        for (let row = 0; row * brickH < FW_WORLD_H; row++) {
            const by = row * brickH;
            const xOff = (row % 2 === 1) ? 16 : 0;
            for (let col = -1; col * brickW < FW_WORLD_W; col++) {
                const bx = col * brickW + xOff;
                const rx = Math.max(0, bx);
                const rw = Math.min(FW_WORLD_W, bx + brickW) - rx;
                if (rw <= 0) continue;
                const shadeIdx = Math.abs(row * 7 + col * 13) % bgShades.length;
                sctx.fillStyle = bgShades[shadeIdx];
                sctx.fillRect(rx, by, rw, brickH);
                // Subtile Oberkante & Moertel
                sctx.fillStyle = '#3d3720';
                sctx.fillRect(rx, by, rw, 1);
                if (bx >= 0) sctx.fillRect(bx, by, 1, brickH);
                sctx.fillStyle = '#17150b';
                sctx.fillRect(rx, by + brickH - 1, rw, 1);
                if (bx + brickW - 1 < FW_WORLD_W) sctx.fillRect(bx + brickW - 1, by, 1, brickH);
            }
        }

        // Dezente Kammer-Vignette entlang der Raender
        sctx.fillStyle = 'rgba(10, 9, 4, 0.22)';
        sctx.fillRect(16, 16, FW_WORLD_W - 32, 14);
        sctx.fillRect(16, 16, 14, FW_WORLD_H - 36);
        sctx.fillRect(FW_WORLD_W - 30, 16, 14, FW_WORLD_H - 36);

        // 2. Haengende Waldtempel-Ranken
        const vines = fwLevelData.vines || [];
        for (let i = 0; i < vines.length; i++) {
            const vn = vines[i];
            const vx = vn[0];
            const vy = vn[1];
            const vlen = vn[2];
            sctx.fillStyle = 'rgba(46, 82, 33, 0.92)';
            sctx.fillRect(vx - 1, vy, 2, vlen);
            let ly = vy + 4;
            let sIdx = 0;
            while (ly < vy + vlen - 2) {
                const lxOff = (sIdx % 2 === 0) ? -3 : 1;
                sctx.fillStyle = (sIdx % 2 === 0) ? '#457330' : '#2e5221';
                sctx.fillRect(vx + lxOff, ly, 3, 2);
                ly += 5;
                sIdx++;
            }
        }

        // 3. Fackel-Halterungen (statische Basis)
        const torches = fwLevelData.torches || [];
        for (let i = 0; i < torches.length; i++) {
            const tp = torches[i];
            const tx = tp[0];
            const ty = tp[1];
            sctx.fillStyle = '#332e1f';
            sctx.fillRect(tx - 4, ty - 1, 8, 3);
            sctx.fillStyle = '#5c3817';
            sctx.fillRect(tx - 1.5, ty + 1, 3, 9);
            sctx.fillStyle = '#423b26';
            sctx.fillRect(tx - 2.5, ty - 3, 5, 3);
        }

        // 4. Schienen-Rillen fuer bewegliche Plattformen & Tore
        const moversMeta = fwLevelData.movers_meta || [];
        for (let i = 0; i < moversMeta.length; i++) {
            const mm = moversMeta[i];
            if (mm.ix === undefined || mm.ax === undefined) continue;
            const sx = mm.ix + mm.w * 0.5;
            const sy = mm.iy + mm.h * 0.5;
            const ex = mm.ax + mm.w * 0.5;
            const ey = mm.ay + mm.h * 0.5;
            if (Math.hypot(ex - sx, ey - sy) > 2) {
                sctx.strokeStyle = 'rgba(61, 56, 31, 0.85)';
                sctx.lineWidth = 5;
                sctx.beginPath();
                sctx.moveTo(sx, sy);
                sctx.lineTo(ex, ey);
                sctx.stroke();
                sctx.strokeStyle = 'rgba(26, 23, 12, 0.90)';
                sctx.lineWidth = 3;
                sctx.beginPath();
                sctx.moveTo(sx, sy);
                sctx.lineTo(ex, ey);
                sctx.stroke();
            }
        }

        // 5. Solide Tempelbloecke im Fireboy & Watergirl Olivgold-Stil
        const solids = fwLevelData.solids || [];
        const stoneShades = ['#6e6639', '#7a7140', '#635c33', '#827844'];
        const borderShades = ['#544d2a', '#5e5730', '#4b4525', '#635b33'];
        for (let i = 0; i < solids.length; i++) {
            const s = solids[i];
            const sx = s[0];
            const sy = s[1];
            const sw = s[2];
            const sh = s[3];
            const isBorder = (sx <= 0.5 && sw <= 20) || (sx + sw >= FW_WORLD_W - 0.5 && sw <= 20) || (sy <= 0.5 && sh <= 20);
            const pal = isBorder ? borderShades : stoneShades;

            sctx.save();
            sctx.beginPath();
            sctx.rect(sx, sy, sw, sh);
            sctx.clip();

            sctx.fillStyle = pal[0];
            sctx.fillRect(sx, sy, sw, sh);

            const rStart = Math.floor(sy / brickH);
            const rEnd = Math.floor((sy + sh) / brickH);
            for (let r = rStart; r <= rEnd; r++) {
                const by = r * brickH;
                const xOff = (r % 2 === 1) ? 16 : 0;
                const cStart = Math.floor((sx - xOff) / brickW) - 1;
                const cEnd = Math.floor((sx + sw - xOff) / brickW) + 1;
                for (let c = cStart; c <= cEnd; c++) {
                    const bx = c * brickW + xOff;
                    const si = Math.abs(r * 5 + c * 11) % pal.length;
                    sctx.fillStyle = pal[si];
                    sctx.fillRect(bx, by, brickW, brickH);
                    sctx.fillStyle = isBorder ? '#7a7243' : '#9e9457';
                    sctx.fillRect(bx, by, brickW, 1);
                    sctx.fillRect(bx, by, 1, brickH);
                    sctx.fillStyle = '#262311';
                    sctx.fillRect(bx, by + brickH - 1, brickW, 1);
                    sctx.fillRect(bx + brickW - 1, by, 1, brickH);
                }
            }
            sctx.restore();

            // Unterkanten-Schatten
            sctx.fillStyle = 'rgba(46, 41, 20, 0.65)';
            sctx.fillRect(sx, sy + sh - Math.min(3, sh), sw, Math.min(3, sh));

            // Sonnensims + Moos auf begehbaren Plattformen
            if (sy > 16 && sw >= 40) {
                sctx.fillStyle = '#ada35d';
                sctx.fillRect(sx, sy, sw, Math.min(2, sh));
                if (sh >= 4) {
                    sctx.fillStyle = '#8a8047';
                    sctx.fillRect(sx, sy + 2, sw, 1);
                    sctx.fillStyle = '#423d1f';
                    sctx.fillRect(sx, sy + 3, sw, 1);
                }
                let mx = sx + 14;
                let tuftIdx = 0;
                while (mx < sx + sw - 16) {
                    const mw = (tuftIdx % 2 === 0) ? 5 : 7;
                    if (!fwIsXBlockedForMoss(mx + mw * 0.5, sy)) {
                        sctx.fillStyle = '#47822e';
                        sctx.fillRect(mx, sy - 1.5, mw, 2.5);
                        sctx.fillStyle = '#67ab40';
                        sctx.fillRect(mx + 1, sy - 2.5, Math.max(2, mw - 2), 1.5);
                    }
                    mx += 38 + ((i * 13 + tuftIdx * 17) % 24);
                    tuftIdx++;
                }
            }

            sctx.strokeStyle = '#1f1c0e';
            sctx.lineWidth = 1.5;
            sctx.strokeRect(sx, sy, sw, sh);
        }

        sctx.restore();
    }

    sctx.restore();
    fwStaticDirty = false;
}

function fwDrawDoor(ctx, posArr, isFire, isUnlocked, ox, oy, scale, tSec) {
    if (!Array.isArray(posArr) || posArr.length < 2) return;
    const dx = ox + (posArr[0] - 19) * scale;
    const dy = oy + (posArr[1] - 48) * scale;
    const dw = 38 * scale;
    const dh = 48 * scale;
    const elemCol = isFire ? '#ff6622' : '#29b8ff';
    const elemDark = isFire ? '#8c3511' : '#14628c';

    // Gestufter Steinbogen
    ctx.fillStyle = '#7a7144';
    ctx.fillRect(dx, dy + 8 * scale, dw, dh - 8 * scale);
    ctx.fillRect(dx + 2 * scale, dy + 4 * scale, dw - 4 * scale, 5 * scale);
    ctx.fillRect(dx + 5 * scale, dy, dw - 10 * scale, 5 * scale);

    ctx.fillStyle = '#9e945c';
    ctx.fillRect(dx + 5 * scale, dy, dw - 10 * scale, 1.5 * scale);
    ctx.fillRect(dx, dy + 8 * scale, 2 * scale, dh - 8 * scale);
    ctx.fillStyle = '#4d4628';
    ctx.fillRect(dx + dw - 2 * scale, dy + 8 * scale, 2 * scale, dh - 8 * scale);

    ctx.strokeStyle = '#1f1c0e';
    ctx.lineWidth = Math.max(1, 1.3 * scale);
    ctx.strokeRect(dx, dy + 8 * scale, dw, dh - 8 * scale);

    // Element-Zierstreifen
    ctx.fillStyle = isUnlocked ? elemCol : elemDark;
    ctx.fillRect(dx + 7 * scale, dy + 5 * scale, dw - 14 * scale, 3 * scale);

    const innerX = dx + 5.5 * scale;
    const innerY = dy + 11 * scale;
    const innerW = dw - 11 * scale;
    const innerH = dh - 11 * scale;

    if (isUnlocked) {
        ctx.fillStyle = isFire ? '#2b0f05' : '#081f38';
        ctx.fillRect(innerX, innerY, innerW, innerH);
        const pulse = 0.75 + 0.25 * Math.sin((tSec || 0) * 4.2);
        ctx.save();
        ctx.globalAlpha = pulse;
        ctx.strokeStyle = elemCol;
        ctx.lineWidth = Math.max(1.2, 1.6 * scale);
        ctx.strokeRect(innerX, innerY, innerW, innerH);
        ctx.restore();

        // Kleines Element-Emblem in Tuer-Mitte
        const ecx = dx + dw * 0.5;
        const ecy = innerY + innerH * 0.5;
        const er = 6.5 * scale;
        ctx.fillStyle = elemCol;
        ctx.beginPath();
        if (isFire) {
            ctx.moveTo(ecx, ecy - er);
            ctx.lineTo(ecx + er * 0.75, ecy + er * 0.35);
            ctx.lineTo(ecx + er * 0.3, ecy + er);
            ctx.lineTo(ecx - er * 0.3, ecy + er);
            ctx.lineTo(ecx - er * 0.75, ecy + er * 0.35);
        } else {
            ctx.moveTo(ecx, ecy - er);
            ctx.lineTo(ecx + er * 0.7, ecy + er * 0.3);
            ctx.lineTo(ecx + er * 0.45, ecy + er * 0.9);
            ctx.lineTo(ecx - er * 0.45, ecy + er * 0.9);
            ctx.lineTo(ecx - er * 0.7, ecy + er * 0.3);
        }
        ctx.closePath();
        ctx.fill();
    } else {
        ctx.fillStyle = '#1a170e';
        ctx.fillRect(innerX, innerY, innerW, innerH);
        const barW = Math.max(1.5, 2 * scale);
        for (let bi = 1; bi <= 3; bi++) {
            const bxBar = innerX + innerW * (bi / 4) - barW * 0.5;
            ctx.fillStyle = '#4f4a38';
            ctx.fillRect(bxBar, innerY, barW, innerH);
            ctx.fillStyle = '#787359';
            ctx.fillRect(bxBar, innerY, Math.max(1, scale), innerH);
        }
        ctx.fillStyle = '#4f4a38';
        ctx.fillRect(innerX, innerY + innerH * 0.38, innerW, barW);

        const lockCx = dx + dw * 0.5;
        const lockCy = innerY + innerH * 0.56;
        const bodyW = 12 * scale;
        const bodyH = 10 * scale;
        const shackleW = 8 * scale;
        const shackleH = 6 * scale;
        ctx.strokeStyle = '#c7ccba';
        ctx.lineWidth = Math.max(1.5, 2 * scale);
        ctx.strokeRect(lockCx - shackleW * 0.5, lockCy - bodyH * 0.5 - shackleH + 1 * scale, shackleW, shackleH);
        ctx.fillStyle = '#f2c73d';
        ctx.fillRect(lockCx - bodyW * 0.5, lockCy - bodyH * 0.5, bodyW, bodyH);
        ctx.strokeStyle = '#14120a';
        ctx.lineWidth = Math.max(1, 1.2 * scale);
        ctx.strokeRect(lockCx - bodyW * 0.5, lockCy - bodyH * 0.5, bodyW, bodyH);
        ctx.fillStyle = '#14161f';
        ctx.fillRect(lockCx - 1.5 * scale, lockCy - 1.5 * scale, 3 * scale, 4 * scale);
    }
}

function fwRenderFrame() {
    const canvas = document.getElementById('fw-canvas');
    if (!canvas) return;

    if (fwCanvasNeedsResize || fwCanvasW === 0 || !fwCtx) {
        const cssW = canvas.clientWidth || 320;
        const cssH = canvas.clientHeight || 192;
        const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
        const targetW = Math.max(1, Math.round(cssW * dpr));
        const targetH = Math.max(1, Math.round(cssH * dpr));
        if (canvas.width !== targetW || canvas.height !== targetH) {
            canvas.width = targetW;
            canvas.height = targetH;
            fwStaticDirty = true;
        }
        fwCanvasW = cssW;
        fwCanvasH = cssH;
        fwCanvasDpr = dpr;
        fwCtx = canvas.getContext('2d', { alpha: false });
        fwCanvasNeedsResize = false;
    }

    const ctx = fwCtx;
    if (!ctx) return;

    const w = fwCanvasW;
    const h = fwCanvasH;
    const dpr = fwCanvasDpr;

    const scale = Math.min(w / FW_WORLD_W, h / FW_WORLD_H);
    const dw = FW_WORLD_W * scale;
    const dh = FW_WORLD_H * scale;
    const ox = (w - dw) * 0.5;
    const oy = (h - dh) * 0.5;

    if (fwStaticDirty || !fwStaticCanvas) {
        fwRebuildStaticCanvas(w, h, dpr, scale, dw, dh, ox, oy);
    }

    ctx.save();
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.imageSmoothingEnabled = false;

    if (fwStaticCanvas) {
        ctx.drawImage(fwStaticCanvas, 0, 0, w, h);
    } else {
        ctx.fillStyle = '#121109';
        ctx.fillRect(0, 0, w, h);
    }

    if (!fwLevelData) {
        ctx.restore();
        return;
    }

    const nowMs = performance.now();
    const tSec = nowMs / 1000.0;
    const dt = fwLastFrameMs > 0 ? Math.min(0.05, Math.max(0.001, (nowMs - fwLastFrameMs) / 1000.0)) : 0.016;
    fwLastFrameMs = nowMs;

    // Flackernde Wandfackel-Flammen & warmes Licht
    const torches = fwLevelData.torches || [];
    for (let i = 0; i < torches.length; i++) {
        const tp = torches[i];
        const tx = ox + tp[0] * scale;
        const ty = oy + tp[1] * scale;
        const flicker = Math.sin(tSec * 6.0 + i * 1.7);
        const gScale = 1.0 + flicker * 0.07;

        ctx.fillStyle = 'rgba(255, 148, 41, 0.065)';
        ctx.beginPath();
        ctx.arc(tx, ty - 6 * scale, 34 * gScale * scale, 0, Math.PI * 2);
        ctx.fill();

        ctx.fillStyle = 'rgba(255, 174, 61, 0.095)';
        ctx.beginPath();
        ctx.arc(tx, ty - 6 * scale, 18 * gScale * scale, 0, Math.PI * 2);
        ctx.fill();

        const flameH = (8 + flicker * 1.5) * scale;
        ctx.fillStyle = 'rgba(255, 123, 28, 0.96)';
        ctx.fillRect(tx - 3 * scale, ty - 3 * scale - flameH, 6 * scale, flameH);
        ctx.fillStyle = 'rgba(255, 230, 102, 0.98)';
        ctx.fillRect(tx - 1.5 * scale, ty - 2.5 * scale - flameH * 0.65, 3 * scale, flameH * 0.65);
    }

    const doors = fwLevelData.doors || {};
    const doorsUnlocked = fwCurrState
        ? (fwCurrState.du !== undefined ? Boolean(fwCurrState.du) : ((fwCurrState.g || []).every(Boolean)))
        : false;
    fwDrawDoor(ctx, doors.fire, true, doorsUnlocked, ox, oy, scale, tSec);
    fwDrawDoor(ctx, doors.water, false, doorsUnlocked, ox, oy, scale, tSec);

    // Gefahrenbecken mit Steineinfassung, 3 Schichten & Partikeln
    const pools = fwLevelData.pools || [];
    for (let i = 0; i < pools.length; i++) {
        const pool = pools[i];
        const r = pool.r;
        const px = ox + r[0] * scale;
        const py = oy + r[1] * scale;
        const pw = r[2] * scale;
        const ph = r[3] * scale;
        const isLava = pool.t === 'lava';
        const isWater = pool.t === 'water';

        ctx.fillStyle = isLava ? 'rgba(255, 107, 26, 0.16)' : (isWater ? 'rgba(64, 199, 255, 0.14)' : 'rgba(82, 242, 71, 0.14)');
        ctx.fillRect(px, py - 10 * scale, pw, 10 * scale);

        ctx.fillStyle = '#292513';
        ctx.fillRect(px - 2 * scale, py, 2 * scale, ph + 2 * scale);
        ctx.fillRect(px + pw, py, 2 * scale, ph + 2 * scale);
        ctx.fillRect(px - 2 * scale, py + ph, pw + 4 * scale, 2 * scale);

        ctx.fillStyle = isLava ? '#b51d08' : (isWater ? '#0c54ad' : '#1a7322');
        ctx.fillRect(px, py, pw, ph);
        ctx.fillStyle = isLava ? '#f54e14' : (isWater ? '#2294f2' : '#3ec72e');
        ctx.fillRect(px, py, pw, ph * 0.55);

        const crestCol = isLava ? '#ffd23d' : (isWater ? '#9aeaff' : '#b2ff4d');
        ctx.fillStyle = crestCol;
        const segW = 10 * scale;
        let sx = px;
        let segIdx = 0;
        while (sx < px + pw) {
            const sw = Math.min(segW, px + pw - sx);
            const bob = Math.sin(tSec * 5 + segIdx * 0.9 + i) * 1.4 * scale;
            ctx.fillRect(sx, py + bob, sw, Math.max(2, 2.5 * scale));
            sx += segW;
            segIdx++;
        }

        const bCount = Math.max(2, Math.min(4, Math.floor(r[2] / 50)));
        for (let bi = 0; bi < bCount; bi++) {
            const frac = (bi + 0.5) / bCount;
            const bxB = px + pw * frac + Math.sin(tSec * 2.5 + bi * 2.1) * 4 * scale;
            const phase = ((tSec * 0.9 + bi * 0.37 + i * 0.19) % 1 + 1) % 1;
            const byB = py - (2 + phase * 9) * scale;
            ctx.save();
            ctx.globalAlpha = (1 - phase) * 0.9;
            ctx.fillStyle = crestCol;
            ctx.fillRect(bxB, byB, Math.max(1.5, 2 * scale), Math.max(1.5, 2 * scale));
            ctx.restore();
        }
    }

    // Dynamische Objekte aus Snapshot (mit fluessigem Exponential-Smoothing)
    if (fwCurrState) {
        const km = 1 - Math.exp(-24 * dt);
        const moversMeta = fwLevelData.movers_meta || [];
        const moversPos = fwCurrState.m || [];
        for (let i = 0; i < moversMeta.length && i < moversPos.length; i++) {
            const meta = moversMeta[i];
            const cm = moversPos[i];
            let vm = fwVisualMovers[i];
            if (!vm || Math.hypot(cm[0] - vm.x, cm[1] - vm.y) > 80) {
                vm = { x: cm[0], y: cm[1] };
                fwVisualMovers[i] = vm;
            } else {
                vm.x += (cm[0] - vm.x) * km;
                vm.y += (cm[1] - vm.y) * km;
            }
            const mx = ox + vm.x * scale;
            const my = oy + vm.y * scale;
            const mw = meta.w * scale;
            const mh = meta.h * scale;
            const col = FW_CHANNEL_COLORS[meta.ch] || '#ffd13d';
            ctx.fillStyle = '#474128';
            ctx.fillRect(mx, my, mw, mh);
            ctx.strokeStyle = '#1c190c';
            ctx.lineWidth = Math.max(1, 1.5 * scale);
            ctx.strokeRect(mx, my, mw, mh);

            ctx.fillStyle = col;
            if (mw >= mh) {
                const insetH = Math.max(3 * scale, mh - 8 * scale);
                ctx.fillRect(mx + 6 * scale, my + (mh - insetH) * 0.5, Math.max(3 * scale, mw - 12 * scale), insetH);
            } else {
                const insetW = Math.max(3 * scale, mw - 8 * scale);
                ctx.fillRect(mx + (mw - insetW) * 0.5, my + 6 * scale, insetW, Math.max(3 * scale, mh - 12 * scale));
            }

            ctx.fillStyle = '#9e8e54';
            const rSz = Math.max(1.5, 2 * scale);
            ctx.fillRect(mx + 2 * scale, my + 2 * scale, rSz, rSz);
            ctx.fillRect(mx + mw - 4 * scale, my + 2 * scale, rSz, rSz);
            ctx.fillRect(mx + 2 * scale, my + mh - 4 * scale, rSz, rSz);
            ctx.fillRect(mx + mw - 4 * scale, my + mh - 4 * scale, rSz, rSz);
        }

        // Bodenplatten mit Steinsockel
        const btnsMeta = fwLevelData.buttons_meta || [];
        const btnsState = fwCurrState.b || [];
        for (let i = 0; i < btnsMeta.length; i++) {
            const bm = btnsMeta[i];
            const down = Boolean(btnsState[i]);
            const pedX = ox + (bm.x - 18) * scale;
            const pedY = oy + (bm.y - 3.5) * scale;
            ctx.fillStyle = '#4d462a';
            ctx.fillRect(pedX, pedY, 36 * scale, 3.5 * scale);
            ctx.strokeStyle = '#1c190c';
            ctx.lineWidth = Math.max(1, 1.2 * scale);
            ctx.strokeRect(pedX, pedY, 36 * scale, 3.5 * scale);

            const padH = (down ? 3 : 6.5) * scale;
            const padX = ox + (bm.x - 15) * scale;
            const padY = oy + (bm.y - 3) * scale - padH;
            ctx.fillStyle = FW_CHANNEL_COLORS[bm.ch] || '#ffd13d';
            ctx.fillRect(padX, padY, 30 * scale, padH);
            ctx.strokeStyle = '#14120a';
            ctx.strokeRect(padX, padY, 30 * scale, padH);
        }

        // Hebel (Tempel-Sockel + gekippter Hebelarm + Griffglanz)
        const leversMeta = fwLevelData.levers_meta || [];
        const leversState = fwCurrState.l || [];
        for (let i = 0; i < leversMeta.length; i++) {
            const lm = leversMeta[i];
            const on = Boolean(leversState[i]);
            const bx = ox + lm.x * scale;
            const by = oy + lm.y * scale;
            const col = FW_CHANNEL_COLORS[lm.ch] || '#ffe033';
            ctx.fillStyle = '#544c2e';
            ctx.fillRect(bx - 11 * scale, by - 5 * scale, 22 * scale, 5 * scale);
            ctx.strokeStyle = '#1c190c';
            ctx.lineWidth = Math.max(1, 1.4 * scale);
            ctx.strokeRect(bx - 11 * scale, by - 5 * scale, 22 * scale, 5 * scale);
            ctx.fillStyle = '#ad9e5c';
            ctx.fillRect(bx - scale, by - 3.5 * scale, 2 * scale, 2 * scale);

            const baseX = bx + (on ? -2 : 2) * scale;
            const baseY = by - 4 * scale;
            const tipX = bx + (on ? 16 : -16) * scale;
            const tipY = by - 20 * scale;

            ctx.lineCap = 'round';
            ctx.strokeStyle = '#1c190c';
            ctx.lineWidth = Math.max(4.5, 6 * scale);
            ctx.beginPath();
            ctx.moveTo(baseX, baseY);
            ctx.lineTo(tipX, tipY);
            ctx.stroke();

            ctx.strokeStyle = col;
            ctx.lineWidth = Math.max(3, 4 * scale);
            ctx.beginPath();
            ctx.moveTo(baseX, baseY);
            ctx.lineTo(tipX, tipY);
            ctx.stroke();
            ctx.lineCap = 'butt';

            ctx.fillStyle = col;
            ctx.beginPath();
            ctx.arc(tipX, tipY, Math.max(3, 4.5 * scale), 0, Math.PI * 2);
            ctx.fill();
            ctx.fillStyle = 'rgba(255, 255, 255, 0.85)';
            ctx.beginPath();
            ctx.arc(tipX - 1.2 * scale, tipY - 1.2 * scale, Math.max(1, 1.3 * scale), 0, Math.PI * 2);
            ctx.fill();
        }

        // Holzkisten mit Planken, Kreuzstrebe & Eisenbeschlaegen
        const crates = fwCurrState.c || [];
        for (let i = 0; i < crates.length; i++) {
            const cc = crates[i];
            let vc = fwVisualCrates[i];
            if (!vc || Math.hypot(cc[0] - vc.x, cc[1] - vc.y) > 80) {
                vc = { x: cc[0], y: cc[1] };
                fwVisualCrates[i] = vc;
            } else {
                vc.x += (cc[0] - vc.x) * km;
                vc.y += (cc[1] - vc.y) * km;
            }
            const cx = ox + vc.x * scale;
            const cy = oy + vc.y * scale;
            const cw = cc[2] * scale;
            const ch = cc[3] * scale;
            ctx.fillStyle = '#8f5e2c';
            ctx.fillRect(cx, cy, cw, ch);
            ctx.fillStyle = '#b0793e';
            ctx.fillRect(cx, cy, cw, 3 * scale);
            ctx.fillStyle = '#5c3917';
            ctx.fillRect(cx, cy + ch - 3 * scale, cw, 3 * scale);
            ctx.strokeStyle = '#6b421c';
            ctx.lineWidth = Math.max(1.2, 2.2 * scale);
            ctx.beginPath();
            ctx.moveTo(cx + 3 * scale, cy + 3 * scale);
            ctx.lineTo(cx + cw - 3 * scale, cy + ch - 3 * scale);
            ctx.moveTo(cx + cw - 3 * scale, cy + 3 * scale);
            ctx.lineTo(cx + 3 * scale, cy + ch - 3 * scale);
            ctx.stroke();

            const corners = [[0, 0], [cw - 5 * scale, 0], [0, ch - 5 * scale], [cw - 5 * scale, ch - 5 * scale]];
            for (let ci = 0; ci < corners.length; ci++) {
                ctx.fillStyle = '#332e22';
                ctx.fillRect(cx + corners[ci][0], cy + corners[ci][1], 5 * scale, 5 * scale);
                ctx.fillStyle = '#bfa861';
                ctx.fillRect(cx + corners[ci][0] + 1.5 * scale, cy + corners[ci][1] + 1.5 * scale, 2 * scale, 2 * scale);
            }
            ctx.strokeStyle = '#241608';
            ctx.lineWidth = Math.max(1.3, 1.8 * scale);
            ctx.strokeRect(cx, cy, cw, ch);
        }

        // Facettierte funkelnde Kristalle
        const gemsMeta = fwLevelData.gems_meta || [];
        const gemsCol = fwCurrState.g || [];
        for (let i = 0; i < gemsMeta.length; i++) {
            if (gemsCol[i]) continue;
            const gm = gemsMeta[i];
            const isFireGem = gm.el === 'fire';
            const gBody = isFireGem ? '#ff4022' : '#2ec4ff';
            const gHi = isFireGem ? '#ffb888' : '#c2f6ff';
            const gSh = isFireGem ? '#a61708' : '#0c6db8';
            const gx = ox + gm.x * scale;
            const gy = oy + gm.y * scale + Math.sin(tSec * 4 + i) * 2.5 * scale;
            const r = 7.8 * scale;

            ctx.save();
            ctx.globalAlpha = 0.22;
            ctx.fillStyle = gBody;
            ctx.beginPath();
            ctx.arc(gx, gy, 10.5 * scale, 0, Math.PI * 2);
            ctx.fill();
            ctx.restore();

            ctx.fillStyle = '#17140a';
            ctx.beginPath();
            ctx.moveTo(gx, gy - r - 1.3 * scale);
            ctx.lineTo(gx + r * 0.82 + 1.3 * scale, gy);
            ctx.lineTo(gx, gy + r + 1.3 * scale);
            ctx.lineTo(gx - r * 0.82 - 1.3 * scale, gy);
            ctx.closePath();
            ctx.fill();

            ctx.fillStyle = gHi;
            ctx.beginPath();
            ctx.moveTo(gx, gy - r);
            ctx.lineTo(gx, gy);
            ctx.lineTo(gx - r * 0.82, gy);
            ctx.closePath();
            ctx.fill();

            ctx.fillStyle = gBody;
            ctx.beginPath();
            ctx.moveTo(gx, gy - r);
            ctx.lineTo(gx + r * 0.82, gy);
            ctx.lineTo(gx, gy);
            ctx.closePath();
            ctx.fill();
            ctx.beginPath();
            ctx.moveTo(gx - r * 0.82, gy);
            ctx.lineTo(gx, gy);
            ctx.lineTo(gx, gy + r);
            ctx.closePath();
            ctx.fill();

            ctx.fillStyle = gSh;
            ctx.beginPath();
            ctx.moveTo(gx + r * 0.82, gy);
            ctx.lineTo(gx, gy + r);
            ctx.lineTo(gx, gy);
            ctx.closePath();
            ctx.fill();

            const glintA = 0.55 + 0.45 * Math.sin(tSec * 6.5 + i * 1.9);
            ctx.fillStyle = 'rgba(255, 255, 255, ' + glintA.toFixed(2) + ')';
            ctx.fillRect(gx - 2.5 * scale, gy - 4 * scale, 2 * scale, 2 * scale);
        }

        // Spieler mit eigenen Pixel-Charakteren + Pixel-Art-Stroke
        const players = fwCurrState.p || [];
        const rawLead = Math.max(0, (nowMs - fwCurrAtMs) / 1000.0);
        const leadSec = Math.min(0.09, rawLead <= 0.045 ? rawLead : 0.045 + (rawLead - 0.045) * 0.45);
        const kp = 1 - Math.exp(-26 * dt);
        for (let i = 0; i < players.length; i++) {
            const cp = players[i];
            const rawTargetX = cp.x + (Number(cp.vx || 0) * leadSec);
            const targetX = Math.max(16, Math.min(FW_WORLD_W - 16 - FW_PLAYER_W, rawTargetX));
            const targetY = cp.y + (Number(cp.vy || 0) * leadSec);
            let vp = fwVisualPlayers[i];
            if (!vp || Math.hypot(targetX - vp.x, targetY - vp.y) > 80) {
                vp = { x: cp.x, y: cp.y };
                fwVisualPlayers[i] = vp;
            } else {
                vp.x += (targetX - vp.x) * kp;
                vp.y += (targetY - vp.y) * kp;
            }

            const px = ox + vp.x * scale;
            const py = oy + vp.y * scale;
            const pw = FW_PLAYER_W * scale;
            const ph = FW_PLAYER_H * scale;
            const isFire = cp.r === 'fire';
            const auraCol = isFire ? '#ff7329' : '#38c7ff';
            const spriteSz = ph * 1.18;
            const centerX = px + pw * 0.5;
            const dstY = py + ph - spriteSz;
            const spriteCy = dstY + spriteSz * 0.5;
            const isSoloActive = !fwIsSolo || i === Number(fwCurrState.solo_idx || 0);
            const img = fwResolveAnimFrame(cp.c, cp.st || 'i', tSec);

            if (!cp.a) {
                ctx.fillStyle = 'rgba(255, 65, 50, 0.55)';
                ctx.fillRect(px, py, pw, ph);
                continue;
            }

            if (img && img.complete && img.naturalWidth > 0) {
                const outlineCanvas = fwGetOutlineCanvas(img, cp.r);
                ctx.save();
                ctx.translate(centerX, spriteCy);
                if (cp.f < 0) ctx.scale(-1, 1);
                if (outlineCanvas) {
                    const outW = spriteSz * (outlineCanvas.width / img.naturalWidth);
                    const outH = spriteSz * (outlineCanvas.height / img.naturalHeight);
                    ctx.globalAlpha = isSoloActive ? 1.0 : 0.42;
                    ctx.drawImage(outlineCanvas, -outW * 0.5, -outH * 0.5, outW, outH);
                }
                ctx.globalAlpha = isSoloActive ? 1.0 : 0.82;
                ctx.drawImage(img, -spriteSz * 0.5, -spriteSz * 0.5, spriteSz, spriteSz);
                ctx.restore();
            } else {
                ctx.fillStyle = auraCol;
                ctx.fillRect(px, py, pw, ph);
            }
        }
    }

    ctx.restore();
}

function setupFeuerWasserControls() {
    const dpadZone = document.getElementById('fw-dpad-zone');
    const btnLeft = document.getElementById('btn-fw-left');
    const btnRight = document.getElementById('btn-fw-right');
    const btnJump = document.getElementById('btn-fw-jump');
    const btnReset = document.getElementById('btn-fw-reset');
    const btnSwap = document.getElementById('btn-fw-swap');

    const fwScreenEl = document.getElementById('feuer-wasser-screen');
    if (fwScreenEl) {
        fwScreenEl.addEventListener('pointerdown', () => {
            fwUnlockAudio();
        });
    }

    if (btnReset) {
        btnReset.addEventListener('pointerdown', () => {
            fwUnlockAudio();
        });
        btnReset.addEventListener('click', () => {
            fwUnlockAudio();
            if (!fwEnabled) return;
            sendMessage({ type: 'fw_reset' });
        });
    }

    if (btnSwap) {
        btnSwap.addEventListener('pointerdown', () => {
            fwUnlockAudio();
        });
        btnSwap.addEventListener('click', () => {
            fwUnlockAudio();
            if (!fwEnabled || !fwIsSolo) return;
            sendMessage({ type: 'fw_swap' });
        });
    }

    const syncDirection = (nextDir, forceSend = false) => {
        if (!forceSend && fwInputState.dir === nextDir) return;
        fwInputState.dir = nextDir;
        if (btnLeft) btnLeft.classList.toggle('active', nextDir < 0);
        if (btnRight) btnRight.classList.toggle('active', nextDir > 0);
        fwSendInput();
    };

    const syncJump = (nextJump) => {
        if (fwInputState.jump === nextJump) return;
        fwInputState.jump = nextJump;
        if (btnJump) btnJump.classList.toggle('active', nextJump);
        fwSendInput();
    };

    if (dpadZone) {
        const evalXToDir = (clientX) => {
            const rect = fwDpadRect || dpadZone.getBoundingClientRect();
            const rel = (clientX - rect.left) / Math.max(1, rect.width);
            if (rel < 0.45) return -1;
            if (rel > 0.55) return 1;
            return fwInputState.dir !== 0 ? fwInputState.dir : (rel < 0.5 ? -1 : 1);
        };

        dpadZone.addEventListener('pointerdown', (e) => {
            if (e.cancelable) e.preventDefault();
            fwUnlockAudio();
            if (fwDirPointerId === null) {
                fwDirPointerId = e.pointerId;
                fwDpadRect = dpadZone.getBoundingClientRect();
                try { dpadZone.setPointerCapture(e.pointerId); } catch (_) { }
                syncDirection(evalXToDir(e.clientX));
            }
        });

        dpadZone.addEventListener('pointermove', (e) => {
            if (e.pointerId !== fwDirPointerId) return;
            if (e.cancelable) e.preventDefault();
            syncDirection(evalXToDir(e.clientX));
        });

        const endDirPointer = (e) => {
            if (e.pointerId !== fwDirPointerId) return;
            fwDirPointerId = null;
            fwDpadRect = null;
            syncDirection(0);
        };
        dpadZone.addEventListener('pointerup', endDirPointer);
        dpadZone.addEventListener('pointercancel', endDirPointer);
        dpadZone.addEventListener('lostpointercapture', endDirPointer);
    }

    if (btnJump) {
        btnJump.addEventListener('pointerdown', (e) => {
            if (e.cancelable) e.preventDefault();
            fwUnlockAudio();
            if (fwJumpPointerId === null) {
                fwJumpPointerId = e.pointerId;
                try { btnJump.setPointerCapture(e.pointerId); } catch (_) { }
                syncJump(true);
            }
        });

        const endJumpPointer = (e) => {
            if (e.pointerId !== fwJumpPointerId) return;
            fwJumpPointerId = null;
            syncJump(false);
        };
        btnJump.addEventListener('pointerup', endJumpPointer);
        btnJump.addEventListener('pointercancel', endJumpPointer);
        btnJump.addEventListener('lostpointercapture', endJumpPointer);
    }

    window.addEventListener('resize', () => {
        fwCanvasNeedsResize = true;
        fwStaticDirty = true;
        fwDpadRect = null;
    });
    window.addEventListener('orientationchange', () => {
        fwCanvasNeedsResize = true;
        fwStaticDirty = true;
        fwDpadRect = null;
    });
    window.addEventListener('blur', fwReleaseAllInputs);
    document.addEventListener('visibilitychange', () => {
        if (document.hidden) fwReleaseAllInputs();
    });

    const applyKeyInput = () => {
        if (!screens.feuerWasser || !screens.feuerWasser.classList.contains('active')) return;
        const nextDir = (fwKeyState.left ? -1 : 0) + (fwKeyState.right ? 1 : 0);
        if (nextDir !== fwInputState.dir) syncDirection(nextDir);
        if (fwKeyState.jump !== fwInputState.jump) syncJump(fwKeyState.jump);
    };

    window.addEventListener('keydown', (e) => {
        if (!screens.feuerWasser || !screens.feuerWasser.classList.contains('active')) return;
        if (e.key === 'ArrowLeft' || e.key === 'a' || e.key === 'A') fwKeyState.left = true;
        else if (e.key === 'ArrowRight' || e.key === 'd' || e.key === 'D') fwKeyState.right = true;
        else if (e.key === 'ArrowUp' || e.key === 'w' || e.key === 'W' || e.key === ' ') fwKeyState.jump = true;
        else return;
        applyKeyInput();
    });

    window.addEventListener('keyup', (e) => {
        if (!screens.feuerWasser || !screens.feuerWasser.classList.contains('active')) return;
        if (e.key === 'ArrowLeft' || e.key === 'a' || e.key === 'A') fwKeyState.left = false;
        else if (e.key === 'ArrowRight' || e.key === 'd' || e.key === 'D') fwKeyState.right = false;
        else if (e.key === 'ArrowUp' || e.key === 'w' || e.key === 'W' || e.key === ' ') fwKeyState.jump = false;
        else return;
        applyKeyInput();
    });
}

setupFeuerWasserControls();

// =========================================================================
// FRAGE KÜRZEN CONTROLLER (WÖRTER STREICHEN & ANTWORTEN)
// =========================================================================
let fkWords = [];
let fkCutSet = new Set();
let fkMaxCut = 0;
let fkSubmitted = false;
let fkDraftTimer = null;
let fkPhaseToken = '';
let fkLocked = false;
let fkActiveMode = '';

function fkSetHeader(msg, roleText) {
    const tagEl = document.getElementById('fk-tag');
    const roundEl = document.getElementById('fk-round-sub');
    const roleEl = document.getElementById('fk-role-sub');
    const r = Number(msg.round || 1);
    const total = Number(msg.total_rounds || 6);
    if (tagEl) tagEl.textContent = msg.is_deathmatch ? 'DEATHMATCH' : 'FRAGE KÜRZEN';
    if (roundEl) roundEl.textContent = msg.is_deathmatch ? `Deathmatch Runde ${r}` : `Runde ${r} / ${total}`;
    if (roleEl) roleEl.textContent = roleText;
}

function fkShowLockedCountdown(countText, roleBanner) {
    const cdView = document.getElementById('fk-countdown-view');
    const cdNum = document.getElementById('fk-countdown-num');
    const cdRole = document.getElementById('fk-countdown-role');
    const cutView = document.getElementById('fk-cut-view');
    const ansView = document.getElementById('fk-answer-view');
    const subView = document.getElementById('fk-submitted-view');
    if (cutView) cutView.style.display = 'none';
    if (ansView) ansView.style.display = 'none';
    if (subView) subView.style.display = 'none';
    if (cdRole && roleBanner) cdRole.textContent = roleBanner;
    if (cdNum) cdNum.textContent = String(countText || '3');
    if (cdView) cdView.style.display = 'flex';
}

function fkUnlockActiveView() {
    fkLocked = false;
    if (fkSubmitted) return;
    const cdView = document.getElementById('fk-countdown-view');
    const cutView = document.getElementById('fk-cut-view');
    const ansView = document.getElementById('fk-answer-view');
    const subView = document.getElementById('fk-submitted-view');
    if (cdView) cdView.style.display = 'none';
    if (subView) subView.style.display = 'none';
    if (cutView) cutView.style.display = fkActiveMode === 'cut' ? 'flex' : 'none';
    if (ansView) ansView.style.display = fkActiveMode === 'answer' ? 'flex' : 'none';
    if (fkActiveMode === 'answer') {
        const inputEl = document.getElementById('fk-answer-input');
        if (inputEl) {
            try { inputEl.focus(); } catch (e) { }
        }
    }
}

function handleFrageKuerzenCountdown(msg) {
    if (!screens.frageKuerzen || !screens.frageKuerzen.classList.contains('active')) return;
    if (msg.phase_token && fkPhaseToken && msg.phase_token !== fkPhaseToken) return;
    if (msg.unlocked) {
        fkUnlockActiveView();
    } else if (fkLocked) {
        const cdNum = document.getElementById('fk-countdown-num');
        if (cdNum) cdNum.textContent = String(msg.text || '3');
    }
}

function fkRenderCutWords() {
    const grid = document.getElementById('fk-word-grid');
    const counter = document.getElementById('fk-cut-counter');
    const hint = document.getElementById('fk-cut-hint');
    if (!grid) return;

    grid.innerHTML = '';
    for (let i = 0; i < fkWords.length; i++) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'fk-word-chip' + (fkCutSet.has(i) ? ' cut' : '');
        btn.textContent = fkWords[i];
        btn.addEventListener('click', () => {
            if (fkLocked || fkSubmitted) return;
            if (fkCutSet.has(i)) {
                fkCutSet.delete(i);
                if (hint) {
                    hint.textContent = 'Mindestens 1 Wort muss stehen bleiben.';
                    hint.classList.remove('warn');
                }
            } else {
                if (fkCutSet.size >= fkMaxCut) {
                    if (hint) {
                        hint.textContent = 'Mindestens 1 Wort muss für dein Team bleiben!';
                        hint.classList.add('warn');
                    }
                    return;
                }
                fkCutSet.add(i);
                if (hint) {
                    hint.textContent = 'Mindestens 1 Wort muss stehen bleiben.';
                    hint.classList.remove('warn');
                }
            }
            fkRenderCutWords();
            sendMessage({
                type: 'fk_cut_draft',
                cut_indices: Array.from(fkCutSet).sort((a, b) => a - b)
            });
        });
        grid.appendChild(btn);
    }

    const n = fkCutSet.size;
    if (counter) {
        const wordLabel = n === 1 ? 'Wort' : 'Wörter';
        const ptLabel = n === 1 ? 'Punkt' : 'Punkte';
        counter.textContent = `Gestrichen: ${n} ${wordLabel} (+${n} ${ptLabel})`;
    }
}

function setupFrageKuerzenCut(msg) {
    const token = String(msg.phase_token || '');
    const isSamePhase = (token !== '' && token === fkPhaseToken && fkActiveMode === 'cut');

    if (isSamePhase) {
        if (!msg.locked) {
            fkUnlockActiveView();
        }
        return;
    }

    fkPhaseToken = token;
    fkActiveMode = 'cut';
    fkWords = Array.isArray(msg.words) ? msg.words : [];
    fkCutSet = new Set();
    fkMaxCut = Number(msg.max_cut !== undefined ? msg.max_cut : Math.max(0, fkWords.length - 1));
    fkSubmitted = false;
    fkLocked = Boolean(msg.locked);

    const partner = msg.partner_name || 'dein Team';
    fkSetHeader(msg, `Für ${partner}: Streiche überflüssige Wörter!`);

    const hint = document.getElementById('fk-cut-hint');
    const btnCut = document.getElementById('btn-fk-submit-cut');
    if (hint) {
        hint.textContent = 'Mindestens 1 Wort muss stehen bleiben.';
        hint.classList.remove('warn');
    }
    if (btnCut) btnCut.disabled = false;

    fkRenderCutWords();
    if (fkLocked) {
        fkShowLockedCountdown(msg.countdown_text || '3', 'PHASE 1: WÖRTER STREICHEN');
    } else {
        fkUnlockActiveView();
    }
    showScreen('frageKuerzen');
}

function setupFrageKuerzenAnswer(msg) {
    const token = String(msg.phase_token || '');
    const isSamePhase = (token !== '' && token === fkPhaseToken && fkActiveMode === 'answer');

    if (isSamePhase) {
        if (!msg.locked) {
            fkUnlockActiveView();
        }
        return;
    }

    fkPhaseToken = token;
    fkActiveMode = 'answer';
    fkSubmitted = false;
    fkLocked = Boolean(msg.locked);

    const cutter = msg.cutter_name || 'dein Partner';
    const cutCount = Number(msg.cut_count || 0);
    fkSetHeader(msg, `Beantworte die gekürzte Frage!`);

    const metaEl = document.getElementById('fk-answer-meta');
    const shortEl = document.getElementById('fk-shortened-text');
    const inputEl = document.getElementById('fk-answer-input');
    const btnAns = document.getElementById('btn-fk-submit-answer');

    if (metaEl) {
        const wLabel = cutCount === 1 ? 'Wort' : 'Wörter';
        metaEl.textContent = `Gekürzt von ${cutter} (${cutCount} ${wLabel} gestrichen)`;
    }
    if (shortEl) shortEl.textContent = msg.shortened_question || '...';
    if (inputEl) inputEl.value = '';
    if (btnAns) btnAns.disabled = false;

    if (fkLocked) {
        fkShowLockedCountdown(msg.countdown_text || '3', 'PHASE 2: FRAGE BEANTWORTEN');
    } else {
        fkUnlockActiveView();
    }
    showScreen('frageKuerzen');
}

function fkShowSubmitted(detailText) {
    const cdView = document.getElementById('fk-countdown-view');
    const cutView = document.getElementById('fk-cut-view');
    const ansView = document.getElementById('fk-answer-view');
    const subView = document.getElementById('fk-submitted-view');
    const subText = document.getElementById('fk-submitted-text');
    if (cdView) cdView.style.display = 'none';
    if (cutView) cutView.style.display = 'none';
    if (ansView) ansView.style.display = 'none';
    if (subView) subView.style.display = 'flex';
    if (subText) subText.textContent = detailText;
}

function setupFrageKuerzenControls() {
    const btnCut = document.getElementById('btn-fk-submit-cut');
    const btnAns = document.getElementById('btn-fk-submit-answer');
    const inputEl = document.getElementById('fk-answer-input');

    const submitCut = () => {
        if (fkLocked || fkSubmitted) return;
        fkSubmitted = true;
        if (btnCut) btnCut.disabled = true;
        const indices = Array.from(fkCutSet).sort((a, b) => a - b);
        sendMessage({
            type: 'fk_cut_submit',
            cut_indices: indices
        });
        fkShowSubmitted(`${indices.length} Wörter gestrichen! Warte auf die anderen Teams...`);
    };

    const submitAnswer = () => {
        if (fkLocked || fkSubmitted) return;
        fkSubmitted = true;
        if (btnAns) btnAns.disabled = true;
        const val = inputEl ? inputEl.value.trim() : '';
        sendMessage({
            type: 'fk_answer_submit',
            answer: val
        });
        fkShowSubmitted('Antwort eingereicht! Warte auf die Auflösung...');
    };

    if (btnCut) btnCut.addEventListener('click', submitCut);
    if (btnAns) btnAns.addEventListener('click', submitAnswer);

    if (inputEl) {
        inputEl.addEventListener('input', () => {
            if (fkLocked || fkSubmitted) return;
            if (fkDraftTimer !== null) clearTimeout(fkDraftTimer);
            fkDraftTimer = setTimeout(() => {
                fkDraftTimer = null;
                sendMessage({
                    type: 'fk_answer_draft',
                    answer: inputEl.value
                });
            }, 75);
        });
        inputEl.addEventListener('keydown', (e) => {
            if (e.key === 'Enter') {
                e.preventDefault();
                submitAnswer();
            }
        });
    }
}

setupFrageKuerzenControls();

// =========================================================
// SMALL BLIND AND BIG BRAIN
// =========================================================
let sbbbRound = 0;
let sbbbPhase = '';
let sbbbRaiseAdd = 1;
let sbbbMaxRaiseAdd = 1;
let sbbbToCall = 0;
let sbbbStreetBet = 0;
let sbbbActionLocked = false;

function sbbbUpdateRaiseUi() {
    const valEl = document.getElementById('sbbb-raise-val');
    const btnMinus = document.getElementById('btn-sbbb-raise-minus');
    const btnPlus = document.getElementById('btn-sbbb-raise-plus');
    const btnRaise = document.getElementById('btn-sbbb-raise');

    sbbbRaiseAdd = Math.max(1, Math.min(sbbbMaxRaiseAdd, sbbbRaiseAdd));
    if (valEl) valEl.textContent = String(sbbbRaiseAdd);
    if (btnMinus) btnMinus.disabled = sbbbActionLocked || (sbbbRaiseAdd <= 1);
    if (btnPlus) btnPlus.disabled = sbbbActionLocked || (sbbbRaiseAdd >= sbbbMaxRaiseAdd);
    if (btnRaise) {
        const totalStreet = sbbbStreetBet + sbbbToCall + sbbbRaiseAdd;
        if (sbbbRaiseAdd >= sbbbMaxRaiseAdd) {
            btnRaise.textContent = `ALL-IN! (+${sbbbRaiseAdd} | Gesamt ${totalStreet})`;
        } else {
            btnRaise.textContent = `ERHÖHEN (+${sbbbRaiseAdd} | auf ${totalStreet})`;
        }
    }
}

function setupSmallBlindScreen(msg) {
    const newRound = Number(msg.round || 0);
    const newPhase = String(msg.phase || 'waiting');
    const sameEstimateTurn = (newRound === sbbbRound && newPhase === 'estimate' && sbbbPhase === 'estimate');

    sbbbRound = newRound;
    sbbbPhase = newPhase;
    sbbbActionLocked = false;

    const roundBadge = document.getElementById('sbbb-round-badge');
    const chipsEl = document.getElementById('sbbb-chips-val');
    const potEl = document.getElementById('sbbb-pot-val');
    const betEl = document.getElementById('sbbb-bet-val');
    if (roundBadge) roundBadge.textContent = msg.round_label || `Frage ${newRound} / 7`;
    if (chipsEl) chipsEl.textContent = String(msg.chips !== undefined ? msg.chips : 10);
    if (potEl) potEl.textContent = String(msg.pot !== undefined ? msg.pot : 0);
    if (betEl) {
        const sb = Number(msg.street_bet || 0);
        const cb = Number(msg.current_bet || 0);
        betEl.textContent = `${sb} / ${cb}`;
    }

    const estBox = document.getElementById('sbbb-my-estimate-box');
    const estVal = document.getElementById('sbbb-my-estimate-val');
    const estBy = document.getElementById('sbbb-my-estimate-by');
    if (estBox) {
        if (msg.has_estimate && msg.my_estimate) {
            estBox.style.display = 'flex';
            if (estVal) estVal.textContent = String(msg.my_estimate);
            if (estBy) estBy.textContent = msg.estimate_by ? `Eingereicht von ${msg.estimate_by}` : '';
        } else {
            estBox.style.display = 'none';
        }
    }

    const hintsBox = document.getElementById('sbbb-hints-box');
    if (hintsBox) {
        const hints = Array.isArray(msg.hints) ? msg.hints : [];
        if (hints.length > 0) {
            hintsBox.innerHTML = '';
            hints.forEach((h) => {
                const raw = String(h);
                const card = document.createElement('div');
                card.className = 'sbbb-hint-card' + (raw.startsWith('Ergebnis:') ? ' sbbb-hint-card--result' : '');
                const sepIdx = raw.indexOf(':');
                if (sepIdx !== -1) {
                    const titleEl = document.createElement('div');
                    titleEl.className = 'sbbb-hint-card-title';
                    titleEl.textContent = raw.slice(0, sepIdx).trim().toUpperCase();
                    const bodyEl = document.createElement('div');
                    bodyEl.className = 'sbbb-hint-card-body';
                    bodyEl.textContent = raw.slice(sepIdx + 1).trim();
                    card.appendChild(titleEl);
                    card.appendChild(bodyEl);
                } else {
                    const bodyEl = document.createElement('div');
                    bodyEl.className = 'sbbb-hint-card-body';
                    bodyEl.textContent = raw;
                    card.appendChild(bodyEl);
                }
                hintsBox.appendChild(card);
            });
            hintsBox.style.display = 'flex';
        } else {
            hintsBox.style.display = 'none';
        }
    }

    const estView = document.getElementById('sbbb-estimate-view');
    const betView = document.getElementById('sbbb-bet-view');
    const waitView = document.getElementById('sbbb-wait-view');
    if (estView) estView.style.display = 'none';
    if (betView) betView.style.display = 'none';
    if (waitView) waitView.style.display = 'none';

    if (newPhase === 'estimate') {
        if (estView) estView.style.display = 'flex';
        const qEl = document.getElementById('sbbb-question-text');
        const unitEl = document.getElementById('sbbb-unit-label');
        const inputEl = document.getElementById('sbbb-estimate-input');
        const btnSubmit = document.getElementById('btn-sbbb-submit-estimate');
        if (qEl) qEl.textContent = msg.question || 'Schätzfrage';
        if (unitEl) {
            unitEl.textContent = msg.unit ? String(msg.unit) : '';
            unitEl.style.display = msg.unit ? 'inline-block' : 'none';
        }
        if (inputEl && !sameEstimateTurn) {
            inputEl.value = '';
        }
        if (btnSubmit) btnSubmit.disabled = false;
    } else if (newPhase === 'bet') {
        if (betView) betView.style.display = 'flex';
        sbbbToCall = Number(msg.to_call || 0);
        sbbbStreetBet = Number(msg.street_bet || 0);
        sbbbMaxRaiseAdd = Math.max(1, Number(msg.max_raise_add || 1));
        sbbbRaiseAdd = 1;

        const callCost = Number(msg.call_cost !== undefined ? msg.call_cost : sbbbToCall);
        const turnInfo = document.getElementById('sbbb-turn-info');
        const btnCall = document.getElementById('btn-sbbb-call');
        const raiseBox = document.getElementById('sbbb-raise-box');
        const btnRaise = document.getElementById('btn-sbbb-raise');
        const btnFold = document.getElementById('btn-sbbb-fold');

        if (turnInfo) {
            if (sbbbToCall === 0) {
                turnInfo.textContent = 'Kein weiterer Einsatz nötig: Ihr könnt schieben oder erhöhen.';
            } else {
                turnInfo.textContent = `Zum Mitgehen benötigt ihr ${callCost} Chips.`;
            }
        }

        if (btnCall) {
            btnCall.disabled = false;
            if (sbbbToCall === 0) {
                btnCall.textContent = 'SCHIEBEN (CHECK)';
            } else if (callCost >= Number(msg.chips || 0)) {
                btnCall.textContent = `ALL-IN MITGEHEN (${callCost})`;
            } else {
                btnCall.textContent = `MITGEHEN (${callCost} Chips)`;
            }
        }

        if (raiseBox) {
            raiseBox.style.display = msg.can_raise ? 'flex' : 'none';
        }
        if (btnRaise) btnRaise.disabled = false;
        if (btnFold) {
            btnFold.style.display = (sbbbToCall > 0) ? 'block' : 'none';
            btnFold.disabled = false;
        }
        sbbbUpdateRaiseUi();
    } else {
        if (waitView) waitView.style.display = 'flex';
        const waitTitle = document.getElementById('sbbb-wait-title');
        const waitMsg = document.getElementById('sbbb-wait-msg');
        if (waitTitle) waitTitle.textContent = msg.status_title || 'Warten...';
        if (waitMsg) waitMsg.textContent = msg.status_message || 'Bitte schau auf den Hauptbildschirm.';
    }

    showScreen('smallBlind');
}

function setupSmallBlindControls() {
    const inputEl = document.getElementById('sbbb-estimate-input');
    const btnEst = document.getElementById('btn-sbbb-submit-estimate');
    const btnCall = document.getElementById('btn-sbbb-call');
    const btnMinus = document.getElementById('btn-sbbb-raise-minus');
    const btnPlus = document.getElementById('btn-sbbb-raise-plus');
    const btnRaise = document.getElementById('btn-sbbb-raise');
    const btnFold = document.getElementById('btn-sbbb-fold');

    const submitEstimate = () => {
        if (sbbbActionLocked || !inputEl) return;
        const val = inputEl.value.trim();
        if (!val) return;
        const cleaned = val.replace(/\s+/g, '').replace(/\./g, '').replace(',', '.');
        if (isNaN(Number(cleaned))) return;
        sbbbActionLocked = true;
        if (btnEst) btnEst.disabled = true;
        sendMessage({ type: 'sbbb_estimate', value: val });
    };

    const lockBetButtons = () => {
        sbbbActionLocked = true;
        if (btnCall) btnCall.disabled = true;
        if (btnRaise) btnRaise.disabled = true;
        if (btnFold) btnFold.disabled = true;
        if (btnMinus) btnMinus.disabled = true;
        if (btnPlus) btnPlus.disabled = true;
    };

    if (btnEst) btnEst.addEventListener('click', submitEstimate);
    if (inputEl) {
        inputEl.addEventListener('keydown', (e) => {
            if (e.key === 'Enter') {
                e.preventDefault();
                submitEstimate();
            }
        });
    }

    if (btnCall) {
        btnCall.addEventListener('click', () => {
            if (sbbbActionLocked) return;
            lockBetButtons();
            sendMessage({ type: 'sbbb_action', action: 'check_call' });
        });
    }

    if (btnMinus) {
        btnMinus.addEventListener('click', () => {
            if (sbbbActionLocked) return;
            sbbbRaiseAdd = Math.max(1, sbbbRaiseAdd - 1);
            sbbbUpdateRaiseUi();
        });
    }

    if (btnPlus) {
        btnPlus.addEventListener('click', () => {
            if (sbbbActionLocked) return;
            sbbbRaiseAdd = Math.min(sbbbMaxRaiseAdd, sbbbRaiseAdd + 1);
            sbbbUpdateRaiseUi();
        });
    }

    if (btnRaise) {
        btnRaise.addEventListener('click', () => {
            if (sbbbActionLocked) return;
            lockBetButtons();
            sendMessage({ type: 'sbbb_action', action: 'raise', raise_add: sbbbRaiseAdd });
        });
    }

    if (btnFold) {
        btnFold.addEventListener('click', () => {
            if (sbbbActionLocked) return;
            lockBetButtons();
            sendMessage({ type: 'sbbb_action', action: 'fold' });
        });
    }
}

setupSmallBlindControls();

let safariActionLocked = false;
const SAFARI_BALL_BONUS = {
    pokeball: 0,
    superball: 20,
    hyperball: 38,
    meisterball: 100
};

function setupSafariZoneScreen(msg) {
    const canChoose = (msg.phase === 'choosing');
    safariActionLocked = !canChoose;
    const roundBadge = document.getElementById('safari-round-badge');
    const rarBadge = document.getElementById('safari-rarity-badge');
    const ptsBadge = document.getElementById('safari-points-badge');
    const shinyBadge = document.getElementById('safari-shiny-badge');
    const nameEl = document.getElementById('safari-pokemon-name');
    const metaEl = document.getElementById('safari-pokemon-meta');
    const escEl = document.getElementById('safari-escape-notice');
    const encCard = document.querySelector('.safari-encounter-card');

    const baseChance = Number(msg.base_chance || 50);
    const isShiny = Boolean(msg.is_shiny);
    if (roundBadge) roundBadge.textContent = `${Number(msg.team_points || 0)} Pkt | ${Number(msg.caught_count || 0)} Gef.`;
    if (encCard) encCard.style.display = (msg.phase === 'drinking' || msg.phase === 'out_of_balls') ? 'none' : 'flex';
    if (rarBadge) rarBadge.textContent = (msg.pokemon_rarity || 'Gewöhnlich').toUpperCase();
    if (ptsBadge) ptsBadge.textContent = `+${Number(msg.pokemon_points || 1)} Pkt`;
    if (shinyBadge) shinyBadge.style.display = isShiny ? 'inline-flex' : 'none';
    if (nameEl) nameEl.textContent = (isShiny ? 'Shiny ' : '') + (msg.pokemon_name || 'Pokémon');
    if (metaEl) metaEl.textContent = `Basis-Fangchance: ${baseChance} %`;
    if (escEl) escEl.style.display = msg.just_escaped ? 'block' : 'none';

    const balls = msg.balls || {};
    const choiceView = document.getElementById('safari-choice-view');
    const waitView = document.getElementById('safari-wait-view');
    const waitTitle = document.getElementById('safari-wait-title');
    const waitMsg = document.getElementById('safari-wait-msg');

    for (const bk of Object.keys(SAFARI_BALL_BONUS)) {
        const cnt = Number(balls[bk] || 0);
        const cntEl = document.getElementById(`safari-cnt-${bk}`);
        const pctEl = document.getElementById(`safari-pct-${bk}`);
        const btnEl = document.querySelector(`[data-safari-ball="${bk}"]`);
        if (cntEl) cntEl.textContent = `x${cnt}`;
        const pct = (bk === 'meisterball') ? 100 : Math.max(5, Math.min(95, baseChance + SAFARI_BALL_BONUS[bk]));
        if (pctEl) pctEl.textContent = `${pct} %`;
        if (btnEl) btnEl.disabled = (cnt <= 0) || safariActionLocked;
    }

    const skipBtn = document.getElementById('btn-safari-skip');
    if (skipBtn) skipBtn.disabled = safariActionLocked;

    if (canChoose) {
        if (choiceView) choiceView.style.display = 'flex';
        if (waitView) waitView.style.display = 'none';
    } else {
        if (choiceView) choiceView.style.display = 'none';
        if (waitView) waitView.style.display = 'flex';
        if (msg.phase === 'encounter_anim') {
            if (waitTitle) waitTitle.textContent = `Wildes ${msg.pokemon_name || 'Pokémon'}!`;
            if (waitMsg) waitMsg.textContent = 'Es erscheint gerade im hohen Gras...';
        } else if (msg.phase === 'wobbling') {
            if (waitTitle) waitTitle.textContent = `${msg.active_ball_label || 'Ball'} wackelt...`;
            if (waitMsg) waitMsg.textContent = 'Daumen drücken und auf euren Bildschirm schauen!';
        } else if (msg.phase === 'escaped') {
            if (waitTitle) waitTitle.textContent = 'Ausgebrochen!';
            if (waitMsg) waitMsg.textContent = 'Gleich könnt ihr weiterwerfen!';
        } else if (msg.phase === 'drinking') {
            if (waitTitle) waitTitle.textContent = 'Trinkpause!';
            if (waitMsg) waitMsg.textContent = msg.battle_msg || 'Kurze Erfrischung, gleich kommt das nächste Pokémon!';
        } else if (msg.phase === 'out_of_balls') {
            if (waitTitle) waitTitle.textContent = 'Keine Bälle mehr!';
            if (waitMsg) waitMsg.textContent = 'Wartet auf das Ende des 3-Minuten-Timers.';
        } else {
            if (waitTitle) waitTitle.textContent = 'Safari-Zone';
            if (waitMsg) waitMsg.textContent = msg.battle_msg || 'Bitte schau auf den Hauptbildschirm.';
        }
    }

    showScreen('safariZone');
}

function setupSafariZoneControls() {
    const ballButtons = document.querySelectorAll('[data-safari-ball]');
    ballButtons.forEach((btn) => {
        btn.addEventListener('click', () => {
            if (safariActionLocked || btn.disabled) return;
            const action = btn.getAttribute('data-safari-ball');
            if (!action) return;
            safariActionLocked = true;
            ballButtons.forEach((b) => { b.disabled = true; });
            const skipBtn = document.getElementById('btn-safari-skip');
            if (skipBtn) skipBtn.disabled = true;
            sendMessage({ type: 'safari_action', action });
        });
    });

    const skipBtn = document.getElementById('btn-safari-skip');
    if (skipBtn) {
        skipBtn.addEventListener('click', () => {
            if (safariActionLocked || skipBtn.disabled) return;
            safariActionLocked = true;
            ballButtons.forEach((b) => { b.disabled = true; });
            skipBtn.disabled = true;
            sendMessage({ type: 'safari_action', action: 'skip' });
        });
    }
}

setupSafariZoneControls();

let tmState = {
    hand: [],
    mc: 0,
    tempFull: false,
    oxyFull: false,
    oceansFull: false,
    saveCard: null,
    redrawCard: null,
    plannedActions: [],
    pendingHexCard: null,
    fallbackAction: null,
    hexes: [],
    locked: false,
    submitting: false,
    submitRetryTimer: null,
    submitAttempts: 0,
    pendingSubmitActions: null,
    submitNotice: '',
    currentGenKey: '',
    catalogCards: [],
    catalogFilter: 'all'
};

function tmClearSubmitPending() {
    if (tmState.submitRetryTimer) {
        clearTimeout(tmState.submitRetryTimer);
        tmState.submitRetryTimer = null;
    }
    tmState.submitting = false;
    tmState.submitAttempts = 0;
    tmState.pendingSubmitActions = null;
}

function tmAttemptSendPendingActions() {
    if (!tmState.submitting || !Array.isArray(tmState.pendingSubmitActions)) return;
    tmState.submitAttempts += 1;
    const sent = sendMessage({
        type: 'tm_action',
        actions: tmState.pendingSubmitActions
    });
    if (!sent) {
        triggerImmediateResync();
    }
    tmUpdateConfirmButton();
    if (tmState.submitRetryTimer) {
        clearTimeout(tmState.submitRetryTimer);
    }
    tmState.submitRetryTimer = setTimeout(() => {
        tmState.submitRetryTimer = null;
        if (!tmState.submitting) return;
        if (tmState.submitAttempts < 3) {
            if (socket && socket.readyState === WebSocket.OPEN && wsLastRxMs > 0 && (Date.now() - wsLastRxMs > 3000)) {
                try { socket.close(); } catch (e) { }
            }
            tmAttemptSendPendingActions();
        } else {
            tmClearSubmitPending();
            tmState.locked = false;
            tmState.submitNotice = 'Keine Antwort vom PC. Verbindung wird geprüft, bitte erneut einloggen!';
            tmRenderPlanningUI();
            triggerImmediateResync();
        }
    }, 1800);
}

function tmSubmitPlannedActions(actions) {
    tmClearSubmitPending();
    tmState.submitting = true;
    tmState.locked = true;
    tmState.submitAttempts = 0;
    tmState.pendingSubmitActions = actions;
    tmState.submitNotice = '';
    tmAttemptSendPendingActions();
}

const TM_CATALOG_CATS = [
    { key: 'all', label: 'Alle' },
    { key: 'engine', label: 'Engines' },
    { key: 'economy', label: 'Wirtschaft' },
    { key: 'scoring', label: 'Wertung' },
    { key: 'ocean', label: 'Ozeane' },
    { key: 'forest', label: 'Wälder' },
    { key: 'city', label: 'Städte' },
    { key: 'temp', label: 'Temp' }
];

function tmIconHtml(iconName, alt) {
    return `<img class="tm-inline-icon" src="assets/icons/${iconName}.svg?v=${CLIENT_WEB_VERSION}" alt="${alt || ''}">`;
}

function tmCardArtUrl(cardId) {
    const safeId = String(cardId || '').replace(/[^a-z0-9_]/gi, '');
    return safeId ? `assets/cards/${safeId}.jpg?v=${CLIENT_WEB_VERSION}` : '';
}

function tmCardCategoryClass(card) {
    const ck = String((card && (card.kind || card.card_kind)) || 'event').toLowerCase();
    const tag = String((card && (card.tag || card.card_tag)) || '').toUpperCase();
    if (ck === 'engine') return 'tm-cat-engine';
    if (ck === 'ocean') return 'tm-cat-ocean';
    if (ck === 'forest') return 'tm-cat-forest';
    if (ck === 'city') return 'tm-cat-city';
    if (ck === 'special') return 'tm-cat-special';
    if (ck === 'save' || ck === 'redraw') return 'tm-cat-action';
    if (tag === 'WIRTSCHAFT') return 'tm-cat-economy';
    if (tag === 'WERTUNG') return 'tm-cat-scoring';
    if (tag === 'TERRAFORM') return 'tm-cat-temp';
    return 'tm-cat-economy';
}

function tmCardKindIconName(card) {
    const ck = String((card && (card.kind || card.card_kind)) || 'event').toLowerCase();
    if (ck === 'ocean') return 'mars_ocean';
    if (ck === 'forest') return 'mars_forest';
    if (ck === 'city') return 'mars_city';
    if (ck === 'special') return 'mars_special';
    if (ck === 'save' || ck === 'redraw') return 'mars_credits';
    if (ck === 'engine') return 'star';
    if (Number((card && card.temp_delta) || 0) > 0) return 'mars_temp';
    if (Number((card && card.income_delta) || 0) > 0) return 'mars_income';
    return 'star';
}

function tmRenderEffectChipsHtml(card) {
    if (!card) return '';
    const chips = [];
    const oc = Number(card.ocean_delta || 0);
    const tp = Number(card.temp_delta || 0);
    const ox = Number(card.oxy_delta || 0);
    const inc = Number(card.income_delta || 0);
    const vp = Number(card.vp_bonus || 0);
    const gvp = Number(card.gen_vp || 0);
    const ck = String(card.kind || 'event').toLowerCase();
    const trig = String(card.trigger || '');
    const eg = String(card.endgame_bonus || '');

    if (oc > 0) chips.push(`<span class="tm-eff-chip tm-eff-ocean">+${oc} ${tmIconHtml('mars_ocean', 'Ozean')}</span>`);
    if (tp > 0) chips.push(`<span class="tm-eff-chip tm-eff-temp">+${tp}°C ${tmIconHtml('mars_temp', 'Temp')}</span>`);
    if (ck === 'forest') {
        chips.push(`<span class="tm-eff-chip tm-eff-forest">+1 ${tmIconHtml('mars_forest', 'Wald')}</span>`);
        if (ox > 1) chips.push(`<span class="tm-eff-chip tm-eff-oxy">+${ox - 1}% ${tmIconHtml('mars_oxygen', 'O2')}</span>`);
    } else {
        if (ox > 0) chips.push(`<span class="tm-eff-chip tm-eff-oxy">+${ox}% ${tmIconHtml('mars_oxygen', 'O2')}</span>`);
        if (ck === 'city') chips.push(`<span class="tm-eff-chip tm-eff-city">+1 ${tmIconHtml('mars_city', 'Stadt')}</span>`);
        else if (ck === 'special') chips.push(`<span class="tm-eff-chip tm-eff-special">+1 ${tmIconHtml('mars_special', 'Spezialfeld')}</span>`);
    }
    if (inc > 0) chips.push(`<span class="tm-eff-chip tm-eff-income">+${inc} ${tmIconHtml('mars_income', 'Einkommen')}</span>`);
    if (vp > 0) chips.push(`<span class="tm-eff-chip tm-eff-vp">+${vp} ${tmIconHtml('star', 'Pkt')}</span>`);
    if (gvp > 0) chips.push(`<span class="tm-eff-chip tm-eff-vp">+${gvp} ${tmIconHtml('star', 'Pkt')}/Gen</span>`);

    if (trig === 'on_city_vp') chips.push(`<span class="tm-eff-chip tm-eff-city">+1 ${tmIconHtml('star', 'Pkt')}/${tmIconHtml('mars_city', 'Stadt')}</span>`);
    else if (trig === 'on_forest_mc') chips.push(`<span class="tm-eff-chip tm-eff-forest">+2 ${tmIconHtml('mars_credits', 'MC')}/${tmIconHtml('mars_forest', 'Wald')}</span>`);
    else if (trig === 'on_ocean_combo') {
        chips.push(`<span class="tm-eff-chip tm-eff-ocean">+2 ${tmIconHtml('mars_credits', 'MC')}/${tmIconHtml('mars_ocean', 'Ozean')}</span>`);
        chips.push(`<span class="tm-eff-chip tm-eff-vp">+1 ${tmIconHtml('star', 'Pkt')}/${tmIconHtml('mars_ocean', 'Ozean')}</span>`);
    }

    if (eg === 'per_city_2') chips.push(`<span class="tm-eff-chip tm-eff-vp">Ende +2 ${tmIconHtml('star', 'Pkt')}/${tmIconHtml('mars_city', 'Stadt')}</span>`);
    else if (eg === 'per_forest_1') chips.push(`<span class="tm-eff-chip tm-eff-vp">Ende +1 ${tmIconHtml('star', 'Pkt')}/${tmIconHtml('mars_forest', 'Wald')}</span>`);
    else if (eg === 'per_3_income_1') chips.push(`<span class="tm-eff-chip tm-eff-vp">Ende +1 ${tmIconHtml('star', 'Pkt')}/3${tmIconHtml('mars_income', 'Eink')}</span>`);

    if (card.id === 'save') chips.push(`<span class="tm-eff-chip tm-eff-mc">+3 ${tmIconHtml('mars_credits', 'MC')}</span>`);
    else if (card.id === 'redraw') chips.push(`<span class="tm-eff-chip tm-eff-mc">+1 ${tmIconHtml('mars_credits', 'MC')}</span>`);

    return chips.length > 0 ? `<div class="tm-effect-chips">${chips.join('')}</div>` : '';
}

function tmShortCardHint(card) {
    if (!card) return '';
    const ck = String(card.kind || 'event').toLowerCase();
    if (card.trigger) return 'Alle Teams';
    if (ck === 'city') return 'Punktet an Nachbarwäldern';
    if (ck === 'special') return 'Spezialfeld + Feldboni';
    if (ck === 'forest') return 'Landfeld + Feldboni';
    if (ck === 'ocean') return 'Wasserfeld';
    return '';
}

function tmIconizeGainText(str) {
    if (!str) return '';
    return String(str)
        .replace(/\bOzean-Gold\b/g, `${tmIconHtml('mars_ocean', 'Ozean')}${tmIconHtml('mars_credits', 'MC')}`)
        .replace(/\bMC\b/g, tmIconHtml('mars_credits', 'MC'))
        .replace(/\bTW\b/g, tmIconHtml('mars_tr', 'TW'))
        .replace(/\b(?:Einkommen|Eink\.)\b/g, tmIconHtml('mars_income', 'Einkommen'))
        .replace(/\b(?:Langzeit-Pkt|Sofort-Pkt|Bonuspunkt|Bonuspunkte|Pkt)\b/g, tmIconHtml('star', 'Pkt'))
        .replace(/°C(?:\s*Temp)?/g, `°C ${tmIconHtml('mars_temp', 'Temp')}`)
        .replace(/%\s*O2\b/g, `% ${tmIconHtml('mars_oxygen', 'O2')}`)
        .replace(/\bOzeane?\b/g, tmIconHtml('mars_ocean', 'Ozean'))
        .replace(/\bWälder\b|\bWald\b/g, tmIconHtml('mars_forest', 'Wald'))
        .replace(/\bStädte\b|\bStadt\b/g, tmIconHtml('mars_city', 'Stadt'));
}

function tmRenderCatalogModal() {
    const filtersEl = document.getElementById('tm-catalog-filters');
    const listEl = document.getElementById('tm-catalog-list');
    if (!filtersEl || !listEl) return;

    const allCards = Array.isArray(tmState.catalogCards) ? tmState.catalogCards : [];
    const projCards = allCards.filter((c) => c.category !== 'standard');

    filtersEl.innerHTML = '';
    TM_CATALOG_CATS.forEach((cat) => {
        const cnt = cat.key === 'all'
            ? projCards.length
            : projCards.filter((c) => c.category === cat.key).length;
        const fBtn = document.createElement('button');
        fBtn.type = 'button';
        fBtn.className = 'tm-cat-filter-btn' + (tmState.catalogFilter === cat.key ? ' active' : '');
        fBtn.textContent = `${cat.label} (${cnt})`;
        fBtn.addEventListener('click', () => {
            tmState.catalogFilter = cat.key;
            tmRenderCatalogModal();
        });
        filtersEl.appendChild(fBtn);
    });

    const visible = tmState.catalogFilter === 'all'
        ? allCards
        : projCards.filter((c) => c.category === tmState.catalogFilter);

    listEl.innerHTML = '';
    visible.forEach((card) => {
        const div = document.createElement('div');
        div.className = `tm-catalog-card tm-play-card ${tmCardCategoryClass(card)}`;
        const iconName = tmCardKindIconName(card);
        const isStd = (card.id === 'save' || card.id === 'redraw');
        let costVal = `${Number(card.cost || 0)}`;
        if (card.id === 'save') costVal = '+3';
        else if (card.id === 'redraw') costVal = '+1';
        const artUrl = tmCardArtUrl(card.id);
        const chipsHtml = tmRenderEffectChipsHtml(card);
        const descTxt = String(card.desc || '');
        div.innerHTML = `
            <div class="tm-card-head">
                <span class="tm-card-cost${isStd ? ' tm-cost-gain' : ''}">${costVal}${tmIconHtml('mars_credits', 'MC')}</span>
                <span class="tm-card-title">${card.name || ''}</span>
                <span class="tm-card-kind-ico">${tmIconHtml(iconName, '')}</span>
            </div>
            <div class="tm-card-art-wrap">
                ${artUrl ? `<img class="tm-card-art" src="${artUrl}" alt="" loading="lazy">` : ''}
            </div>
            <div class="tm-card-body">
                ${chipsHtml || (card.effects ? `<div class="tm-catalog-effects">${tmIconizeGainText(card.effects)}</div>` : '')}
                ${descTxt ? `<div class="tm-card-desc">${descTxt}</div>` : ''}
            </div>
        `;
        listEl.appendChild(div);
    });
}

function tmOpenCatalogModal() {
    const modal = document.getElementById('tm-catalog-modal');
    if (!modal) return;
    tmRenderCatalogModal();
    modal.style.display = 'flex';
}

function tmCloseCatalogModal() {
    const modal = document.getElementById('tm-catalog-modal');
    if (modal) modal.style.display = 'none';
}

function tmGetPlannedCost() {
    return tmState.plannedActions.reduce((acc, a) => acc + Number((a.card && a.card.cost) || 0), 0);
}

function tmIsHexUsedByPlanned(hexId) {
    return tmState.plannedActions.some((a) => Number(a.hex_id || 0) === hexId);
}

function tmIsAdjacentToPlannedCity(h) {
    for (const a of tmState.plannedActions) {
        if (!a.card || a.card.kind !== 'city' || !a.hex_id) continue;
        const ch = tmState.hexes.find((hx) => hx.id === a.hex_id);
        if (!ch) continue;
        const dq = h.q - ch.q;
        const dr = h.r - ch.r;
        const dist = (Math.abs(dq) + Math.abs(dq + dr) + Math.abs(dr)) / 2;
        if (dist === 1) return true;
    }
    return false;
}

function tmGetValidHexSet(kind) {
    const valid = new Set();
    if (!kind || kind === 'event' || kind === 'engine' || kind === 'save' || kind === 'redraw') return valid;
    if (kind === 'ocean') {
        for (const h of tmState.hexes) {
            if (h.type === 'empty' && h.ocean && !tmIsHexUsedByPlanned(h.id)) valid.add(h.id);
        }
    } else if (kind === 'forest' || kind === 'special') {
        for (const h of tmState.hexes) {
            if (h.type === 'empty' && !h.ocean && !tmIsHexUsedByPlanned(h.id)) valid.add(h.id);
        }
    } else if (kind === 'city') {
        for (const h of tmState.hexes) {
            if (h.type === 'empty' && !h.ocean && !h.adj_city && !tmIsHexUsedByPlanned(h.id) && !tmIsAdjacentToPlannedCity(h)) valid.add(h.id);
        }
    }
    return valid;
}

function tmDescribeHexBonuses(h) {
    if (!h) return '';
    const parts = [];
    const adjOc = Number(h.adj_oceans || 0);
    if (adjOc > 0) parts.push(`+${adjOc * 2} MC Ozean-Gold`);
    if (h.bonus_type === 'mc' && Number(h.bonus_val || 0) > 0) parts.push(`+${h.bonus_val} MC Mineralien`);
    else if (h.bonus_type === 'income' && Number(h.bonus_val || 0) > 0) parts.push(`+${h.bonus_val} Einkommen`);
    else if (h.bonus_type === 'temp' && Number(h.bonus_val || 0) > 0) parts.push(`+${Number(h.bonus_val || 1)} °C Temp (+${h.bonus_val} TW)`);
    else if (h.bonus_type === 'vp' && Number(h.bonus_val || 0) > 0) parts.push(`+${h.bonus_val} Pkt`);
    return parts.join(', ');
}

function tmScrollToMap() {
    requestAnimationFrame(() => {
        const mapWrap = document.getElementById('tm-map-wrap');
        if (!mapWrap || mapWrap.style.display === 'none') return;
        mapWrap.scrollIntoView({ behavior: 'smooth', block: 'center' });
    });
}

function tmRenderHexSvg() {
    const svg = document.getElementById('tm-hex-svg');
    const mapWrap = document.getElementById('tm-map-wrap');
    const mapHint = document.getElementById('tm-map-hint');
    if (!svg || !mapWrap) return;

    const card = tmState.pendingHexCard;
    const plannedHexActions = tmState.plannedActions.filter((a) => Number(a.hex_id || 0) > 0);
    const isSelecting = Boolean(card && card.needs_hex);
    if (!isSelecting && plannedHexActions.length === 0) {
        mapWrap.style.display = 'none';
        return;
    }

    mapWrap.style.display = 'flex';
    const validSet = isSelecting ? tmGetValidHexSet(card.kind) : new Set();
    svg.innerHTML = '';

    const cx = 160;
    const cy = 150;
    const hexR = 22.5;
    const ns = 'http://www.w3.org/2000/svg';

    const planet = document.createElementNS(ns, 'circle');
    planet.setAttribute('cx', String(cx));
    planet.setAttribute('cy', String(cy));
    planet.setAttribute('r', '145');
    planet.setAttribute('fill', '#28110c');
    planet.setAttribute('stroke', '#9e4e2a');
    planet.setAttribute('stroke-width', '2');
    svg.appendChild(planet);

    if (mapHint) {
        if (isSelecting) {
            mapHint.innerHTML = `Zielfeld für ${card.name} (cyan Rand = +2 ${tmIconHtml('mars_credits', 'MC')} neben ${tmIconHtml('mars_ocean', 'Ozean')}):`;
        } else {
            const labels = tmState.plannedActions
                .map((a, idx) => (Number(a.hex_id || 0) > 0 ? `#${idx + 1} ${(a.card && a.card.name) || ''}` : ''))
                .filter(Boolean);
            mapHint.textContent = `Gewähltes Zielfeld: ${labels.join(', ')} (Feld antippen zum Ändern)`;
        }
    }

    for (const h of tmState.hexes) {
        const px = cx + hexR * Math.sqrt(3) * (h.q + h.r * 0.5);
        const py = cy + hexR * 1.5 * h.r;
        const pts = [];
        for (let k = 0; k < 6; k++) {
            const ang = (60 * k - 30) * Math.PI / 180;
            pts.push(`${(px + Math.cos(ang) * (hexR - 1.2)).toFixed(1)},${(py + Math.sin(ang) * (hexR - 1.2)).toFixed(1)}`);
        }

        const isValid = validSet.has(h.id);
        const plannedIdx = tmState.plannedActions.findIndex((a) => Number(a.hex_id || 0) === h.id);
        const isPlannedHex = (plannedIdx !== -1);
        const adjOc = Number(h.adj_oceans || 0);

        let fill = '#5e2818';
        let stroke = '#8f462a';
        let sw = 1.4;
        if (h.type === 'ocean') {
            fill = '#1565c0';
            stroke = h.owner_color || '#64b5f6';
            sw = 2.2;
        } else if (h.type === 'forest') {
            fill = '#2e7d32';
            stroke = h.owner_color || '#81c784';
            sw = 2.2;
        } else if (h.type === 'city') {
            fill = '#455a64';
            stroke = h.owner_color || '#cfd8dc';
            sw = 2.4;
        } else if (h.type === 'special') {
            fill = '#51346e';
            stroke = h.owner_color || '#ce93d8';
            sw = 2.2;
        } else if (h.ocean) {
            fill = '#153052';
            stroke = '#42a5f5';
        } else if (h.bonus_type === 'mc') {
            fill = '#6b361a';
            stroke = '#d9b852';
        } else if (h.bonus_type === 'income') {
            fill = '#62411a';
            stroke = '#ffab40';
        } else if (h.bonus_type === 'temp') {
            fill = '#702418';
            stroke = '#ff7043';
        } else if (h.bonus_type === 'vp') {
            fill = '#4c2b5e';
            stroke = '#ce93d8';
        }

        if (isPlannedHex) {
            fill = '#946212';
            stroke = '#ffe878';
            sw = 3.2;
        } else if (isValid) {
            stroke = (adjOc > 0 ? '#5ce1ff' : '#ffd866');
            sw = (adjOc > 0 ? 2.5 : 2.1);
        }

        const poly = document.createElementNS(ns, 'polygon');
        poly.setAttribute('points', pts.join(' '));
        poly.setAttribute('fill', fill);
        poly.setAttribute('stroke', stroke);
        poly.setAttribute('stroke-width', String(sw));
        if (!isValid && !isPlannedHex && h.type === 'empty') {
            poly.setAttribute('opacity', isSelecting ? '0.40' : '0.72');
        }
        if (isValid && !tmState.locked) {
            poly.style.cursor = 'pointer';
            poly.addEventListener('click', () => {
                const pending = tmState.pendingHexCard;
                if (!pending) return;
                tmState.submitNotice = '';
                tmState.plannedActions.push({ card_id: pending.id, card: pending, hex_id: h.id });
                tmState.pendingHexCard = null;
                tmRenderPlanningUI();
            });
        } else if (isPlannedHex && !isSelecting && !tmState.locked) {
            poly.style.cursor = 'pointer';
            poly.addEventListener('click', () => {
                const act = tmState.plannedActions[plannedIdx];
                if (!act || !act.card) return;
                tmState.submitNotice = '';
                tmState.plannedActions.splice(plannedIdx, 1);
                tmState.pendingHexCard = act.card;
                tmRenderPlanningUI();
            });
        }
        svg.appendChild(poly);

        if (isPlannedHex) {
            const innerPts = [];
            for (let k = 0; k < 6; k++) {
                const ang = (60 * k - 30) * Math.PI / 180;
                innerPts.push(`${(px + Math.cos(ang) * (hexR - 4.4)).toFixed(1)},${(py + Math.sin(ang) * (hexR - 4.4)).toFixed(1)}`);
            }
            const innerPoly = document.createElementNS(ns, 'polygon');
            innerPoly.setAttribute('points', innerPts.join(' '));
            innerPoly.setAttribute('fill', 'none');
            innerPoly.setAttribute('stroke', 'rgba(255, 248, 196, 0.75)');
            innerPoly.setAttribute('stroke-width', '1.2');
            innerPoly.setAttribute('pointer-events', 'none');
            svg.appendChild(innerPoly);

            const pLbl = document.createElementNS(ns, 'text');
            pLbl.setAttribute('x', px.toFixed(1));
            pLbl.setAttribute('y', (py + 4.5).toFixed(1));
            pLbl.setAttribute('text-anchor', 'middle');
            pLbl.setAttribute('font-size', '11');
            pLbl.setAttribute('font-family', 'sans-serif');
            pLbl.setAttribute('font-weight', 'bold');
            pLbl.setAttribute('pointer-events', 'none');
            pLbl.setAttribute('fill', '#fff6b8');
            pLbl.textContent = `#${plannedIdx + 1}`;
            svg.appendChild(pLbl);
            continue;
        }

        if (h.type !== 'empty') {
            if (h.type === 'ocean' || h.type === 'forest' || h.type === 'city' || h.type === 'special') {
                const iconFile = h.type === 'ocean' ? 'mars_ocean.svg' : (h.type === 'forest' ? 'mars_forest.svg' : (h.type === 'city' ? 'mars_city.svg' : 'mars_special.svg'));
                const imgEl = document.createElementNS(ns, 'image');
                imgEl.setAttribute('href', `assets/icons/${iconFile}?v=${CLIENT_WEB_VERSION}`);
                imgEl.setAttribute('x', (px - 9.0).toFixed(1));
                imgEl.setAttribute('y', (py - 9.0).toFixed(1));
                imgEl.setAttribute('width', '18');
                imgEl.setAttribute('height', '18');
                imgEl.setAttribute('pointer-events', 'none');
                imgEl.style.imageRendering = 'pixelated';
                svg.appendChild(imgEl);
            } else {
                const lbl = document.createElementNS(ns, 'text');
                lbl.setAttribute('x', px.toFixed(1));
                lbl.setAttribute('y', (py + 3.5).toFixed(1));
                lbl.setAttribute('text-anchor', 'middle');
                lbl.setAttribute('font-size', '9');
                lbl.setAttribute('font-family', 'sans-serif');
                lbl.setAttribute('font-weight', 'bold');
                lbl.setAttribute('pointer-events', 'none');
                lbl.setAttribute('fill', '#ffffff');
                lbl.textContent = 'X';
                svg.appendChild(lbl);
            }
        }

        if (h.type === 'empty' && (adjOc > 0 || h.bonus_type)) {
            const totalMc = (h.bonus_type === 'mc' ? Number(h.bonus_val || 0) : 0) + adjOc * 2;
            const chips = [];
            if (totalMc > 0) {
                chips.push({ text: `+${totalMc}`, icon: 'mars_credits.svg', color: adjOc > 0 ? '#5ce1ff' : '#ffd866' });
            }
            const bonusVal = Number(h.bonus_val || 1);
            if (h.bonus_type === 'income') {
                chips.push({ text: `+${bonusVal}`, icon: 'mars_income.svg', color: '#ffab40' });
            } else if (h.bonus_type === 'temp') {
                chips.push({ text: `+${bonusVal}°`, icon: 'mars_temp.svg', color: '#ff8a65' });
            } else if (h.bonus_type === 'vp') {
                chips.push({ text: `+${bonusVal}`, icon: 'star.svg', color: '#e1bee7' });
            }

            const drawSvgChip = (chip, cy, iconSz, fontSz) => {
                const approxCharW = fontSz * 0.56;
                const textW = chip.text.length * approxCharW;
                const gap = 1.5;
                const totalW = textW + gap + iconSz;
                const startX = px - totalW * 0.5;

                const sub = document.createElementNS(ns, 'text');
                sub.setAttribute('x', (startX + textW).toFixed(1));
                sub.setAttribute('y', (cy + fontSz * 0.34).toFixed(1));
                sub.setAttribute('text-anchor', 'end');
                sub.setAttribute('font-size', String(fontSz));
                sub.setAttribute('font-family', 'sans-serif');
                sub.setAttribute('font-weight', 'bold');
                sub.setAttribute('pointer-events', 'none');
                sub.setAttribute('fill', '#ffffff');
                sub.setAttribute('stroke', '#05060a');
                sub.setAttribute('stroke-width', '2');
                sub.setAttribute('paint-order', 'stroke');
                sub.textContent = chip.text;
                svg.appendChild(sub);

                const ico = document.createElementNS(ns, 'image');
                ico.setAttribute('href', `assets/icons/${chip.icon}?v=${CLIENT_WEB_VERSION}`);
                ico.setAttribute('x', (startX + textW + gap).toFixed(1));
                ico.setAttribute('y', (cy - iconSz * 0.5).toFixed(1));
                ico.setAttribute('width', String(iconSz));
                ico.setAttribute('height', String(iconSz));
                ico.setAttribute('pointer-events', 'none');
                ico.style.imageRendering = 'pixelated';
                svg.appendChild(ico);
            };

            if (chips.length === 1) {
                drawSvgChip(chips[0], py, 10, 8.5);
            } else if (chips.length >= 2) {
                drawSvgChip(chips[0], py - 5.2, 8, 7);
                drawSvgChip(chips[1], py + 5.2, 8, 7);
            }
        }
    }
}

function tmUpdateConfirmButton() {
    const btn = document.getElementById('btn-tm-confirm');
    if (!btn) return;
    if (tmState.submitting) {
        btn.disabled = true;
        btn.textContent = tmState.submitAttempts > 1 ? 'SENDE ERNEUT...' : 'WIRD EINGELOGGT...';
        return;
    }
    if (tmState.locked) {
        btn.disabled = true;
        btn.textContent = 'PROJEKTE WÄHLEN';
        return;
    }
    if (tmState.pendingHexCard) {
        btn.disabled = true;
        btn.textContent = `ZIELFELD WÄHLEN (${tmState.pendingHexCard.name})`;
        return;
    }
    if (tmState.plannedActions.length > 0) {
        const n = tmState.plannedActions.length;
        const tot = tmGetPlannedCost();
        btn.disabled = false;
        btn.textContent = `${n} PROJEKT${n > 1 ? 'E' : ''} EINLOGGEN (${tot} MC)`;
        return;
    }
    if (tmState.fallbackAction) {
        btn.disabled = false;
        btn.textContent = `${tmState.fallbackAction.name} EINLOGGEN`;
        return;
    }
    btn.disabled = true;
    btn.textContent = 'PROJEKTE WÄHLEN';
}

function tmRenderPlanningUI() {
    const listEl = document.getElementById('tm-cards-list');
    const actionsRow = document.getElementById('tm-actions-row');
    const handInfoEl = document.getElementById('tm-hand-info');
    const remainingMc = Math.max(0, tmState.mc - tmGetPlannedCost());

    if (handInfoEl) {
        if (tmState.submitNotice) {
            handInfoEl.style.color = '#ff9e80';
            handInfoEl.textContent = tmState.submitNotice;
        } else {
            handInfoEl.style.color = '';
            if (tmState.plannedActions.length > 0) {
                const pCnt = tmState.plannedActions.length;
                handInfoEl.textContent = `Rest-Budget: ${remainingMc} / ${tmState.mc} MC | Geplant: ${pCnt} Projekt${pCnt > 1 ? 'e' : ''} (Tippen zum Abwählen)`;
            } else {
                handInfoEl.textContent = `Hand (${tmState.hand.length} Karten): Wähle 1 bis 4 bezahlbare Projekte oder Sparen / Neue Hand.`;
            }
        }
    }

    if (listEl) {
        listEl.innerHTML = '';
        tmState.hand.forEach((card) => {
            const cost = Number(card.cost || 0);
            const qIdx = tmState.plannedActions.findIndex((a) => a.card_id === card.id);
            const isQueued = (qIdx !== -1);
            const isPending = Boolean(tmState.pendingHexCard && tmState.pendingHexCard.id === card.id);
            const validHexes = card.needs_hex ? tmGetValidHexSet(card.kind) : null;
            const noHexLeft = card.needs_hex && !isQueued && (!validHexes || validHexes.size === 0);
            const affordable = isQueued || isPending || ((remainingMc >= cost) && !noHexLeft);
            const missingMc = Math.max(0, cost - remainingMc);
            const iconName = tmCardKindIconName(card);
            const chipsHtml = tmRenderEffectChipsHtml(card);

            const fullHints = [];
            if (Number(card.temp_delta || 0) > 0 && tmState.tempFull) fullHints.push(`${tmIconHtml('mars_temp', 'Temp')} voll: 0 ${tmIconHtml('mars_tr', 'TW')}`);
            if (Number(card.oxy_delta || 0) > 0 && tmState.oxyFull) fullHints.push(`${tmIconHtml('mars_oxygen', 'O2')} voll: 0 ${tmIconHtml('mars_tr', 'TW')}`);
            if (Number(card.ocean_delta || 0) > 0 && tmState.oceansFull) fullHints.push(`${tmIconHtml('mars_ocean', 'Ozean')} voll: 0 ${tmIconHtml('mars_tr', 'TW')}`);
            const warnLine = noHexLeft
                ? 'Kein passendes Feld mehr frei'
                : (fullHints.length > 0 ? fullHints.join(', ') : '');
            const descLine = String(card.desc || '');

            const artUrl = tmCardArtUrl(card.id);
            let orderBadge = '';
            if (isQueued) orderBadge = `<span class="tm-card-order tm-art-badge-tl">#${qIdx + 1}</span>`;
            else if (isPending) orderBadge = '<span class="tm-card-order tm-art-badge-tl">FELD?</span>';
            const newBadge = card.is_new ? '<span class="tm-card-new tm-art-badge-tr">NEU</span>' : '';
            let bottomBadge = '';
            if (!affordable && !noHexLeft) {
                bottomBadge = `<div class="tm-art-badge-bottom"><span class="tm-art-pill tm-art-pill--need">Noch ${missingMc} ${tmIconHtml('mars_credits', 'MC')}</span></div>`;
            } else if (warnLine) {
                bottomBadge = `<div class="tm-art-badge-bottom"><span class="tm-art-pill tm-art-pill--warn">${warnLine}</span></div>`;
            }

            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = `tm-card-btn tm-play-card ${tmCardCategoryClass(card)}` + (isQueued ? ' selected' : '') + (isPending ? ' pending-hex' : '');
            btn.disabled = !affordable;
            btn.innerHTML = `
                <div class="tm-card-head">
                    <span class="tm-card-cost">${cost}${tmIconHtml('mars_credits', 'MC')}</span>
                    <span class="tm-card-title">${card.name || ''}</span>
                    <span class="tm-card-kind-ico">${tmIconHtml(iconName, '')}</span>
                </div>
                <div class="tm-card-art-wrap">
                    ${artUrl ? `<img class="tm-card-art" src="${artUrl}" alt="">` : ''}
                    ${orderBadge}
                    ${newBadge}
                    ${bottomBadge}
                </div>
                <div class="tm-card-body">
                    ${chipsHtml}
                    ${descLine ? `<div class="tm-card-desc">${descLine}</div>` : ''}
                </div>
            `;
            btn.addEventListener('click', () => {
                if (tmState.locked || btn.disabled) return;
                tmState.submitNotice = '';
                if (isQueued) {
                    tmState.plannedActions.splice(qIdx, 1);
                    tmRenderPlanningUI();
                } else if (isPending) {
                    tmState.pendingHexCard = null;
                    tmRenderPlanningUI();
                } else if (card.needs_hex) {
                    tmState.fallbackAction = null;
                    tmState.pendingHexCard = card;
                    tmRenderPlanningUI();
                    tmScrollToMap();
                } else {
                    tmState.fallbackAction = null;
                    tmState.pendingHexCard = null;
                    tmState.plannedActions.push({ card_id: card.id, card, hex_id: 0 });
                    tmRenderPlanningUI();
                }
            });
            listEl.appendChild(btn);
        });
    }

    if (actionsRow) {
        actionsRow.innerHTML = '';
        const actionCards = [];
        if (tmState.saveCard) actionCards.push(tmState.saveCard);
        if (tmState.redrawCard) actionCards.push(tmState.redrawCard);

        actionCards.forEach((act) => {
            const isSel = Boolean(tmState.fallbackAction && tmState.fallbackAction.id === act.id);
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'tm-card-btn tm-action-btn' + (isSel ? ' selected' : '');
            const mcGain = (act.id === 'redraw') ? '+1' : '+3';
            const actArt = tmCardArtUrl(act.id);
            const actDesc = (act.id === 'redraw') ? '4 neue Karten' : 'Hand behalten';
            btn.innerHTML = `
                <div class="tm-action-inner">
                    ${actArt ? `<img class="tm-action-thumb" src="${actArt}" alt="">` : ''}
                    <div class="tm-action-meta">
                        <div class="tm-action-top">
                            <span class="tm-card-title">${act.id === 'redraw' ? 'Neu ziehen' : 'Sparen'}</span>
                            <span class="tm-card-cost tm-cost-gain">${mcGain}${tmIconHtml('mars_credits', 'MC')}</span>
                        </div>
                        <div class="tm-card-desc">${actDesc}</div>
                    </div>
                </div>
            `;
            btn.addEventListener('click', () => {
                if (tmState.locked) return;
                tmState.submitNotice = '';
                tmState.plannedActions = [];
                tmState.pendingHexCard = null;
                tmState.fallbackAction = isSel ? null : act;
                tmRenderPlanningUI();
            });
            actionsRow.appendChild(btn);
        });
    }

    tmRenderHexSvg();
    tmUpdateConfirmButton();
}

function setupTerraformingMarsScreen(msg) {
    if (Array.isArray(msg.catalog_cards) && msg.catalog_cards.length > 0) {
        tmState.catalogCards = msg.catalog_cards;
    }
    const catBtn = document.getElementById('btn-tm-catalog');
    if (catBtn) {
        catBtn.style.display = tmState.catalogCards.length > 0 ? 'inline-flex' : 'none';
    }

    const newGenKey = `${msg.generation || 0}_${msg.deathmatch_round || 0}_${msg.phase || ''}`;
    const wasSubmittingSamePlan = tmState.submitting && msg.phase === 'plan' && !msg.has_submitted && tmState.currentGenKey === newGenKey;
    const keepSelection = (msg.phase === 'plan' && !msg.has_submitted && tmState.currentGenKey === newGenKey);
    const prevPlanned = tmState.plannedActions;
    const prevFallback = tmState.fallbackAction;

    tmClearSubmitPending();

    tmState.currentGenKey = newGenKey;
    tmState.locked = Boolean(msg.has_submitted) || msg.phase !== 'plan';
    tmState.hexes = Array.isArray(msg.hexes) ? msg.hexes : [];
    tmState.hand = Array.isArray(msg.hand) ? msg.hand : [];
    tmState.mc = Number(msg.mc || 0);
    tmState.tempFull = Boolean(msg.temp_full);
    tmState.oxyFull = Boolean(msg.oxy_full);
    tmState.oceansFull = Boolean(msg.oceans_full);
    tmState.saveCard = msg.save_card || null;
    tmState.redrawCard = msg.redraw_card || null;

    if (keepSelection) {
        const filteredPlanned = [];
        for (const pa of prevPlanned) {
            const freshCard = tmState.hand.find((hc) => hc.id === pa.card_id);
            if (!freshCard) continue;
            if (freshCard.needs_hex) {
                const hx = tmState.hexes.find((h) => h.id === Number(pa.hex_id || 0));
                if (!hx || hx.type !== 'empty') continue;
            }
            filteredPlanned.push({
                card_id: freshCard.id,
                card: freshCard,
                hex_id: freshCard.needs_hex ? Number(pa.hex_id || 0) : 0
            });
        }
        tmState.plannedActions = filteredPlanned;
        tmState.pendingHexCard = null;
        if (prevFallback && ((prevFallback.id === 'save' && tmState.saveCard) || (prevFallback.id === 'redraw' && tmState.redrawCard))) {
            tmState.fallbackAction = prevFallback.id === 'save' ? tmState.saveCard : tmState.redrawCard;
        } else {
            tmState.fallbackAction = null;
        }
        if (wasSubmittingSamePlan && !tmState.submitNotice) {
            tmState.submitNotice = 'Verbindung aktualisiert. Bitte erneut einloggen!';
        }
    } else {
        tmState.plannedActions = [];
        tmState.pendingHexCard = null;
        tmState.fallbackAction = null;
        tmState.submitNotice = '';
    }

    const genEl = document.getElementById('tm-gen-badge');
    const mcEl = document.getElementById('tm-mc-val');
    const incEl = document.getElementById('tm-inc-val');
    const twEl = document.getElementById('tm-tw-val');
    const vpEl = document.getElementById('tm-vp-val');
    const tempEl = document.getElementById('tm-temp-val');
    const oxyEl = document.getElementById('tm-oxy-val');
    const oceanEl = document.getElementById('tm-ocean-val');

    if (genEl) {
        if (msg.phase === 'catalog') {
            genEl.textContent = 'Karten-Übersicht';
        } else {
            const baseGen = msg.is_deathmatch ? `Deathmatch ${msg.deathmatch_round || 1}` : `Gen ${msg.generation || 1}`;
            const tPos = Number(msg.turn_pos || 0);
            genEl.textContent = tPos > 0 ? `${baseGen} | Zug #${tPos}${tPos === 1 ? ' (Start)' : ''}` : baseGen;
        }
    }
    if (mcEl) mcEl.textContent = String(Number(msg.mc || 0));
    if (incEl) incEl.textContent = `+${Number(msg.income || 0)}`;
    if (twEl) twEl.textContent = String(msg.tw !== undefined ? Number(msg.tw) : 0);
    if (vpEl) vpEl.textContent = String(msg.vp !== undefined ? Number(msg.vp) : 0);
    if (tempEl) {
        const tCur = msg.temp_c !== undefined ? Number(msg.temp_c) : -8;
        const tGoal = msg.temp_target_c !== undefined ? Number(msg.temp_target_c) : 0;
        tempEl.textContent = `${tCur} / ${tGoal} °C`;
    }
    if (oxyEl) oxyEl.textContent = `${Number(msg.oxy_pct || 0)} / ${Number(msg.oxy_target || 8)} %`;
    if (oceanEl) oceanEl.textContent = `${Number(msg.oceans || 0)} / ${Number(msg.oceans_target || 5)}`;

    const enginesBar = document.getElementById('tm-engines-bar');
    if (enginesBar) {
        const engList = Array.isArray(msg.engines) ? msg.engines : [];
        if (engList.length > 0) {
            enginesBar.style.display = 'block';
            enginesBar.textContent = `Aktive Engines: ${engList.join(', ')}`;
        } else {
            enginesBar.style.display = 'none';
        }
    }

    const planView = document.getElementById('tm-plan-view');
    const waitView = document.getElementById('tm-wait-view');
    const waitTitle = document.getElementById('tm-wait-title');
    const waitMsg = document.getElementById('tm-wait-msg');

    if (msg.phase === 'plan' && !msg.has_submitted) {
        if (planView) planView.style.display = 'flex';
        if (waitView) waitView.style.display = 'none';
        tmRenderPlanningUI();
    } else {
        if (planView) planView.style.display = 'none';
        if (waitView) waitView.style.display = 'flex';
        const deltasEl = document.getElementById('tm-recap-deltas');
        const recapEl = document.getElementById('tm-recap-list');
        if (msg.phase === 'catalog') {
            if (deltasEl) deltasEl.style.display = 'none';
            if (recapEl) recapEl.style.display = 'none';
            if (waitTitle) waitTitle.textContent = 'Karten-Übersicht';
            if (waitMsg) waitMsg.textContent = 'Tippe oben auf KARTEN (32), um alle Karten mit Effekten auf deinem Handy anzusehen!';
        } else if (msg.phase === 'resolving') {
            if (deltasEl) deltasEl.style.display = 'none';
            if (recapEl) recapEl.style.display = 'none';
            if (waitTitle) waitTitle.textContent = 'Auswertung läuft...';
            if (waitMsg) waitMsg.textContent = 'Schau auf den TV: Alle Züge werden in Zugreihenfolge animiert!';
        } else if (msg.phase === 'result') {
            if (waitTitle) waitTitle.textContent = `Generation ${msg.generation || 1} ausgewertet`;
            if (waitMsg) waitMsg.textContent = 'Alle Teams im Überblick:';
            if (deltasEl) {
                const gd = msg.gen_deltas || {};
                const dParts = [];
                if (Number(gd.temp_deg || 0) > 0) dParts.push(`+${gd.temp_deg}°C ${tmIconHtml('mars_temp', 'Temp')}`);
                if (Number(gd.oxy || 0) > 0) dParts.push(`+${gd.oxy}% ${tmIconHtml('mars_oxygen', 'O2')}`);
                if (Number(gd.oceans || 0) > 0) dParts.push(`+${gd.oceans} ${tmIconHtml('mars_ocean', 'Ozean')}`);
                deltasEl.style.display = 'block';
                deltasEl.innerHTML = dParts.length > 0 ? `Global erhöht: ${dParts.join('  ')}` : 'Keine globale Leiste erhöht';
            }
            if (recapEl && Array.isArray(msg.gen_recap)) {
                recapEl.style.display = 'flex';
                recapEl.innerHTML = '';
                msg.gen_recap.forEach((item) => {
                    const cardDiv = document.createElement('div');
                    cardDiv.className = 'tm-recap-item';
                    cardDiv.style.borderColor = item.team_color || '#6b7fa8';

                    const posPrefix = Number(item.turn_pos || 0) > 0 ? `#${item.turn_pos} ` : '';
                    const playsList = (Array.isArray(item.last_plays) && item.last_plays.length > 0)
                        ? item.last_plays
                        : [item.last_play || {}];

                    let playsHtml = '';
                    playsList.forEach((lp, subIdx) => {
                        const cDef = (Array.isArray(tmState.catalogCards) && lp.card_id)
                            ? (tmState.catalogCards.find((cc) => cc.id === lp.card_id) || lp)
                            : lp;
                        const iconName = tmCardKindIconName(cDef);
                        const cCost = Number(lp.card_cost || 0);
                        const gainsArr = Array.isArray(lp.gains) ? lp.gains : [];
                        const isLoss = (lp.status === 'Konflikt verloren' || lp.status === 'Feld belegt' || lp.status === 'Ozeane voll');
                        const gainsPrefix = isLoss ? `${lp.status}: ` : '';
                        const chipsHtml = !isLoss ? tmRenderEffectChipsHtml(cDef) : '';
                        const effectHtml = (!isLoss && chipsHtml)
                            ? chipsHtml
                            : (gainsArr.length > 0 ? `<div class="tm-recap-gains ${isLoss ? 'loss' : ''}">${gainsPrefix}${gainsArr.map(tmIconizeGainText).join(', ')}</div>` : '');
                        const innerHtml = `
                            <div class="tm-card-top">
                                <div class="tm-card-badges">
                                    <span class="tm-card-kind-ico">${tmIconHtml(iconName, '')}</span>
                                    <span class="tm-card-title">${lp.card_name || ''}</span>
                                </div>
                                ${cCost > 0 ? `<span class="tm-card-cost">${cCost}${tmIconHtml('mars_credits', 'MC')}</span>` : ''}
                            </div>
                            ${effectHtml}
                        `;
                        playsHtml += subIdx > 0 ? `<div class="tm-recap-subplay">${innerHtml}</div>` : innerHtml;
                    });

                    cardDiv.innerHTML = `
                        <div class="tm-recap-head">
                            <span class="tm-recap-team" style="color: ${item.team_color || '#fff'}">${posPrefix}${item.team_name || ''}</span>
                            <span class="tm-recap-vp">${Number(item.vp || 0)} ${tmIconHtml('star', 'Pkt')}</span>
                        </div>
                        ${playsHtml}
                    `;
                    recapEl.appendChild(cardDiv);
                });
            }
        } else {
            if (deltasEl) deltasEl.style.display = 'none';
            if (recapEl) recapEl.style.display = 'none';
            const cActs = Array.isArray(msg.chosen_actions) ? msg.chosen_actions : [];
            if (cActs.length > 1) {
                if (waitTitle) waitTitle.textContent = `Eingeloggt (${cActs.length}): ${cActs.map((a) => a.card_name || a.card_id).join(', ')}`;
            } else {
                const hx = msg.chosen_hex_id ? ` auf Feld #${msg.chosen_hex_id}` : '';
                if (waitTitle) waitTitle.textContent = `Eingeloggt: ${msg.chosen_card_name || 'Projekt'}${hx}`;
            }
            if (waitMsg) waitMsg.textContent = msg.submitted_by ? `Ausgewählt von ${msg.submitted_by}. Warte auf die anderen Teams...` : 'Warte auf die anderen Teams...';
        }
    }

    showScreen('terraformingMars');
}

function setupTerraformingMarsControls() {
    const btn = document.getElementById('btn-tm-confirm');
    if (btn) {
        btn.addEventListener('click', () => {
            if (tmState.locked || btn.disabled || tmState.pendingHexCard) return;
            let actions = [];
            if (tmState.plannedActions.length > 0) {
                actions = tmState.plannedActions.map((a) => ({
                    card_id: a.card_id,
                    hex_id: a.hex_id || 0
                }));
            } else if (tmState.fallbackAction) {
                actions = [{ card_id: tmState.fallbackAction.id, hex_id: 0 }];
            } else {
                return;
            }
            tmSubmitPlannedActions(actions);
        });
    }
    const catOpenBtn = document.getElementById('btn-tm-catalog');
    if (catOpenBtn) {
        catOpenBtn.addEventListener('click', tmOpenCatalogModal);
    }
    const catCloseBtn = document.getElementById('btn-tm-catalog-close');
    if (catCloseBtn) {
        catCloseBtn.addEventListener('click', tmCloseCatalogModal);
    }
    const catModal = document.getElementById('tm-catalog-modal');
    if (catModal) {
        catModal.addEventListener('click', (e) => {
            if (e.target === catModal) tmCloseCatalogModal();
        });
    }
}

setupTerraformingMarsControls();

let reAudioCtx = null;
let reState = {
    phase: 'listen',
    expectedBeats: 4,
    taps: [],
    locked: false,
    roundKey: ''
};

function resetRhythmusEchoClientState() {
    reState.phase = 'listen';
    reState.taps = [];
    reState.locked = false;
    reState.roundKey = '';
    const padBtn = document.getElementById('re-pad-btn');
    const padTitle = document.getElementById('re-pad-title');
    const resetBtn = document.getElementById('btn-re-reset');
    const submitBtn = document.getElementById('btn-re-submit');
    const rerecordBtn = document.getElementById('btn-re-rerecord');
    if (padBtn) {
        padBtn.disabled = false;
        padBtn.classList.remove('ready');
    }
    if (padTitle) padTitle.textContent = 'TIPPEN!';
    if (resetBtn) resetBtn.disabled = true;
    if (submitBtn) {
        submitBtn.disabled = true;
    }
    if (rerecordBtn) {
        rerecordBtn.disabled = false;
        rerecordBtn.style.display = 'none';
    }
}

function reUpdateTapUi() {
    reUpdateDots();
    const padBtn = document.getElementById('re-pad-btn');
    const padTitle = document.getElementById('re-pad-title');
    const resetBtn = document.getElementById('btn-re-reset');
    const submitBtn = document.getElementById('btn-re-submit');
    const isComplete = reState.taps.length >= reState.expectedBeats;
    if (padBtn) {
        padBtn.classList.toggle('ready', isComplete);
        padBtn.disabled = reState.locked || isComplete;
    }
    if (padTitle) {
        padTitle.textContent = isComplete ? 'AUFGENOMMEN!' : 'TIPPEN!';
    }
    if (submitBtn) {
        submitBtn.disabled = reState.locked || !isComplete;
    }
    if (resetBtn) {
        resetBtn.disabled = reState.locked || reState.taps.length === 0;
    }
}

function rePlayLocalDrum() {
    try {
        const AudioCtx = window.AudioContext || window.webkitAudioContext;
        if (!AudioCtx) return;
        if (!reAudioCtx) reAudioCtx = new AudioCtx();
        if (reAudioCtx.state === 'suspended') reAudioCtx.resume();
        const now = reAudioCtx.currentTime;
        const osc = reAudioCtx.createOscillator();
        const gain = reAudioCtx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(240, now);
        osc.frequency.exponentialRampToValueAtTime(92, now + 0.11);
        gain.gain.setValueAtTime(0.42, now);
        gain.gain.exponentialRampToValueAtTime(0.001, now + 0.12);
        osc.connect(gain);
        gain.connect(reAudioCtx.destination);
        osc.start(now);
        osc.stop(now + 0.125);
    } catch (e) { }
}

function reUpdateDots() {
    const dotsEl = document.getElementById('re-dots');
    const subEl = document.getElementById('re-pad-sub');
    if (dotsEl) {
        dotsEl.innerHTML = '';
        for (let i = 0; i < reState.expectedBeats; i++) {
            const d = document.createElement('span');
            d.className = 're-dot' + (i < reState.taps.length ? ' filled' : '');
            dotsEl.appendChild(d);
        }
    }
    if (subEl) {
        subEl.textContent = `${reState.taps.length} / ${reState.expectedBeats}`;
    }
}

function setupRhythmusEchoScreen(msg) {
    const roundBadge = document.getElementById('re-round-badge');
    const modeBadge = document.getElementById('re-mode-badge');
    const infoEl = document.getElementById('re-pattern-info');
    const tapView = document.getElementById('re-tap-view');
    const waitView = document.getElementById('re-wait-view');
    const waitTitle = document.getElementById('re-wait-title');
    const waitMsg = document.getElementById('re-wait-msg');
    const padBtn = document.getElementById('re-pad-btn');
    const resetBtn = document.getElementById('btn-re-reset');

    const expectedBeats = Math.max(2, Number(msg.expected_beats || 4));
    const newKey = `P${myPlayerId}_${msg.is_deathmatch ? 'DM' : 'R'}${msg.round_num || 1}_${msg.pattern_name || ''}`;

    if (roundBadge) {
        roundBadge.textContent = msg.is_deathmatch ? `Deathmatch ${msg.round_num || 1}` : `Runde ${msg.round_num || 1} / ${msg.total_rounds || 5}`;
    }
    if (modeBadge) {
        modeBadge.textContent = msg.is_blind ? 'BLIND' : 'SICHTBAR';
        modeBadge.classList.toggle('blind', Boolean(msg.is_blind));
    }
    if (infoEl) {
        infoEl.textContent = `${msg.pattern_name || 'Beat'} (${expectedBeats} Schläge)`;
    }

    const phase = msg.phase || 'listen';
    const rerecordBtn = document.getElementById('btn-re-rerecord');
    if (phase === 'tap' && !msg.has_submitted) {
        if (reState.phase !== 'tap' || reState.roundKey !== newKey || reState.locked) {
            reState.taps = [];
            reState.locked = false;
        }
        reState.phase = 'tap';
        reState.expectedBeats = expectedBeats;
        reState.roundKey = newKey;
        reUpdateTapUi();
        if (rerecordBtn) {
            rerecordBtn.disabled = false;
            rerecordBtn.style.display = 'none';
        }
        if (tapView) tapView.style.display = 'flex';
        if (waitView) waitView.style.display = 'none';
    } else {
        reState.phase = phase;
        reState.expectedBeats = expectedBeats;
        reState.roundKey = newKey;
        reState.locked = true;
        if (tapView) tapView.style.display = 'none';
        if (waitView) waitView.style.display = 'flex';
        if (phase === 'listen') {
            if (waitTitle) waitTitle.textContent = msg.is_blind ? 'Ohren auf! Blind-Modus' : 'Zuhören!';
            if (waitMsg) waitMsg.textContent = `Gleich ${expectedBeats} Schläge auf dem Pad nachtippen.`;
            if (rerecordBtn) rerecordBtn.style.display = 'none';
        } else if (phase === 'reveal') {
            if (waitTitle) waitTitle.textContent = msg.won_round ? 'Rundensieg (+1 Punkt)!' : 'Runde ausgewertet';
            if (msg.own_submitted && Number(msg.team_total_players || 1) > 1) {
                waitMsg.textContent = `Dein Wert: ${Number(msg.own_precision_pct || 0)} % (${Number(msg.own_avg_err_ms || 0)} ms) | Team-Bestwert: ${Number(msg.precision_pct || 0)} % (${msg.best_player_name || ''})`;
            } else if (Number(msg.avg_err_ms || 999) < 900) {
                waitMsg.textContent = `Eure Präzision: ${Number(msg.precision_pct || 0)} % (Abweichung ${Number(msg.avg_err_ms || 0)} ms)`;
            } else {
                waitMsg.textContent = 'Keine Eingabe eingereicht.';
            }
            if (rerecordBtn) rerecordBtn.style.display = 'none';
        } else {
            if (waitTitle) waitTitle.textContent = 'Eingereicht!';
            if (waitMsg) waitMsg.textContent = 'Dein Rhythmus ist gespeichert. Warte auf die anderen Spielenden...';
            if (rerecordBtn) {
                rerecordBtn.disabled = false;
                rerecordBtn.style.display = 'flex';
            }
        }
    }

    showScreen('rhythmusEcho');
}

function setupRhythmusEchoControls() {
    const padBtn = document.getElementById('re-pad-btn');
    const resetBtn = document.getElementById('btn-re-reset');
    const submitBtn = document.getElementById('btn-re-submit');
    const rerecordBtn = document.getElementById('btn-re-rerecord');
    if (padBtn) {
        padBtn.addEventListener('pointerdown', (e) => {
            e.preventDefault();
            if (reState.locked || padBtn.disabled || reState.taps.length >= reState.expectedBeats) return;
            rePlayLocalDrum();
            reState.taps.push(performance.now());
            padBtn.classList.add('hit');
            setTimeout(() => padBtn.classList.remove('hit'), 110);
            reUpdateTapUi();
        });
    }
    if (submitBtn) {
        submitBtn.addEventListener('click', () => {
            if (reState.locked || reState.taps.length < reState.expectedBeats) return;
            const intervalsMs = [];
            for (let i = 1; i < reState.taps.length; i++) {
                intervalsMs.push(Math.round(reState.taps[i] - reState.taps[i - 1]));
            }
            reState.locked = true;
            reUpdateTapUi();
            sendMessage({ type: 'rhythmus_submit', intervals_ms: intervalsMs });
        });
    }
    if (resetBtn) {
        resetBtn.addEventListener('click', () => {
            if (reState.locked || resetBtn.disabled) return;
            reState.taps = [];
            reUpdateTapUi();
        });
    }
    if (rerecordBtn) {
        rerecordBtn.addEventListener('click', () => {
            if (rerecordBtn.disabled) return;
            rerecordBtn.disabled = true;
            reState.taps = [];
            reState.locked = false;
            sendMessage({ type: 'rhythmus_rerecord' });
        });
    }
}

setupRhythmusEchoControls();

const BD_SYMBOL_COLS = [
    ['crown', 'eye', 'lightning', 'anchor', 'star', 'key'],
    ['moon', 'skull', 'crown', 'hourglass', 'spiral', 'lightning'],
    ['spiral', 'key', 'eye', 'moon', 'skull', 'hourglass']
];

const BD_COLOR_HEX = {
    ROT: '#e53935',
    BLAU: '#1e88e5',
    GELB: '#fdd835',
    WEISS: '#eceff1'
};

let bdState = {
    phase: 'countdown',
    role: 'expert',
    soloView: 'defuser',
    activeTab: 'wires',
    baseTimeSec: 180,
    syncPerfMs: 0,
    timerHandle: null,
    switchBits: [0, 0, 0, 0],
    lastModuleIdx: -1,
    holdActive: false,
    holdStartMs: 0
};

function bdGetTimeLeftSec() {
    if (bdState.phase !== 'play') return Math.max(0, bdState.baseTimeSec);
    const elapsed = (performance.now() - bdState.syncPerfMs) / 1000;
    return Math.max(0, Math.ceil(bdState.baseTimeSec - elapsed));
}

function bdFmtTimer(sec) {
    const s = Math.max(0, Math.floor(sec));
    const mm = String(Math.floor(s / 60)).padStart(2, '0');
    const ss = String(s % 60).padStart(2, '0');
    return `${mm}:${ss}`;
}

function bdUpdateTimerBadge() {
    const el = document.getElementById('bd-timer-badge');
    if (!el) return;
    const left = bdGetTimeLeftSec();
    el.textContent = bdFmtTimer(left);
    el.classList.toggle('urgent', left <= 30);
}

function bdRenderManualTab(tab) {
    bdState.activeTab = tab;
    document.querySelectorAll('.bd-tab-btn').forEach((b) => {
        b.classList.toggle('active', b.getAttribute('data-bd-tab') === tab);
    });
    const box = document.getElementById('bd-manual-content');
    if (!box) return;

    if (tab === 'wires') {
        box.innerHTML = `
            <div class="bd-man-title">MODUL 1: KABEL (4 KABEL)</div>
            <div class="bd-man-sub">Prüfe die Regeln von oben nach unten. Die erste passende Regel gilt:</div>
            <div class="bd-man-rule">1. Mehr als 1 <b>ROTES</b> Kabel und letzte Ziffer der Seriennummer <b>ungerade</b>: Schneide das <b>letzte rote</b> Kabel.</div>
            <div class="bd-man-rule">2. Sonst, wenn <b>Kabel 4 GELB</b> ist und es <b>kein rotes</b> Kabel gibt: Schneide <b>Kabel 1</b>.</div>
            <div class="bd-man-rule">3. Sonst, wenn es genau <b>1 BLAUES</b> Kabel gibt: Schneide <b>Kabel 1</b>.</div>
            <div class="bd-man-rule">4. Sonst, wenn es mehr als 1 <b>GELBES</b> Kabel gibt: Schneide <b>Kabel 4</b>.</div>
            <div class="bd-man-rule">5. Sonst: Schneide <b>Kabel 2</b>.</div>
        `;
    } else if (tab === 'button') {
        box.innerHTML = `
            <div class="bd-man-title">MODUL 2: NOT-KNOPF</div>
            <div class="bd-man-sub">Erste passende Regel bestimmt Tippen oder Gedrückthalten:</div>
            <div class="bd-man-rule">1. Knopf <b>BLAU</b> und Text <b>STOPP</b>: <b>Gedrückt halten</b>.</div>
            <div class="bd-man-rule">2. Sonst: Mehr als <b>1 Batterie</b> und Text <b>SPRENGEN</b>: <b>Kurz antippen</b>.</div>
            <div class="bd-man-rule">3. Sonst: Knopf <b>WEISS</b> und LED <b>CAR</b>: <b>Gedrückt halten</b>.</div>
            <div class="bd-man-rule">4. Sonst: Genau <b>3 Batterien</b> und LED <b>FRK</b>: <b>Kurz antippen</b>.</div>
            <div class="bd-man-rule">5. Sonst: Knopf <b>ROT</b> und Text <b>HALTEN</b>: <b>Kurz antippen</b>.</div>
            <div class="bd-man-rule">6. Sonst: <b>Gedrückt halten</b>.</div>
            <div class="bd-man-sub" style="margin-top:6px;">Wird der Knopf gehalten, leuchtet ein Farbstreifen:</div>
            <div class="bd-man-rule"><b>BLAU</b>: Loslassen bei Ziffer <b>4</b> im Timer.<br><b>GELB</b>: Loslassen bei Ziffer <b>5</b> im Timer.<br><b>WEISS oder ROT</b>: Loslassen bei Ziffer <b>1</b> im Timer.</div>
        `;
    } else if (tab === 'symbols') {
        let colsHtml = '<div class="bd-sym-cols">';
        BD_SYMBOL_COLS.forEach((col, cIdx) => {
            colsHtml += `<div class="bd-sym-col"><div class="bd-sym-col-h">Spalte ${cIdx + 1}</div>`;
            col.forEach((sym) => {
                colsHtml += `<div class="bd-sym-cell"><img class="px-icon px-icon--m" src="assets/icons/bomb_sym_${sym}.svg" alt="${sym}"></div>`;
            });
            colsHtml += '</div>';
        });
        colsHtml += '</div>';
        box.innerHTML = `
            <div class="bd-man-title">MODUL 3: SYMBOLE</div>
            <div class="bd-man-sub">Finde die eine Spalte mit allen 4 Symbolen und sage die Reihenfolge von <b>oben nach unten</b> an:</div>
            ${colsHtml}
        `;
    } else {
        box.innerHTML = `
            <div class="bd-man-title">MODUL 4: SCHALTER (1=AN, 0=AUS)</div>
            <div class="bd-man-sub">Basis-Code für das Codewort:</div>
            <div class="bd-man-rule"><b>ALPHA</b>: 1 0 1 0 &nbsp;|&nbsp; <b>DELTA</b>: 0 1 1 0<br><b>OMEGA</b>: 1 1 0 1 &nbsp;|&nbsp; <b>SIGMA</b>: 0 0 1 1</div>
            <div class="bd-man-sub" style="margin-top:6px;">Danach passende Regeln anwenden (0 wird 1, 1 wird 0):</div>
            <div class="bd-man-rule">1. Seriennummer hat einen <b>Vokal (A, E, I, O, U)</b>: <b>S1</b> umkehren.</div>
            <div class="bd-man-rule">2. Genau <b>3 Batterien</b>: <b>S4</b> umkehren.</div>
            <div class="bd-man-rule">3. LED zeigt <b>FRK</b>: <b>S2</b> umkehren.</div>
        `;
    }
}

function bdRenderModuleBox(msg) {
    const box = document.getElementById('bd-module-box');
    const stripEl = document.getElementById('bd-mod-strip');
    if (!box || !msg.bomb) return;

    const mIdx = Number(msg.current_module_idx || 0);
    const defCnt = Number(msg.defused_count || 0);
    const totalMods = Number(msg.total_modules || 4);
    const b = msg.bomb;

    if (stripEl) {
        const names = ['1:Kabel', '2:Knopf', '3:Symbole', '4:Schalter'];
        stripEl.innerHTML = names.map((nm, idx) => {
            const cls = (idx < defCnt) ? 'done' : ((idx === mIdx) ? 'active' : '');
            return `<span class="bd-mod-pill ${cls}">${nm}</span>`;
        }).join('');
    }

    if (bdState.lastModuleIdx !== mIdx) {
        bdState.lastModuleIdx = mIdx;
        bdState.switchBits = [0, 0, 0, 0];
        bdState.holdActive = false;
    }

    box.innerHTML = '';
    if (mIdx >= totalMods) {
        box.innerHTML = '<div class="bd-mod-done">ALLE MODULE ENTSCHÄRFT!</div>';
        return;
    }

    if (mIdx === 0) {
        const title = document.createElement('div');
        title.className = 'bd-mod-title';
        title.textContent = 'MODUL 1: KABEL DURCHTRENNEN';
        box.appendChild(title);

        const cutSet = new Set(Array.isArray(b.cut_wires) ? b.cut_wires : []);
        const wires = Array.isArray(b.wires) ? b.wires : [];
        wires.forEach((wCol, idx) => {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'bd-wire-btn' + (cutSet.has(idx) ? ' cut' : '');
            btn.disabled = cutSet.has(idx);
            const hex = BD_COLOR_HEX[wCol] || '#ffffff';
            btn.innerHTML = `<span class="bd-wire-lbl">KABEL ${idx + 1}: ${wCol}</span><span class="bd-wire-bar" style="background:${hex};"></span>`;
            btn.addEventListener('click', () => {
                if (btn.disabled) return;
                sendMessage({ type: 'bomb_action', module: 'wires', wire_idx: idx });
            });
            box.appendChild(btn);
        });
    } else if (mIdx === 1) {
        const title = document.createElement('div');
        title.className = 'bd-mod-title';
        title.textContent = 'MODUL 2: NOT-KNOPF';
        box.appendChild(title);

        const bHex = BD_COLOR_HEX[b.btn_color] || '#e53935';
        const txtCol = (b.btn_color === 'WEISS' || b.btn_color === 'GELB') ? '#14161e' : '#ffffff';
        const arcBtn = document.createElement('button');
        arcBtn.type = 'button';
        arcBtn.className = 'bd-big-btn';
        arcBtn.style.background = bHex;
        arcBtn.style.color = txtCol;
        arcBtn.innerHTML = `<span class="bd-big-col">${b.btn_color}</span><span class="bd-big-word">${b.btn_word}</span>`;

        const strip = document.createElement('div');
        strip.className = 'bd-btn-strip';
        strip.textContent = 'TIPPEN ODER GEDRÜCKT HALTEN';

        const startHold = (e) => {
            e.preventDefault();
            bdState.holdActive = true;
            bdState.holdStartMs = performance.now();
            arcBtn.classList.add('held');
            const sHex = BD_COLOR_HEX[b.strip_color] || '#1e88e5';
            const sTxt = (b.strip_color === 'WEISS' || b.strip_color === 'GELB') ? '#14161e' : '#ffffff';
            strip.style.background = sHex;
            strip.style.color = sTxt;
            strip.textContent = `STREIFEN: ${b.strip_color} (AUF TIMER ACHTEN!)`;
        };
        const endHold = (e) => {
            if (!bdState.holdActive) return;
            e.preventDefault();
            const dur = performance.now() - bdState.holdStartMs;
            bdState.holdActive = false;
            arcBtn.classList.remove('held');
            const tStr = bdFmtTimer(bdGetTimeLeftSec());
            const mode = (dur >= 650) ? 'release' : 'tap';
            sendMessage({ type: 'bomb_action', module: 'button', mode: mode, timer_str: tStr });
        };

        arcBtn.addEventListener('pointerdown', startHold);
        arcBtn.addEventListener('pointerup', endHold);
        arcBtn.addEventListener('pointercancel', () => { bdState.holdActive = false; arcBtn.classList.remove('held'); });

        box.appendChild(arcBtn);
        box.appendChild(strip);
    } else if (mIdx === 2) {
        const title = document.createElement('div');
        title.className = 'bd-mod-title';
        title.textContent = 'MODUL 3: SYMBOLE (VON OBEN NACH UNTEN)';
        box.appendChild(title);

        const progSet = new Set(Array.isArray(b.symbol_progress) ? b.symbol_progress : []);
        const grid = document.createElement('div');
        grid.className = 'bd-sym-grid';
        const syms = Array.isArray(b.symbol_grid) ? b.symbol_grid : [];
        syms.forEach((sym) => {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'bd-sym-btn' + (progSet.has(sym) ? ' done' : '');
            btn.disabled = progSet.has(sym);
            btn.innerHTML = `<img class="px-icon px-icon--l" src="assets/icons/bomb_sym_${sym}.svg" alt="${sym}">`;
            btn.addEventListener('click', () => {
                if (btn.disabled) return;
                sendMessage({ type: 'bomb_action', module: 'symbols', symbol_id: sym });
            });
            grid.appendChild(btn);
        });
        box.appendChild(grid);
    } else if (mIdx === 3) {
        const title = document.createElement('div');
        title.className = 'bd-mod-title';
        title.textContent = `MODUL 4: SCHALTER (CODEWORT: ${b.codeword || 'ALPHA'})`;
        box.appendChild(title);

        const swRow = document.createElement('div');
        swRow.className = 'bd-switch-row';
        for (let i = 0; i < 4; i++) {
            const btn = document.createElement('button');
            btn.type = 'button';
            const isOn = (bdState.switchBits[i] === 1);
            btn.className = 'bd-switch-btn' + (isOn ? ' on' : '');
            btn.innerHTML = `<span class="bd-sw-lbl">S${i + 1}</span><span class="bd-sw-val">${isOn ? '1 AN' : '0 AUS'}</span>`;
            btn.addEventListener('click', () => {
                bdState.switchBits[i] = bdState.switchBits[i] ? 0 : 1;
                const onNow = (bdState.switchBits[i] === 1);
                btn.classList.toggle('on', onNow);
                btn.querySelector('.bd-sw-val').textContent = onNow ? '1 AN' : '0 AUS';
            });
            swRow.appendChild(btn);
        }
        box.appendChild(swRow);

        const subBtn = document.createElement('button');
        subBtn.type = 'button';
        subBtn.className = 'btn primary bd-submit-sw';
        subBtn.textContent = 'SCHALTER PRÜFEN';
        subBtn.addEventListener('click', () => {
            sendMessage({ type: 'bomb_action', module: 'switches', bits: bdState.switchBits.slice() });
        });
        box.appendChild(subBtn);
    }
}

function setupBombDefusalScreen(msg) {
    bdState.phase = msg.phase || 'play';
    bdState.role = msg.role || 'expert';
    bdState.baseTimeSec = Number(msg.time_left_sec !== undefined ? msg.time_left_sec : 180);
    bdState.syncPerfMs = performance.now();

    if (bdState.timerHandle) {
        clearInterval(bdState.timerHandle);
        bdState.timerHandle = null;
    }
    bdUpdateTimerBadge();
    if (bdState.phase === 'play') {
        bdState.timerHandle = setInterval(bdUpdateTimerBadge, 250);
    }

    const roleBadge = document.getElementById('bd-role-badge');
    const strikesBadge = document.getElementById('bd-strikes-badge');
    const soloBtn = document.getElementById('btn-bd-solo-toggle');
    const defView = document.getElementById('bd-defuser-view');
    const expView = document.getElementById('bd-expert-view');
    const waitView = document.getElementById('bd-wait-view');
    const waitTitle = document.getElementById('bd-wait-title');
    const waitMsg = document.getElementById('bd-wait-msg');

    if (roleBadge) {
        roleBadge.textContent = (bdState.role === 'defuser') ? 'ENTSCHÄRFER' : ((bdState.role === 'solo') ? 'SOLO-PROFI' : 'EXPERTE');
    }
    if (strikesBadge) {
        strikesBadge.textContent = `${Number(msg.strikes || 0)} / ${Number(msg.max_strikes || 3)} X`;
    }
    if (soloBtn) {
        soloBtn.style.display = (bdState.role === 'solo' && bdState.phase === 'play' && msg.status === 'active') ? 'block' : 'none';
        soloBtn.textContent = (bdState.soloView === 'defuser') ? 'WECHSEL ZUM HANDBUCH' : 'WECHSEL ZUR BOMBE';
    }

    if (bdState.phase !== 'play' || msg.status !== 'active') {
        if (defView) defView.style.display = 'none';
        if (expView) expView.style.display = 'none';
        if (waitView) waitView.style.display = 'flex';
        if (msg.status === 'defused') {
            if (waitTitle) waitTitle.textContent = 'BOMBE ENTSCHÄRFT!';
            if (waitMsg) waitMsg.textContent = msg.last_msg || 'Starke Teamarbeit!';
        } else if (msg.status === 'exploded') {
            if (waitTitle) waitTitle.textContent = 'EXPLODIERT!';
            if (waitMsg) waitMsg.textContent = msg.last_msg || 'Leider 3 Fehler erreicht.';
        } else {
            if (waitTitle) waitTitle.textContent = (bdState.role === 'expert') ? 'DU BIST HANDBUCH-EXPERTE' : 'DU BIST BOMBEN-ENTSCHÄRFER';
            if (waitMsg) waitMsg.textContent = (bdState.role === 'expert') ? 'Nur du siehst gleich die Regeln! Nicht aufs andere Handy schauen.' : 'Nur du siehst gleich die Bombe! Beschreibe alles genau.';
        }
        showScreen('bombDefusal');
        return;
    }

    if (waitView) waitView.style.display = 'none';
    const showDefuser = (bdState.role === 'defuser') || (bdState.role === 'solo' && bdState.soloView === 'defuser');
    if (defView) defView.style.display = showDefuser ? 'flex' : 'none';
    if (expView) expView.style.display = showDefuser ? 'none' : 'flex';

    if (showDefuser && msg.bomb) {
        const snEl = document.getElementById('bd-serial');
        const batEl = document.getElementById('bd-batteries');
        const ledEl = document.getElementById('bd-led');
        const msgEl = document.getElementById('bd-last-msg');
        if (snEl) snEl.textContent = msg.bomb.serial || 'K4R7';
        if (batEl) batEl.textContent = String(msg.bomb.batteries || 1);
        if (ledEl) ledEl.textContent = msg.bomb.led_label || 'SIG';
        if (msgEl) msgEl.textContent = msg.last_msg || 'Kommuniziert laut im Team!';
        bdRenderModuleBox(msg);
    } else {
        bdRenderManualTab(bdState.activeTab);
    }

    showScreen('bombDefusal');
}

function setupBombDefusalControls() {
    document.querySelectorAll('.bd-tab-btn').forEach((btn) => {
        btn.addEventListener('click', () => {
            bdRenderManualTab(btn.getAttribute('data-bd-tab') || 'wires');
        });
    });
    const soloBtn = document.getElementById('btn-bd-solo-toggle');
    if (soloBtn) {
        soloBtn.addEventListener('click', () => {
            bdState.soloView = (bdState.soloView === 'defuser') ? 'expert' : 'defuser';
            const defView = document.getElementById('bd-defuser-view');
            const expView = document.getElementById('bd-expert-view');
            const showDef = (bdState.soloView === 'defuser');
            if (defView) defView.style.display = showDef ? 'flex' : 'none';
            if (expView) expView.style.display = showDef ? 'none' : 'flex';
            soloBtn.textContent = showDef ? 'WECHSEL ZUM HANDBUCH' : 'WECHSEL ZUR BOMBE';
            if (!showDef) bdRenderManualTab(bdState.activeTab);
        });
    }
}

setupBombDefusalControls();

let wlState = {
    phase: 'wait',
    dialVal: 5,
    lastPreviewMs: 0,
    locked: false,
    roundKey: '',
    teamColor: '#ffd866'
};

function resetWellenlaengeClientState() {
    wlState.phase = 'wait';
    wlState.dialVal = 5;
    wlState.lastPreviewMs = 0;
    wlState.locked = false;
    wlState.roundKey = '';
    wlState.teamColor = '#ffd866';
}

function wlValToAngle(v) {
    return Math.PI * (1.0 - Math.max(0, Math.min(1, v / 10)));
}

function wlBuildWedgePath(cx, cy, rIn, rOut, v0, v1) {
    const a0 = wlValToAngle(v0);
    const a1 = wlValToAngle(v1);
    const x0o = cx + Math.cos(a0) * rOut;
    const y0o = cy - Math.sin(a0) * rOut;
    const x1o = cx + Math.cos(a1) * rOut;
    const y1o = cy - Math.sin(a1) * rOut;
    const x1i = cx + Math.cos(a1) * rIn;
    const y1i = cy - Math.sin(a1) * rIn;
    const x0i = cx + Math.cos(a0) * rIn;
    const y0i = cy - Math.sin(a0) * rIn;
    return `M ${x0o.toFixed(1)} ${y0o.toFixed(1)} A ${rOut} ${rOut} 0 0 1 ${x1o.toFixed(1)} ${y1o.toFixed(1)} L ${x1i.toFixed(1)} ${y1i.toFixed(1)} A ${rIn} ${rIn} 0 0 0 ${x0i.toFixed(1)} ${y0i.toFixed(1)} Z`;
}

function wlRenderMiniDial(svgEl, opts) {
    if (!svgEl) return;
    const ns = 'http://www.w3.org/2000/svg';
    const cx = 150;
    const cy = 154;
    const rad = 112;
    const semiPath = `M ${cx - rad} ${cy} A ${rad} ${rad} 0 0 1 ${cx + rad} ${cy} Z`;
    svgEl.innerHTML = '';

    const bg = document.createElementNS(ns, 'path');
    bg.setAttribute('d', semiPath);
    bg.setAttribute('fill', '#182034');
    svgEl.appendChild(bg);

    if (opts.target !== undefined && opts.target !== null) {
        const t = Number(opts.target);
        const bands = [
            { hw: 2.5, col: '#3cc8f5' },
            { hw: 1.5, col: '#f5882d' },
            { hw: 0.5, col: '#ffd84d' }
        ];
        bands.forEach((b) => {
            const p = document.createElementNS(ns, 'path');
            p.setAttribute('d', wlBuildWedgePath(cx, cy, 6, rad, Math.max(0, t - b.hw), Math.min(10, t + b.hw)));
            p.setAttribute('fill', b.col);
            svgEl.appendChild(p);
        });
    }

    const rim = document.createElementNS(ns, 'path');
    rim.setAttribute('d', semiPath);
    rim.setAttribute('fill', 'none');
    rim.setAttribute('stroke', '#d9b852');
    rim.setAttribute('stroke-width', '3');
    svgEl.appendChild(rim);

    for (let tk = 0; tk <= 10; tk++) {
        const aTk = wlValToAngle(tk);
        const tick = document.createElementNS(ns, 'line');
        tick.setAttribute('x1', (cx + Math.cos(aTk) * (rad - 6)).toFixed(1));
        tick.setAttribute('y1', (cy - Math.sin(aTk) * (rad - 6)).toFixed(1));
        tick.setAttribute('x2', (cx + Math.cos(aTk) * (rad + 5)).toFixed(1));
        tick.setAttribute('y2', (cy - Math.sin(aTk) * (rad + 5)).toFixed(1));
        tick.setAttribute('stroke', '#ffe28a');
        tick.setAttribute('stroke-width', '2');
        svgEl.appendChild(tick);
    }

    if (opts.needle !== undefined && opts.needle !== null) {
        const a = wlValToAngle(Number(opts.needle));
        const tx = cx + Math.cos(a) * (rad - 2);
        const ty = cy - Math.sin(a) * (rad - 2);
        const needleCol = opts.needleColor || '#ff4545';
        const outline = document.createElementNS(ns, 'line');
        outline.setAttribute('x1', String(cx));
        outline.setAttribute('y1', String(cy));
        outline.setAttribute('x2', tx.toFixed(1));
        outline.setAttribute('y2', ty.toFixed(1));
        outline.setAttribute('stroke', '#0a0d16');
        outline.setAttribute('stroke-width', '8');
        outline.setAttribute('stroke-linecap', 'round');
        svgEl.appendChild(outline);

        const line = document.createElementNS(ns, 'line');
        line.setAttribute('x1', String(cx));
        line.setAttribute('y1', String(cy));
        line.setAttribute('x2', tx.toFixed(1));
        line.setAttribute('y2', ty.toFixed(1));
        line.setAttribute('stroke', needleCol);
        line.setAttribute('stroke-width', '5');
        line.setAttribute('stroke-linecap', 'round');
        svgEl.appendChild(line);
    }

    const hub = document.createElementNS(ns, 'circle');
    hub.setAttribute('cx', String(cx));
    hub.setAttribute('cy', String(cy));
    hub.setAttribute('r', '10');
    hub.setAttribute('fill', '#f5cc47');
    hub.setAttribute('stroke', '#0f121d');
    hub.setAttribute('stroke-width', '2');
    svgEl.appendChild(hub);

    for (let tk = 0; tk <= 10; tk++) {
        const aTk = wlValToAngle(tk);
        const lbl = document.createElementNS(ns, 'text');
        const lx = cx + Math.cos(aTk) * (rad + 18);
        const ly = cy - Math.sin(aTk) * (rad + 18) + 4;
        lbl.setAttribute('x', lx.toFixed(1));
        lbl.setAttribute('y', ly.toFixed(1));
        lbl.setAttribute('text-anchor', 'middle');
        lbl.setAttribute('font-size', '12');
        lbl.setAttribute('font-weight', 'bold');
        lbl.setAttribute('fill', '#eef4ff');
        lbl.setAttribute('stroke', '#0a0d16');
        lbl.setAttribute('stroke-width', '3');
        lbl.setAttribute('paint-order', 'stroke');
        lbl.textContent = String(tk);
        svgEl.appendChild(lbl);
    }
}

function wlUpdateSliderVisual(slider, val, color) {
    if (!slider) return;
    const clamped = Math.max(0, Math.min(10, Number(val) || 0));
    slider.style.setProperty('--wl-pct', String(clamped / 10));
    slider.style.setProperty('--wl-fill', color || '#ffd866');
}

function setupWellenlaengeScreen(msg) {
    const newPhase = msg.phase || 'wait';
    const newKey = `P${myPlayerId}_${msg.is_deathmatch ? 'DM' : 'R'}${msg.round_num || 1}_${newPhase}`;
    const isSameState = (wlState.roundKey === newKey);

    wlState.phase = newPhase;
    wlState.roundKey = newKey;
    wlState.teamColor = msg.team_color || '#ffd866';
    if (!isSameState) {
        wlState.locked = false;
    }

    const roundBadge = document.getElementById('wl-round-badge');
    const roleBadge = document.getElementById('wl-role-badge');
    const leftEl = document.getElementById('wl-spec-left');
    const rightEl = document.getElementById('wl-spec-right');
    const clueBanner = document.getElementById('wl-clue-banner');

    const senderView = document.getElementById('wl-sender-view');
    const guesserView = document.getElementById('wl-guesser-view');
    const waitView = document.getElementById('wl-wait-view');
    const waitTitle = document.getElementById('wl-wait-title');
    const waitMsg = document.getElementById('wl-wait-msg');

    if (roundBadge) roundBadge.textContent = msg.is_deathmatch ? `Deathmatch ${msg.round_num || 1}` : `Runde ${msg.round_num || 1} / ${msg.total_rounds || 4}`;
    if (roleBadge) {
        roleBadge.textContent = (msg.role === 'sender') ? 'SENDER' : 'EMPFÄNGER';
    }
    if (leftEl) leftEl.textContent = msg.left_label || 'Links';
    if (rightEl) rightEl.textContent = msg.right_label || 'Rechts';
    if (clueBanner) {
        if (msg.clue) {
            clueBanner.textContent = `Euer Hinweis: „${msg.clue}“`;
        } else if (msg.role === 'sender') {
            clueBanner.textContent = 'Überlege dir ein Hinweiswort für dein Team';
        } else {
            clueBanner.textContent = 'Warte auf das Hinweiswort deines Teams...';
        }
    }

    if (senderView) senderView.style.display = 'none';
    if (guesserView) guesserView.style.display = 'none';
    if (waitView) waitView.style.display = 'none';

    if (wlState.phase === 'clue') {
        if (senderView) senderView.style.display = 'flex';
        const inp = document.getElementById('wl-clue-input');
        const sendBtn = document.getElementById('btn-wl-send-clue');
        if (!isSameState && inp) inp.value = '';
        if (sendBtn) sendBtn.disabled = wlState.locked || !(inp && inp.value.trim().length > 0);
        wlRenderMiniDial(document.getElementById('wl-sender-svg'), { target: msg.target_val });
    } else if (wlState.phase === 'guess') {
        if (guesserView) guesserView.style.display = 'flex';
        if (!isSameState) {
            wlState.dialVal = (msg.dial_val !== undefined && msg.dial_val !== null) ? Number(msg.dial_val) : 5;
        }
        const sl = document.getElementById('wl-slider');
        const sv = document.getElementById('wl-slider-val');
        const lockBtn = document.getElementById('btn-wl-lock-guess');
        if (sl) {
            sl.value = String(wlState.dialVal);
            wlUpdateSliderVisual(sl, wlState.dialVal, wlState.teamColor);
        }
        if (sv) sv.textContent = `Leiste: ${wlState.dialVal}`;
        if (lockBtn) lockBtn.disabled = wlState.locked;
        wlRenderMiniDial(document.getElementById('wl-guesser-svg'), { needle: wlState.dialVal, needleColor: wlState.teamColor });
    } else {
        if (waitView) waitView.style.display = 'flex';
        const shownTarget = (msg.target_val !== undefined && msg.target_val !== null) ? msg.target_val : 5;
        const shownGuess = (msg.guess_val !== undefined && msg.guess_val !== null) ? msg.guess_val : 5;
        if (wlState.phase === 'reveal') {
            const pts = Number(msg.round_pts || 0);
            if (waitTitle) waitTitle.textContent = pts > 0 ? `+${pts} Punkte!` : 'Leider 0 Punkte';
            if (waitMsg) waitMsg.textContent = `Zielzone war ${shownTarget}, eure Leiste stand bei ${shownGuess} (Hinweis: „${msg.clue || ''}“).`;
        } else if (msg.role === 'sender' && msg.has_clue && !msg.has_guess) {
            if (waitTitle) waitTitle.textContent = 'Hinweis gesendet!';
            if (waitMsg) waitMsg.textContent = `Dein Hinweis: „${msg.clue || ''}“. Warte auf dein Partnermitglied oder die anderen Teams...`;
        } else if (msg.role === 'guesser' && !msg.has_clue) {
            if (waitTitle) waitTitle.textContent = 'Gleich geht es los!';
            if (waitMsg) waitMsg.textContent = 'Deine Partnerperson überlegt sich gerade das Hinweiswort...';
        } else if (msg.has_guess) {
            if (waitTitle) waitTitle.textContent = `Leiste eingeloggt: ${shownGuess}`;
            if (waitMsg) waitMsg.textContent = 'Warte auf die anderen Teams und die Auflösung auf dem Hauptbildschirm.';
        } else {
            if (waitTitle) waitTitle.textContent = 'Warten...';
            if (waitMsg) waitMsg.textContent = 'Bitte schau auf den Hauptbildschirm.';
        }
    }

    showScreen('wellenlaenge');
}

function setupWellenlaengeControls() {
    const sendBtn = document.getElementById('btn-wl-send-clue');
    const clueInput = document.getElementById('wl-clue-input');
    const slider = document.getElementById('wl-slider');
    const sliderVal = document.getElementById('wl-slider-val');
    const lockBtn = document.getElementById('btn-wl-lock-guess');

    if (clueInput && sendBtn) {
        clueInput.addEventListener('input', () => {
            if (wlState.locked || wlState.phase !== 'clue') return;
            sendBtn.disabled = (clueInput.value.trim().length === 0);
        });
    }
    if (sendBtn) {
        sendBtn.addEventListener('click', () => {
            if (wlState.locked || wlState.phase !== 'clue') return;
            const val = clueInput ? clueInput.value.trim() : '';
            if (!val) return;
            wlState.locked = true;
            sendBtn.disabled = true;
            sendMessage({ type: 'wl_submit_clue', clue: val });
        });
    }
    if (slider) {
        slider.addEventListener('input', () => {
            if (wlState.locked || wlState.phase !== 'guess') return;
            const v = Number(slider.value);
            wlState.dialVal = v;
            wlUpdateSliderVisual(slider, v, wlState.teamColor);
            if (sliderVal) sliderVal.textContent = `Leiste: ${v}`;
            wlRenderMiniDial(document.getElementById('wl-guesser-svg'), { needle: v, needleColor: wlState.teamColor });
            const now = performance.now();
            if (now - wlState.lastPreviewMs >= 90) {
                wlState.lastPreviewMs = now;
                sendMessage({ type: 'wl_dial_preview', val: v });
            }
        });
    }
    if (lockBtn) {
        lockBtn.addEventListener('click', () => {
            if (wlState.locked || wlState.phase !== 'guess') return;
            wlState.locked = true;
            lockBtn.disabled = true;
            sendMessage({ type: 'wl_lock_guess', val: wlState.dialVal });
        });
    }
}

setupWellenlaengeControls();

// Start
logDebug("Controller v" + CLIENT_WEB_VERSION + " geladen");
initWebSocket();
