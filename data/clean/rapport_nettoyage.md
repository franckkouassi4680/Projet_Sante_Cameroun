# Rapport de nettoyage - Sante Cameroun

- Lignes avant nettoyage : 10300
- Doublons stricts supprimes : 296
- Lignes a region non identifiable supprimees : 0
- Lignes apres nettoyage : 10000
- Taux de conservation : 97.1%

## Corrections appliquees
- Region reconstruite/corrigee a partir du district (mapping officiel 10 regions)
- Genre standardise (Male/male/M/Masculin -> Homme ; Female/female/F/Feminin -> Femme)
- Dates unifiees (AAAA-MM-JJ et JJ/MM/AAAA -> objet Date)
- Ages hors intervalle [0, 110] invalidee (NA)
- Couts negatifs ou > 200 (valeurs sentinelles 9999 / 50000 / -100) invalidee (NA)
- Diagnostic manquant recode en categorie explicite 'Non renseigné'
- Statut d'assurance manquant recode en categorie explicite 'Non renseigné'
- Doublons stricts et doublons logiques (meme patient/date/centre) supprimes
