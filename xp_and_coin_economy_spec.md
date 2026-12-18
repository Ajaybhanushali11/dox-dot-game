# XP Leveling System (Reset Style) & Coin Economy Specification

## 1. Type B (Reset Style) XP System

### Formula
$$XP_{\text{target}}(\text{level}) = \lfloor \text{base\_XP} \times \text{growth\_rate}^{(\text{level} - 1)} \rfloor$$

- **Base XP:** `90`
- **Growth Rate:** `1.043485`

### Target XP Table
| Level | Target XP |
|---|---|
| Level 1 | 90 XP (exactly 3 wins to Level 2) |
| Level 2 | 93 XP |
| Level 3 | 97 XP |
| Level 5 | 106 XP |
| Level 10 | 132 XP |
| Level 50 | 724 XP |
| Level 86 | 3354 XP |
| Level 87 | 3499 XP |
| Level 88 | 3652 XP |

### Progression Rules (Carry Reset)
- **Win:** Exactly **+30 XP**
- **Loss:** Exactly **0 XP** (no penalty, XP remains unchanged)
- When XP reaches or exceeds `XP_target`, the player levels up and excess XP carries forward into the next level.
- **Migration Policy:** Existing accounts with legacy/incompatible raw XP values are reset to 0 XP at their current Level on load.

```javascript
const baseXP = 90;
const growthRate = 1.043485;

function getXPTarget(level) {
  return Math.floor(baseXP * Math.pow(growthRate, Math.max(0, (level || 1) - 1)));
}

// Carry Reset: XP resets toward 0 each level, excess XP carries forward
function addXP(currentXP, currentLevel, earnedXP) {
  let xp = (currentXP || 0) + earnedXP;
  let level = currentLevel || 1;
  let target = getXPTarget(level);

  while (xp >= target) {
    xp -= target;
    level++;
    target = getXPTarget(level);
  }

  return {
    level: level,
    currentXP: xp,
    targetXP: target
  };
}

// Match XP trigger
function applyMatchXP(currentXP, currentLevel, isWinner) {
  const earnedXP = isWinner ? 30 : 0;
  return addXP(currentXP, currentLevel, earnedXP);
}
```

---

## 2. Dynamic Multiplayer Coin Economy

### Shared Pot & Payout Rules
- **Lobby Entry Fee Sequence:** `100 → 200 → 500 → 1000 → 2500 → 5000 → 10000`
- **Combined Pot:** $\text{Entry Fee} \times 2$
- **Winner Payout:** $\lfloor \text{Entry Fee} \times 1.9 \rfloor$ (Net +90 coins on 100 fee).
- **Loser Deduct:** $-\text{Entry Fee}$ (Net -100 coins on 100 fee).
- **Home Screen & Profile Sync:** Coins, Level, XP progress bar, Wins, Losses, and Avg win rate update synchronously via real-time WebSocket `match_result` broadcasts and optimistic state updates.

---

## 3. Item #25: Unified Match-End Stat Transaction & Mongo Persistence

- **Database Identifier Resolution (`findPlayerDoc`):** Winner and loser player documents are resolved using `findPlayerDoc(identifier)` supporting `userId` (ObjectId / String), `_id` (ObjectId / String), and `username`.
- **Atomic Match-End Updates:**
  - **Winner:** `wins += 1`, `coins += prizeCoins`, `gamesPlayed += 1`, `averageScore = (wins / (wins + losses)) * 100`, `xp` & `level` via `applyMatchXP(xp, level, true)`.
  - **Loser:** `losses += 1`, `coins = max(0, coins - entryFee)`, `gamesPlayed += 1`, `averageScore = (wins / (wins + losses)) * 100`, `xp` & `level` via `applyMatchXP(xp, level, false)`.
- **Immediate Broadcast:** `io.to(roomId).emit("match_result", outcomePayload)` delivers the complete database transaction payload back to both clients.
- **Client Synchronization:** `PlayerProvider` updates all fields simultaneously on `match_result` and optimistic completion in `RestartOverlay`.
