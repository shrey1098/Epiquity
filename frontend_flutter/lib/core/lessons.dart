/// The lessons. Each pair is (English, Hindi). The basics come first. The signals come
/// second, with their numbers from the stock API.
library;

typedef Words = (String, String);

sealed class Lesson {
  const Lesson({required this.id, required this.question, required this.idea, required this.play});

  /// Also the key that remembers the lesson is done.
  final String id;
  final Words question, idea, play;

  /// What the lesson is called in lists.
  Words get label;
}

/// How to read one indicator, and how often it was wrong.
class SignalLesson extends Lesson {
  const SignalLesson({
    required super.id,
    required this.name,
    required this.indicator,
    required super.question,
    required super.idea,
    required super.play,
    required this.read,
    required this.fooled,
  });

  /// [id] is also the name the stock API uses in /lesson/{id}.
  final String name;

  /// The name the stock API uses in its list of technicals.
  final String indicator;
  final Words read, fooled;

  @override
  Words get label => (name, name);
}

/// What someone should know before any chart.
class BasicLesson extends Lesson {
  const BasicLesson({
    required super.id,
    required this.label,
    required super.question,
    required super.idea,
    required super.play,
    required this.keep,
    required this.but,
    required this.check,
  });

  @override
  final Words label;

  /// The one sentence to remember, and when it stops being true.
  final Words keep, but;
  final Check check;
}

/// One question at the end, about a new case, so that remembering the words is not enough.
class Check {
  const Check(this.question, this.answers, {required this.right, required this.why});

  final Words question;
  final List<Words> answers;
  final int right;
  final Words why;
}

const basics = [
  BasicLesson(
    id: 'own',
    label: ('Owning a share', 'शेयर का मालिक होना'),
    question: ('What do you own when you buy a share?', 'शेयर ख़रीदने पर आपको क्या मिलता है?'),
    idea: (
      'A share is a slice of a real company. When the company earns money, your slice of the profit is yours too.',
      'शेयर एक असली कंपनी का टुकड़ा है। कंपनी जब कमाती है, तो मुनाफ़े में आपका भी हिस्सा होता है।'
    ),
    play: (
      'This company has 100 shares and earned ₹1,000. Drag up to buy more of it.',
      'इस कंपनी के 100 शेयर हैं और इसने ₹1,000 कमाए। और ख़रीदने के लिए ऊपर खींचें।'
    ),
    keep: ('You own a slice of the company, and a slice of its profit.', 'आप कंपनी के एक हिस्से के मालिक हैं, और उसके मुनाफ़े के भी।'),
    but: (
      'The company decides how much of the profit it pays out. And if it fails, the people it owes money to are paid first. Shareholders come last, and often get nothing.',
      'मुनाफ़े का कितना हिस्सा बाँटना है, यह कंपनी तय करती है। और कंपनी डूब जाए, तो पहले उन्हें पैसा मिलता है जिनका उस पर उधार है। शेयरधारक सबसे आख़िर में आते हैं, और अक्सर कुछ नहीं मिलता।'
    ),
    check: Check(
      ('A company earns ₹20 for each share and pays out ₹5. Where are the other ₹15?', 'एक कंपनी हर शेयर पर ₹20 कमाती है और ₹5 बाँटती है। बाक़ी ₹15 कहाँ हैं?'),
      [
        ('In your bank account', 'आपके बैंक खाते में'),
        ('In the company, to grow or to save', 'कंपनी के पास, बढ़ने या बचाने के लिए'),
        ('With your broker', 'आपके ब्रोकर के पास'),
      ],
      right: 1,
      why: (
        'The company keeps it. That helps you only if it uses the money well.',
        'कंपनी उसे अपने पास रखती है। इससे आपका भला तभी होता है जब वह पैसा अच्छे से लगाए।'
      ),
    ),
  ),
  BasicLesson(
    id: 'why',
    label: ('Why prices move', 'दाम क्यों हिलते हैं'),
    question: ('Why did it fall on good news?', 'अच्छी ख़बर पर दाम क्यों गिरा?'),
    idea: (
      'Everyone expects you to score 80. You score 70. That’s a good mark, and people are still let down. Prices work the same way.',
      'सबको उम्मीद है कि आपके 80 नंबर आएँगे। आते हैं 70। नंबर अच्छे हैं, फिर भी लोग निराश होते हैं। दाम भी ऐसे ही चलते हैं।'
    ),
    play: ('Drag the result up and down. Watch what the price does.', 'नतीजे को ऊपर-नीचे खींचें और देखें कि दाम क्या करता है।'),
    keep: ('Prices move when people are surprised.', 'दाम तब हिलते हैं जब लोग चौंकते हैं।'),
    but: (
      'On most days there is no clear reason at all. Be careful with anyone who explains every small move.',
      'ज़्यादातर दिनों में कोई साफ़ वजह होती ही नहीं। जो हर छोटी हलचल की वजह बताए, उससे सावधान रहें।'
    ),
    check: Check(
      (
        'A company’s profit grew 10%. Everyone had expected 25%. What probably happens to the price?',
        'एक कंपनी का मुनाफ़ा 10% बढ़ा। सबको 25% की उम्मीद थी। दाम के साथ शायद क्या होगा?'
      ),
      [
        ('It rises, because profit grew', 'चढ़ेगा, क्योंकि मुनाफ़ा बढ़ा'),
        ('It falls, because people hoped for more', 'गिरेगा, क्योंकि लोगों को ज़्यादा की उम्मीद थी'),
        ('Nothing, profit doesn’t matter', 'कुछ नहीं, मुनाफ़े से फ़र्क़ नहीं पड़ता'),
      ],
      right: 1,
      why: (
        'The 25% was already in the price. 10% is good, but it is less than people had paid for.',
        '25% पहले से दाम में शामिल था। 10% अच्छा है, पर लोगों ने जितने के लिए पैसे दिए थे उससे कम है।'
      ),
    ),
  ),
  BasicLesson(
    id: 'basket',
    label: ('One company or fifty', 'एक कंपनी या पचास'),
    question: ('One company, or fifty?', 'एक कंपनी, या पचास?'),
    idea: (
      'Put everything in one company and its bad year is your bad year. Spread it over fifty and one bad year barely shows.',
      'सारा पैसा एक कंपनी में हो, तो उसका बुरा साल आपका बुरा साल है। पचास में बाँट दें, तो एक का बुरा साल मुश्किल से दिखता है।'
    ),
    play: ('Drag one company down. See what each ₹10,000 loses.', 'एक कंपनी को नीचे खींचें। देखें कि दोनों ₹10,000 में से कितना गया।'),
    keep: ('Fifty companies won’t make you the most. They keep one mistake small.', 'पचास कंपनियाँ सबसे ज़्यादा नहीं कमाएँगी। पर एक ग़लती को छोटा रखेंगी।'),
    but: (
      'When the whole market falls, all fifty fall together. In early 2020 the NIFTY lost 38%. Spreading protects you from one bad company, not from a bad year.',
      'जब पूरा बाज़ार गिरता है, तो पचासों साथ गिरती हैं। 2020 की शुरुआत में NIFTY 38% गिरा था। पैसा बाँटना एक ख़राब कंपनी से बचाता है, ख़राब साल से नहीं।'
    ),
    check: Check(
      (
        'You own five shares. All five are banks. Is your money spread out?',
        'आपके पास पाँच शेयर हैं। पाँचों बैंक हैं। क्या आपका पैसा बँटा हुआ है?'
      ),
      [
        ('Yes, five is more than one', 'हाँ, पाँच एक से ज़्यादा हैं'),
        ('Not much, the same news hits them all', 'ज़्यादा नहीं, एक ही ख़बर सब पर असर करेगी'),
        ('Yes, banks are safe', 'हाँ, बैंक सुरक्षित होते हैं'),
      ],
      right: 1,
      why: (
        'If lending goes badly, all five suffer at once. Spreading works when companies earn money in different ways.',
        'अगर क़र्ज़ डूबने लगें, तो पाँचों को एक साथ नुक़सान होगा। पैसा बाँटना तभी काम आता है जब कंपनियाँ अलग-अलग तरीक़ों से कमाती हों।'
      ),
    ),
  ),
  BasicLesson(
    id: 'dear',
    label: ('Cheap or expensive', 'सस्ता या महँगा'),
    question: ('Is a ₹100 share cheap?', 'क्या ₹100 का शेयर सस्ता है?'),
    idea: (
      'The price alone can’t tell you. Ask how many years of profit you are paying for. That number is called P/E.',
      'सिर्फ़ दाम से पता नहीं चलता। पूछें कि आप कितने साल के मुनाफ़े का दाम दे रहे हैं। इस संख्या को P/E कहते हैं।'
    ),
    play: ('This share earns ₹100 a year. Drag the price.', 'यह शेयर साल में ₹100 कमाता है। दाम को खींचें।'),
    keep: ('Compare the price with the profit, never with another price.', 'दाम की तुलना मुनाफ़े से करें, किसी दूसरे दाम से कभी नहीं।'),
    but: (
      'A low number can be a warning: people may expect the profit to shrink. A single lucky year can also make a weak company look cheap.',
      'छोटी संख्या चेतावनी भी हो सकती है: शायद लोगों को मुनाफ़ा घटने का डर है। एक अच्छा साल भी कमज़ोर कंपनी को सस्ता दिखा सकता है।'
    ),
    check: Check(
      (
        'Share A costs ₹50 and earns ₹1 a year. Share B costs ₹2,000 and earns ₹100. Which is cheaper for what it earns?',
        'शेयर A ₹50 का है और साल में ₹1 कमाता है। शेयर B ₹2,000 का है और ₹100 कमाता है। कमाई के हिसाब से सस्ता कौन है?'
      ),
      [
        ('A, it costs only ₹50', 'A, सिर्फ़ ₹50 का है'),
        ('B, you pay for 20 years of profit', 'B, आप 20 साल के मुनाफ़े का दाम देते हैं'),
        ('They cost the same', 'दोनों बराबर हैं'),
      ],
      right: 1,
      why: ('A costs 50 years of its profit. B costs 20.', 'A का दाम 50 साल के मुनाफ़े के बराबर है। B का 20 साल के।'),
    ),
  ),
  BasicLesson(
    id: 'costs',
    label: ('Fees and tax', 'शुल्क और टैक्स'),
    question: ('What does trading cost you?', 'ख़रीदने-बेचने में कितना ख़र्च होता है?'),
    idea: (
      'Every time you buy and sell, a little money leaks out. It leaks whether you win or lose.',
      'हर बार ख़रीदने और बेचने पर थोड़ा पैसा रिसता है। आप जीतें या हारें, यह रिसता ही है।'
    ),
    play: (
      'You start with ₹10,000 and the price never moves. Drag to trade more often.',
      'आप ₹10,000 से शुरू करते हैं और दाम कभी नहीं हिलता। ज़्यादा बार सौदे करने के लिए खींचें।'
    ),
    keep: ('The less often you trade, the more you keep.', 'जितने कम सौदे, उतनी ज़्यादा बचत।'),
    but: (
      'Don’t hold a share you no longer believe in just to save tax. A small fall can cost more than the tax would.',
      'सिर्फ़ टैक्स बचाने के लिए ऐसा शेयर न रखें जिस पर अब भरोसा नहीं। छोटी-सी गिरावट टैक्स से महँगी पड़ सकती है।'
    ),
    check: Check(
      (
        'Your app says “zero brokerage”. You buy and sell ₹10,000 of shares. What do you pay?',
        'आपका ऐप कहता है “ज़ीरो ब्रोकरेज”। आप ₹10,000 के शेयर ख़रीदते और बेचते हैं। आप क्या देते हैं?'
      ),
      [
        ('Nothing', 'कुछ नहीं'),
        ('About ₹40, mostly tax and a fixed fee', 'लगभग ₹40, ज़्यादातर टैक्स और एक तय शुल्क'),
        ('About ₹400', 'लगभग ₹400'),
      ],
      right: 1,
      why: (
        'Zero brokerage only means the broker’s own fee is zero. The government and the exchange still take theirs.',
        'ज़ीरो ब्रोकरेज का मतलब सिर्फ़ यह है कि ब्रोकर अपना शुल्क नहीं लेता। सरकार और एक्सचेंज अपना हिस्सा फिर भी लेते हैं।'
      ),
    ),
  ),
];

const signals = <Lesson>[
  SignalLesson(
    id: 'rsi',
    name: 'RSI',
    indicator: 'Relative Strength Index',
    question: ('How far has it been stretched?', 'यह कितना खिंच चुका है?'),
    idea: (
      'The further you pull a rubber band, the harder it pulls back. RSI measures how far a price has been stretched, from 0 to 100.',
      'रबर बैंड को जितना खींचो, वह उतने ज़ोर से वापस आता है। RSI बताता है कि दाम कितना खिंच चुका है, 0 से 100 के बीच।'
    ),
    play: ('Pull the ball up or down, then let go.', 'गेंद को ऊपर या नीचे खींचें, फिर छोड़ दें।'),
    read: (
      'Above 70, the price rose fast. Below 30, it fell fast. Drag across the chart to find both.',
      '70 से ऊपर मतलब दाम तेज़ी से चढ़ा। 30 से नीचे मतलब तेज़ी से गिरा। चार्ट पर उँगली फिराकर दोनों ढूँढें।'
    ),
    fooled: (
      'In a strong rise, RSI can stay above 70 for weeks while the price keeps climbing. The band often stretches further than you expect.',
      'मज़बूत तेज़ी में RSI हफ़्तों तक 70 से ऊपर रह सकता है और दाम चढ़ता रहता है। बैंड अक्सर उम्मीद से ज़्यादा खिंचता है।'
    ),
  ),
  SignalLesson(
    id: 'macd',
    name: 'MACD',
    indicator: 'MACD',
    question: ('Is the move gaining speed?', 'क्या रफ़्तार बढ़ रही है?'),
    idea: (
      'Two runners chase the price. The quick one follows every turn, the slow one takes its time. MACD is the gap between them.',
      'दो धावक दाम का पीछा कर रहे हैं। तेज़ वाला हर मोड़ पर मुड़ता है, धीमा वाला वक़्त लेता है। दोनों के बीच का फ़ासला ही MACD है।'
    ),
    play: ('Drag the price and watch the gap open.', 'दाम को खींचें और फ़ासला खुलते देखें।'),
    read: (
      'The signal line is MACD’s own average. When MACD is above it, recent weeks were stronger than the ones before. Each point is one week.',
      'सिग्नल लाइन MACD का अपना औसत है। जब MACD उसके ऊपर हो, तो हाल के हफ़्ते पहले से मज़बूत रहे। हर बिंदु एक हफ़्ता है।'
    ),
    fooled: (
      'When a stock goes nowhere, the two lines cross again and again. Every cross looks like a signal, and most of them mean nothing.',
      'जब शेयर कहीं नहीं जा रहा होता, तो दोनों लाइनें बार-बार एक-दूसरे को काटती हैं। हर बार संकेत लगता है, पर ज़्यादातर का कोई मतलब नहीं होता।'
    ),
  ),
  SignalLesson(
    id: 'stochastic',
    name: 'Stochastic',
    indicator: 'Stochastic Oscillator',
    question: ('Which floor is the price on?', 'दाम कौन सी मंज़िल पर है?'),
    idea: (
      'Think of a lift. The lowest price of the last 14 days is the ground floor, and the highest is the top. Stochastic says how far up the lift is.',
      'एक लिफ़्ट सोचें। पिछले 14 दिनों का सबसे कम दाम ज़मीनी मंज़िल है, और सबसे ज़्यादा दाम सबसे ऊपर की। Stochastic बताता है कि लिफ़्ट कितनी ऊपर है।'
    ),
    play: ('Move the lift between the floors.', 'लिफ़्ट को मंज़िलों के बीच चलाएँ।'),
    read: (
      'Above 70, the price is near the top of its last 14 days. Below 30, it is near the bottom.',
      '70 से ऊपर मतलब दाम पिछले 14 दिनों के ऊपरी हिस्से में है। 30 से नीचे मतलब निचले हिस्से में।'
    ),
    fooled: (
      'The building can get taller. What was the top floor this month may be halfway up next month.',
      'इमारत और ऊँची हो सकती है। इस महीने की सबसे ऊपरी मंज़िल अगले महीने बीच की मंज़िल हो सकती है।'
    ),
  ),
  SignalLesson(
    id: 'donchian',
    name: 'Donchian',
    indicator: 'Donchian Channel',
    question: ('Is it at the edge of its room?', 'क्या यह अपने कमरे के किनारे पर है?'),
    idea: (
      'Draw one line at the highest price of the last 20 days and one at the lowest. That is the room the price has been living in.',
      'पिछले 20 दिनों के सबसे ऊँचे दाम पर एक लाइन खींचें और सबसे कम दाम पर एक। दाम इसी कमरे में रह रहा है।'
    ),
    play: ('Drag the last day. Push past the ceiling and the room grows.', 'आख़िरी दिन को खींचें। छत के पार धकेलें तो कमरा बड़ा हो जाएगा।'),
    read: (
      'The lower line shows where the price is in its room: 0 is the floor and 100 is the ceiling.',
      'नीचे की लाइन बताती है कि दाम कमरे में कहाँ है: 0 फ़र्श है और 100 छत।'
    ),
    fooled: (
      'Some traders sell at the ceiling, expecting a fall. Others buy there, hoping for a breakout. Here we test the first idea. Both are often wrong.',
      'कुछ लोग छत पर बेचते हैं, गिरावट की उम्मीद में। कुछ वहीं ख़रीदते हैं, ब्रेकआउट की उम्मीद में। यहाँ हम पहली सोच को परखते हैं। दोनों अक्सर ग़लत होती हैं।'
    ),
  ),
  SignalLesson(
    id: 'cmf',
    name: 'Money flow',
    indicator: 'Chaikin Money Flow',
    question: ('Is money coming in or going out?', 'पैसा आ रहा है या जा रहा है?'),
    idea: (
      'Picture a water tank. A busy week that closes near its high pours water in. A busy week that closes near its low drains it.',
      'पानी की एक टंकी सोचें। भारी सौदों वाला हफ़्ता ऊँचाई के पास बंद हो तो पानी भरता है। निचले स्तर के पास बंद हो तो पानी निकलता है।'
    ),
    play: ('Hold a button to fill or drain the tank.', 'टंकी भरने या ख़ाली करने के लिए बटन दबाए रखें।'),
    read: (
      'Above 0.05, money has been coming in over 20 weeks. Below −0.05, it has been leaving.',
      '0.05 से ऊपर मतलब 20 हफ़्तों से पैसा आ रहा है। −0.05 से नीचे मतलब पैसा जा रहा है।'
    ),
    fooled: (
      'It only looks at where each week closed. One week of very heavy trading can tilt it for months.',
      'यह सिर्फ़ यह देखता है कि हर हफ़्ता कहाँ बंद हुआ। बहुत भारी सौदों वाला एक हफ़्ता इसे महीनों तक झुका सकता है।'
    ),
  ),
  BasicLesson(
    id: 'together',
    label: ('Using signals together', 'संकेतों को साथ देखना'),
    question: ('Is one signal enough?', 'क्या एक संकेत काफ़ी है?'),
    idea: (
      'No. But nine that agree may not be enough either. If nine friends all read the same review of a film, you got one opinion, not nine. Signals made from the same past prices are like that.',
      'नहीं। पर नौ संकेत एक ही बात कहें, तो भी शायद काफ़ी न हों। अगर नौ दोस्तों ने फ़िल्म का एक ही रिव्यू पढ़ा हो, तो आपको एक राय मिली, नौ नहीं। एक ही पुराने दामों से बने संकेत भी ऐसे ही हैं।'
    ),
    play: (
      'Drag up to make more signals say up. The bar is how often the price was higher a month later. The dashed line is any day, whatever they said. From 30 large stocks over five years.',
      'ऊपर खींचें, ताकि ज़्यादा संकेत “ऊपर” कहें। पट्टी बताती है कि एक महीने बाद दाम कितनी बार ऊपर था। टूटी रेखा किसी भी दिन का हिसाब है, संकेत चाहे जो कहें। पाँच साल, 30 बड़े शेयर।'
    ),
    keep: ('Don’t ask the same question twice. Ask a different one.', 'एक ही सवाल दोबारा नहीं, अलग सवाल पूछें।'),
    but: (
      'In the chart, prices rose more often when few signals said up. That is no reason to pick falling shares. All 30 companies are large today. The ones that fell and never came back are not in the list.',
      'चार्ट में दाम तब ज़्यादा बार चढ़ा जब कम संकेत “ऊपर” कह रहे थे। यह गिरते शेयर चुनने की वजह नहीं है। ये सभी 30 कंपनियाँ आज बड़ी हैं। जो गिरीं और कभी नहीं उठीं, वे इस सूची में नहीं हैं।'
    ),
    check: Check(
      (
        'A share’s signals all say up. But the company has lost more money every year. What do you do with that?',
        'एक शेयर के सारे संकेत “ऊपर” कहते हैं। पर कंपनी का घाटा हर साल बढ़ रहा है। अब आप क्या करेंगे?'
      ),
      [
        ('Go with the signals, there are more of them', 'संकेतों की मानेंगे, वे ज़्यादा हैं'),
        ('Find out why the two disagree', 'पता करेंगे कि दोनों अलग बात क्यों कह रहे हैं'),
        ('Check the signals again tomorrow', 'कल संकेत फिर से देखेंगे'),
      ],
      right: 1,
      why: (
        'When two kinds of evidence disagree, that is the thing to look into. Counting signals would have hidden it.',
        'जब दो तरह के सबूत अलग बात कहें, तो जाँचने की चीज़ वही है। सिर्फ़ संकेत गिनने से यह छिप जाता।'
      ),
    ),
  ),
];

/// In the order they are meant to be done.
const List<Lesson> lessons = [...basics, ...signals];

SignalLesson? lessonFor(String indicator) => signals.whereType<SignalLesson>().where((l) => l.indicator == indicator).firstOrNull;
