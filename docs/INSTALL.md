# Installer Pinguin sur un Mac

Mascotte pingouin pour macOS 14+ avec chat OpenAI.

## Télécharger

Récupère **Pinguin-1.1.0-macOS.dmg** ou **.zip** depuis [GitHub Releases](https://github.com/Sekoya88/pinguin/releases) (ou le fichier envoyé par le développeur).

## Installation

1. Ouvre le **.dmg** (ou dézippe le .zip).
2. Glisse **Pinguin** dans le dossier **Applications**.
3. **Premier lancement** (app non notarisée, gratuite) :
   - Clic droit sur Pinguin → **Ouvrir**
   - Confirme **Ouvrir** dans la boîte de dialogue  
   *(Ou : Réglages Système → Confidentialité et sécurité → Ouvrir quand même)*

## Clé API OpenAI (obligatoire pour le chat)

Tu dois avoir une clé sur [platform.openai.com](https://platform.openai.com/api-keys).

### Option A — Réglages (simple)

1. Lance Pinguin.
2. Clique sur **🐧** dans la barre de menu → **Réglages…**
3. Colle ta clé → **Enregistrer** → **Tester**

### Option B — Fichier `.env`

1. Copie le fichier `env.example` du DMG.
2. Renomme-le en `.env` et place-le ici :

```
~/Library/Application Support/Pinguin/.env
```

3. Édite avec ta clé :

```env
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-4o-mini
```

4. Relance Pinguin.

## Utilisation

| Action | Effet |
|--------|--------|
| Double-clic sur le pingouin | Ouvre le chat |
| Glisser le pingouin | Déplace la mascotte |
| Menu bar 🐧 | Afficher / masquer, réglages, quitter |
| ⌘Q | Quitter |

## Dépannage

**« Pinguin est endommagé » / ne s’ouvre pas**  
→ Clic droit → Ouvrir (voir ci-dessus). Ce n’est pas un virus : l’app n’est pas signée Apple (distribution gratuite).

**Chat : quota ou clé invalide**  
→ Vérifie ta facturation OpenAI ou utilise OpenRouter dans `.env` :

```env
OPENAI_BASE_URL=https://openrouter.ai/api/v1
OPENAI_API_KEY=sk-or-...
```

**Pas de pingouin visible**  
→ Menu bar 🐧 → Afficher le pingouin.

## Confidentialité

- Ta clé API reste sur **ton Mac** (Trousseau ou fichier `.env` local).
- Aucune clé n’est incluse dans l’application téléchargée.
