// Store listing texts of Purlword in every language the game speaks (2026-12-23, version 1.0.16).
// node listing-translations.js  -> rewrites ../listing.json "languages" (en-US first), then run
// tools/store/export-listing-csv.ps1 -Game purlword for the review CSV.
// Honesty rules (Play metadata policy): themed boards and the word book's families exist in English
// only; Arabic and Hindi definitions are in English; ads are disclosed; no ranking claims, no emoji.
const fs = require("fs"), path = require("path");
const FILE = path.join(__dirname, "..", "listing.json");

const EN = {
  title: "Purlword: Word Puzzle Game",
  shortDescription: "Slide the letters, make words, train your brain! A new word puzzle every day.",
  fullDescription: [
    "Love word games? Purlword is a relaxing word puzzle game for your brain: slide the letters, make words and light up the board. Play offline, at your own pace, with a new daily word puzzle.",
    "",
    "Rows of letters hang on a little loom. Every column is a loop of letters that slides up and down, and every row slides left and right. Slide them until every row reads a word, and the whole board lights up in honey gold.",
    "",
    "HOW TO PLAY",
    "• Drag a column up or down. Letters that leave the bottom come back at the top.",
    "• A row turns gold the moment it reads a word.",
    "• Make every row a word to win. Do it in the fewest moves for three stars.",
    "• Any real word counts, not only the one we had in mind, and finding one nobody planned earns a bonus.",
    "",
    "WHY YOU'LL LOVE IT",
    "• Play in 10 languages: English, French, Arabic, Spanish, German, Portuguese, Italian, Hindi, Chinese and Japanese, with real word puzzles in each.",
    "• A new daily puzzle, the same for everyone, with a spoiler-free result to share.",
    "• Travel a living map, from dawn to night, with new twists as you go (themed boards in English: animals, kitchen, garden, travel, weather, music).",
    "• Every star you earn adds a stitch to your tapestry. Finish a picture and start the next one.",
    "• A word book of every bonus word you find, with a short definition for each.",
    "• Undo, hints, and Purl, a cheerful yarn ball, to help when you are stuck.",
    "• Past puzzles from the last four weeks, and a streak you can protect.",
    "• Dress up Purl, your tiles and the background in the style shop.",
    "• A clean glass design, gentle sounds and music, large letters and high contrast options, calm animations.",
    "• No timer, no pressure, no account. Plays offline; rewards are collected when you are back online.",
    "",
    "Free to play. Contains ads: rewarded videos are always your choice; short ads may appear between levels and a small banner sits under the board and on some menu pages.",
    "",
    "English definitions from WordNet 3.0, Copyright 2006 by Princeton University. Other languages: word lists and definitions from Wiktionary and FrequencyWords (OpenSubtitles), CC BY-SA 4.0."
  ],
  releaseNotes: "Version 1.0.16\nPurlword, more refined than ever.\n• A richer Style Shop: 93 styles, from ruby and diamond to the legendary Royal crown.\n• A world of words: 10 languages, from menus to puzzles, with a far richer vocabulary in 9 of them.\n• Silky smooth: the map glides under your finger and your phone works less.\n• Word Rush: keep the thrill going with 30 extra seconds (optional video).\n• Fixed: the coins you earn from videos are now saved instantly, even if you close the game right away.",
  captions: ["Slide the letters,\n*light up words!*","Every row\n*becomes a word*","Few moves,\n*three stars!*","Explore\n*a living map*","Race the clock in\n*Word Rush*","A fresh puzzle\n*every day*","*93 styles*\nto collect","Tap a word,\n*learn its meaning*"]
};

const FR = {
  title: "Purlword : Jeu de mots",
  shortDescription: "Glissez les lettres, formez des mots ! Un jeu de lettres relaxant chaque jour.",
  fullDescription: [
    "Vous aimez les jeux de mots ? Purlword est un jeu de lettres relaxant qui fait travailler vos méninges : faites glisser les lettres, formez des mots et illuminez le plateau. Jouez hors ligne, à votre rythme, avec un nouveau puzzle de mots chaque jour.",
    "",
    "Des rangées de lettres sont tendues sur un petit métier à tisser. Chaque colonne est une boucle de lettres qui glisse vers le haut ou vers le bas, et chaque ligne glisse à gauche ou à droite. Faites-les glisser jusqu'à ce que chaque ligne forme un mot : tout le plateau s'illumine alors couleur miel.",
    "",
    "COMMENT JOUER",
    "• Faites glisser une colonne vers le haut ou vers le bas. Les lettres qui sortent en bas reviennent en haut.",
    "• Une ligne devient dorée dès qu'elle forme un mot.",
    "• Formez un mot sur chaque ligne pour gagner. Faites-le en un minimum de coups pour trois étoiles.",
    "• Tout vrai mot compte, pas seulement celui prévu, et un mot que personne n'avait prévu rapporte un bonus.",
    "",
    "POURQUOI VOUS ALLEZ ADORER",
    "• Jouez en 10 langues : français, anglais, arabe, espagnol, allemand, portugais, italien, hindi, chinois et japonais, avec de vrais puzzles de mots dans chacune.",
    "• Un nouveau puzzle du jour, le même pour tous, avec un résultat à partager sans rien dévoiler.",
    "• Parcourez une carte vivante, de l'aube à la nuit, avec de nouvelles variantes au fil des niveaux.",
    "• Chaque étoile gagnée ajoute une maille à votre tapisserie. Terminez une image et commencez la suivante.",
    "• Un carnet de tous les mots bonus trouvés, avec une courte définition pour chacun.",
    "• Annuler, des indices, et Purl, une pelote de laine joyeuse, pour vous aider quand vous bloquez.",
    "• Les puzzles des quatre dernières semaines, et une série de jours à protéger.",
    "• Habillez Purl, vos tuiles et le fond dans la boutique de styles.",
    "• Un design épuré en verre, des sons et une musique doux, grandes lettres et contraste élevé, animations calmes.",
    "• Pas de chrono, pas de pression, pas de compte. Jouable hors ligne ; les récompenses sont créditées à votre retour en ligne.",
    "",
    "Gratuit. Contient des publicités : les vidéos récompensées sont toujours votre choix ; de courtes publicités peuvent apparaître entre les niveaux et une petite bannière se trouve sous le plateau et sur certaines pages de menu.",
    "",
    "Listes de mots et définitions en français : Wiktionnaire et FrequencyWords (OpenSubtitles), CC BY-SA 4.0. Définitions anglaises : WordNet 3.0, Copyright 2006 Princeton University."
  ],
  releaseNotes: "Version 1.0.16\nPurlword, plus raffiné que jamais.\n• Une Boutique somptueuse : 93 styles, du rubis au diamant, jusqu'à la couronne Royale.\n• Un monde de mots : 10 langues, des menus aux puzzles, et un vocabulaire bien plus riche.\n• Une fluidité soyeuse : la carte glisse sous le doigt et votre téléphone travaille moins.\n• Course aux mots : prolongez le frisson de 30 secondes (vidéo facultative).\n• Corrigé : les pièces gagnées en vidéo sont enregistrées aussitôt, même si vous fermez le jeu.",
  captions: ["Glissez les lettres,\n*illuminez les mots !*","Chaque ligne\n*devient un mot*","Peu de coups,\n*trois étoiles !*","Explorez\n*une carte vivante*","Battez le chrono :\n*Course aux mots*","Un nouveau puzzle\n*chaque jour*","*93 styles*\nà collectionner","Touchez un mot,\n*découvrez son sens*"]
};

const ES = {
  title: "Purlword: Juego de palabras",
  shortDescription: "¡Desliza las letras y forma palabras! Un juego mental relajante para cada día.",
  fullDescription: [
    "¿Te gustan los juegos de palabras? Purlword es un juego mental relajante: desliza las letras, forma palabras e ilumina el tablero. Juega sin conexión, a tu ritmo, con un nuevo reto de palabras cada día.",
    "",
    "Filas de letras cuelgan de un pequeño telar. Cada columna es un bucle de letras que se desliza arriba y abajo, y cada fila se desliza a izquierda y derecha. Deslízalas hasta que cada fila forme una palabra y todo el tablero se ilumine en color miel.",
    "",
    "CÓMO SE JUEGA",
    "• Arrastra una columna hacia arriba o hacia abajo. Las letras que salen por abajo vuelven por arriba.",
    "• Una fila se vuelve dorada en cuanto forma una palabra.",
    "• Forma una palabra en cada fila para ganar. Hazlo con el mínimo de movimientos para conseguir tres estrellas.",
    "• Vale cualquier palabra real, no solo la prevista, y encontrar una que nadie había planeado da un bonus.",
    "",
    "POR QUÉ TE VA A ENCANTAR",
    "• Juega en 10 idiomas: español, inglés, francés, árabe, alemán, portugués, italiano, hindi, chino y japonés, con puzles de palabras reales en cada uno.",
    "• Un nuevo puzle diario, el mismo para todos, con un resultado para compartir sin destripar nada.",
    "• Recorre un mapa lleno de vida, del amanecer a la noche, con nuevos giros a medida que avanzas.",
    "• Cada estrella que ganas añade una puntada a tu tapiz. Termina un dibujo y empieza el siguiente.",
    "• Un libro con todas las palabras bonus que encuentras, con una breve definición de cada una.",
    "• Deshacer, pistas y Purl, un alegre ovillo de lana, para ayudarte cuando te atascas.",
    "• Los puzles de las últimas cuatro semanas y una racha que puedes proteger.",
    "• Viste a Purl, tus fichas y el fondo en la tienda de estilos.",
    "• Un diseño limpio de cristal, sonidos y música suaves, letras grandes, alto contraste y animaciones tranquilas.",
    "• Sin cronómetro, sin presión, sin cuenta. Se juega sin conexión; las recompensas se cobran al volver a conectarte.",
    "",
    "Gratis. Contiene anuncios: los vídeos con recompensa son siempre opcionales; pueden aparecer anuncios breves entre niveles y un pequeño banner bajo el tablero y en algunas páginas de menú.",
    "",
    "Listas de palabras y definiciones en español: Wikcionario y FrequencyWords (OpenSubtitles), CC BY-SA 4.0. Definiciones en inglés: WordNet 3.0, Copyright 2006 Princeton University."
  ],
  releaseNotes: "Versión 1.0.16\nPurlword, más refinado que nunca.\n• Una tienda más lujosa: 93 estilos, del rubí al diamante y la corona Real.\n• Un mundo de palabras: 10 idiomas, de los menús a los puzles, y un vocabulario mucho más rico.\n• Suavidad de seda: el mapa se desliza bajo tu dedo y tu teléfono trabaja menos.\n• Carrera de palabras: alarga la emoción 30 segundos (vídeo opcional).\n• Corregido: las monedas ganadas con vídeos se guardan al instante, aunque cierres el juego.",
  captions: ["Desliza las letras,\n*¡ilumina palabras!*","Cada fila\n*será una palabra*","Pocos movimientos,\n*¡tres estrellas!*","Explora\n*un mapa vivo*","Contra el reloj:\n*Carrera de palabras*","Un reto nuevo\n*cada día*","*93 estilos*\npara coleccionar","Toca una palabra,\n*descubre qué significa*"]
};

const DE = {
  title: "Purlword: Wortspiel & Rätsel",
  shortDescription: "Buchstaben schieben, Wörter bilden! Entspanntes Worträtsel für jeden Tag.",
  fullDescription: [
    "Du magst Wortspiele? Purlword ist ein entspanntes Worträtsel und Gehirnjogging zugleich: Schiebe Buchstaben, bilde Wörter und bring das Brett zum Leuchten. Spiele offline, in deinem Tempo, mit einem neuen Worträtsel jeden Tag.",
    "",
    "Reihen von Buchstaben hängen an einem kleinen Webstuhl. Jede Spalte ist eine Schleife aus Buchstaben, die nach oben und unten gleitet, und jede Zeile gleitet nach links und rechts. Schiebe sie, bis jede Zeile ein Wort ergibt, und das ganze Brett leuchtet honiggolden.",
    "",
    "SO WIRD GESPIELT",
    "• Ziehe eine Spalte nach oben oder unten. Buchstaben, die unten hinausgleiten, kommen oben wieder herein.",
    "• Eine Zeile wird golden, sobald sie ein Wort ergibt.",
    "• Mache jede Zeile zu einem Wort, um zu gewinnen. Mit möglichst wenigen Zügen gibt es drei Sterne.",
    "• Jedes echte Wort zählt, nicht nur das geplante, und ein Wort, das niemand geplant hat, bringt einen Bonus.",
    "",
    "DARUM WIRST DU ES LIEBEN",
    "• Spiele in 10 Sprachen: Deutsch, Englisch, Französisch, Arabisch, Spanisch, Portugiesisch, Italienisch, Hindi, Chinesisch und Japanisch, mit echten Worträtseln in jeder Sprache.",
    "• Jeden Tag ein neues Rätsel, für alle gleich, mit einem Ergebnis zum Teilen ohne Spoiler.",
    "• Reise über eine lebendige Karte, vom Morgengrauen bis in die Nacht, mit neuen Kniffen unterwegs.",
    "• Jeder Stern fügt deinem Wandteppich eine Masche hinzu. Vollende ein Bild und beginne das nächste.",
    "• Ein Wörterbuch aller gefundenen Bonuswörter, jeweils mit einer kurzen Erklärung.",
    "• Rückgängig, Hinweise und Purl, ein fröhliches Wollknäuel, helfen dir, wenn du nicht weiterkommst.",
    "• Rätsel der letzten vier Wochen und eine Serie, die du schützen kannst.",
    "• Gestalte Purl, deine Steine und den Hintergrund im Stil-Shop.",
    "• Ein klares Glas-Design, sanfte Klänge und Musik, große Buchstaben, hoher Kontrast und ruhige Animationen.",
    "• Kein Zeitdruck, kein Stress, kein Konto. Offline spielbar; Belohnungen werden gutgeschrieben, sobald du wieder online bist.",
    "",
    "Kostenlos. Enthält Werbung: Videos mit Belohnung sind immer freiwillig; zwischen Levels kann kurze Werbung erscheinen, und ein kleines Banner befindet sich unter dem Brett und auf einigen Menüseiten.",
    "",
    "Deutsche Wortlisten und Erklärungen: Wiktionary und FrequencyWords (OpenSubtitles), CC BY-SA 4.0. Englische Definitionen: WordNet 3.0, Copyright 2006 Princeton University."
  ],
  releaseNotes: "Version 1.0.16\nPurlword, edler denn je.\n• Ein edlerer Stil-Shop: 93 Stile, von Rubin und Diamant bis zur Königskrone.\n• Eine Welt voller Wörter: 10 Sprachen, von den Menüs bis zu den Rätseln, mit viel reicherem Wortschatz.\n• Seidenweich: Die Karte gleitet unter deinem Finger und dein Handy arbeitet weniger.\n• Wort-Sprint: 30 Sekunden mehr Nervenkitzel (freiwilliges Video).\n• Behoben: Münzen aus Videos werden sofort gespeichert, auch wenn du das Spiel gleich schließt.",
  captions: ["Buchstaben schieben,\n*Wörter leuchten!*","Jede Zeile\n*wird ein Wort*","Wenige Züge,\n*drei Sterne!*","Entdecke\n*eine lebendige Karte*","Gegen die Uhr:\n*Wort-Sprint*","Jeden Tag\n*ein neues Rätsel*","*93 Styles*\nzum Sammeln","Wort antippen,\n*Bedeutung lernen*"]
};

const PT = {
  title: "Purlword: Jogo de palavras",
  shortDescription: "Deslize as letras e forme palavras! Um jogo relaxante para exercitar a mente.",
  fullDescription: [
    "Gosta de jogos de palavras? Purlword é um jogo relaxante para exercitar a mente: deslize as letras, forme palavras e ilumine o tabuleiro. Jogue offline, no seu ritmo, com um novo desafio de palavras todos os dias.",
    "",
    "Fileiras de letras pendem de um pequeno tear. Cada coluna é um laço de letras que desliza para cima e para baixo, e cada linha desliza para a esquerda e para a direita. Deslize-as até cada linha formar uma palavra, e o tabuleiro inteiro brilha em dourado mel.",
    "",
    "COMO JOGAR",
    "• Arraste uma coluna para cima ou para baixo. As letras que saem por baixo voltam por cima.",
    "• Uma linha fica dourada assim que forma uma palavra.",
    "• Forme uma palavra em cada linha para vencer. Faça isso com o mínimo de jogadas para ganhar três estrelas.",
    "• Qualquer palavra real vale, não só a prevista, e encontrar uma que ninguém planejou dá um bônus.",
    "",
    "POR QUE VOCÊ VAI ADORAR",
    "• Jogue em 10 idiomas: português, inglês, francês, árabe, espanhol, alemão, italiano, hindi, chinês e japonês, com quebra-cabeças de palavras reais em cada um.",
    "• Um novo desafio diário, igual para todos, com um resultado para compartilhar sem spoilers.",
    "• Percorra um mapa cheio de vida, do amanhecer à noite, com novas surpresas pelo caminho.",
    "• Cada estrela conquistada acrescenta um ponto à sua tapeçaria. Termine uma imagem e comece a próxima.",
    "• Um caderno com todas as palavras bônus encontradas, com uma breve definição de cada uma.",
    "• Desfazer, dicas e Purl, um alegre novelo de lã, para ajudar quando você empacar.",
    "• Desafios das últimas quatro semanas e uma sequência que você pode proteger.",
    "• Vista o Purl, suas peças e o fundo na loja de estilos.",
    "• Um design limpo de vidro, sons e música suaves, letras grandes, alto contraste e animações calmas.",
    "• Sem cronômetro, sem pressão, sem conta. Funciona offline; as recompensas são creditadas quando você voltar a ficar online.",
    "",
    "Grátis. Contém anúncios: vídeos premiados são sempre sua escolha; anúncios curtos podem aparecer entre os níveis e um pequeno banner fica sob o tabuleiro e em algumas páginas de menu.",
    "",
    "Listas de palavras e definições em português: Wikcionário e FrequencyWords (OpenSubtitles), CC BY-SA 4.0. Definições em inglês: WordNet 3.0, Copyright 2006 Princeton University."
  ],
  releaseNotes: "Versão 1.0.16\nPurlword, mais refinado do que nunca.\n• Uma loja mais luxuosa: 93 estilos, do rubi ao diamante e à coroa Real.\n• Um mundo de palavras: 10 idiomas, dos menus aos desafios, e um vocabulário muito mais rico.\n• Suave como seda: o mapa desliza sob o dedo e o celular trabalha menos.\n• Corrida de Palavras: prolongue a emoção por 30 segundos (vídeo opcional).\n• Corrigido: as moedas ganhas com vídeos são salvas na hora, mesmo se você fechar o jogo.",
  captions: ["Deslize as letras,\n*ilumine palavras!*","Cada linha\n*vira uma palavra*","Poucas jogadas,\n*três estrelas!*","Explore\n*um mapa vivo*","Contra o relógio:\n*Corrida de Palavras*","Um novo desafio\n*todos os dias*","*93 estilos*\npara colecionar","Toque na palavra,\n*descubra o significado*"]
};
// European Portuguese: a few words differ
const ptPT = (s) => s.replace(/desliza sob o dedo e o celular/g, "desliza sob o dedo e o telemóvel").replace(/são salvas na hora, mesmo se você fechar o jogo/g, "são guardadas de imediato, mesmo que feche o jogo").replace(/o mapa rola com suavidade e o celular/g, "o mapa desliza com suavidade e o telemóvel").replace(/no seu ritmo/g, "ao seu ritmo").replace(/planejou/g, "planeou").replace(/bônus/g, "bónus").replace(/empacar/g, "ficar preso").replace(/compartilhar/g, "partilhar").replace(/cronômetro/g, "cronómetro").replace(/Configurações/g, "Definições").replace(/você voltar a ficar online/g, "voltar a estar online").replace(/quando você /g, "quando ").replace(/POR QUE VOCÊ VAI ADORAR/g, "PORQUE VAI ADORAR").replace(/sua escolha/g, "uma escolha sua").replace(/suas estrelas/g, "as suas estrelas").replace(/sua tapeçaria/g, "a sua tapeçaria").replace(/suas peças/g, "as suas peças").replace(/seu tabuleiro/g, "o seu tabuleiro").replace(/que você pode/g, "que pode").replace(/até o próximo/g, "até ao próximo");

const IT = {
  title: "Purlword: Giochi di parole",
  shortDescription: "Fai scorrere le lettere e forma parole! Un gioco rilassante per la mente.",
  fullDescription: [
    "Ami i giochi di parole? Purlword è un gioco di lettere rilassante che tiene la mente in allenamento: fai scorrere le lettere, forma parole e illumina la plancia. Gioca offline, al tuo ritmo, con una nuova sfida di parole ogni giorno.",
    "",
    "File di lettere sono appese a un piccolo telaio. Ogni colonna è un anello di lettere che scorre su e giù, e ogni riga scorre a sinistra e a destra. Falle scorrere finché ogni riga forma una parola, e tutta la plancia si illumina color miele.",
    "",
    "COME SI GIOCA",
    "• Trascina una colonna su o giù. Le lettere che escono in basso rientrano in alto.",
    "• Una riga diventa dorata appena forma una parola.",
    "• Forma una parola su ogni riga per vincere. Fallo con il minor numero di mosse per tre stelle.",
    "• Vale ogni parola vera, non solo quella prevista, e trovarne una che nessuno aveva previsto dà un bonus.",
    "",
    "PERCHÉ TI PIACERÀ",
    "• Gioca in 10 lingue: italiano, inglese, francese, arabo, spagnolo, tedesco, portoghese, hindi, cinese e giapponese, con veri puzzle di parole in ognuna.",
    "• Un nuovo puzzle ogni giorno, uguale per tutti, con un risultato da condividere senza spoiler.",
    "• Viaggia su una mappa piena di vita, dall'alba alla notte, con nuove varianti lungo il cammino.",
    "• Ogni stella guadagnata aggiunge un punto al tuo arazzo. Completa un'immagine e inizia la successiva.",
    "• Un quaderno con tutte le parole bonus trovate, ciascuna con una breve definizione.",
    "• Annulla, suggerimenti e Purl, un allegro gomitolo di lana, per aiutarti quando sei bloccato.",
    "• I puzzle delle ultime quattro settimane e una serie da proteggere.",
    "• Vesti Purl, le tue tessere e lo sfondo nel negozio di stili.",
    "• Un design pulito in vetro, suoni e musica delicati, lettere grandi, contrasto elevato e animazioni tranquille.",
    "• Niente timer, niente fretta, nessun account. Si gioca offline; le ricompense arrivano quando torni online.",
    "",
    "Gratis. Contiene pubblicità: i video con premio sono sempre una tua scelta; brevi annunci possono apparire tra i livelli e un piccolo banner si trova sotto la plancia e in alcune pagine dei menu.",
    "",
    "Liste di parole e definizioni in italiano: Wikizionario e FrequencyWords (OpenSubtitles), CC BY-SA 4.0. Definizioni inglesi: WordNet 3.0, Copyright 2006 Princeton University."
  ],
  releaseNotes: "Versione 1.0.16\nPurlword, più raffinato che mai.\n• Un negozio più ricco: 93 stili, dal rubino al diamante fino alla corona Reale.\n• Un mondo di parole: 10 lingue, dai menu ai puzzle, e un vocabolario molto più ricco.\n• Fluido come la seta: la mappa scivola sotto il dito e il telefono lavora meno.\n• Corsa di parole: prolunga l'emozione di 30 secondi (video facoltativo).\n• Corretto: le monete vinte con i video vengono salvate subito, anche se chiudi il gioco.",
  captions: ["Sposta le lettere,\n*accendi le parole!*","Ogni riga\n*diventa una parola*","Poche mosse,\n*tre stelle!*","Esplora\n*una mappa viva*","Contro il tempo:\n*Corsa di parole*","Un nuovo puzzle\n*ogni giorno*","*93 stili*\nda collezionare","Tocca una parola,\n*scopri il significato*"]
};

const AR = {
  title: "Purlword: لعبة كلمات وألغاز",
  shortDescription: "حرّك الحروف وكوّن الكلمات! لعبة كلمات وذكاء هادئة مع لغز جديد كل يوم.",
  fullDescription: [
    "هل تحب ألعاب الكلمات؟ Purlword لعبة كلمات وذكاء هادئة تنشّط ذهنك: حرّك الحروف، كوّن الكلمات، وأضئ اللوحة. العب بدون إنترنت وعلى مهلك، مع لغز كلمات جديد كل يوم.",
    "",
    "صفوف من الحروف معلّقة على نول صغير. كل عمود حلقة من الحروف تنزلق إلى الأعلى والأسفل، وكل صف ينزلق يمينًا ويسارًا. حرّكها حتى يصبح كل صف كلمة، فتضيء اللوحة كلها بلون العسل الذهبي.",
    "",
    "طريقة اللعب",
    "• اسحب عمودًا إلى الأعلى أو الأسفل. الحروف التي تخرج من الأسفل تعود من الأعلى.",
    "• يتحول الصف إلى اللون الذهبي فور أن يصبح كلمة.",
    "• اجعل كل صف كلمة لتفوز. افعل ذلك بأقل عدد من الحركات لتحصل على ثلاث نجوم.",
    "• كل كلمة حقيقية تُحسب، وليس فقط الكلمة المقصودة، والعثور على كلمة لم يخطط لها أحد يمنحك مكافأة.",
    "",
    "لماذا ستحبها",
    "• العب بعشر لغات: العربية والإنجليزية والفرنسية والإسبانية والألمانية والبرتغالية والإيطالية والهندية والصينية واليابانية، مع ألغاز كلمات حقيقية في كل لغة. تعريفات الكلمات العربية باللغة الإنجليزية.",
    "• لغز جديد كل يوم، نفسه للجميع، مع نتيجة يمكنك مشاركتها دون كشف الحل.",
    "• تجوّل في خريطة نابضة بالحياة، من الفجر حتى الليل، مع تحديات جديدة على الطريق.",
    "• كل نجمة تكسبها تضيف غرزة إلى سجّادتك. أكمل صورة وابدأ التالية.",
    "• دفتر لكل الكلمات الإضافية التي تجدها، مع تعريف قصير لكل منها.",
    "• تراجع وتلميحات، وبيرل، كرة الصوف المرحة، لمساعدتك عندما تتوقف.",
    "• ألغاز الأسابيع الأربعة الماضية، وسلسلة أيام يمكنك حمايتها.",
    "• زيّن بيرل والمربعات والخلفية في متجر الأنماط.",
    "• تصميم زجاجي أنيق، أصوات وموسيقى هادئة، حروف كبيرة وتباين عالٍ، وحركات هادئة.",
    "• بلا مؤقت، بلا ضغط، بلا حساب. تعمل دون اتصال؛ وتُضاف المكافآت عند عودتك إلى الإنترنت.",
    "",
    "مجانية. تحتوي على إعلانات: مقاطع الفيديو بمكافأة اختيارية دائمًا؛ قد تظهر إعلانات قصيرة بين المستويات، ويوجد شريط إعلاني صغير أسفل اللوحة وفي بعض صفحات القوائم.",
    "",
    "قوائم الكلمات العربية وتعريفاتها: ويكاموس الإنجليزي (Wiktionary) وFrequencyWords (OpenSubtitles)، برخصة CC BY-SA 4.0. التعريفات الإنجليزية: WordNet 3.0، حقوق النشر 2006 لجامعة برينستون."
  ],
  releaseNotes: "الإصدار 1.0.16\nPurlword بأناقة لم تعهدها من قبل.\n• متجر أفخم: 93 مظهرًا، من الياقوت والألماس إلى التاج الملكي.\n• عالم من الكلمات: 10 لغات، من القوائم إلى الألغاز، ومفردات أغنى بكثير.\n• نعومة كالحرير: الخريطة تنساب تحت إصبعك وهاتفك يبذل جهدًا أقل.\n• سباق الكلمات: مدّد المتعة 30 ثانية إضافية (فيديو اختياري).\n• تم الإصلاح: العملات المكتسبة من الفيديو تُحفظ فورًا، حتى لو أغلقت اللعبة.",
  captions: ["حرّك الحروف\n*وأضئ الكلمات!*","كل صف\n*يصبح كلمة*","حركات قليلة\n*وثلاث نجوم!*","استكشف\n*خريطة حيّة*","تحدَّ الوقت في\n*سباق الكلمات*","لغز جديد\n*كل يوم*","*93 نمطًا*\nلتجمعها","المس كلمة\n*واكتشف معناها*"]
};

const HI = {
  title: "Purlword: शब्द पहेली गेम",
  shortDescription: "अक्षर खिसकाएँ, शब्द बनाएँ! दिमाग़ के लिए आरामदायक वर्ड गेम, हर दिन नई पहेली।",
  fullDescription: [
    "शब्दों के खेल पसंद हैं? Purlword एक आरामदायक शब्द पहेली गेम है जो दिमाग़ की कसरत कराता है: अक्षर खिसकाएँ, शब्द बनाएँ और बोर्ड को रोशन करें। ऑफ़लाइन खेलें, अपनी गति से, हर दिन एक नई शब्द पहेली के साथ।",
    "",
    "अक्षरों की पंक्तियाँ एक छोटे करघे पर लटकी हैं। हर कॉलम अक्षरों का एक घेरा है जो ऊपर-नीचे खिसकता है, और हर पंक्ति बाएँ-दाएँ खिसकती है। इन्हें तब तक खिसकाएँ जब तक हर पंक्ति एक शब्द न बन जाए, और पूरा बोर्ड सुनहरे शहद जैसा चमक उठे।",
    "",
    "कैसे खेलें",
    "• किसी कॉलम को ऊपर या नीचे खींचें। नीचे से निकलने वाले अक्षर ऊपर से वापस आते हैं।",
    "• कोई पंक्ति शब्द बनते ही सुनहरी हो जाती है।",
    "• जीतने के लिए हर पंक्ति को शब्द बनाएँ। तीन सितारों के लिए कम से कम चालों में करें।",
    "• हर असली शब्द गिना जाता है, सिर्फ़ तय किया हुआ नहीं, और ऐसा शब्द ढूँढने पर जो किसी ने नहीं सोचा था, बोनस मिलता है।",
    "",
    "आपको यह क्यों पसंद आएगा",
    "• 10 भाषाओं में खेलें: हिन्दी, अंग्रेज़ी, फ़्रेंच, अरबी, स्पेनिश, जर्मन, पुर्तगाली, इतालवी, चीनी और जापानी, हर भाषा में असली शब्द पहेलियों के साथ। हिन्दी शब्दों के अर्थ अंग्रेज़ी में हैं।",
    "• हर दिन एक नई पहेली, सबके लिए एक जैसी, और बिना हल बताए शेयर करने लायक नतीजा।",
    "• सुबह से रात तक एक जीवंत नक्शे पर सफ़र करें, रास्ते में नए मोड़ों के साथ।",
    "• हर जीता हुआ सितारा आपकी कढ़ाई में एक टाँका जोड़ता है। एक चित्र पूरा करें और अगला शुरू करें।",
    "• आपके ढूँढे हर बोनस शब्द की एक किताब, हर शब्द के छोटे अर्थ के साथ।",
    "• पूर्ववत करें, संकेत, और पर्ल, ऊन का एक खुशमिज़ाज गोला, जब आप अटक जाएँ।",
    "• पिछले चार हफ़्तों की पहेलियाँ, और एक लगातार सिलसिला जिसे आप बचा सकते हैं।",
    "• स्टाइल शॉप में पर्ल, अपनी टाइलें और पृष्ठभूमि सजाएँ।",
    "• साफ़-सुथरा काँच जैसा डिज़ाइन, हल्की आवाज़ें और संगीत, बड़े अक्षर, ज़्यादा कंट्रास्ट और शांत एनिमेशन।",
    "• कोई टाइमर नहीं, कोई दबाव नहीं, कोई खाता नहीं। ऑफ़लाइन खेलें; इनाम ऑनलाइन लौटने पर मिलते हैं।",
    "",
    "मुफ़्त। इसमें विज्ञापन हैं: इनाम वाले वीडियो हमेशा आपकी मर्ज़ी हैं; स्तरों के बीच छोटे विज्ञापन दिख सकते हैं और बोर्ड के नीचे व कुछ मेनू पेजों पर एक छोटा बैनर रहता है।",
    "",
    "हिन्दी शब्द सूचियाँ और अर्थ: अंग्रेज़ी Wiktionary और FrequencyWords (OpenSubtitles), CC BY-SA 4.0। अंग्रेज़ी अर्थ: WordNet 3.0, Copyright 2006 Princeton University।"
  ],
  releaseNotes: "संस्करण 1.0.16\nPurlword, पहले से कहीं ज़्यादा शानदार।\n• और शानदार स्टाइल शॉप: माणिक और हीरे से शाही ताज तक 93 स्टाइल।\n• शब्दों की दुनिया: मेनू से पहेलियों तक 10 भाषाएँ, और कहीं समृद्ध शब्द-भंडार।\n• रेशम-सी सहजता: मैप उंगली के नीचे फिसलता है और फ़ोन पर कम भार पड़ता है।\n• वर्ड रश: रोमांच को 30 सेकंड और बढ़ाएँ (वैकल्पिक वीडियो)।\n• ठीक किया गया: वीडियो से मिले सिक्के तुरंत सेव होते हैं, भले ही आप गेम बंद कर दें।",
  captions: ["अक्षर खिसकाएँ,\n*शब्द जगमगाएँ!*","हर पंक्ति\n*बने एक शब्द*","कम चालें,\n*तीन सितारे!*","घूमें\n*एक जीवंत नक्शा*","समय से मुकाबला:\n*वर्ड रश*","नई पहेली\n*हर दिन*","*93 स्टाइल*\nइकट्ठा करें","शब्द छुएँ,\n*उसका अर्थ जानें*"]
};

const ZH = {
  title: "Purlword：拼词文字游戏",
  shortDescription: "滑动文字，拼出词语！轻松益智的文字游戏，每天一道新谜题。",
  fullDescription: [
    "喜欢文字游戏吗？Purlword 是一款轻松的益智拼词游戏：滑动文字、拼出词语、点亮棋盘，动动脑筋。支持离线畅玩，节奏由你掌握，每天都有新的文字谜题。",
    "",
    "一行行字挂在一台小小的织布机上。每一列都是一圈可以上下滑动的字，每一行都可以左右滑动。滑动它们，直到每一行都组成一个词，整个棋盘就会亮起蜂蜜般的金色。",
    "",
    "玩法",
    "• 向上或向下拖动一列。从底部滑出的字会从顶部回来。",
    "• 一行一旦组成词语，就会变成金色。",
    "• 让每一行都成为词语即可过关。用最少的步数完成可获得三颗星。",
    "• 任何真实的词语都算数，不只是预设的那个；找到没人预料到的词还能获得奖励。",
    "",
    "你会爱上它的理由",
    "• 支持 10 种语言：中文、英语、法语、阿拉伯语、西班牙语、德语、葡萄牙语、意大利语、印地语和日语，每种语言都有真正的文字谜题。中文以简体字呈现，每块方块一个汉字。",
    "• 每天一道新谜题，所有人相同，还能分享不剧透的成绩。",
    "• 在生机勃勃的地图上从清晨走到夜晚，一路解锁新玩法。",
    "• 每获得一颗星，你的挂毯就多织一针。完成一幅图案，再开始下一幅。",
    "• 单词本收录你找到的每个奖励词，并附简短释义。",
    "• 撤销、提示，还有快乐的毛线球 Purl，在你卡住时帮你一把。",
    "• 过去四周的谜题，以及一段可以守护的连续打卡纪录。",
    "• 在风格商店装扮 Purl、方块和背景。",
    "• 简洁的玻璃风格设计，柔和的音效与音乐，大字号与高对比度选项，舒缓的动画。",
    "• 无计时、无压力、无需账号。可离线游玩；奖励会在你重新联网后到账。",
    "",
    "免费游戏。含广告：激励视频始终由你选择；关卡之间可能出现简短广告，棋盘下方及部分菜单页面有一个小横幅广告。",
    "",
    "中文词表与释义：维基词典（Wiktionary）与 FrequencyWords（OpenSubtitles），CC BY-SA 4.0。英文释义：WordNet 3.0，Copyright 2006 Princeton University。"
  ],
  releaseNotes: "版本 1.0.16\nPurlword，比以往更加精致。\n• 更奢华的风格商店：93 款风格，从红宝石、钻石到皇家王冠。\n• 文字世界：从菜单到谜题支持 10 种语言，词汇更加丰富。\n• 丝般顺滑：地图随指尖滑动，手机负担更小。\n• 单词冲刺：精彩再延长 30 秒（可选视频）。\n• 修复：观看视频获得的金币会立即保存，即使马上关闭游戏也不会丢失。",
  captions: ["滑动字块\n*点亮词语！*","每一行\n*都变成词语*","步数更少\n*三星到手！*","探索\n*生动的地图*","与时间赛跑\n*单词冲刺*","每天一道\n*全新谜题*","*93 种风格*\n等你收集","轻点词语\n*了解含义*"]
};

const JA = {
  title: "Purlword：単語パズルで脳トレ",
  shortDescription: "文字をスライドして言葉を作ろう！毎日遊べる、ゆったり脳トレ単語パズル。",
  fullDescription: [
    "言葉遊びが好きですか？Purlwordは、頭の体操になるゆったりした単語パズルです。文字をスライドして言葉を作り、盤面を輝かせましょう。オフラインでも自分のペースで遊べて、毎日新しい言葉パズルが届きます。",
    "",
    "小さな機織り機に文字の列が並んでいます。縦の列は上下にぐるりと動く文字の輪、横の行は左右にスライドします。すべての行が言葉になるまで動かすと、盤面全体がはちみつ色に輝きます。",
    "",
    "遊び方",
    "• 列を上か下にドラッグ。下からはみ出た文字は上から戻ってきます。",
    "• 行が言葉になった瞬間、金色に変わります。",
    "• すべての行を言葉にすればクリア。最少手数なら星3つ。",
    "• 用意された言葉だけでなく、実在する言葉ならすべてOK。誰も予想しなかった言葉を見つけるとボーナス。",
    "",
    "ここが楽しい",
    "• 10か国語で遊べます：日本語、英語、フランス語、アラビア語、スペイン語、ドイツ語、ポルトガル語、イタリア語、ヒンディー語、中国語。それぞれ本物の言葉パズル付き。日本語はひらがな1文字が1マスです。",
    "• 毎日新しいパズル。全員共通で、ネタバレなしの結果をシェアできます。",
    "• 夜明けから夜まで、生き生きとしたマップを旅しながら新しい仕掛けに出会えます。",
    "• 星を獲得するたびにタペストリーにひと針。絵を完成させたら次の絵へ。",
    "• 見つけたボーナスの言葉をすべて集めた単語帳。短い意味付き。",
    "• 元に戻す、ヒント、そして困ったときは陽気な毛糸玉のPurlが手伝います。",
    "• 過去4週間のパズルと、守れる連続記録。",
    "• スタイルショップでPurl、タイル、背景を着せ替え。",
    "• すっきりしたガラス風デザイン、やさしい効果音と音楽、大きな文字・高コントラスト、穏やかなアニメーション。",
    "• タイマーなし、プレッシャーなし、アカウント不要。オフラインで遊べます。報酬はオンラインに戻ったときに受け取れます。",
    "",
    "基本無料。広告を含みます：報酬付き動画はいつでも任意です。レベルの合間に短い広告が表示されることがあり、盤面の下と一部のメニュー画面に小さなバナーがあります。",
    "",
    "日本語の単語リストと意味：ウィクショナリー（Wiktionary）とFrequencyWords（OpenSubtitles）、CC BY-SA 4.0。英語の意味：WordNet 3.0, Copyright 2006 Princeton University。"
  ],
  releaseNotes: "バージョン 1.0.16\nPurlwordが、かつてないほど上質に。\n• さらに豪華なスタイルショップ：ルビーやダイヤモンドから王冠まで93種類。\n• 言葉の世界：メニューからパズルまで10言語に対応し、語彙もさらに豊かに。\n• 絹のようななめらかさ：マップが指先で滑り、端末の負荷も軽減。\n• ワードラッシュ：興奮をさらに30秒延長（動画視聴は任意）。\n• 修正：動画で獲得したコインがすぐに保存され、直後にゲームを閉じても失われません。",
  captions: ["文字をスライド\n*言葉が光る！*","すべての行が\n*言葉になる*","少ない手数で\n*星3つ！*","冒険しよう\n*生きたマップ*","時間と勝負\n*ワードラッシュ*","毎日届く\n*新しいパズル*","*93種のスタイル*\nを集めよう","言葉をタップ\n*意味がわかる*"]
};

const gb = (s) => s.replace(/cozy/g, "cosy").replace(/color/g, "colour");
const map = (o, f) => ({ title: f(o.title), shortDescription: f(o.shortDescription), fullDescription: o.fullDescription.map(f), releaseNotes: f(o.releaseNotes), captions: o.captions.map((c) => plain(f(c))) });
// Captions: \n = the line break on the picture, *...* = the golden words. listing.json gets plain text;
// captions-marked.json (read by tests/capture_store.gd) keeps the marks.
const plain = (c) => c.replace(/\*/g, "").replace(/([\u3000-\u9fff\uff00-\uffef])\n/g, "$1\u3000").replace(/\n/g, " ");
const id = (s) => s;
const LOCALES = [
  ["en-US", "English (United States)", EN, id],
  ["en-GB", "English (United Kingdom)", EN, gb],
  ["fr-FR", "Français (France)", FR, id],
  ["fr-CA", "Français (Canada)", FR, id],
  ["es-ES", "Español (España)", ES, id],
  ["es-419", "Español (Latinoamérica)", ES, (s) => s.replace(/puzles/g, "rompecabezas").replace(/puzle/g, "rompecabezas").replace(/Puzle/g, "Rompecabezas").replace(/destripar nada/g, "revelar la solución").replace(/vídeo/g, "video").replace(/Rompecabezas de palabras/g, "Juego de palabras")],
  ["es-US", "Español (Estados Unidos)", ES, (s) => s.replace(/puzles/g, "rompecabezas").replace(/puzle/g, "rompecabezas").replace(/Puzle/g, "Rompecabezas").replace(/destripar nada/g, "revelar la solución").replace(/vídeo/g, "video").replace(/Rompecabezas de palabras/g, "Juego de palabras")],
  ["de-DE", "Deutsch (Deutschland)", DE, id],
  ["pt-BR", "Português (Brasil)", PT, id],
  ["pt-PT", "Português (Portugal)", PT, ptPT],
  ["it-IT", "Italiano", IT, id],
  ["ar", "العربية", AR, id],
  ["hi-IN", "हिन्दी (भारत)", HI, id],
  ["zh-CN", "中文（简体）", ZH, id],
  ["ja-JP", "日本語", JA, id],
];
const LIMITS = { title: 30, shortDescription: 80, releaseNotes: 500 };
const j = JSON.parse(fs.readFileSync(FILE, "utf8"));
j.languages = LOCALES.map(([code, name, src, f]) => Object.assign({ code, name }, map(src, f)));
let bad = 0;
for (const l of j.languages) {
  for (const k in LIMITS) if ([...l[k]].length > LIMITS[k]) { console.log("TOO LONG", l.code, k, [...l[k]].length); bad++; }
  const full = l.fullDescription.join("\n");
  if ([...full].length > 4000) { console.log("TOO LONG", l.code, "full", full.length); bad++; }
  if (/[\u{1F300}-\u{1FAFF}]/u.test(JSON.stringify(l))) { console.log("EMOJI", l.code); bad++; }
}
fs.writeFileSync(FILE, JSON.stringify(j, null, 2) + "\n");
fs.writeFileSync(path.join(__dirname, "captions-marked.json"), JSON.stringify(Object.fromEntries(LOCALES.map(([code, , src, f]) => [code, src.captions.map(f)])), null, 1) + "\n");
console.log(j.languages.length, "locales written,", bad, "problems");
